require "rails_helper"

RSpec.describe "Role access", type: :request do
  let(:reviewer) do
    User.create!(name: "Reviewer", email: "reviewer@example.test", password: "password123", role: :reviewer)
  end

  let(:editor) do
    User.create!(name: "Editor", email: "editor@example.test", password: "password123", role: :editor)
  end

  it "allows reviewers to access the review queue but not edit sources" do
    post session_path, params: { email: reviewer.email, password: "password123" }
    get suggestions_path
    expect(response).to have_http_status(:ok)

    get sources_path
    expect(response).to redirect_to(root_path)
  end

  it "denies an editor access to user role administration" do
    post session_path, params: { email: editor.email, password: "password123" }
    get users_path
    expect(response).to redirect_to(root_path)
  end

  it "allows editors to retry failed resource indexing" do
    resource = Resource.create!(
      title: "Retry guide",
      slug: "retry-resource-index",
      body: "Synthetic content.",
      status: :published
    )
    resource.update_column(:indexing_status, "failed")

    post session_path, params: { email: editor.email, password: "password123" }
    expect(IndexResourceJob).to receive(:perform_later).with(resource.id).and_call_original
    post retry_indexing_resource_path(resource)

    expect(response).to redirect_to(resource_path(resource))
    expect(resource.reload.indexing_status).to eq("pending")
  end
end
