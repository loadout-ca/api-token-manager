# Deployment Guide

## Publishing to GitHub

### Prerequisites
- GitHub account
- GitHub CLI or git credentials configured
- Owner access to the `loadout-ca` organization

### Step 1: Create the Repository on GitHub

1. Go to https://github.com/new
2. Repository name: `api-token-manager`
3. Description: "Production-ready Rails plugin for API token management with secure token generation, admin CRUD, and activity tracking"
4. Visibility: **Public** (this is a public plugin)
5. Do NOT initialize with README (we already have one)
6. Click "Create repository"

### Step 2: Push to GitHub

```bash
cd /home/openclaw/.openclaw/workspace/api-token-manager-plugin

# Add remote
git remote add origin https://github.com/loadout-ca/api-token-manager.git

# Push to master branch
git branch -M master
git push -u origin master
```

### Step 3: Configure Repository Settings

#### On GitHub:

1. **Branch Protection** (Settings → Branches → Branch protection rules)
   - Require pull request reviews
   - Dismiss stale pull request approvals
   - Require status checks to pass
   - Require branches to be up to date

2. **Tags** (Releases → Create a new release)
   - Tag: `v1.0.0`
   - Title: "API Token Manager 1.0.0"
   - Description: Copy from CHANGELOG.md
   - Set as latest release

3. **Topics**
   - `rails`
   - `ruby-gem`
   - `authentication`
   - `api`
   - `security`
   - `plugin`

4. **Collaborators** (Settings → Collaborators)
   - Add team members who should have access

## Publishing to RubyGems

### Prerequisites
- RubyGems account (https://rubygems.org)
- Gem ownership verified

### Build the Gem

```bash
cd /home/openclaw/.openclaw/workspace/api-token-manager-plugin

# Build
gem build api-token-manager.gemspec

# Test locally
gem install ./api-token-manager-1.0.0.gem
```

### Push to RubyGems

```bash
# Configure credentials (one-time)
gem push --key rubygems_api_key api-token-manager-1.0.0.gem

# Or use token
curl -u username:token https://rubygems.org/api/v1/gems/api-token-manager.json
```

### Verify Publication

```bash
# Search on RubyGems
gem search api-token-manager

# Install from RubyGems
gem install api-token-manager
```

## Installation Methods After Publishing

### From GitHub
```ruby
gem 'api-token-manager', github: 'loadout-ca/api-token-manager'
```

### From RubyGems
```ruby
gem 'api-token-manager'
```

## Documentation

### Generate Documentation

```bash
# With YARD
yard doc

# View at http://localhost:8808
yard server

# Or push to RubyDoc.info (automatic on publish)
```

### Update README

When updating the README:
1. Update `/home/openclaw/.openclaw/workspace/api-token-manager-plugin/README.md`
2. Commit changes
3. Push to GitHub
4. RubyGems documentation updates automatically

## Versioning Strategy

Using Semantic Versioning (SemVer):

### Version Format: MAJOR.MINOR.PATCH

- **MAJOR**: Breaking changes (e.g., API changes, removed features)
- **MINOR**: New features (backward compatible)
- **PATCH**: Bug fixes (backward compatible)

### Examples
- `1.0.0` - Initial release
- `1.1.0` - Add new feature
- `1.1.1` - Fix bug in 1.1.0
- `2.0.0` - Major breaking change

### Release Process

1. Update `lib/api_token_manager/version.rb`
2. Update `CHANGELOG.md` with changes
3. Commit with message: `Release v1.0.0`
4. Create Git tag: `git tag -a v1.0.0 -m "Release v1.0.0"`
5. Push to GitHub: `git push origin master --tags`
6. Build and publish gem: `gem push api-token-manager-*.gem`
7. Create GitHub Release with tag

### Release Checklist

- [ ] Update version number
- [ ] Update CHANGELOG.md
- [ ] Run tests: `bundle exec rspec`
- [ ] Update documentation
- [ ] Commit all changes
- [ ] Create Git tag
- [ ] Push to GitHub
- [ ] Build gem: `gem build api-token-manager.gemspec`
- [ ] Test gem locally: `gem install ./api-token-manager-*.gem`
- [ ] Publish to RubyGems: `gem push api-token-manager-*.gem`
- [ ] Create GitHub Release
- [ ] Announce release (Twitter, changelog, etc.)

## Continuous Integration

The plugin includes GitHub Actions workflow (`.github/workflows/tests.yml`) that:

1. Runs on every push and PR
2. Tests against Ruby 2.7, 3.0, 3.1, 3.2
3. Sets up database
4. Runs RSpec tests
5. Uploads coverage to Codecov

### Add CI Badge to README

```markdown
[![Tests](https://github.com/loadout-ca/api-token-manager/actions/workflows/tests.yml/badge.svg)](https://github.com/loadout-ca/api-token-manager/actions)
```

## Maintenance

### Regular Tasks

- **Weekly**: Check for new issues/PRs
- **Monthly**: Review and merge PRs
- **Quarterly**: Update dependencies
- **Annually**: Plan major features, security audit

### Security Updates

If a security vulnerability is discovered:
1. Create private security advisory on GitHub
2. Fix the vulnerability
3. Release patch version immediately
4. Publish security advisory
5. Update all documentation

## Troubleshooting

### Gem Push Fails
```bash
# Check RubyGems credentials
cat ~/.gem/credentials

# Re-authenticate
gem update_rubygems
gem signin
gem push api-token-manager-*.gem
```

### Tests Fail in CI
1. Check GitHub Actions logs
2. Run locally: `bundle exec rspec`
3. Fix and push again

### Documentation Outdated
1. Update source files
2. Run `yard doc`
3. Push to GitHub
4. Documentation regenerates automatically

---

For more information, see:
- [README.md](README.md) - Main documentation
- [SECURITY.md](SECURITY.md) - Security policy
- [CHANGELOG.md](CHANGELOG.md) - Version history
- [INTEGRATION_EXAMPLES.md](INTEGRATION_EXAMPLES.md) - Integration patterns
