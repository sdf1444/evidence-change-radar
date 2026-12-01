class AnalyzeSourceVersionJob < ApplicationJob
  queue_as :default

  retry_on StandardError, wait: :polynomially_longer, attempts: 5 do |job, error|
    job.mark_failed(error)
  end

  retry_on Ai::OpenAiAdapter::RetryableError, wait: :polynomially_longer, attempts: 5 do |job, error|
    job.mark_failed(error)
  end

  discard_on Ai::OpenAiAdapter::PermanentError do |job, error|
    job.mark_failed(error)
  end

  discard_on SourceDocumentTextExtractor::InvalidDocumentError do |job, error|
    job.mark_failed(error)
  end

  def perform(source_version_id)
    source_version = SourceVersion.find_by(id: source_version_id)
    return unless source_version
    return if source_version.completed?

    source_version.update!(status: :running, failure_message: nil)
    extracted_text = SourceDocumentTextExtractor.new(source_version).extract
    source_version.update!(extracted_text: extracted_text) if source_version.extracted_text.blank?
    previous = source_version.source.source_versions
      .where("created_at < ?", source_version.created_at)
      .order(created_at: :desc)
      .first

    detector = SourceChangeDetector.new(
      previous_text: previous&.extracted_text,
      current_text: source_version.extracted_text
    )
    changes = detector.meaningful_changes

    passages = Ai::ResourcePassageRetriever.new.call(changes: changes)
    analysis = Ai::Adapter.resolve.analyze(
      changes: changes,
      passages: passages
    )
    suggestions = analysis.fetch(:suggestions)

    SourceVersion.transaction do
      source_version.suggestions.delete_all
      suggestions.each do |suggestion|
        source_version.suggestions.create!(
          resource_id: suggestion.fetch(:resource_id),
          source_evidence: suggestion.fetch(:source_evidence),
          resource_evidence: suggestion.fetch(:resource_evidence),
          rationale: suggestion.fetch(:rationale)
        )
      end
      source_version.update!(
        status: :completed,
        meaningful_changes: changes,
        change_summary: analysis.fetch(:summary)
      )
      AuditEvent.create!(
        action: "analysis_completed",
        auditable: source_version,
        details: { suggestion_count: suggestions.size }
      )
    end
  end

  def mark_failed(error)
    source_version = SourceVersion.find_by(id: arguments.first)
    source_version&.update!(status: :failed, failure_message: error.class.name)
  end
end
