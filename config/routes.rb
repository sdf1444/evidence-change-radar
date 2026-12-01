Rails.application.routes.draw do
  root "dashboard#index"
  resource :session, only: %i[new create destroy]
  resources :sources do
    resources :versions, controller: "source_versions", only: %i[new create show] do
      post :retry_analysis, on: :member
    end
  end
  resources :resources do
    post :retry_indexing, on: :member
  end
  resources :suggestions, only: %i[index show update]
  resources :audit_events, only: :index
  resources :users, only: %i[index new create edit update]

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
