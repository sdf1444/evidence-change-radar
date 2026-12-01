class ApplicationController < ActionController::Base
  helper_method :current_user

  def current_user
    @current_user ||= User.find_by(id: session[:user_id])
  end

  def require_user!
    redirect_to new_session_path, alert: "Please sign in." unless current_user
  end

  def require_editor!
    require_user!
    return if performed?
    return if current_user.editor? || current_user.administrator?

    redirect_to root_path, alert: "Editor access required."
  end

  def require_reviewer!
    require_user!
    return if performed?
    return if current_user.reviewer? || current_user.editor? || current_user.administrator?

    redirect_to root_path, alert: "Reviewer access required."
  end

  def require_administrator!
    require_user!
    return if performed?
    return if current_user.administrator?

    redirect_to root_path, alert: "Administrator access required."
  end

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes
end
