Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  # config/routes.rb — add these lines

  root "map#index"
  get "map",      to: "map#index", as: :map_index
  get "map/data", to: "map#data",  as: :map_data
  resources :problem_reports, only: [:create]

  namespace :admin do
    root "dashboard#index"

    get "login", to: "sessions#new"
    post "login", to: "sessions#create"
    delete "logout", to: "sessions#destroy"

    resources :areas
    resources :eras
    resources :problem_reports, only: [:index, :update]
    resources :provinces
    resources :realms
    resources :religions
    resources :seas
    resources :trade_nodes
  end
end
