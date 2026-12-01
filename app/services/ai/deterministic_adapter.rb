module Ai
  class DeterministicAdapter
    def analyze(changes:, passages:)
      {
        summary: summary_for(changes),
        suggestions: changes.each_with_index.flat_map do |change, change_index|
          terms = change.downcase.scan(/[a-z][a-z-]{3,}/).uniq
          passages.select { |passage| !passage.respond_to?(:change_index) || passage.change_index == change_index }
            .filter_map do |resource|
            matched = terms.select { |term| resource.body.downcase.include?(term) }
            next if matched.empty?

            resource_evidence = resource.body.lines.find do |line|
              matched.any? { |term| line.downcase.include?(term) }
            end
            next unless resource_evidence

            {
              resource_id: resource.id,
              source_evidence: change,
              resource_evidence: resource_evidence.strip,
              rationale: "Exact terms from the source change appear in this published passage."
            }
          end
        end.uniq { |suggestion| suggestion.values_at(:resource_id, :source_evidence) }
      }
    end

    private

    def summary_for(changes)
      return "No meaningful changes detected." if changes.empty?

      count = changes.size
      "#{count} meaningful #{count == 1 ? 'change' : 'changes'} detected. Review the listed passages."
    end
  end
end
