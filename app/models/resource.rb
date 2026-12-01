class Resource < ApplicationRecord
  has_many :suggestions, dependent: :destroy
  has_many :resource_chunks, dependent: :destroy
  enum :status, { draft: 0, published: 1, archived: 2 }
  validates :title, :slug, :body, presence: true
  validates :slug, uniqueness: true

  before_save :mark_index_pending, if: :index_content_changed?
  after_commit :enqueue_indexing, on: %i[create update]

  private

  def index_content_changed?
    new_record? || will_save_change_to_title? || will_save_change_to_body? || will_save_change_to_status?
  end

  def mark_index_pending
    self.indexing_status = "pending"
    indexing_status_will_change! if indexing_status == "pending"
    self.indexing_error = nil
  end

  def enqueue_indexing
    return unless saved_change_to_title? || saved_change_to_body? || saved_change_to_status?

    IndexResourceJob.perform_later(id)
  end
end
