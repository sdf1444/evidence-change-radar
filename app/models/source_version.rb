class SourceVersion < ApplicationRecord
  belongs_to :source
  has_many :suggestions, dependent: :destroy
  has_one_attached :document
  enum :status, { queued: 0, running: 1, completed: 2, failed: 3 }
  validates :label, presence: true
end
