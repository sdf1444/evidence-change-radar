class ResourcesController < ApplicationController
  before_action :require_editor!

  def index
    @resources = Resource.order(updated_at: :desc)
  end

  def show
    @resource = Resource.find(params[:id])
  end

  def new
    @resource = Resource.new
  end

  def create
    @resource = Resource.new(resource_params)
    if @resource.save
      AuditEvent.create!(actor: current_user, action: "resource_created", auditable: @resource)
      redirect_to @resource, notice: "Resource created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @resource = Resource.find(params[:id])
  end

  def update
    @resource = Resource.find(params[:id])
    if @resource.update(resource_params)
      AuditEvent.create!(actor: current_user, action: "resource_updated", auditable: @resource)
      redirect_to @resource, notice: "Resource updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def retry_indexing
    @resource = Resource.find(params[:id])
    unless @resource.indexing_status == "failed"
      redirect_to @resource, alert: "Only failed resource indexes can be retried."
      return
    end

    @resource.update!(indexing_status: "pending", indexing_error: nil)
    IndexResourceJob.perform_later(@resource.id)
    AuditEvent.create!(
      actor: current_user,
      action: "resource_indexing_retried",
      auditable: @resource
    )
    redirect_to @resource, notice: "Resource indexing queued."
  end

  private

  def resource_params
    params.expect(resource: %i[title slug body published_url status])
  end
end
