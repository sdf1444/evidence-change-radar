require "uri"

class Source < ApplicationRecord
  has_many :source_versions, dependent: :destroy
  validates :title, presence: true
  validate :source_url_must_be_http

  private

  def source_url_must_be_http
    return if source_url.blank?

    uri = URI.parse(source_url)
    return if uri.is_a?(URI::HTTP) && uri.host.present? && uri.userinfo.blank?

    errors.add(:source_url, :invalid)
  rescue URI::InvalidURIError
    errors.add(:source_url, :invalid)
  end
end
