class CreateApiTokens < ActiveRecord::Migration[7.0]
  def change
    create_table :api_tokens do |t|
      # Basic fields
      t.string :name, null: false
      t.string :token_digest, null: false
      t.boolean :active, default: true
      
      # Polymorphic owner
      t.references :owner, polymorphic: true, null: true
      
      # Activity tracking
      t.datetime :last_used_at, null: true
      
      t.timestamps
    end

    # Indexes
    add_index :api_tokens, :token_digest, unique: true
    add_index :api_tokens, [:owner_type, :owner_id]
    add_index :api_tokens, :active
    add_index :api_tokens, :last_used_at
    add_index :api_tokens, [:owner_type, :name], unique: true
  end
end
