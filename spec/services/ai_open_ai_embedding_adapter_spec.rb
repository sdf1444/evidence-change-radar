require "rails_helper"

RSpec.describe Ai::OpenAiEmbeddingAdapter do
  it "requests embeddings and validates dimensions and response order" do
    captured = {}
    requester = lambda do |uri, request|
      captured[:uri] = uri
      captured[:request] = request
      response = {
        data: [
          { index: 1, embedding: Array.new(described_class::DIMENSIONS, 0.25) },
          { index: 0, embedding: Array.new(described_class::DIMENSIONS, 0.5) }
        ]
      }
      Struct.new(:code, :body).new("200", JSON.generate(response))
    end
    adapter = described_class.new(api_key: "test-key", requester: requester)

    embeddings = adapter.embed([ "first synthetic passage", "second synthetic passage" ])

    expect(embeddings.length).to eq(2)
    expect(embeddings.first.first).to eq(0.5)
    expect(embeddings.last.first).to eq(0.25)
    expect(captured[:uri].to_s).to eq("https://api.openai.com/v1/embeddings")
    expect(captured[:request]["Authorization"]).to eq("Bearer test-key")
    expect(JSON.parse(captured[:request].body)).to include(
      "model" => "text-embedding-3-small",
      "dimensions" => described_class::DIMENSIONS
    )
  end

  it "fails rather than accepting malformed vectors" do
    requester = ->(*) do
      response = { data: [ { index: 0, embedding: [ 0.1, 0.2 ] } ] }
      Struct.new(:code, :body).new("200", JSON.generate(response))
    end
    adapter = described_class.new(api_key: "test-key", requester: requester)

    expect { adapter.embed([ "synthetic passage" ]) }
      .to raise_error(Ai::OpenAiAdapter::InvalidResponseError, /invalid embedding vectors/)
  end

  it "does not include response bodies in retryable errors" do
    requester = ->(*) do
      Struct.new(:code, :body).new("429", "sensitive provider response")
    end
    adapter = described_class.new(api_key: "test-key", requester: requester)

    expect { adapter.embed([ "synthetic passage" ]) }
      .to raise_error(Ai::OpenAiAdapter::RetryableError) { |error|
        expect(error.message).not_to include("sensitive provider response")
      }
  end
end
