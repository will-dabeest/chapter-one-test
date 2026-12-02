class StudySessionReviewsController < ApplicationController
  def create
    study_session = StudySession.find(params[:study_session_id])
    review_params = params.expect(review: [ :word_part_id, :result ])
    review = study_session.record_review!(word_part: WordPart.find_by(id: review_params[:word_part_id]), result: review_params[:result])

    render json: study_session.summary, status: review.previously_new_record? ? :created : :ok
  end
end
