class CreateResources < ActiveRecord::Migration[8.1]
  def change
    create_table :resources do |t|
      t.string :title, null: false
      t.string :slug, null: false
      t.text :body, null: false
      t.string :published_url
      t.integer :status, null: false, default: 0
      t.timestamps
    end
    add_index :resources, :slug, unique: true
  end
end
