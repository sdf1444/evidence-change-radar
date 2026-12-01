class SourceChangeDetector
  def initialize(previous_text:, current_text:)
    @previous = previous_text.to_s
    @current = current_text.to_s
  end

  def meaningful_changes
    require "diff/lcs"
    previous_lines = @previous.lines.map(&:strip).reject(&:blank?)
    current_lines = @current.lines.map(&:strip).reject(&:blank?)
    Diff::LCS.sdiff(previous_lines, current_lines).filter_map do |change|
      case change.action
      when "="
        nil
      when "-"
        "Removed: #{change.old_element}"
      when "+"
        "Added: #{change.new_element}"
      when "!"
        "Changed: #{change.old_element} → #{change.new_element}"
      end
    end
  end
end
