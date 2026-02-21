# Dummy gemspec file for API Token Manager plugin

Gem::Specification.new do |spec|
  spec.name        = "api-token-manager"
  spec.version     = "1.0.0"
  spec.authors     = ["Loadout"]
  spec.email       = ["team@loadout.ca"]
  spec.homepage    = "https://github.com/loadout-ca/api-token-manager"
  spec.summary     = "Production-ready Rails plugin for API token management"
  spec.description = "Secure API token generation, storage, and admin interface for Rails applications"
  spec.license     = "MIT"
  spec.required_ruby_version = ">= 2.7.0"

  spec.files = Dir["{app,config,db,lib}/**/*", "LICENSE", "README.md", "SECURITY.md"]

  spec.add_dependency "rails", ">= 7.0.0"
  spec.add_dependency "activerecord", ">= 7.0.0"
  spec.add_dependency "actionview", ">= 7.0.0"

  spec.add_development_dependency "rspec-rails"
  spec.add_development_dependency "factory_bot_rails"
  spec.add_development_dependency "sqlite3"
end
