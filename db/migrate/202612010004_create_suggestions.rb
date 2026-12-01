class CreateSuggestions < ActiveRecord::Migration[8.1]
  def change
    create_table :suggestions do |t|
      t.references :source_version, null: false, foreign_key: true
      t.references :resource, null: false, foreign_key: true
      t.references :reviewed_by, foreign_key: { to_table: :users }
      t.string :status, null: false, default: "pending"
      t.string :decision
      t.text :rationale
      t.text :source_evidence
      t.text :resource_evidence
      t.datetime :due_at
      t.timestamps
    end
  end
end
