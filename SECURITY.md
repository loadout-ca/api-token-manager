# Security Policy

## Token Generation

This plugin uses `SecureRandom.hex(32)` for token generation, which produces:
- 32 bytes of random data
- Hex-encoded (64 character string)
- Cryptographically secure random source (OS entropy)
- ~2^256 possible values (brute-force resistant)

## Token Storage

Tokens are **never stored in plaintext**:
1. Token is generated: `abc123...`
2. Token is hashed: `SHA256(abc123...) = def456...`
3. Hash is stored in database
4. Plaintext token is returned to user (only once)

Benefits:
- If database is compromised, tokens cannot be used directly
- Each token has a unique hash (deterministic)
- No way to reverse the hash to get the token

## Validation

Use the `find_by_token` method for authentication:

```ruby
# Correct - updates last_used_at and validates
token = ApiTokenManager::ApiToken.find_by_token(provided_token)

# Wrong - compares plaintext (insecure pattern)
stored_token == provided_token  # Don't do this
```

The plugin handles the hashing internally:
```ruby
# Inside find_by_token
digest = digest_token(provided_token)  # Hash the provided token
found = find_by(token_digest: digest)  # Compare hashes
```

## Rotation & Invalidation

### Regenerate (Recommended)
```ruby
token.regenerate!
```
- Generates new token
- Old token becomes immediately invalid
- `last_used_at` is preserved (for audit trail)

### Delete (Strongest)
```ruby
token.destroy
```
- Removes token entirely
- All previous access is revoked
- Cannot be recovered

## Active/Inactive Status

Tokens can be disabled without deleting:
```ruby
token.update(active: false)
```

The authentication check should verify:
```ruby
if token&.active?
  # Allow access
end
```

## Audit Trail

Track token activity:

```ruby
# Find tokens created recently
ApiTokenManager::ApiToken.where("created_at > ?", 1.day.ago)

# Find tokens used recently  
ApiTokenManager::ApiToken.recently_used

# Find tokens never used
ApiTokenManager::ApiToken.unused

# Find tokens for a specific user
user.api_tokens
```

Implement your own logging:
```ruby
class ApiTokenAuth
  def validate_token(provided_token)
    token = ApiTokenManager::ApiToken.find_by_token(provided_token)
    
    if token&.active?
      # Log successful auth
      Rails.logger.info("API Token used: #{token.name} by #{token.owner}")
      return token
    else
      # Log failed auth attempt
      Rails.logger.warn("Invalid API token attempt")
      return nil
    end
  end
end
```

## Rate Limiting

Implement rate limiting on token endpoints:

```ruby
class Api::V1::BaseController < ApplicationController
  before_action :rate_limit_check

  private

  def rate_limit_check
    return unless request.env['api_token']
    
    key = "api_token:#{request.env['api_token'].id}"
    requests = Rails.cache.increment(key, 1, expires_in: 1.hour)
    
    if requests > 1000  # Adjust as needed
      render json: { error: 'Rate limit exceeded' }, status: :too_many_requests
    end
  end
end
```

## HTTPS Only

**Always use HTTPS in production** to prevent token interception:

```
Authorization: Bearer abc123... (over HTTPS only!)
```

## Environment Variables

Store tokens in environment variables, not in code:

```bash
# .env or secrets manager
API_TOKEN=abc123...

# OR Rails credentials
RAILS_MASTER_KEY=...
```

```ruby
# app/config.rb
token = ENV['API_TOKEN'] || Rails.application.credentials.api_token
```

## Secrets Management

### Rails Credentials
```bash
rails credentials:edit
```

```yaml
# config/credentials.yml.enc
api_tokens:
  external_service: abc123...
```

```ruby
# Usage
token = Rails.application.credentials.api_tokens[:external_service]
```

### Environment Variables
```bash
export API_TOKEN="your-token-here"
export API_TOKEN_EXPIRES_AT="2025-12-31"
```

### Secrets Managers
- AWS Secrets Manager
- HashiCorp Vault
- Google Cloud Secret Manager
- Sealed Secrets (Kubernetes)

## Token Expiration

Add expiration support:

```ruby
# Migration
class AddExpiresAtToApiTokens < ActiveRecord::Migration[7.0]
  def change
    add_column :api_tokens, :expires_at, :datetime
  end
end

# Model
class ApiToken < ApplicationRecord
  validate :expiration_date_in_future, on: :create

  scope :not_expired, -> { where('expires_at IS NULL OR expires_at > ?', Time.now) }
  
  def expired?
    expires_at && expires_at < Time.now
  end

  private

  def expiration_date_in_future
    if expires_at && expires_at <= Time.now
      errors.add(:expires_at, "must be in the future")
    end
  end
end

# Authentication
def validate_token(provided_token)
  token = ApiTokenManager::ApiToken.find_by_token(provided_token)
  token if token&.active? && !token.expired?
end
```

## Token Scopes/Permissions

Limit what each token can do:

```ruby
# Migration
class AddScopesToApiTokens < ActiveRecord::Migration[7.0]
  def change
    add_column :api_tokens, :scopes, :json, default: []
  end
end

# Model
class ApiToken < ApplicationRecord
  def has_scope?(required_scope)
    scopes.include?(required_scope)
  end
end

# Usage
token = find_by_token(provided_token)
if token&.has_scope?('read:tickets')
  # Allow read access to tickets
end
```

## Incident Response

If a token is compromised:

1. **Immediately regenerate or delete** the token
2. **Log the incident** with timestamp and affected resources
3. **Audit recent access** using `last_used_at` timestamps
4. **Review access logs** for suspicious activity
5. **Notify relevant users/systems**
6. **Rotate related credentials** (if necessary)

```ruby
# Quick response script
token = ApiTokenManager::ApiToken.find(token_id)
token.destroy  # Or token.regenerate!

# Audit trail
ApiTokenManager::ApiToken.where("last_used_at > ?", 1.day.ago)
  .group_by(&:owner)
  .each { |owner, tokens| Rails.logger.warn("Owner #{owner} had tokens used: #{tokens.map(&:name)}") }
```

## Compliance

### GDPR
- Users have the right to see their tokens
- Users can request deletion of tokens
- Audit logs should be retained with appropriate expiration

### PCI DSS
- Tokens should be encrypted in transit (HTTPS)
- Tokens should never be logged in plain text
- Regular rotation recommended (at least annually)
- Strong access controls required

### HIPAA
- Encryption required for tokens
- Audit logs required for compliance
- Consider token expiration policies
- Regular security reviews needed

## Dependencies

This plugin has minimal dependencies:
- **Rails 7.0+** (uses built-in encryption where needed)
- **ActiveRecord** (database queries)

Security is built into Rails itself:
- CSRF protection (form submissions)
- SQL injection prevention (parameterized queries)
- XSS protection (automatic escaping)

## Version Support

- Rails 7.0+
- Ruby 2.7+

## Reporting Security Issues

**DO NOT open a public issue for security vulnerabilities.**

Email: security@loadout.ca (or maintainers)

Include:
- Description of the vulnerability
- Steps to reproduce
- Potential impact
- Suggested fix (if any)

---

**Security is a shared responsibility.** If you find a vulnerability, please report it responsibly.
