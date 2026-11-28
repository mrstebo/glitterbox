Rails.application.routes.draw do
  root "home#index"

  resource :session
  resources :passwords, param: :token
  resource :registration, only: %i[ new create ]
  resource :profile, only: %i[ edit update ] do
    # Renders About me the same way the public page does, so the editor preview
    # matches it without the Vue side ever handling raw user HTML.
    post :preview, on: :collection
  end

  # Public profiles. These move to their own origin later in the series.
  get "u/:username", to: "public_profiles#show", as: :public_profile

  # Redirect to localhost from 127.0.0.1 to use same IP address with Vite server
  constraints(host: "127.0.0.1") do
    get "(*path)", to: redirect { |params, req| "#{req.protocol}localhost:#{req.port}/#{params[:path]}" }
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check
end
