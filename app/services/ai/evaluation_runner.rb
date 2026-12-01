require "set"

module Ai
  class EvaluationRunner
    EvaluationResource = Struct.new(:id, :title, :body, keyword_init: true)
    EvaluationPassage = Struct.new(:id, :passage_id, :change_index, :title, :body, keyword_init: true)
    MAX_PASSAGES_PER_CHANGE = ResourcePassageRetriever::MAX_PASSAGES_PER_CHANGE
    MIN_COSINE_SIMILARITY = 1 - ResourcePassageRetriever::MAX_COSINE_DISTANCE

    def initialize(adapter:, cases:, embedding_adapter: DeterministicEmbeddingAdapter.new)
      @adapter = adapter
      @cases = cases
      @embedding_adapter = embedding_adapter
      @chunker = ResourceChunker.new
    end

    def run
      metrics = {
        case_count: @cases.size,
        suggestion_count: 0,
        supported_suggestions: 0,
        unsupported_suggestions: 0,
        true_positives: 0,
        false_positives: 0,
        false_negatives: 0,
        retrieval_true_positives: 0,
        retrieval_false_positives: 0,
        retrieval_false_negatives: 0,
        summaries_returned: 0
      }

      @cases.each do |evaluation_case|
        changes = evaluation_case.fetch("changes")
        resources = evaluation_case.fetch("resources").map do |resource|
          EvaluationResource.new(**resource.transform_keys(&:to_sym))
        end
        passages, passage_embeddings = index_passages(resources)
        query_embeddings = @embedding_adapter.embed(changes)
        unless EmbeddingAdapter.valid_vectors?(query_embeddings, changes.length)
          raise OpenAiAdapter::InvalidResponseError, "Embedding provider returned invalid query vectors"
        end
        expected_pairs = evaluation_case.fetch("expected_matches").map do |match|
          [ match.fetch("change_index"), match.fetch("resource_id").to_s ]
        end.to_set
        retrieved_by_change = changes.each_index.to_h do |change_index|
          candidates = passages.zip(passage_embeddings).filter_map do |passage, embedding|
            similarity = cosine_similarity(query_embeddings.fetch(change_index), embedding)
            [ passage, similarity ] if similarity >= MIN_COSINE_SIMILARITY
          end
          [ change_index, candidates.sort_by { |_, similarity| -similarity }.first(MAX_PASSAGES_PER_CHANGE).map(&:first) ]
        end
        retrieved_pairs = retrieved_by_change.flat_map do |change_index, matches|
          matches.map { |passage| [ change_index, passage.id.to_s ] }
        end.to_set
        metrics[:retrieval_true_positives] += (retrieved_pairs & expected_pairs).size
        metrics[:retrieval_false_positives] += (retrieved_pairs - expected_pairs).size
        metrics[:retrieval_false_negatives] += (expected_pairs - retrieved_pairs).size

        retrieved_passages = retrieved_by_change.flat_map do |change_index, matches|
          matches.map do |passage|
            EvaluationPassage.new(
              id: passage.id,
              passage_id: passage.passage_id,
              change_index: change_index,
              title: passage.title,
              body: passage.body
            )
          end
        end.uniq { |passage| [ passage.passage_id, passage.change_index ] }
        analysis = @adapter.analyze(changes: changes, passages: retrieved_passages)
        metrics[:summaries_returned] += 1 if analysis.fetch(:summary).present?
        matched_pairs = Set.new

        analysis.fetch(:suggestions).each do |suggestion|
          metrics[:suggestion_count] += 1
          resource_id = suggestion.fetch(:resource_id).to_s
          source_evidence = suggestion.fetch(:source_evidence)
          resource_evidence = suggestion.fetch(:resource_evidence)
          change_index = changes.index { |change| change.include?(source_evidence.to_s) }
          matching_passage = retrieved_passages.find do |passage|
            passage.id.to_s == resource_id &&
              passage.change_index == change_index &&
              passage.body.to_s.include?(resource_evidence.to_s)
          end
          supported = matching_passage &&
            source_evidence.is_a?(String) && source_evidence.present? &&
            resource_evidence.is_a?(String) && resource_evidence.present? &&
            change_index &&
            matching_passage.body.to_s.include?(resource_evidence)

          if supported
            metrics[:supported_suggestions] += 1
          else
            metrics[:unsupported_suggestions] += 1
          end

          pair = [ change_index, resource_id ]
          if supported && expected_pairs.include?(pair) && !matched_pairs.include?(pair)
            metrics[:true_positives] += 1
            matched_pairs.add(pair)
          else
            metrics[:false_positives] += 1
          end
        end

        metrics[:false_negatives] += (expected_pairs - matched_pairs).size
      end

      metrics.merge(
        evidence_support_rate: ratio(metrics[:supported_suggestions], metrics[:suggestion_count]),
        precision: ratio(metrics[:true_positives], metrics[:suggestion_count]),
        recall: ratio(metrics[:true_positives], metrics[:true_positives] + metrics[:false_negatives]),
        retrieval_precision: ratio(metrics[:retrieval_true_positives], metrics[:retrieval_true_positives] + metrics[:retrieval_false_positives]),
        retrieval_recall: ratio(metrics[:retrieval_true_positives], metrics[:retrieval_true_positives] + metrics[:retrieval_false_negatives]),
        summary_coverage: ratio(metrics[:summaries_returned], metrics[:case_count])
      )
    end

    private

    def index_passages(resources)
      passages = resources.flat_map do |resource|
        @chunker.call(resource.body).each_with_index.map do |body, index|
          EvaluationPassage.new(
            id: resource.id,
            passage_id: "#{resource.id}-#{index}",
            change_index: nil,
            title: resource.title,
            body: body
          )
        end
      end
      embedding_inputs = passages.map { |passage| "#{passage.title}\n\n#{passage.body}" }
      embeddings = @embedding_adapter.embed(embedding_inputs)
      unless EmbeddingAdapter.valid_vectors?(embeddings, passages.length)
        raise OpenAiAdapter::InvalidResponseError, "Embedding provider returned invalid passage vectors"
      end

      [ passages, embeddings ]
    end

    def cosine_similarity(left, right)
      dot_product = left.zip(right).sum { |left_value, right_value| left_value * right_value }
      left_magnitude = Math.sqrt(left.sum { |value| value * value })
      right_magnitude = Math.sqrt(right.sum { |value| value * value })
      return 0.0 if left_magnitude.zero? || right_magnitude.zero?

      dot_product / (left_magnitude * right_magnitude)
    end

    def ratio(numerator, denominator)
      denominator.positive? ? numerator.to_f / denominator : nil
    end
  end
end
