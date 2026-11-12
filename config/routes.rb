# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  get "login", to: "sessions#new", as: :login
  match "auth/google_oauth2/callback", to: "sessions#create", via: [ :get, :post ]
  get "auth/failure", to: "sessions#failure"
  delete "logout", to: "sessions#destroy", as: :logout

  post "translate", to: "translations#create", as: :translate
  get "help", to: "help#show", as: :help

  get "access_requests/status", to: "access_requests#status", as: :access_request_status
  post "access_requests/reapply", to: "access_requests#reapply", as: :reapply_access_request
  resources :access_requests, only: [ :index, :new, :create ] do
    member do
      patch :approve
      patch :reject
    end
  end

  resources :users, only: [ :index, :update ] do
    member do
      patch :deactivate
      patch :reactivate
    end
  end

  resource :my_profile, only: [ :show, :create ]

  resources :alumni, only: [ :index, :show, :new, :create, :edit, :update, :destroy ] do
    collection do
      get :deleted
      get :export
    end
    member do
      patch :restore
      patch :link_member
    end
  end
  root "alumni#index"
end
