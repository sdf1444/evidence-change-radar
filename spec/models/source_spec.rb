require "rails_helper"

RSpec.describe Source do
  it "accepts absolute HTTP and HTTPS source URLs" do
    expect(described_class.new(title: "Guidance", source_url: "https://example.test/guidance")).to be_valid
    expect(described_class.new(title: "Guidance", source_url: "http://example.test/guidance")).to be_valid
  end

  it "rejects unsafe or incomplete source URLs" do
    [ "javascript:alert(1)", "https://", "ftp://example.test/guidance" ].each do |url|
      source = described_class.new(title: "Guidance", source_url: url)

      expect(source).not_to be_valid
      expect(source.errors[:source_url]).to include("is invalid")
    end
  end
end
