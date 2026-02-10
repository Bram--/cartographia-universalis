Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :admin do
    root "dashboard#index"
    get "login", to: "sessions#new"
    post "login", to: "sessions#create"
    delete "logout", to: "sessions#destroy"

    resources :provinces
    resources :areas
    resources :trade_nodes
    resources :realms
    resources :religions
    resources :eras
  end
end
