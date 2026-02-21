module ApiTokenManager
  class ApiToken < ApplicationRecord
    self.table_name = 'api_tokens'

    # Associations
    belongs_to :owner, polymorphic: true, optional: true

    # Callbacks
    before_validation :generate_token, on: :create

    # Validations
    validates :name, presence: true, uniqueness: { scope: :owner_type }
    validates :token, presence: true, uniqueness: true
    validates :token_digest, presence: true

    # Scopes
    scope :active, -> { where(active: true) }
    scope :by_token, ->(token) { find_by_token(token) }
    scope :recent, -> { order(created_at: :desc) }
    scope :for_owner, ->(owner) { where(owner: owner) }
    scope :unused, -> { where(last_used_at: nil) }
    scope :recently_used, -> { where("last_used_at > ?", 30.days.ago) }

    # Methods

    ##
    # Finds token by plaintext token and updates last_used_at
    #
    def self.find_by_token(token)
      digest = digest_token(token)
      found = find_by(token_digest: digest)
      found&.touch(:last_used_at) if found&.active?
      found
    end

    ##
    # Regenerates the token with a new secure value
    #
    def regenerate!
      update(token: SecureRandom.hex(32))
    end

    ##
    # Validates the plaintext token against the stored digest
    #
    def valid_token?(plaintext_token)
      self.class.digest_token(plaintext_token) == token_digest
    end

    ##
    # Returns a display-safe version of the token
    #
    def masked_token
      "#{token[0..7]}..."
    end

    ##
    # Returns the full token (only on create, after that it's hashed)
    #
    def token
      @token ||= super
    end

    ##
    # Sets the plaintext token and generates digest
    #
    def token=(value)
      @token = value
      self.token_digest = self.class.digest_token(value) if value.present?
      super(value) if new_record?  # Store plaintext only on initial creation
    end

    ##
    # Hashes a plaintext token using SHA-256
    #
    def self.digest_token(token)
      Digest::SHA256.hexdigest(token) if token.present?
    end

    private

    def generate_token
      loop do
        self.token = SecureRandom.hex(32)
        break unless self.class.exists?(token_digest: self.class.digest_token(token))
      end
    end
  end
end
