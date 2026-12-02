require 'rails_helper'

RSpec.describe StudySession, type: :model do
  let(:level) { PhonicsLevel.create!(level_number: 1) }
  let(:cat) { WordPart.create!(label: "cat", phonics_level: level, position: 0) }
  let(:dog) { WordPart.create!(label: "dog", phonics_level: level, position: 1) }
  let(:study_session) { StudySession.create!(phonics_level: level) }

  it { is_expected.to belong_to(:phonics_level) }
  it { is_expected.to have_many(:reviews).class_name("StudySessionReview").dependent(:destroy) }

  it "sets started_at on the server when created" do
    freeze_time do
      expect(StudySession.create!(phonics_level: level).started_at).to eq(Time.current)
    end
  end

  it "rejects an ended_at before started_at" do
    study_session.ended_at = study_session.started_at - 1.second

    expect(study_session).not_to be_valid
    expect(study_session.errors[:ended_at]).to be_present
  end

  it "has a database constraint that ended_at is not before started_at" do
    now = Time.current

    expect {
      StudySession.insert_all!([ { phonics_level_id: level.id, started_at: now, ended_at: now - 1.second } ])
    }.to raise_error(ActiveRecord::StatementInvalid, /study_sessions_ended_after_started/)
  end

  describe "#finish!" do
    it "sets ended_at the first time and keeps it after that" do
      study_session.finish!
      ended_at = study_session.reload.ended_at

      travel_to(1.minute.from_now) { StudySession.find(study_session.id).finish! }

      expect(study_session.reload.ended_at).to eq(ended_at)
    end
  end

  describe "#record_review!" do
    it "saves the review, sets the word part's status and returns the new review" do
      review = study_session.record_review!(word_part: cat, result: "mastered")

      expect(review).to be_persisted
      expect(review).to have_attributes(study_session_id: study_session.id, word_part_id: cat.id, result: "mastered")
      expect(review.previously_new_record?).to be(true)
      expect(cat.reload.status).to eq("mastered")
    end

    it "replaces an earlier answer for the same card" do
      first = study_session.record_review!(word_part: cat, result: "mastered")
      second = study_session.record_review!(word_part: cat, result: "needs_work")

      expect(second.id).to eq(first.id)
      expect(second.previously_new_record?).to be(false)
      expect(study_session.reviews.count).to eq(1)
      expect(cat.reload.status).to eq("needs_work")
    end

    it "rolls back the review when the word part can't be saved" do
      cat.label = ""

      expect { study_session.record_review!(word_part: cat, result: "mastered") }
        .to raise_error(ActiveRecord::RecordInvalid)
      expect(study_session.reviews.count).to eq(0)
      expect(WordPart.find(cat.id).status).to be_nil
    end

    it "still lets the session finish after a review fails" do
      expect { study_session.record_review!(word_part: cat, result: "needs_practice") }
        .to raise_error(ActiveRecord::RecordInvalid)

      study_session.finish!

      expect(study_session.reload).to be_finished
    end
  end

  describe "#summary" do
    it "reports an open session with no reviews" do
      expect(study_session.summary).to eq(
        id: study_session.id,
        phonics_level_id: level.id,
        started_at: study_session.started_at,
        ended_at: nil,
        duration_seconds: nil,
        reviewed_count: 0,
        mastered_count: 0,
        mastered_percentage: nil,
        reviews: []
      )
    end

    it "counts only the last answer for each card" do
      # Created before cat and dog, so word-part id order differs from review order.
      pig = WordPart.create!(label: "pig", phonics_level: level, position: 2)
      study_session.record_review!(word_part: cat, result: "needs_work")
      study_session.record_review!(word_part: dog, result: "needs_work")
      study_session.record_review!(word_part: pig, result: "mastered")
      study_session.record_review!(word_part: cat, result: "mastered")

      summary = study_session.summary

      expect(summary).to include(reviewed_count: 3, mastered_count: 2, mastered_percentage: 66.7)
      expect(summary[:reviews].map { |review| review.values_at(:word_part_id, :result) })
        .to eq([ [ cat.id, "mastered" ], [ dog.id, "needs_work" ], [ pig.id, "mastered" ] ])
    end

    it "reports the duration in seconds once finished" do
      freeze_time do
        study_session
        travel 90.seconds
        study_session.finish!

        expect(study_session.summary[:duration_seconds]).to eq(90)
      end
    end
  end
end
