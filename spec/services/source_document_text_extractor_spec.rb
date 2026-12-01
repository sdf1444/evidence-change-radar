require "rails_helper"

RSpec.describe SourceDocumentTextExtractor do
  it "extracts text from a supported attached source file" do
    version = Source.create!(title: "Synthetic").source_versions.build(label: "v1")
    version.save!
    version.document.attach(
      io: StringIO.new("  Updated guidance.  "),
      filename: "guidance.txt",
      content_type: "text/plain"
    )

    expect(described_class.new(version).extract).to eq("Updated guidance.")
  end

  it "rejects unsupported content types before a job is queued" do
    expect(described_class.supported?(content_type: "application/pdf", byte_size: 100)).to be(false)
    expect(described_class.supported?(content_type: "text/plain", byte_size: described_class::MAX_BYTES + 1)).to be(false)
  end

  it "rejects invalid UTF-8 content without returning it" do
    version = Source.create!(title: "Synthetic").source_versions.create!(label: "v1")
    version.document.attach(
      io: StringIO.new("\xFF".b),
      filename: "invalid.txt",
      content_type: "text/plain"
    )

    expect { described_class.new(version).extract }.to raise_error(described_class::InvalidDocumentError)
  end
end
