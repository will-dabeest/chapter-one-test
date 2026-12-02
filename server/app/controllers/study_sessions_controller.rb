class StudySessionsController < ApplicationController
  def create
    study_session = PhonicsLevel.find(params[:phonics_level_id]).study_sessions.create!

    render json: study_session.summary, status: :created
  end

  def show
    render json: StudySession.find(params[:id]).summary
  end

  def finish
    study_session = StudySession.find(params[:id])
    study_session.finish!

    render json: study_session.summary
  end
end
