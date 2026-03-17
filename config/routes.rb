Rails.application.routes.draw do
  devise_for :users

  root "dashboard#index"

  resources :customers
  resources :invoices, only: [:index]

  resource :billing, only: [:show], controller: "billing" do
    post :run_daily
    post :retry_failed
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
