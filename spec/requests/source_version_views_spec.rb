require "rails_helper"

RSpec.describe "Source version analysis", type: :request do
  it "shows the advisory summary separately from the exact diff" do
    editor = User.create!(
      name: "Editor",
      email: "version-view-editor@example.test",
      password: "password123",
      role: :editor
    )
    source = Source.create!(title: "Synthetic guidance")
    version = source.source_versions.create!(
      label: "v2",
      extracted_text: "A new recommendation.",
      meaningful_changes: [ "Added: A new recommendation." ],
      change_summary: "The source adds a recommendation.",
      status: :completed
    )

    post session_path, params: { email: editor.email, password: "password123" }
    get source_version_path(source, version)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("The source adds a recommendation.")
    expect(response.body).to include("Added: A new recommendation.")
    expect(response.body).to include("Advisory summary only.")
  end
end
