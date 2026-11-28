Rails.application.routes.draw do
  # Profiles, on their own host (see ProfileHost). Nothing from the app answers here.
  constraints(ProfileHost::Preview) do
    post "/", to: "profile_previews#create", as: :profile_preview
    get "/theme.css", to: "themes#show"
  end

  constraints(ProfileHost) do
    get "/", to: "public_profiles#show", as: :profile_page
    get "/theme.css", to: "themes#show", as: :profile_theme
  end

  # The app, on every other host.
  constraints(->(request) { !ProfileHost.matches?(request) }) do
    root "home#index"

    resource :session
    resources :passwords, param: :token
    resource :registration, only: %i[ new create ]
    resource :profile, only: %i[ edit update ]

    # Friends: requests are sent, accepted and declined here, on the app, never on a profile host.
    resources :friends, only: %i[ index destroy ], param: :username
    resources :friend_requests, only: %i[ new create destroy ] do
      member do
        post :accept
        post :decline
      end
    end

    # Profiles used to live here. Send old links to their new home.
    get "u/:username", to: redirect { |params, request| ProfileHost.url(params[:username].downcase, request) }

    # Redirect to localhost from 127.0.0.1 to use same IP address with Vite server
    constraints(host: "127.0.0.1") do
      get "(*path)", to: redirect { |params, req| "#{req.protocol}localhost:#{req.port}/#{params[:path]}" }
    end
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check
end
