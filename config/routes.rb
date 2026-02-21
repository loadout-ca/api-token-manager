ApiTokenManager::Engine.routes.draw do
  resources :api_tokens do
    member do
      post :regenerate
    end
  end
end
