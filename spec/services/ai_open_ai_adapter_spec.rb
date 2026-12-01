require "rails_helper"

RSpec.describe Ai::OpenAiAdapter do
  let(:resource) do
    Resource.create!(
      title: "Sleep guide",
      slug: "sleep-guide-openai",
      body: "Adults should seek support if symptoms persist.",
      status: :published
    )
  end
  let(:passage) do
    Struct.new(:id, :passage_id, :change_index, :title, :body, keyword_init: true).new(
      id: resource.id,
      passage_id: "chunk-1",
      change_index: 0,
      title: resource.title,
      body: "Adults should seek support."
    )
  end
  let(:changes) { [ "Added: Adults should seek support." ] }

  it "requests structured output and returns only exact, supported evidence" do
    captured = {}
    requester = lambda do |uri, request|
      captured[:uri] = uri
      captured[:request] = request
      http_response(200, provider_response([
        {
          resource_id: resource.id.to_s,
          passage_id: "chunk-1",
          change_index: 0,
          source_evidence: "Adults should seek support.",
          resource_evidence: "Adults should seek support.",
          rationale: "The changed recommendation appears in this resource."
        }
      ], summary: "The source adds a recommendation to seek support for persistent symptoms."))
    end

    result = described_class.new(api_key: "test-key", model: "test-model", requester: requester)
      .analyze(changes: changes, passages: [ passage ])

    expect(result).to eq(
      summary: "The source adds a recommendation to seek support for persistent symptoms.",
      suggestions: [
        {
          resource_id: resource.id,
          source_evidence: "Adults should seek support.",
          resource_evidence: "Adults should seek support.",
          rationale: "The changed recommendation appears in this resource."
        }
      ]
    )
    expect(captured[:uri].to_s).to eq("https://api.openai.com/v1/responses")
    expect(captured[:request]["Authorization"]).to eq("Bearer test-key")

    body = JSON.parse(captured[:request].body)
    expect(body).to include("model" => "test-model", "store" => false)
    expect(body.dig("text", "format", "type")).to eq("json_schema")
    expect(body.dig("text", "format", "strict")).to be(true)
    expect(body.dig("input", 1, "content")).to include("passage_id", "chunk-1")
    expect(body.dig("input", 1, "content")).not_to include(resource.body)
  end

  it "rejects evidence that is not copied exactly from the supplied text" do
    requester = ->(*) do
      http_response(200, provider_response([
        {
          resource_id: resource.id.to_s,
          passage_id: "chunk-1",
          change_index: 0,
          source_evidence: "Invented source passage.",
          resource_evidence: "Adults should seek support if symptoms persist.",
          rationale: "This appears relevant."
        }
      ]))
    end

    adapter = described_class.new(api_key: "test-key", requester: requester)

    expect { adapter.analyze(changes: changes, passages: [ passage ]) }
      .to raise_error(Ai::OpenAiAdapter::InvalidResponseError, /could not be verified/)
  end

  it "rejects a passage retrieved for a different source change" do
    requester = ->(*) do
      http_response(200, provider_response([
        {
          resource_id: resource.id.to_s,
          passage_id: "chunk-1",
          change_index: 1,
          source_evidence: "Adults should seek support.",
          resource_evidence: "Adults should seek support.",
          rationale: "The textual passages are similar."
        }
      ]))
    end
    adapter = described_class.new(api_key: "test-key", requester: requester)

    expect { adapter.analyze(changes: changes, passages: [ passage ]) }
      .to raise_error(Ai::OpenAiAdapter::InvalidResponseError, /could not be verified/)
  end

  it "allows the same passage to be retrieved for separate source changes" do
    second_passage = passage.dup
    second_passage.change_index = 1
    requester = ->(*) do
      http_response(200, provider_response([
        {
          resource_id: resource.id.to_s,
          passage_id: "chunk-1",
          change_index: 1,
          source_evidence: "Care teams should support adults.",
          resource_evidence: "Adults should seek support.",
          rationale: "Both passages refer to support."
        }
      ]))
    end
    adapter = described_class.new(api_key: "test-key", requester: requester)

    result = adapter.analyze(
      changes: [ changes.first, "Changed: Care teams should support adults." ],
      passages: [ passage, second_passage ]
    )

    expect(result.fetch(:suggestions).first.fetch(:resource_id)).to eq(resource.id)
  end

  it "returns no suggestions when the model finds insufficient evidence" do
    requester = ->(*) { http_response(200, provider_response([])) }
    adapter = described_class.new(api_key: "test-key", requester: requester)

    expect(adapter.analyze(changes: changes, passages: [ passage ])).to eq(
      summary: "A meaningful change was detected.",
      suggestions: []
    )
  end

  it "does not call the provider when no meaningful changes exist" do
    requester = ->(*) { raise "The provider should not be called" }
    adapter = described_class.new(api_key: "test-key", requester: requester)

    expect(adapter.analyze(changes: [], passages: [ passage ])).to eq(
      summary: "No meaningful changes detected.",
      suggestions: []
    )
  end

  it "marks rate limits retryable without exposing the response body" do
    requester = ->(*) { http_response(429, "provider response may contain sensitive text") }
    adapter = described_class.new(api_key: "test-key", requester: requester)

    expect { adapter.analyze(changes: changes, passages: [ passage ]) }
      .to raise_error(Ai::OpenAiAdapter::RetryableError) { |error|
        expect(error.message).not_to include("sensitive text")
      }
  end

  it "fails clearly when an API key is missing" do
    expect { described_class.new(api_key: nil) }
      .to raise_error(Ai::OpenAiAdapter::PermanentError, /OPENAI_API_KEY is required/)
  end

  def http_response(code, body)
    Struct.new(:code, :body).new(code.to_s, body)
  end

  def provider_response(suggestions, status: "completed", summary: "A meaningful change was detected.")
    output_text = JSON.generate(
      summary: summary,
      suggestions: suggestions
    )
    JSON.generate(
      status: status,
      output: [
        {
          type: "message",
          role: "assistant",
          content: [ { type: "output_text", text: output_text } ]
        }
      ]
    )
  end
end
