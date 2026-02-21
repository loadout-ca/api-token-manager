require "api_token_manager/engine"
require "api_token_manager/version"

module ApiTokenManager
  # Configuration
  mattr_accessor :owner_class
  @@owner_class = nil

  mattr_accessor :enable_admin_ui
  @@enable_admin_ui = true

  def self.configure
    yield self
  end
end
