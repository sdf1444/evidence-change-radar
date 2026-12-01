module Ai
  class EmbeddingAdapter
    DIMENSIONS = 1_536

    def self.valid_vectors?(vectors, expected_count)
      vectors.is_a?(Array) &&
        vectors.length == expected_count &&
        vectors.all? do |vector|
          vector.is_a?(Array) &&
            vector.length == DIMENSIONS &&
            vector.all? { |value| value.is_a?(Numeric) && value.finite? }
        end
    end

    def self.resolve
      adapter_name = Rails.env.test? ? "deterministic" : ENV.fetch("AI_ADAPTER", Rails.env.development? ? "deterministic" : "")

      case adapter_name
      when "deterministic"
        DeterministicEmbeddingAdapter.new
      when "openai"
        OpenAiEmbeddingAdapter.new
      else
        raise OpenAiAdapter::PermanentError, "Set AI_ADAPTER to either deterministic or openai"
      end
    end
  end
end
