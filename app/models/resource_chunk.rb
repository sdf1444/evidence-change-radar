class ResourceChunk < ApplicationRecord
  belongs_to :resource

  has_neighbors :embedding

  validates :content, :embedding_model, presence: true
  validates :ordinal, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
end
