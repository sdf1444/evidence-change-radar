class SourceVersionsController < ApplicationController
  before_action :require_editor!

  def new
    @source = Source.find(params[:source_id])
    @version = @source.source_versions.build
  end

  def create
    @source = Source.find(params[:source_id])
    @version = @source.source_versions.build(version_params)
    document = params.dig(:source_version, :document)
    if document.present? && !SourceDocumentTextExtractor.supported?(content_type: document.content_type, byte_size: document.size)
      @version.errors.add(:document, "must be plain text, Markdown, or CSV and no larger than 1 MB")
    elsif @version.extracted_text.blank? && document.blank?
      @version.errors.add(:extracted_text, "or a supported source file must be provided")
    else
      @version.document.attach(document) if document.present?
    end

    if @version.errors.empty? && @version.save
      @version.update!(status: :queued)
      AuditEvent.create!(actor: current_user, action: "source_version_created", auditable: @version)
      AnalyzeSourceVersionJob.perform_later(@version.id)
      redirect_to source_version_path(@source, @version), notice: "Version added. Analysis is running in the background."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @source = Source.find(params[:source_id])
    @version = @source.source_versions.find(params[:id])
  end

  def retry_analysis
    @source = Source.find(params[:source_id])
    @version = @source.source_versions.find(params[:id])
    unless @version.failed?
      redirect_to source_version_path(@source, @version), alert: "Only failed analysis can be retried."
      return
    end

    @version.update!(status: :queued, failure_message: nil)
    AuditEvent.create!(actor: current_user, action: "analysis_retried", auditable: @version)
    AnalyzeSourceVersionJob.perform_later(@version.id)
    redirect_to source_version_path(@source, @version), notice: "Analysis retry queued."
  end

  private

  def version_params
    params.expect(source_version: %i[label extracted_text])
  end
end
