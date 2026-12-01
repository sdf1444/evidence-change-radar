class SourcesController < ApplicationController
  before_action :require_editor!
  before_action :set_source, only: %i[show edit update destroy]

  def index
    @sources = Source.includes(:source_versions).order(updated_at: :desc)
  end

  def show
  end

  def new
    @source = Source.new
  end

  def create
    @source = Source.new(source_params)
    if @source.save
      AuditEvent.create!(actor: current_user, action: "source_created", auditable: @source)
      redirect_to @source, notice: "Source created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @source.update(source_params)
      AuditEvent.create!(actor: current_user, action: "source_updated", auditable: @source)
      redirect_to @source, notice: "Source updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @source.destroy!
    redirect_to sources_path, notice: "Source removed."
  end

  private

  def set_source
    @source = Source.find(params[:id])
  end

  def source_params
    params.expect(source: %i[title source_url owner])
  end
end
