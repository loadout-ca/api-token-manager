module ApiTokenManager
  module Generators
    class InstallGenerator < Rails::Generators::Base
      source_root File.expand_path("templates", __dir__)

      def create_initializer
        create_file "config/initializers/api_token_manager.rb", <<~RUBY
          # API Token Manager Configuration
          ApiTokenManager.configure do |config|
            # The class that owns tokens (optional)
            # config.owner_class = 'User'
            
            # Enable admin UI (default: true)
            # config.enable_admin_ui = true
          end
        RUBY
      end

      def copy_migrations
        rake "api_token_manager:install:migrations"
      end

      def display_readme
        puts "\n"
        puts "✨ API Token Manager installed successfully!"
        puts "\n"
        puts "Next steps:"
        puts "  1. Run migrations:        rails db:migrate"
        puts "  2. Mount routes:          See config/routes.rb"
        puts "  3. Review configuration:  config/initializers/api_token_manager.rb"
        puts "\n"
        puts "📚 Documentation: https://github.com/loadout-ca/api-token-manager"
        puts "\n"
      end
    end
  end
end
