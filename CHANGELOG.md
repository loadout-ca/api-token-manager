# Changelog

All notable changes to this project will be documented in this file.

## [1.0.0] - 2025-02-21

### Added
- Initial release of API Token Manager
- Secure token generation using `SecureRandom.hex(32)`
- SHA-256 token hashing for storage security
- Admin CRUD interface for token management
- Token regeneration capability
- Activity tracking (created_at, last_used_at)
- Polymorphic owner association
- Token masking for display
- Scopes for filtering tokens
- Rake tasks for CLI token management
- Comprehensive README with examples
- Security best practices documentation
- Integration examples for multiple frameworks
- MIT License

### Features
- `ApiTokenManager::ApiToken` model with secure token handling
- `ApiTokensController` with RESTful actions
- Admin views (index, new, show, regenerate, delete)
- Token digest verification without plaintext storage
- Automatic `last_used_at` tracking on validation
- Active/inactive token status
- Multiple query scopes for common operations

### Security
- Tokens hashed using SHA-256
- Plaintext tokens only shown once at creation
- No token logging (masked display)
- Activity audit trail support
- Best practices documentation included

## [Unreleased]

### Coming Soon
- Token expiration support
- Token scopes/permissions system
- Rate limiting middleware
- GraphQL integration example
- Devise integration
- Pundit authorization support
- Multi-tenancy support
- Token blacklist/revocation
- API request logging and analytics
- Token usage dashboard

---

## Security Updates

For security updates and vulnerability reports, please follow the [Security Policy](SECURITY.md).

## Support

For questions and support, please [open an issue](https://github.com/loadout-ca/api-token-manager/issues).
