class StudySession < ApplicationRecord
  belongs_to :phonics_level
  has_many :reviews, class_name: "StudySessionReview", dependent: :destroy

  attribute :started_at, default: -> { Time.current }

  validates :ended_at, comparison: { greater_than_or_equal_to: :started_at }, allow_nil: true

  def finished?
    ended_at.present?
  end

  def finish!
    update!(ended_at: Time.current) unless finished?
  end

  # Saves this session's answer for one card, replacing any earlier answer
  # for that card, and returns the review.
  def record_review!(word_part:, result:)
    transaction do
      review = StudySessionReview.find_or_initialize_by(study_session: self, word_part: word_part)
      review.update!(result: result)
      word_part.update!(status: result)
      review
    end
  end

  def duration_seconds
    (ended_at - started_at).round if finished?
  end

  def summary
    ordered_reviews = reviews.sort_by(&:id)
    reviewed_count = ordered_reviews.size
    mastered_count = ordered_reviews.count(&:mastered?)
    review_rows = ordered_reviews.map do |review|
      { word_part_id: review.word_part_id, result: review.result, updated_at: review.updated_at }
    end

    {
      id: id,
      phonics_level_id: phonics_level_id,
      started_at: started_at,
      ended_at: ended_at,
      duration_seconds: duration_seconds,
      reviewed_count: reviewed_count,
      mastered_count: mastered_count,
      mastered_percentage: reviewed_count.zero? ? nil : (100.0 * mastered_count / reviewed_count).round(1),
      reviews: review_rows
    }
  end
end
