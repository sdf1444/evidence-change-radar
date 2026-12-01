class AddVectorSearchToResources < ActiveRecord::Migration[8.1]
  def change
    enable_extension "vector"

    add_column :resources, :indexing_status, :string, null: false, default: "pending"
    add_column :resources, :indexing_error, :string
    add_column :resources, :indexed_at, :datetime

    create_table :resource_chunks do |t|
      t.references :resource, null: false, foreign_key: { on_delete: :cascade }
      t.integer :ordinal, null: false
      t.text :content, null: false
      t.vector :embedding, limit: 1_536, null: false
      t.string :embedding_model, null: false
      t.timestamps
    end

    add_index :resource_chunks, [ :resource_id, :ordinal ], unique: true
    add_index :resource_chunks, :embedding, using: :hnsw, opclass: :vector_cosine_ops
  end
end
