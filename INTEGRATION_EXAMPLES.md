# Integration Examples

This guide shows how to integrate API Token Manager into your Rails application.

## Table of Contents

- [Basic Setup](#basic-setup)
- [With Authentication](#with-authentication)
- [Advanced Patterns](#advanced-patterns)
- [Examples by Framework](#examples-by-framework)

---

## Basic Setup

### Step 1: Add to Gemfile

```ruby
# Gemfile
gem 'api-token-manager', github: 'loadout-ca/api-token-manager'
```

### Step 2: Install

```bash
bundle install
rails generate api_token_manager:install
rails db:migrate
```

### Step 3: Mount Routes

```ruby
# config/routes.rb
Rails.application.routes.draw do
  # API routes
  namespace :api do
    namespace :v1 do
      resources :tickets
      resources :users
    end
  end

  # Admin routes (optional)
  namespace :admin do
    mount ApiTokenManager::Engine => '/tokens'
  end
end
```

### Step 4: Create Your First Token

```bash
rails console
> token = ApiTokenManager::ApiToken.create!(name: "My App")
> puts token.token  # Copy this!
```

---

## With Authentication

### Middleware Setup

Create a middleware to authenticate API requests:

```ruby
# app/middleware/api_token_auth.rb
class ApiTokenAuth
  def initialize(app)
    @app = app
  end

  def call(env)
    # Skip auth for non-API requests
    return @app.call(env) unless env['PATH_INFO'].start_with?('/api/')

    auth_header = env['HTTP_AUTHORIZATION']
    
    if auth_header&.start_with?('Bearer ')
      token_string = auth_header.sub('Bearer ', '')
      api_token = ApiTokenManager::ApiToken.find_by_token(token_string)
      
      if api_token&.active?
        env['api_token'] = api_token
        env['current_user'] = api_token.owner
      else
        return unauthorized_response
      end
    else
      return unauthorized_response
    end

    @app.call(env)
  end

  private

  def unauthorized_response
    [
      401,
      { 'Content-Type' => 'application/json' },
      [{ error: 'Unauthorized' }.to_json]
    ]
  end
end

# config/application.rb
config.middleware.use ApiTokenAuth
```

### Controller Integration

```ruby
# app/controllers/api/v1/base_controller.rb
module Api
  module V1
    class BaseController < ApplicationController
      skip_before_action :verify_authenticity_token
      before_action :authenticate!

      protected

      def authenticate!
        unless request.env['api_token']&.active?
          render json: { error: 'Unauthorized' }, status: :unauthorized
        end
      end

      def current_api_token
        request.env['api_token']
      end

      def current_user
        request.env['current_user']
      end

      def current_api_user
        request.env['api_token']&.owner
      end
    end
  end
end

# app/controllers/api/v1/tickets_controller.rb
module Api
  module V1
    class TicketsController < BaseController
      def index
        @tickets = Ticket.all
        render json: @tickets
      end

      def create
        @ticket = Ticket.new(ticket_params)
        if @ticket.save
          render json: @ticket, status: :created
        else
          render json: { errors: @ticket.errors }, status: :unprocessable_entity
        end
      end

      private

      def ticket_params
        params.require(:ticket).permit(:title, :description)
      end
    end
  end
end
```

---

## Advanced Patterns

### Pattern 1: Token Scopes/Permissions

```ruby
# app/models/api_permission.rb
class ApiPermission
  SCOPES = {
    'read:tickets' => 'Read all tickets',
    'write:tickets' => 'Create and update tickets',
    'delete:tickets' => 'Delete tickets',
    'read:users' => 'Read user data',
    'admin' => 'Full access'
  }

  def self.valid?(scope)
    SCOPES.keys.include?(scope)
  end
end

# Migration: add_scopes_to_api_tokens.rb
class AddScopesToApiTokens < ActiveRecord::Migration[7.0]
  def change
    add_column :api_tokens, :scopes, :json, default: []
  end
end

# Model extension
class ApiTokenManager::ApiToken
  def has_scope?(required_scope)
    scopes&.include?(required_scope) || scopes&.include?('admin')
  end

  def can_read?(resource_type)
    has_scope?("read:#{resource_type}")
  end

  def can_write?(resource_type)
    has_scope?("write:#{resource_type}") || has_scope?('admin')
  end
end

# Usage in controller
module Api
  module V1
    class TicketsController < BaseController
      def create
        authorize_scope!('write:tickets')
        # ...
      end

      private

      def authorize_scope!(scope)
        unless current_api_token.has_scope?(scope)
          render json: { error: "Insufficient permissions" }, status: :forbidden
        end
      end
    end
  end
end
```

### Pattern 2: Rate Limiting

```ruby
# app/middleware/api_rate_limit.rb
class ApiRateLimit
  RATE_LIMITS = {
    default: 1000,
    premium: 10000
  }

  def initialize(app)
    @app = app
  end

  def call(env)
    return @app.call(env) unless env['api_token']

    token = env['api_token']
    limit = RATE_LIMITS[token.tier.to_sym] || RATE_LIMITS[:default]
    key = "rate_limit:#{token.id}:#{Time.now.hour}"
    
    count = Rails.cache.increment(key, 1, expires_in: 1.hour)

    if count > limit
      return [
        429,
        { 'Content-Type' => 'application/json' },
        [{ error: 'Rate limit exceeded' }.to_json]
      ]
    end

    response = @app.call(env)
    
    # Add rate limit headers
    response[1]['X-RateLimit-Limit'] = limit.to_s
    response[1]['X-RateLimit-Remaining'] = (limit - count).to_s
    
    response
  end
end

# config/application.rb
config.middleware.use ApiRateLimit
```

### Pattern 3: Audit Logging

```ruby
# app/models/api_audit_log.rb
class ApiAuditLog < ApplicationRecord
  belongs_to :api_token, class_name: 'ApiTokenManager::ApiToken'
  
  scope :recent, -> { order(created_at: :desc) }
  scope :failed, -> { where(success: false) }
end

# Migration
class CreateApiAuditLogs < ActiveRecord::Migration[7.0]
  def change
    create_table :api_audit_logs do |t|
      t.references :api_token, foreign_key: true
      t.string :method
      t.string :path
      t.string :ip_address
      t.integer :status_code
      t.boolean :success
      t.text :error_message
      t.timestamps
    end
    
    add_index :api_audit_logs, [:api_token_id, :created_at]
  end
end

# Middleware
class ApiAuditLogger
  def initialize(app)
    @app = app
  end

  def call(env)
    start_time = Time.now
    status, headers, body = @app.call(env)
    
    if env['api_token']
      ApiAuditLog.create(
        api_token: env['api_token'],
        method: env['REQUEST_METHOD'],
        path: env['PATH_INFO'],
        ip_address: env['REMOTE_ADDR'],
        status_code: status,
        success: (200..299).cover?(status)
      )
    end
    
    [status, headers, body]
  end
end

# config/application.rb
config.middleware.use ApiAuditLogger
```

### Pattern 4: Token Expiration

```ruby
# Migration
class AddExpiresAtToApiTokens < ActiveRecord::Migration[7.0]
  def change
    add_column :api_tokens, :expires_at, :datetime
    add_index :api_tokens, :expires_at
  end
end

# Model extension
module ApiTokenManager
  class ApiToken
    validates :expires_at, inclusion: {
      greater_than: Time.now,
      message: "must be in the future"
    }, if: :expires_at_provided?

    scope :not_expired, -> { where('expires_at IS NULL OR expires_at > ?', Time.now) }
    
    def expired?
      expires_at && expires_at < Time.now
    end

    def expires_in
      return nil unless expires_at
      (expires_at - Time.now).to_i
    end

    private

    def expires_at_provided?
      expires_at.present?
    end
  end
end

# Authentication check
class ApiTokenAuth
  def call(env)
    # ... existing code ...
    
    if api_token&.expired?
      return [401, {}, [{ error: 'Token expired' }.to_json]]
    end
    
    @app.call(env)
  end
end
```

### Pattern 5: API Versioning

```ruby
# app/controllers/api/v1/base_controller.rb
module Api
  module V1
    class BaseController < ApplicationController
      skip_before_action :verify_authenticity_token
      before_action :authenticate!
      before_action :check_api_version
      
      API_VERSION = 1
      DEPRECATED_AFTER = '2025-12-31'

      protected

      def check_api_version
        # Show deprecation warning if needed
        if api_version < API_VERSION
          headers['X-API-Warn'] = "API version #{api_version} is deprecated. Use v#{API_VERSION}"
        end
      end

      def api_version
        request.headers['X-API-Version']&.to_i || API_VERSION
      end

      def authenticate!
        unless request.env['api_token']&.active?
          render json: { error: 'Unauthorized' }, status: :unauthorized
        end
      end
    end
  end
end
```

---

## Examples by Framework

### Ruby on Rails (REST)

```ruby
# Full example integration
module Api
  module V1
    class TicketsController < ApplicationController
      skip_before_action :verify_authenticity_token
      before_action :authenticate_api_token!
      before_action :set_ticket, only: [:show, :update, :destroy]

      # GET /api/v1/tickets
      def index
        @tickets = Ticket.where(user: current_api_user)
        render json: @tickets
      end

      # GET /api/v1/tickets/:id
      def show
        render json: @ticket
      end

      # POST /api/v1/tickets
      def create
        @ticket = Ticket.new(ticket_params)
        @ticket.user = current_api_user
        
        if @ticket.save
          render json: @ticket, status: :created
        else
          render json: { errors: @ticket.errors }, status: :unprocessable_entity
        end
      end

      # PATCH /api/v1/tickets/:id
      def update
        if @ticket.update(ticket_params)
          render json: @ticket
        else
          render json: { errors: @ticket.errors }, status: :unprocessable_entity
        end
      end

      # DELETE /api/v1/tickets/:id
      def destroy
        @ticket.destroy
        head :no_content
      end

      private

      def set_ticket
        @ticket = Ticket.find(params[:id])
      end

      def ticket_params
        params.require(:ticket).permit(:title, :description, :status)
      end

      def authenticate_api_token!
        auth_header = request.headers['Authorization']
        
        if auth_header&.start_with?('Bearer ')
          token = auth_header.sub('Bearer ', '')
          api_token = ApiTokenManager::ApiToken.find_by_token(token)
          
          unless api_token&.active?
            render json: { error: 'Unauthorized' }, status: :unauthorized
          end
        else
          render json: { error: 'Missing API token' }, status: :unauthorized
        end
      end

      def current_api_user
        @current_api_user ||= request.env['api_token']&.owner
      end
    end
  end
end
```

### Rails with GraphQL

```ruby
# app/graphql/types/query_type.rb
module Types
  class QueryType < Types::BaseObject
    field :ticket, Types::TicketType, null: true do
      argument :id, ID, required: true
    end

    field :tickets, [Types::TicketType], null: false

    def ticket(id:)
      Ticket.find(id)
    end

    def tickets
      Ticket.where(user: context[:current_user])
    end
  end
end

# app/controllers/graphql_controller.rb
class GraphqlController < ApplicationController
  skip_before_action :verify_authenticity_token
  before_action :authenticate_api_token!

  def execute
    variables = ensure_hash(params[:variables])
    query = params[:query]
    operation_name = params[:operationName]
    
    context = {
      current_user: @current_api_user,
      api_token: @api_token
    }

    result = YourAppSchema.execute(query, variables: variables, context: context, operation_name: operation_name)
    render json: result
  end

  private

  def authenticate_api_token!
    auth_header = request.headers['Authorization']
    
    if auth_header&.start_with?('Bearer ')
      token = auth_header.sub('Bearer ', '')
      @api_token = ApiTokenManager::ApiToken.find_by_token(token)
      @current_api_user = @api_token&.owner
      
      unless @api_token&.active?
        render json: { error: 'Unauthorized' }, status: :unauthorized
      end
    else
      render json: { error: 'Missing API token' }, status: :unauthorized
    end
  end
end
```

---

## Testing

```ruby
# spec/support/api_helpers.rb
module ApiHelpers
  def api_get(path, token: nil, params: {})
    headers = { 'Authorization' => "Bearer #{token}" } if token
    get path, params: params, headers: headers
  end

  def api_post(path, token: nil, params: {})
    headers = { 'Authorization' => "Bearer #{token}" } if token
    post path, params: params, headers: headers
  end

  def create_api_token(name: "Test Token")
    ApiTokenManager::ApiToken.create!(name: name)
  end
end

# spec/requests/api/v1/tickets_spec.rb
RSpec.describe "Api::V1::Tickets", type: :request do
  include ApiHelpers
  
  let(:token) { create_api_token }
  let(:user) { create(:user) }

  before { token.update(owner: user) }

  describe "GET /api/v1/tickets" do
    it "returns tickets for authenticated user" do
      create(:ticket, user: user)
      api_get "/api/v1/tickets", token: token.token
      expect(response).to have_http_status(:ok)
    end

    it "returns 401 without token" do
      get "/api/v1/tickets"
      expect(response).to have_http_status(:unauthorized)
    end
  end
end
```

---

**Need more examples?** See the [README](README.md) for complete documentation.
