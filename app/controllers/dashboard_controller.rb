class DashboardController < ApplicationController
  before_action :require_user!

  def index
    @pending_count = Suggestion.where(status: "pending").count
    @overdue_count = Suggestion.where(status: "pending").where("due_at < ?", Time.current).count
    @failed_count = SourceVersion.failed.count
  end
end
