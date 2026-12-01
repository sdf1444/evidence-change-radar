class SuggestionsController < ApplicationController
  before_action :require_reviewer!

  def index
    @suggestions = Suggestion.includes(:resource, source_version: :source)
      .where(status: params[:status].presence || "pending")
      .order(due_at: :asc, created_at: :desc)
  end

  def show
    @suggestion = Suggestion.includes(:resource, source_version: :source).find(params[:id])
  end

  def update
    @suggestion = Suggestion.find(params[:id])
    decision = params.require(:suggestion).permit(:decision, :status, :rationale).to_h
    status = decision.delete("status")
    status = "accepted" if status == "accepted"
    status = "rejected" if status == "rejected"
    status = "corrected" if status == "corrected"

    if @suggestion.update(decision.merge(status: status, reviewed_by: current_user))
      AuditEvent.create!(
        actor: current_user,
        action: "suggestion_decided",
        auditable: @suggestion,
        details: { decision: @suggestion.decision, status: @suggestion.status }
      )
      redirect_to suggestions_path, notice: "Decision recorded."
    else
      render :show, status: :unprocessable_entity
    end
  end
end
