Rails.application.routes.draw do
  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # First, so it answers on any host, including the IP address Northflank's health checks use.
  get "up" => "rails/health#show", as: :rails_health_check

  # Profiles, on their own host (see ProfileHost). Nothing from the app answers here.
  constraints(ProfileHost::Preview) do
    post "/", to: "profile_previews#create", as: :profile_preview
    get "/theme.css", to: "themes#show"
    get "/avatars/:username", to: "avatars#show"
  end

  constraints(ProfileHost) do
    get "/", to: "public_profiles#show", as: :profile_page
    get "/theme.css", to: "themes#show", as: :profile_theme
    # Profile pictures are served from the profile hosts, so the profile's CSP
    # can keep saying img-src 'self'.
    get "/avatars/:username", to: "avatars#show", as: :avatar
    # Competition entries: how the profile looked when it was entered.
    get "/entries/:slug", to: "competition_entries#show", as: :competition_entry_page
    get "/entries/:slug/picture", to: "competition_entries#picture"
  end

  # The app, on every other host.
  constraints(->(request) { !ProfileHost.matches?(request) }) do
    root "home#index"

    resource :session
    resources :passwords, param: :token
    resource :registration, only: %i[ new create ]

    # Before the doors open (see Signups): the waitlist.
    resource :waitlist, only: :create
    get "waitlist/confirm/:token", to: "waitlists#confirm", as: :confirm_waitlist
    get "waitlist/leave/:token", to: "waitlists#show", as: :leave_waitlist
    post "waitlist/leave/:token", to: "waitlists#destroy"
    get "privacy", to: "pages#privacy"

    # Bulletins: short posts to all your friends.
    resources :bulletins, only: %i[ create destroy ] do
      member { post :report }
    end
    resource :profile, only: %i[ edit update ] do
      resource :avatar, only: %i[ create destroy ], module: :profiles
    end

    # Friends: requests are sent, accepted and declined here, on the app, never on a profile host.
    resources :friends, only: %i[ index destroy ], param: :username
    resources :friend_requests, only: %i[ new create destroy ] do
      member do
        post :accept
        post :decline
      end
    end

    # Upvotes: given here, on the app, never on a profile host (like friend requests).
    resources :upvotes, only: %i[ new create destroy ], param: :username

    # Themed competitions: entering happens here, and voting (a pick each) too.
    resources :competitions, only: %i[ index show ], param: :slug do
      member do
        post :enter
        delete :withdraw
      end
    end
    resources :competition_votes, only: %i[ new create ]

    # Reporting a profile, and moderating (see ModerationCase).
    resources :reports, only: %i[ new create ]
    resources :appeals, only: :create
    namespace :moderation do
      root "cases#index"
      resources :announcements, only: %i[ index new create edit update ]
      resources :waitlist, only: :index
      resources :competitions, only: %i[ index new create edit update ], param: :slug do
        member { post "entries/:entry_id/disqualify", action: :disqualify, as: :disqualify }
      end
      # Profiles whose upvotes look odd (see Ranking).
      resources :votes, only: :index, param: :username do
        member { post :clear }
      end
      resources :cases, only: [] do
        member do
          post :decision
          get :picture
        end
      end
    end

    # Profiles used to live here. Send old links to their new home.
    get "u/:username", to: redirect { |params, request| ProfileHost.url(params[:username].downcase, request) }

    # Redirect to localhost from 127.0.0.1 to use same IP address with Vite server.
    # Only in development: Northflank's health checks call 127.0.0.1 too.
    if Rails.env.development?
      constraints(host: "127.0.0.1") do
        get "(*path)", to: redirect { |params, req| "#{req.protocol}localhost:#{req.port}/#{params[:path]}" }
      end
    end
  end
end
