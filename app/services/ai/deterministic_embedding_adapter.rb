require "digest"

module Ai
  class DeterministicEmbeddingAdapter
    DIMENSIONS = EmbeddingAdapter::DIMENSIONS
    MODEL = "deterministic-hash-v1"

    attr_reader :model

    def initialize
      @model = MODEL
    end

    def embed(texts)
      texts.map do |text|
        vector = Array.new(DIMENSIONS, 0.0)
        tokens = text.to_s.downcase.scan(/[\p{L}\p{N}]+/u).uniq

        tokens.each do |token|
          digest = Digest::SHA256.digest(token)
          index = digest.unpack1("N") % DIMENSIONS
          vector[index] += digest.getbyte(4).even? ? 1.0 : -1.0
        end

        normalize(vector)
      end
    end

    private

    def normalize(vector)
      magnitude = Math.sqrt(vector.sum { |value| value * value })
      return vector.tap { |values| values[0] = 1.0 } if magnitude.zero?

      vector.map { |value| value / magnitude }
    end
  end
end
