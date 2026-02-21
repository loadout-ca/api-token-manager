namespace :api_token_manager do
  desc "List all API tokens"
  task list: :environment do
    puts "\n========== API Tokens =========="
    ApiTokenManager::ApiToken.order(:created_at).each do |token|
      puts "#{token.id} | #{token.name.ljust(30)} | #{token.masked_token.ljust(12)} | #{token.active? ? 'Active' : 'Inactive'}"
    end
    puts "================================\n"
  end

  desc "Create a new API token"
  task :create, [:name] => :environment do |t, args|
    name = args[:name] || ask("Token name:")
    token = ApiTokenManager::ApiToken.create!(name: name)
    puts "\n✨ Token created successfully!"
    puts "Name: #{token.name}"
    puts "Token: #{token.token}"
    puts "\n⚠️  Save this token securely! You won't be able to see it again.\n"
  end

  desc "Regenerate a token by ID"
  task :regenerate, [:id] => :environment do |t, args|
    id = args[:id] || ask("Token ID:")
    token = ApiTokenManager::ApiToken.find(id)
    old_masked = token.masked_token
    token.regenerate!
    puts "\n✨ Token regenerated!"
    puts "Old token: #{old_masked} (invalidated)"
    puts "New token: #{token.token}"
    puts "\n⚠️  Save the new token securely!\n"
  end

  desc "Delete a token by ID"
  task :delete, [:id] => :environment do |t, args|
    id = args[:id] || ask("Token ID:")
    token = ApiTokenManager::ApiToken.find(id)
    name = token.name
    token.destroy
    puts "\n✨ Token '#{name}' deleted.\n"
  end

  desc "Deactivate a token"
  task :deactivate, [:id] => :environment do |t, args|
    id = args[:id] || ask("Token ID:")
    token = ApiTokenManager::ApiToken.find(id)
    token.update(active: false)
    puts "\n✓ Token '#{token.name}' deactivated.\n"
  end

  desc "Activate a token"
  task :activate, [:id] => :environment do |t, args|
    id = args[:id] || ask("Token ID:")
    token = ApiTokenManager::ApiToken.find(id)
    token.update(active: true)
    puts "\n✓ Token '#{token.name}' activated.\n"
  end

  desc "Show unused tokens (older than N days)"
  task :unused, [:days] => :environment do |t, args|
    days = (args[:days] || 30).to_i
    threshold = days.days.ago
    
    unused = ApiTokenManager::ApiToken.where("last_used_at IS NULL OR last_used_at < ?", threshold).order(created_at: :desc)
    
    if unused.any?
      puts "\n========== Unused Tokens (>#{days} days) =========="
      unused.each do |token|
        puts "#{token.id} | #{token.name.ljust(30)} | Created: #{token.created_at.to_date}"
      end
      puts "===============================================\n"
      puts "💡 Tip: Delete unused tokens to reduce attack surface.\n"
    else
      puts "\n✓ No unused tokens found.\n"
    end
  end
end
