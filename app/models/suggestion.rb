class Suggestion < ApplicationRecord
  belongs_to :source_version
  belongs_to :resource
  belongs_to :reviewed_by, class_name: "User", optional: true

  STATUSES = %w[pending accepted rejected corrected].freeze
  DECISIONS = %w[update re_review leave_unchanged].freeze
  validates :status, inclusion: { in: STATUSES }
  validates :decision, inclusion: { in: DECISIONS }, allow_nil: true
end
