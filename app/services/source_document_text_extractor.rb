class SourceDocumentTextExtractor
  MAX_BYTES = 1.megabyte
  SUPPORTED_CONTENT_TYPES = %w[text/plain text/markdown text/csv].freeze

  class InvalidDocumentError < StandardError; end

  def self.supported?(content_type:, byte_size:)
    SUPPORTED_CONTENT_TYPES.include?(content_type) && byte_size <= MAX_BYTES
  end

  def initialize(source_version)
    @source_version = source_version
  end

  def extract
    return @source_version.extracted_text if @source_version.extracted_text.present?

    document = @source_version.document
    raise InvalidDocumentError, "Source document is required" unless document.attached?
    unless self.class.supported?(content_type: document.content_type, byte_size: document.byte_size)
      raise InvalidDocumentError, "Unsupported source document"
    end

    text = document.download.force_encoding(Encoding::UTF_8)
    raise InvalidDocumentError, "Source document must be valid UTF-8" unless text.valid_encoding?

    text.delete_prefix("\uFEFF").strip.presence ||
      raise(InvalidDocumentError, "Source document is empty")
  end
end
