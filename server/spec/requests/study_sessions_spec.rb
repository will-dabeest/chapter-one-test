require 'rails_helper'

RSpec.describe "StudySessions", type: :request do
  # level_number differs from id, so looking a level up by number instead of id fails.
  let!(:phonics_level) { PhonicsLevel.create!(level_number: 5) }
  let!(:cat) { WordPart.create!(label: "cat", phonics_level: phonics_level, position: 1) }
  let!(:dog) { WordPart.create!(label: "dog", phonics_level: phonics_level, position: 2) }
  let!(:pig) { WordPart.create!(label: "pig", phonics_level: phonics_level, position: 3) }
  let(:study_session) { StudySession.create!(phonics_level: phonics_level) }

  def answers
    response.parsed_body["reviews"].map { |review| review.values_at("word_part_id", "result") }
  end

  def post_review(study_session_id, word_part_id, result)
    post "/study_sessions/#{study_session_id}/reviews", params: { review: { word_part_id: word_part_id, result: result } }, as: :json
  end

  describe "POST /phonics_levels/:phonics_level_id/study_sessions" do
    it "starts a session and returns 201 with its summary" do
      freeze_time do
        expect { post "/phonics_levels/#{phonics_level.id}/study_sessions" }.to change(StudySession, :count).by(1)

        expect(response).to have_http_status(:created)
        expect(response.parsed_body).to eq(
          "id" => StudySession.last.id,
          "phonics_level_id" => phonics_level.id,
          "started_at" => Time.current.as_json,
          "ended_at" => nil,
          "duration_seconds" => nil,
          "reviewed_count" => 0,
          "mastered_count" => 0,
          "mastered_percentage" => nil,
          "reviews" => []
        )
      end
    end

    it "returns 404 for an unknown level" do
      expect { post "/phonics_levels/0/study_sessions" }.not_to change(StudySession, :count)

      expect(response).to have_http_status(:not_found)
      expect(response.parsed_body).to match("error" => a_string_starting_with("Couldn't find PhonicsLevel"))
    end
  end

  describe "GET /phonics_levels/:phonics_level_id/study_sessions" do
    it "lists only this level's sessions, newest first, each with its summary" do
      # Created out of time order, so neither id order matches newest first.
      middle = StudySession.create!(phonics_level: phonics_level, started_at: 2.days.ago)
      newest = StudySession.create!(phonics_level: phonics_level, started_at: 1.day.ago)
      oldest = StudySession.create!(phonics_level: phonics_level, started_at: 3.days.ago)
      oldest.record_review!(word_part: cat, result: "mastered")
      StudySession.create!(phonics_level: PhonicsLevel.create!(level_number: 2))

      get "/phonics_levels/#{phonics_level.id}/study_sessions"

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.map { |session| session["id"] }).to eq([ newest.id, middle.id, oldest.id ])
      expect(response.parsed_body.last).to include("reviewed_count" => 1, "mastered_percentage" => 100.0)
    end

    it "loads every session's reviews with one query, not one per session" do
      2.times { StudySession.create!(phonics_level: phonics_level).record_review!(word_part: cat, result: "mastered") }
      review_queries = []
      callback = lambda do |*, payload|
        review_queries << payload[:sql] if payload[:name] != "SCHEMA" && payload[:sql].include?("study_session_reviews")
      end

      ActiveSupport::Notifications.subscribed(callback, "sql.active_record") do
        get "/phonics_levels/#{phonics_level.id}/study_sessions"
      end

      expect(review_queries.size).to eq(1)
    end

    it "returns 404 for an unknown level" do
      get "/phonics_levels/0/study_sessions"

      expect(response).to have_http_status(:not_found)
      expect(response.parsed_body).to match("error" => a_string_starting_with("Couldn't find PhonicsLevel"))
    end
  end

  describe "GET /study_sessions/:id" do
    it "returns the session's summary" do
      study_session.record_review!(word_part: cat, result: "mastered")

      get "/study_sessions/#{study_session.id}"

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to include("id" => study_session.id, "ended_at" => nil, "reviewed_count" => 1, "mastered_percentage" => 100.0)
      expect(answers).to eq([ [ cat.id, "mastered" ] ])
    end
  end

  describe "PATCH /study_sessions/:id/finish" do
    it "ends the session and returns 200 with its duration" do
      freeze_time do
        study_session
        travel 90.seconds

        patch "/study_sessions/#{study_session.id}/finish"

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body).to include("ended_at" => Time.current.as_json, "duration_seconds" => 90)
        expect(study_session.reload.ended_at).to eq(Time.current)
      end
    end

    it "keeps the first end time when called twice" do
      freeze_time do
        study_session
        travel 60.seconds
        patch "/study_sessions/#{study_session.id}/finish"
        travel 60.seconds

        patch "/study_sessions/#{study_session.id}/finish"

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body).to include("ended_at" => 60.seconds.ago.as_json, "duration_seconds" => 60)
      end
    end
  end

  describe "POST /study_sessions/:study_session_id/reviews" do
    it "records a new answer and returns 201 with the summary" do
      post_review(study_session.id, cat.id, "mastered")

      expect(response).to have_http_status(:created)
      expect(response.parsed_body).to include("id" => study_session.id, "reviewed_count" => 1, "mastered_count" => 1, "mastered_percentage" => 100.0)
      expect(answers).to eq([ [ cat.id, "mastered" ] ])
    end

    it "replaces an earlier answer for the same card and returns 200" do
      post_review(study_session.id, cat.id, "mastered")

      post_review(study_session.id, cat.id, "needs_work")

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to include("reviewed_count" => 1, "mastered_count" => 0, "mastered_percentage" => 0.0)
      expect(answers).to eq([ [ cat.id, "needs_work" ] ])
    end

    it "keeps each answer with its own session" do
      other_session = StudySession.create!(phonics_level: phonics_level)
      post_review(study_session.id, cat.id, "mastered")

      post_review(other_session.id, cat.id, "needs_work")

      expect(response).to have_http_status(:created)
      expect(response.parsed_body).to include("id" => other_session.id, "reviewed_count" => 1, "mastered_percentage" => 0.0)
      get "/study_sessions/#{study_session.id}"
      expect(response.parsed_body).to include("reviewed_count" => 1, "mastered_percentage" => 100.0)
    end

    it "returns 422 for an unknown card" do
      post_review(study_session.id, 0, "mastered")

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body).to eq("errors" => { "word_part" => [ "must exist" ] })
    end

    it "returns 422 for a card from another level" do
      other_level = PhonicsLevel.create!(level_number: 2)
      cot = WordPart.create!(label: "cot", phonics_level: other_level, position: 1)

      post_review(study_session.id, cot.id, "mastered")

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body).to eq("errors" => { "word_part" => [ "is not in this session's level" ] })
      expect(study_session.reviews).to be_empty
    end

    it "returns 422 once the session is finished and keeps the earlier answer" do
      post_review(study_session.id, cat.id, "mastered")
      study_session.finish!

      post_review(study_session.id, cat.id, "needs_work")

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body).to eq("errors" => { "study_session" => [ "is already finished" ] })
      expect(study_session.reviews.sole.result).to eq("mastered")
    end

    it "returns 422 for an unknown result" do
      post_review(study_session.id, cat.id, "needs_practice")

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body).to eq("errors" => { "result" => [ "is not included in the list" ] })
    end

    it "returns 400 when review is missing" do
      post "/study_sessions/#{study_session.id}/reviews", as: :json

      expect(response).to have_http_status(:bad_request)
      expect(response.parsed_body).to eq("error" => "param is missing or the value is empty or invalid: review")
    end

    it "returns 400 when review is not an object" do
      post "/study_sessions/#{study_session.id}/reviews", params: { review: "x" }, as: :json

      expect(response).to have_http_status(:bad_request)
      expect(response.parsed_body).to eq("error" => "param is missing or the value is empty or invalid: review")
    end
  end

  describe "an unknown session" do
    [ [ :get, "/study_sessions/0" ], [ :patch, "/study_sessions/0/finish" ], [ :post, "/study_sessions/0/reviews" ] ].each do |verb, path|
      it "returns 404 for #{verb.upcase} #{path}" do
        public_send(verb, path)

        expect(response).to have_http_status(:not_found)
        expect(response.parsed_body).to match("error" => a_string_starting_with("Couldn't find StudySession"))
      end
    end
  end

  it "runs a whole session: start, three answers, finish, then show" do
    freeze_time do
      post "/phonics_levels/#{phonics_level.id}/study_sessions"
      study_session_id = response.parsed_body["id"]
      travel 2.minutes
      post_review(study_session_id, cat.id, "mastered")
      post_review(study_session_id, dog.id, "needs_work")
      post_review(study_session_id, pig.id, "mastered")
      patch "/study_sessions/#{study_session_id}/finish"

      get "/study_sessions/#{study_session_id}"

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to include(
        "ended_at" => Time.current.as_json,
        "duration_seconds" => 120,
        "reviewed_count" => 3,
        "mastered_count" => 2,
        "mastered_percentage" => 66.7
      )
      expect(answers).to eq([ [ cat.id, "mastered" ], [ dog.id, "needs_work" ], [ pig.id, "mastered" ] ])
    end
  end
end
