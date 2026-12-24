Rails.application.routes.draw do
  root "home#show"

  get "signup", to: "users#new"
  post "signup", to: "users#create"
  get "login", to: "sessions#new"
  post "login", to: "sessions#create"
  delete "logout", to: "sessions#destroy"

  get "locations/map", to: "maps#show", as: :map
  resources :locations, only: %i[index create destroy]

  get "up", to: "rails/health#show", as: :rails_health_check

  # Rails sends failed requests here. See exceptions_app in config/application.rb.
  match ":status", to: "errors#show", constraints: { status: /[45]\d\d/ }, via: :all
end
