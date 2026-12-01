module Ai
  RetrievedPassage = Struct.new(:id, :passage_id, :change_index, :title, :body, keyword_init: true)

  class ResourcePassageRetriever
    MAX_PASSAGES_PER_CHANGE = 5
    MAX_COSINE_DISTANCE = 0.8
    EMBEDDING_BATCH_SIZE = 100

    def initialize(embedding_adapter: EmbeddingAdapter.resolve)
      @embedding_adapter = embedding_adapter
    end

    def call(changes:)
      return [] if changes.empty?

      ensure_indexes_ready!
      reindex_for_model_change
      vectors = changes.each_slice(EMBEDDING_BATCH_SIZE).flat_map do |batch|
        @embedding_adapter.embed(batch)
      end
      unless EmbeddingAdapter.valid_vectors?(vectors, changes.length)
        raise OpenAiAdapter::InvalidResponseError, "Embedding provider returned invalid query vectors"
      end

      passages = changes.zip(vectors).each_with_index.flat_map do |(_, vector), change_index|
        ResourceChunk.joins(:resource)
          .merge(Resource.published)
          .nearest_neighbors(:embedding, vector, distance: "cosine", threshold: MAX_COSINE_DISTANCE)
          .first(MAX_PASSAGES_PER_CHANGE)
          .map { |passage| [ passage, change_index ] }
      end

      passages.uniq { |passage, change_index| [ passage.id, change_index ] }.map do |passage, change_index|
        RetrievedPassage.new(
          id: passage.resource_id,
          passage_id: passage.id,
          change_index: change_index,
          title: passage.resource.title,
          body: passage.content
        )
      end
    end

    private

    def ensure_indexes_ready!
      pending_ids = Resource.published.where(indexing_status: %w[pending skipped]).pluck(:id)
      pending_ids.each { |resource_id| IndexResourceJob.perform_later(resource_id) }

      if Resource.published.where(indexing_status: "failed").exists?
        raise OpenAiAdapter::PermanentError, "A published resource index failed; retry indexing before analysis"
      end
      return if pending_ids.empty? && !Resource.published.where.not(indexing_status: "indexed").exists?

      raise OpenAiAdapter::RetryableError, "Published resource indexes are not ready"
    end

    def reindex_for_model_change
      model = @embedding_adapter.model
      resource_ids = ResourceChunk.joins(:resource)
        .merge(Resource.published)
        .where.not(embedding_model: model)
        .distinct
        .pluck(:resource_id)
      return if resource_ids.empty?

      Resource.where(id: resource_ids).update_all(indexing_status: "pending", indexing_error: nil)
      resource_ids.each { |resource_id| IndexResourceJob.perform_later(resource_id) }
      raise OpenAiAdapter::RetryableError, "Resource indexes are being rebuilt for the active embedding model"
    end
  end
end
