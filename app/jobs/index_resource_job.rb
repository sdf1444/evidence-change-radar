class IndexResourceJob < ApplicationJob
  queue_as :default

  retry_on Ai::OpenAiAdapter::RetryableError, wait: :polynomially_longer, attempts: 5 do |job, error|
    job.mark_failed(error)
  end

  retry_on StandardError, wait: :polynomially_longer, attempts: 5 do |job, error|
    job.mark_failed(error)
  end

  discard_on Ai::OpenAiAdapter::PermanentError do |job, error|
    job.mark_failed(error)
  end

  def perform(resource_id)
    resource = Resource.find_by(id: resource_id)
    return unless resource

    Ai::ResourceIndexer.new.call(resource)
  end

  def mark_failed(error)
    resource = Resource.find_by(id: arguments.first)
    resource&.update!(indexing_status: "failed", indexing_error: error.class.name)
  end
end
