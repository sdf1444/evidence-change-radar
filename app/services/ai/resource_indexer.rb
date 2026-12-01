module Ai
  class ResourceIndexer
    BATCH_SIZE = 100

    def initialize(embedding_adapter: EmbeddingAdapter.resolve, chunker: ResourceChunker.new)
      @embedding_adapter = embedding_adapter
      @chunker = chunker
    end

    def call(resource)
      return clear_index(resource) unless resource.published?

      content_signature = [ resource.title, resource.body, resource.status ]
      resource.update!(indexing_status: "indexing", indexing_error: nil)
      contents = @chunker.call(resource.body)
      embeddings = embed_chunks(resource, contents)

      resource.with_lock do
        current_signature = [ resource.title, resource.body, resource.status ]
        return unless current_signature == content_signature

        resource.resource_chunks.delete_all
        contents.zip(embeddings).each_with_index do |(content, embedding), ordinal|
          resource.resource_chunks.create!(
            ordinal: ordinal,
            content: content,
            embedding: embedding,
            embedding_model: embedding_model
          )
        end
        resource.update!(indexing_status: "indexed", indexing_error: nil, indexed_at: Time.current)
      end
    end

    private

    def clear_index(resource)
      resource.with_lock do
        resource.resource_chunks.delete_all
        resource.update!(indexing_status: "skipped", indexing_error: nil, indexed_at: nil)
      end
    end

    def embed_chunks(resource, contents)
      contents.each_slice(BATCH_SIZE).flat_map do |batch|
        inputs = batch.map { |content| "#{resource.title}\n\n#{content}" }
        vectors = @embedding_adapter.embed(inputs)
        validate_embeddings!(vectors, batch.length)
        vectors
      end
    end

    def validate_embeddings!(vectors, expected_count)
      return if EmbeddingAdapter.valid_vectors?(vectors, expected_count)

      raise OpenAiAdapter::InvalidResponseError, "Embedding provider returned invalid vectors"
    end

    def embedding_model
      @embedding_adapter.model
    end
  end
end
