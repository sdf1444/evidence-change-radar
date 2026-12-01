require "rails_helper"

RSpec.describe "Sessions", type: :request do
  let(:user) do
    User.create!(
      name: "Test Editor",
      email: "editor@example.test",
      password: "password123",
      role: :editor
    )
  end

  it "signs in, then signs out back to the login page" do
    post session_path, params: { email: user.email.upcase, password: "password123" }
    expect(response).to redirect_to(root_path)

    delete session_path
    expect(response).to redirect_to(new_session_path)
    follow_redirect!
    expect(response.body).to include("Sign in")
  end

  it "rejects an incorrect password" do
    post session_path, params: { email: user.email, password: "incorrect" }
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Invalid email or password.")
  end
end
