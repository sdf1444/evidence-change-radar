class CreateSources < ActiveRecord::Migration[8.1]
  def change
    create_table :sources do |t|
      t.string :title, null: false
      t.string :source_url
      t.string :owner
      t.timestamps
    end

    create_table :source_versions do |t|
      t.references :source, null: false, foreign_key: true
      t.string :label, null: false
      t.text :extracted_text
      t.text :meaningful_changes, default: [], array: true, null: false
      t.integer :status, null: false, default: 0
      t.text :failure_message
      t.timestamps
    end
  end
end
