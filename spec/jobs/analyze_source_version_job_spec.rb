require "rails_helper"

RSpec.describe AnalyzeSourceVersionJob do
  it "completes analysis idempotently and keeps suggestions tied to source evidence" do
    source = Source.create!(title: "Synthetic guidance")
    previous = source.source_versions.create!(
      label: "v1",
      extracted_text: "Adults should rest.",
      status: :completed
    )
    previous.update_column(:created_at, 1.hour.ago)
    version = source.source_versions.create!(
      label: "v2",
      extracted_text: "Adults should seek support if symptoms persist.",
      status: :queued
    )
    resource = Resource.create!(
      title: "Synthetic resource",
      slug: "synthetic-resource",
      body: "Adults should seek support if symptoms persist.",
      status: :published
    )
    IndexResourceJob.perform_now(resource.id)

    described_class.perform_now(version.id)
    described_class.perform_now(version.id)

    expect(version.reload).to be_completed
    expect(version.meaningful_changes).to include(a_string_including("Adults should seek support"))
    expect(version.change_summary).to include("meaningful")
    expect(version.suggestions.count).to eq(1)
    expect(version.suggestions.first).to have_attributes(
      resource: resource,
      source_evidence: a_string_including("Adults should seek support"),
      resource_evidence: "Adults should seek support if symptoms persist."
    )
    expect(resource.reload.indexing_status).to eq("indexed")
    expect(AuditEvent.where(auditable: version, action: "analysis_completed").count).to eq(1)
  end

  it "persists permanent AI configuration failures without storing provider details" do
    source = Source.create!(title: "Synthetic guidance")
    version = source.source_versions.create!(
      label: "v1",
      extracted_text: "Adults should seek support.",
      status: :queued
    )
    allow(Ai::Adapter).to receive(:resolve)
      .and_raise(Ai::OpenAiAdapter::PermanentError, "OPENAI_API_KEY is missing")

    described_class.perform_now(version.id)

    expect(version.reload).to be_failed
    expect(version.failure_message).to eq("Ai::OpenAiAdapter::PermanentError")
  end
end
