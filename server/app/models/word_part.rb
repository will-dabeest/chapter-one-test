class WordPart < ApplicationRecord
  STATUSES = { mastered: "mastered", needs_work: "needs_work" }.freeze

  belongs_to :phonics_level
  has_many :study_session_reviews, dependent: :destroy

  validates :label, presence: true
  # Position determines the order flashcards are displayed

  enum :status, STATUSES, validate: { allow_nil: true }
end
