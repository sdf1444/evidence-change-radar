class Source < ApplicationRecord
  has_many :source_versions, dependent: :destroy
  validates :title, presence: true
end
