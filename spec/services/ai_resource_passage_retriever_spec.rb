require "rails_helper"

RSpec.describe Ai::ResourcePassageRetriever do
  it "returns only indexed published passages close to each source change" do
    target = Resource.create!(
      title: "Symptom guide",
      slug: "retrieval-symptom-guide",
      body: "Contact the care team if symptoms persist for at least three days.",
      status: :published
    )
    unrelated = Resource.create!(
      title: "Meal guide",
      slug: "retrieval-meal-guide",
      body: "Choose varied meals and drink water throughout the day.",
      status: :published
    )
    [ target, unrelated ].each { |resource| IndexResourceJob.perform_now(resource.id) }

    passages = described_class.new.call(
      changes: [ "Added: Contact care team if symptoms persist for three days." ]
    )

    expect(passages.map(&:id)).to include(target.id)
    expect(passages.map(&:id)).not_to include(unrelated.id)
    expect(passages.first.body).to eq(target.body)
  end

  it "fails retryably rather than silently analyzing an incomplete published index" do
    resource = Resource.create!(
      title: "Pending guide",
      slug: "retrieval-pending-guide",
      body: "Contact the care team if symptoms persist.",
      status: :published
    )
    expect(IndexResourceJob).to receive(:perform_later).with(resource.id).and_call_original

    expect { described_class.new.call(changes: [ "Added: Contact the care team." ]) }
      .to raise_error(Ai::OpenAiAdapter::RetryableError, /indexes are not ready/)
  end

  it "requeues indexes when the configured embedding model changes" do
    resource = Resource.create!(
      title: "Model guide",
      slug: "retrieval-model-guide",
      body: "Contact the care team if symptoms persist.",
      status: :published
    )
    IndexResourceJob.perform_now(resource.id)
    embedder = instance_double(Ai::OpenAiEmbeddingAdapter, model: "new-embedding-model")
    allow(embedder).to receive(:embed).and_return([ Array.new(Ai::EmbeddingAdapter::DIMENSIONS, 0.1) ])

    expect(IndexResourceJob).to receive(:perform_later).with(resource.id).and_call_original

    expect {
      described_class.new(embedding_adapter: embedder)
        .call(changes: [ "Added: Contact the care team." ])
    }.to raise_error(Ai::OpenAiAdapter::RetryableError, /indexes are being rebuilt/)

    expect(resource.reload.indexing_status).to eq("pending")
  end
end
