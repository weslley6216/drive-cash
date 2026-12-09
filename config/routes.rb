Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token
  resources :registrations, only: %i[new create]
  get '/account', to: 'account#show', as: :account
  resource :profile, only: %i[edit update]
  resource :reauthentication, only: %i[new create]
  resource :help, only: :show, controller: 'help'
  resource :plan, only: %i[show update], controller: 'plans'
  get '/coming_soon', to: 'application#coming_soon', as: :coming_soon
  resource :notification_preferences, only: %i[edit update]
  resource :push_subscription, only: %i[create destroy]
  resources :notifications, only: %i[index destroy] do
    collection do
      patch :read_all
      delete :clear
    end
    member { match :open, via: %i[get patch] }
  end
  resources :weekly_summaries, only: :show, param: :week_start
  get '/auth/:provider/callback', to: 'sessions#oauth_callback'
  get '/auth/failure', to: 'sessions#oauth_failure'
  root 'dashboard#index'

  get 'dashboard/earnings_detail', to: 'dashboard#earnings_detail', as: :dashboard_earnings_detail
  get 'dashboard/expenses_detail', to: 'dashboard#expenses_detail', as: :dashboard_expenses_detail

  resources :expenses, only: %i[show edit update destroy]
  resources :earnings, only: %i[show edit update destroy]

  get '/records/new', to: 'records#new', as: :new_record
  post '/records', to: 'records#create', as: :records

  scope '/chat', module: nil, as: :chat do
    root to: 'chat#index'
    post 'message', to: 'chat#message', as: :message
    post 'transcription', to: 'chat#transcribe', as: :transcription
    post 'confirm', to: 'chat#confirm', as: :confirm
    post 'cancel', to: 'chat#cancel_preview', as: :cancel_preview
    delete 'clear', to: 'chat#clear', as: :clear
  end

  resource :analysis, only: :show, controller: 'analysis'
  get '/history', to: 'history#index', as: :history
  resources :goals, only: %i[index new create edit update destroy] do
    resources :outcomes, only: :show, param: :period_start, module: :goals
  end
  resources :exports, only: %i[index create show] do
    collection { get :preview }
    member do
      get :row
      post :retry
    end
  end
  resource :vehicle, only: %i[show edit update] do
    resource :odometer_reading, only: :create, module: :vehicles do
      resources :events, only: :create, module: :odometer_readings
    end
  end
  resources :maintenances, only: %i[new create edit update destroy] do
    resource :mark_done, only: %i[new update destroy], module: :maintenances
  end
  resources :refuelings, only: %i[index new create show edit update destroy]

  post '/backups', to: 'backups#create', as: :backups

  get 'manifest' => 'rails/pwa#manifest', as: :pwa_manifest
  get 'service-worker' => 'rails/pwa#service_worker', as: :pwa_service_worker, defaults: { format: :js }

  get 'up' => 'rails/health#show', as: :rails_health_check
end
