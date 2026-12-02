Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html
  resources :phonics_levels, only: [ :index ] do
    resources :word_parts, only: [ :index, :update ], shallow: true
    resources :study_sessions, only: [ :index, :create, :show ], shallow: true do
      member { patch :finish }
      resources :reviews, only: [ :create ], controller: "study_session_reviews"
    end
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Defines the root path route ("/")
  # root "posts#index"
end
