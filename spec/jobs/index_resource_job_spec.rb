require "rails_helper"

RSpec.describe IndexResourceJob do
  it "indexes published passages idempotently and replaces stale chunks after edits" do
    resource = Resource.create!(
      title: "Synthetic guide",
      slug: "synthetic-index-guide",
      body: "Seek support if symptoms persist.",
      status: :published
    )

    described_class.perform_now(resource.id)
    first_chunk = resource.resource_chunks.first
    expect(resource.reload.indexing_status).to eq("indexed")
    expect(first_chunk.content).to eq("Seek support if symptoms persist.")

    described_class.perform_now(resource.id)
    expect(resource.resource_chunks.count).to eq(1)

    resource.update!(body: "Contact your care team if symptoms continue.")
    described_class.perform_now(resource.id)

    expect(resource.reload.resource_chunks.pluck(:content))
      .to eq([ "Contact your care team if symptoms continue." ])
    expect(resource.indexing_status).to eq("indexed")
  end

  it "does not embed draft resources" do
    resource = Resource.create!(
      title: "Draft guide",
      slug: "draft-index-guide",
      body: "Not yet published.",
      status: :draft
    )
    embedder = instance_double(Ai::DeterministicEmbeddingAdapter)
    allow(Ai::EmbeddingAdapter).to receive(:resolve).and_return(embedder)
    expect(embedder).not_to receive(:embed)

    described_class.perform_now(resource.id)

    expect(resource.reload.indexing_status).to eq("skipped")
    expect(resource.resource_chunks).to be_empty
  end

  it "does not overwrite a newer resource version if content changes during embedding" do
    resource = Resource.create!(
      title: "Changing guide",
      slug: "changing-index-guide",
      body: "Old advice stays here.",
      status: :published
    )
    embedder = Ai::DeterministicEmbeddingAdapter.new
    allow(Ai::EmbeddingAdapter).to receive(:resolve).and_return(embedder)
    allow(embedder).to receive(:embed).and_wrap_original do |original, inputs|
      result = original.call(inputs)
      resource.update!(body: "New advice replaces the old text.")
      result
    end

    described_class.perform_now(resource.id)

    expect(resource.reload.indexing_status).to eq("pending")
    expect(resource.resource_chunks).to be_empty
  end
end
