require "rails_helper"
require "yaml"

RSpec.describe Ai::EvaluationRunner do
  it "measures supported suggestions, irrelevant matches, and missed relevant resources" do
    evaluation_data = YAML.safe_load_file(
      Rails.root.join("spec/evaluations/ai_analysis_cases.yml"),
      permitted_classes: [],
      aliases: false
    )
    cases = evaluation_data.fetch("cases")

    metrics = described_class.new(adapter: Ai::DeterministicAdapter.new, cases: cases).run

    expect(metrics).to include(
      case_count: 5,
      suggestion_count: 3,
      unsupported_suggestions: 0,
      true_positives: 3,
      false_positives: 0,
      false_negatives: 1,
      summaries_returned: 5
    )
    expect(metrics[:evidence_support_rate]).to eq(1.0)
    expect(metrics[:precision]).to eq(1.0)
    expect(metrics[:recall]).to eq(0.75)
    expect(metrics).to include(
      retrieval_true_positives: 3,
      retrieval_false_negatives: 1
    )
    expect(metrics[:retrieval_recall]).to eq(0.75)
    expect(evaluation_data.fetch("summary_review_rubric")).to include(
      "Every factual statement is traceable to the supplied source changes."
    )
  end
end
