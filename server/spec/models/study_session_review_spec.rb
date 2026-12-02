require 'rails_helper'

RSpec.describe StudySessionReview, type: :model do
  let(:level) { PhonicsLevel.create!(level_number: 1) }
  let(:cat) { WordPart.create!(label: "cat", phonics_level: level, position: 0) }
  let(:study_session) { StudySession.create!(phonics_level: level) }

  def build_review(**attributes)
    StudySessionReview.new(study_session: study_session, word_part: cat, result: "mastered", **attributes)
  end

  it { is_expected.to belong_to(:study_session) }
  it { is_expected.to belong_to(:word_part) }

  %w[ mastered needs_work ].each do |result|
    it "accepts the result #{result}" do
      expect(build_review(result: result)).to be_valid
    end
  end

  [ "needs_practice", nil ].each do |result|
    it "rejects the result #{result.inspect}" do
      review = build_review(result: result)

      expect(review).not_to be_valid
      expect(review.errors[:result]).to eq([ "is not included in the list" ])
    end
  end

  it "rejects a card from another level" do
    dog = WordPart.create!(label: "dog", phonics_level: PhonicsLevel.create!(level_number: 2), position: 0)
    review = build_review(word_part: dog)

    expect(review).not_to be_valid
    expect(review.errors[:word_part]).to eq([ "is not in this session's level" ])
  end

  it "rejects a review for a finished session" do
    study_session.finish!
    review = build_review

    expect(review).not_to be_valid
    expect(review.errors[:study_session]).to eq([ "is already finished" ])
  end

  it "allows one review per card in a session" do
    build_review.save!
    review = build_review(result: "needs_work")

    expect(review).not_to be_valid
    expect(review.errors[:word_part_id]).to eq([ "has already been taken" ])
  end

  it "has a database constraint on the result" do
    expect {
      StudySessionReview.insert_all!([ { study_session_id: study_session.id, word_part_id: cat.id, result: "needs_practice" } ])
    }.to raise_error(ActiveRecord::StatementInvalid, /study_session_reviews_result_valid/)
  end

  it "has a unique database index on the session and card" do
    build_review.save!

    expect {
      StudySessionReview.insert_all!([ { study_session_id: study_session.id, word_part_id: cat.id, result: "needs_work" } ])
    }.to raise_error(ActiveRecord::RecordNotUnique)
  end
end
