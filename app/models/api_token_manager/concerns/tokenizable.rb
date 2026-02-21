module ApiTokenManager
  module Concerns
    module Tokenizable
      extend ActiveSupport::Concern

      included do
        has_many :api_tokens, as: :owner, class_name: 'ApiTokenManager::ApiToken', dependent: :destroy
      end

      ##
      # Create a new API token for this owner
      #
      def create_api_token(name:)
        api_tokens.create(name: name)
      end

      ##
      # Find token by plaintext
      #
      def find_api_token(token)
        api_tokens.by_token(token)
      end
    end
  end
end
