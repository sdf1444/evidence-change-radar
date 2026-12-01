namespace :ai do
  desc "Evaluate retrieval and suggestion quality on synthetic examples"
  task evaluate: :environment do
    require "yaml"

    path = Rails.root.join("spec/evaluations/ai_analysis_cases.yml")
    evaluation_data = YAML.safe_load_file(path, permitted_classes: [], aliases: false)
    cases = evaluation_data.fetch("cases")
    adapter = Ai::Adapter.resolve
    embedding_adapter = Ai::EmbeddingAdapter.resolve
    metrics = Ai::EvaluationRunner.new(
      adapter: adapter,
      embedding_adapter: embedding_adapter,
      cases: cases
    ).run
    percentage = ->(ratio) { ratio ? format("%.1f%%", ratio * 100) : "n/a" }

    puts "Adapter: #{adapter.class.name}"
    puts "Embedding adapter: #{embedding_adapter.class.name}"
    puts "Cases: #{metrics[:case_count]}"
    puts "Retrieval precision/recall: #{percentage.call(metrics[:retrieval_precision])} / #{percentage.call(metrics[:retrieval_recall])}"
    puts "Irrelevant retrieved passages: #{metrics[:retrieval_false_positives]}"
    puts "Retrieval misses: #{metrics[:retrieval_false_negatives]}"
    puts "Suggestions: #{metrics[:suggestion_count]}"
    puts "Evidence support: #{metrics[:supported_suggestions]}/#{metrics[:suggestion_count]} (#{percentage.call(metrics[:evidence_support_rate])})"
    puts "Precision: #{percentage.call(metrics[:precision])}"
    puts "Recall: #{percentage.call(metrics[:recall])}"
    puts "Irrelevant suggestions: #{metrics[:false_positives]}"
    puts "Missed relevant matches: #{metrics[:false_negatives]}"
    puts "Non-empty summaries: #{metrics[:summaries_returned]}/#{metrics[:case_count]} (#{percentage.call(metrics[:summary_coverage])})"
    puts "Review each summary for source support, change direction, and unsupported clinical inference."
    puts "Summary review rubric:"
    evaluation_data.fetch("summary_review_rubric").each { |criterion| puts "- #{criterion}" }
    puts "No source or resource text is printed."
  end
end
