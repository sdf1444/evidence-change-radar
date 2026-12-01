class AuditEventsController < ApplicationController
  before_action :require_editor!

  def index
    @events = AuditEvent.includes(:actor).order(created_at: :desc).limit(200)
  end
end
