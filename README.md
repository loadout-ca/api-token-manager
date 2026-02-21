# API Token Manager

A production-ready Rails plugin for managing API tokens with secure token generation, admin CRUD interface, and activity tracking.

## Features

✨ **Secure Token Generation**
- Cryptographically secure random token generation using `SecureRandom.hex(32)`
- SHA-256 hashing for token storage (tokens themselves never stored in plain text)
- Optional token owner association (polymorphic)

🔐 **Token Management**
- Create, view, regenerate, and delete tokens
- Token masking for display (only first 8 characters shown)
- Activity tracking (created at, last used at)
- Active/inactive status

⚙️ **Admin UI**
- Clean, intuitive web interface for token management
- List all tokens with status and activity info
- Create new tokens with optional owner assignment
- View full token details (only once after creation)
- Regenerate tokens to invalidate old copies
- Delete tokens permanently

📊 **Activity Tracking**
- Automatic `last_used_at` timestamp update on token validation
- Creation date tracking
- Unused token detection
- Recently used token filtering

🔧 **Integration**
- Easy integration with Rails API authentication middleware
- Polymorphic owner association for flexibility
- Familiar Rails patterns (concerns, engines, migrations)

## Installation

Add to your Gemfile:

```ruby
gem 'api-token-manager', github: 'loadout-ca/api-token-manager'
```

Run:

```bash
bundle install
rails generate api_token_manager:install
rails db:migrate
```

## Usage

### Basic Setup

The plugin provides a model `ApiTokenManager::ApiToken` that works standalone or with an owner model.

### Create a Token

```ruby
# Standalone
token = ApiTokenManager::ApiToken.create!(name: "CI/CD Pipeline")
puts token.token  # Store this securely!

# With owner (e.g., User)
user = User.first
token = user.api_tokens.create!(name: "Mobile App")
```

### Find and Validate

```ruby
# Find by plaintext token
token = ApiTokenManager::ApiToken.find_by_token(plaintext_token)

# Check if active
if token&.active?
  # Token is valid
end

# Check last used
token.last_used_at  # Automatically updated on find_by_token
```

### Regenerate

```ruby
token.regenerate!  # Generate a new token, old one is invalid
```

### Scopes

```ruby
# Active tokens
ApiTokenManager::ApiToken.active

# Find by owner
user.api_tokens

# Recently used
ApiTokenManager::ApiToken.recently_used

# Never used
ApiTokenManager::ApiToken.unused
```

### Admin UI

Mount the admin interface in your routes:

```ruby
# config/routes.rb
mount ApiTokenManager::Engine => '/admin/api_tokens'
```

Access at: `/admin/api_tokens`

## API Authentication

### Middleware Example

```ruby
# app/middleware/api_token_auth.rb
class ApiTokenAuth
  def initialize(app)
    @app = app
  end

  def call(env)
    auth_header = env['HTTP_AUTHORIZATION']
    if auth_header && auth_header.start_with?('Bearer ')
      token = auth_header.sub('Bearer ', '')
      api_token = ApiTokenManager::ApiToken.find_by_token(token)
      
      if api_token&.active?
        env['api_token'] = api_token
        env['api_token_owner'] = api_token.owner
      end
    end
    
    @app.call(env)
  end
end

# config/application.rb
config.middleware.use ApiTokenAuth
```

### Controller Usage

```ruby
class Api::V1::ResourcesController < ApplicationController
  before_action :require_api_token

  def index
    @user = current_api_user
    # ...
  end

  private

  def require_api_token
    render json: { error: 'Unauthorized' }, status: :unauthorized unless request.env['api_token']
  end

  def current_api_user
    request.env['api_token_owner']
  end
end
```

## Security Best Practices

### Storage
- **Never store plaintext tokens**: This plugin uses SHA-256 hashing
- Tokens are hashed before storage and cannot be retrieved after creation
- Store the token in environment variables or a secrets manager

### Rotation
- Regenerate tokens regularly (at least annually)
- Regenerate immediately if compromised
- Old token becomes invalid immediately upon regeneration

### Validation
- Always use `find_by_token` for authentication (not direct comparison)
- Check `active?` status before allowing access
- Log token usage for audit trails

### Least Privilege
- Use polymorphic owner to scope tokens to specific users/services
- Consider implementing token scopes/permissions in your app
- Delete unused tokens

### Transmission
- Always transmit over HTTPS
- Use `Authorization: Bearer {token}` header format
- Never log full tokens (mask first 8 chars)

## Configuration

### Custom Owner Class

```ruby
# config/initializers/api_token_manager.rb
ApiTokenManager.configure do |config|
  config.owner_class = 'User'
  config.enable_admin_ui = true
end
```

### Associate with User Model

```ruby
# app/models/user.rb
class User < ApplicationRecord
  has_many :api_tokens, as: :owner, class_name: 'ApiTokenManager::ApiToken', dependent: :destroy
  include ApiTokenManager::Concerns::Tokenizable  # Optional convenience methods
end
```

Now you can:

