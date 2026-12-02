class StudySessionReview < ApplicationRecord
  belongs_to :study_session
  belongs_to :word_part

  enum :result, WordPart::STATUSES, validate: true

  validates :word_part_id, uniqueness: { scope: :study_session_id }
  validate :word_part_in_session_level
  validate :session_not_finished

  private

  def word_part_in_session_level
    return unless word_part && study_session

    errors.add(:word_part, "is not in this session's level") unless word_part.phonics_level_id == study_session.phonics_level_id
  end

  def session_not_finished
    errors.add(:study_session, "is already finished") if study_session&.finished?
  end
end
