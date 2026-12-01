require "rails_helper"

RSpec.describe Ai::DeterministicAdapter do
  it "returns evidence-supported matches and not unrelated matches" do
    resource = Resource.create!(title: "Sleep guide", slug: "sleep-guide", body: "Adults should exercise regularly.", status: :published)
    unrelated = Resource.create!(title: "Diet guide", slug: "diet-guide", body: "Use a varied diet.", status: :published)
    result = described_class.new.analyze(
      changes: [ "Added: Adults should exercise." ],
      passages: Resource.published
    )

    expect(result.fetch(:suggestions).map { |item| item[:resource_id] }).to include(resource.id)
    expect(result.fetch(:suggestions).map { |item| item[:resource_id] }).not_to include(unrelated.id)
    expect(result.fetch(:summary)).to include("meaningful change")
  end

  it "does not fabricate evidence when passages conflict or match no term" do
    Resource.create!(title: "Conflicting guide", slug: "conflict", body: "Always remain sedentary.", status: :published)
    result = described_class.new.analyze(changes: [ "Added: Seek specialist advice" ], passages: Resource.published)
    expect(result.fetch(:suggestions)).to be_empty
  end

  it "summarizes an unchanged source without inventing changes" do
    result = described_class.new.analyze(changes: [], passages: [])

    expect(result).to eq(
      summary: "No meaningful changes detected.",
      suggestions: []
    )
  end
end
