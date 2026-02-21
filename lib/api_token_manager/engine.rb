module ApiTokenManager
  class Engine < ::Rails::Engine
    isolate_namespace ApiTokenManager

    config.generators do |g|
      g.test_framework :rspec
      g.fixture_replacement :factory_bot
    end

    initializer "api_token_manager.include_model" do |app|
      ActiveSupport.on_load(:active_record) do
        include ApiTokenManager::Concerns::Tokenizable
      end
    end
  end
end
