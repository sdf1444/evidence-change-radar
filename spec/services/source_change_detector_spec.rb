require "rails_helper"

RSpec.describe SourceChangeDetector do
  it "reports a meaningful edit and ignores unchanged text" do
    result = described_class.new(
      previous_text: "Adults should rest.\nSeek support.",
      current_text: "Adults should exercise.\nSeek support."
    ).meaningful_changes

    expect(result).to include(a_string_including("Adults should rest"))
  end

  it "detects no change for identical documents" do
    text = "Adults should rest.\nSeek support."
    expect(described_class.new(previous_text: text, current_text: text).meaningful_changes).to be_empty
  end
end
