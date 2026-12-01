class AddChangeSummaryToSourceVersions < ActiveRecord::Migration[8.1]
  def change
    add_column :source_versions, :change_summary, :text
  end
end