```ruby
user = User.find(1)
token = user.create_api_token(name: "Mobile App")
```

## Database Schema

```sql
CREATE TABLE api_tokens (
  id bigint PRIMARY KEY,
  name varchar NOT NULL,
  token_digest varchar NOT NULL UNIQUE,
  active boolean DEFAULT true,
  owner_type varchar,
  owner_id bigint,
  last_used_at datetime,
  created_at datetime NOT NULL,
  updated_at datetime NOT NULL
);

CREATE INDEX api_tokens_token_digest ON api_tokens(token_digest) UNIQUE;
CREATE INDEX api_tokens_owner ON api_tokens(owner_type, owner_id);
CREATE INDEX api_tokens_active ON api_tokens(active);
CREATE INDEX api_tokens_last_used_at ON api_tokens(last_used_at);
CREATE INDEX api_tokens_owner_name ON api_tokens(owner_type, name) UNIQUE;
```

## API Examples

### Ruby

```ruby
require 'net/http'
require 'json'

token = 'your-api-token-here'
uri = URI('https://api.example.com/v1/resources')
http = Net::HTTP.new(uri.host, uri.port)
http.use_ssl = true

request = Net::HTTP::Get.new(uri)
request['Authorization'] = "Bearer #{token}"
request['Content-Type'] = 'application/json'

response = http.request(request)
puts JSON.parse(response.body)
```

### cURL

```bash
TOKEN="your-api-token-here"
curl -H "Authorization: Bearer $TOKEN" \
     -H "Content-Type: application/json" \
     https://api.example.com/v1/resources
```

### Python

```python
import requests

token = 'your-api-token-here'
headers = {
    'Authorization': f'Bearer {token}',
    'Content-Type': 'application/json'
}

response = requests.get(
    'https://api.example.com/v1/resources',
    headers=headers
)
print(response.json())
```

### JavaScript/Node.js

```javascript
const token = 'your-api-token-here';

fetch('https://api.example.com/v1/resources', {
  method: 'GET',
  headers: {
    'Authorization': `Bearer ${token}`,
    'Content-Type': 'application/json'
  }
})
.then(response => response.json())
.then(data => console.log(data));
```

## Migrations

The plugin includes a migration that creates the `api_tokens` table. Run:

```bash
rails db:migrate
```

### Creating Additional Migrations

If you need to customize the table, you can create new migrations:

```bash
rails generate migration AddCustomFieldsToApiTokens
```

## Testing

### RSpec Examples

```ruby
describe ApiTokenManager::ApiToken do
  describe 'token generation' do
    it 'generates a unique token on create' do
      token1 = ApiTokenManager::ApiToken.create!(name: 'Token 1')
      token2 = ApiTokenManager::ApiToken.create!(name: 'Token 2')
      expect(token1.token).not_to eq(token2.token)
    end

    it 'never stores plaintext token' do
      token = ApiTokenManager::ApiToken.create!(name: 'Test')
      plaintext = token.token
      token.reload
      expect(token.token).not_to eq(plaintext)
    end
  end

  describe 'find_by_token' do
    it 'finds token by plaintext' do
      token = ApiTokenManager::ApiToken.create!(name: 'Test')
      plaintext = token.token
      found = ApiTokenManager::ApiToken.find_by_token(plaintext)
      expect(found).to eq(token)
    end

    it 'updates last_used_at on find' do
      token = ApiTokenManager::ApiToken.create!(name: 'Test')
      plaintext = token.token
      expect { ApiTokenManager::ApiToken.find_by_token(plaintext) }
        .to change { token.reload.last_used_at }
    end

    it 'returns nil for invalid token' do
      found = ApiTokenManager::ApiToken.find_by_token('invalid-token')
      expect(found).to be_nil
    end
  end

  describe 'regenerate' do
    it 'generates a new token' do
      token = ApiTokenManager::ApiToken.create!(name: 'Test')
      old_token = token.token
      token.regenerate!
      expect(token.token).not_to eq(old_token)
    end
  end
end
```

## Troubleshooting

### Migration Errors

```bash
# Reset and remigrate
rails db:reset
rails db:migrate
```

### Tokens Not Updating last_used_at

Make sure you're using `find_by_token` for lookup:

```ruby
# ✅ Correct (updates last_used_at)
token = ApiTokenManager::ApiToken.find_by_token(plaintext)

# ❌ Wrong (doesn't update last_used_at)
token = ApiTokenManager::ApiToken.find_by(token_digest: digest)
```

### Production Deployment

1. Run migrations: `rails db:migrate`
2. Precompile assets: `rails assets:precompile`
3. Verify admin UI is accessible and secure
4. Set up audit logging for token operations

## License

MIT License - See LICENSE file

## Contributing

Contributions welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Add tests
4. Submit a pull request

## Support

For issues, questions, or suggestions:
- GitHub Issues: https://github.com/loadout-ca/api-token-manager/issues
- Documentation: https://github.com/loadout-ca/api-token-manager

---

**Built with security first.** Your API, protected.
