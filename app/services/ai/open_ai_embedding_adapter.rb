require "json"
require "net/http"
require "timeout"
require "uri"

module Ai
  class OpenAiEmbeddingAdapter
    ENDPOINT = URI("https://api.openai.com/v1/embeddings").freeze
    DEFAULT_MODEL = "text-embedding-3-small"
    DIMENSIONS = EmbeddingAdapter::DIMENSIONS

    attr_reader :model

    def initialize(api_key: ENV["OPENAI_API_KEY"], model: ENV.fetch("OPENAI_EMBEDDING_MODEL", DEFAULT_MODEL), requester: nil)
      @api_key = api_key.to_s.strip
      @model = model.to_s.strip
      raise OpenAiAdapter::PermanentError, "OPENAI_API_KEY is required for the OpenAI adapter" if @api_key.empty?
      raise OpenAiAdapter::PermanentError, "OPENAI_EMBEDDING_MODEL must not be blank" if @model.empty?

      @requester = requester || method(:perform_http_request)
    end

    def embed(texts)
      return [] if texts.empty?

      request = Net::HTTP::Post.new(ENDPOINT)
      request["Authorization"] = "Bearer #{@api_key}"
      request["Content-Type"] = "application/json"
      request.body = JSON.generate(model: @model, input: texts, dimensions: DIMENSIONS)

      response = @requester.call(ENDPOINT, request)
      ensure_successful_response!(response)
      parse_embeddings(response, texts.length)
    rescue JSON::ParserError
      raise OpenAiAdapter::InvalidResponseError, "OpenAI returned an invalid embedding response"
    rescue Timeout::Error, SocketError, SystemCallError, IOError => error
      raise OpenAiAdapter::RetryableError, "OpenAI embedding request failed (#{error.class})"
    end

    private

    def ensure_successful_response!(response)
      status = response.code.to_i
      return if status.between?(200, 299)

      message = "OpenAI embeddings API returned HTTP #{status}"
      if status == 408 || status == 429 || status >= 500
        raise OpenAiAdapter::RetryableError, message
      end

      raise OpenAiAdapter::PermanentError, message
    end

    def parse_embeddings(response, expected_count)
      payload = JSON.parse(response.body)
      data = payload.is_a?(Hash) ? payload["data"] : nil
      unless data.is_a?(Array) &&
          data.length == expected_count &&
          data.all? { |item| item.is_a?(Hash) && item["index"].is_a?(Integer) }
        raise OpenAiAdapter::InvalidResponseError, "OpenAI returned an invalid embedding count"
      end
      unless data.map { |item| item["index"] }.sort == (0...expected_count).to_a
        raise OpenAiAdapter::InvalidResponseError, "OpenAI returned invalid embedding indexes"
      end

      embeddings = data.sort_by { |item| item["index"] }.map { |item| item["embedding"] }
      valid = embeddings.all? do |embedding|
        embedding.is_a?(Array) &&
          embedding.length == DIMENSIONS &&
          embedding.all? { |value| value.is_a?(Numeric) && value.finite? }
      end
      raise OpenAiAdapter::InvalidResponseError, "OpenAI returned invalid embedding vectors" unless valid

      embeddings
    end

    def perform_http_request(uri, request)
      Net::HTTP.start(
        uri.host,
        uri.port,
        use_ssl: true,
        open_timeout: 5,
        read_timeout: OpenAiAdapter::REQUEST_TIMEOUT,
        write_timeout: 10
      ) { |http| http.request(request) }
    end
  end
end
