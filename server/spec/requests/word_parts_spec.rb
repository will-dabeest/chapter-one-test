require 'rails_helper'

RSpec.describe "WordParts", type: :request do
  describe "GET /phonics_levels/:phonics_level_id/word_parts" do
    let!(:phonics_level) { PhonicsLevel.create!(level_number: 1) }
    let!(:dog) { WordPart.create!(label: "dog", phonics_level: phonics_level, position: 2) }
    let!(:cat) { WordPart.create!(label: "cat", phonics_level: phonics_level, position: 1) }

    it "returns all word parts for the level" do
      get "/phonics_levels/#{phonics_level.id}/word_parts"

      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      expect(json_response.length).to eq(2)
    end

    it "returns word parts ordered by position" do
      get "/phonics_levels/#{phonics_level.id}/word_parts"

      json_response = JSON.parse(response.body)
      expect(json_response.first["label"]).to eq("cat")
      expect(json_response.second["label"]).to eq("dog")
    end

    context "when phonics level does not exist" do
      it "returns a 404 status" do
        get "/phonics_levels/99999/word_parts"

        expect(response).to have_http_status(:not_found)
      end
    end

    context "with a search term" do
      let!(:other_level) { PhonicsLevel.create!(level_number: 2) }
      let!(:cot) { WordPart.create!(label: "cot", phonics_level: other_level, position: 1) }

      it "filters by label" do
        get "/phonics_levels/#{phonics_level.id}/word_parts", params: { search: "ca" }

        expect(JSON.parse(response.body).map { |w| w["label"] }).to eq([ "cat" ])
      end

      it "treats SQL in the search term as a literal string" do
        get "/phonics_levels/#{phonics_level.id}/word_parts", params: { search: "zzz' OR label LIKE '" }

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)).to eq([])
      end

      it "handles a quote in the search term" do
        get "/phonics_levels/#{phonics_level.id}/word_parts", params: { search: "o'" }

        expect(response).to have_http_status(:ok)
      end

      it "stays within the requested level" do
        get "/phonics_levels/#{phonics_level.id}%20OR%201=1/word_parts", params: { search: "o" }

        expect(JSON.parse(response.body).map { |w| w["label"] }).to eq([ "dog" ])
      end

      it "matches % literally" do
        WordPart.create!(label: "50%", phonics_level: phonics_level, position: 3)

        get "/phonics_levels/#{phonics_level.id}/word_parts", params: { search: "%" }

        expect(JSON.parse(response.body).map { |w| w["label"] }).to eq([ "50%" ])
      end

      it "matches _ literally" do
        WordPart.create!(label: "a_b", phonics_level: phonics_level, position: 3)

        get "/phonics_levels/#{phonics_level.id}/word_parts", params: { search: "_" }

        expect(JSON.parse(response.body).map { |w| w["label"] }).to eq([ "a_b" ])
      end

      it "does not error on an array search param" do
        get "/phonics_levels/#{phonics_level.id}/word_parts?search[]=a"

        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "PATCH /word_parts/:id" do
    let!(:phonics_level) { PhonicsLevel.create!(level_number: 1) }
    let!(:word_part) { WordPart.create!(label: "cat", phonics_level: phonics_level, position: 1) }

    %w[ mastered needs_work ].each do |status|
      it "saves the #{status} status and returns the word part" do
        patch "/word_parts/#{word_part.id}", params: { word_part: { status: status } }, as: :json

        expect(response).to have_http_status(:ok)
        expect(word_part.reload.status).to eq(status)
        expect(JSON.parse(response.body)).to eq(JSON.parse(word_part.to_json))
      end
    end

    it "returns 422 for an unknown status" do
      patch "/word_parts/#{word_part.id}", params: { word_part: { status: "needs_practice" } }, as: :json

      expect(response).to have_http_status(:unprocessable_content)
      expect(JSON.parse(response.body)).to eq("errors" => { "status" => [ "is not included in the list" ] })
      expect(word_part.reload.status).to be_nil
    end

    it "returns 404 for an unknown id" do
      patch "/word_parts/0", params: { word_part: { status: "mastered" } }, as: :json

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to match("error" => a_string_starting_with("Couldn't find WordPart"))
    end

    it "returns 400 when word_part is missing" do
      patch "/word_parts/#{word_part.id}", as: :json

      expect(response).to have_http_status(:bad_request)
      expect(JSON.parse(response.body)).to eq("error" => "param is missing or the value is empty or invalid: word_part")
    end

    it "ignores an unpermitted label" do
      patch "/word_parts/#{word_part.id}", params: { word_part: { status: "mastered", label: "hacked" } }, as: :json

      expect(response).to have_http_status(:ok)
      expect(word_part.reload).to have_attributes(status: "mastered", label: "cat")
    end

    it "clears the status when given null" do
      word_part.update!(status: "mastered")

      patch "/word_parts/#{word_part.id}", params: { word_part: { status: nil } }, as: :json

      expect(response).to have_http_status(:ok)
      expect(word_part.reload.status).to be_nil
      expect(JSON.parse(response.body)["status"]).to be_nil
    end
  end
end
