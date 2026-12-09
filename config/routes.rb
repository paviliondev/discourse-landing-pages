# frozen_string_literal: true
LandingPages::Engine.routes.draw do
  resources :page, constraints: AdminConstraint.new do
    member { get "export" => "page#export" }
    collection { post "upload" => "page#upload" }
  end

  resource :remote, constraints: AdminConstraint.new do
    collection do
      get "pages" => "remotes#import"
      post "test" => "remotes#test"
      get "commits-behind" => "remotes#commits_behind"
    end
  end

  resource :global, constraints: AdminConstraint.new

  post "contact" => "landing#contact"
  post "subscription" => "landing#subscription"
  get "topic-list" => "landing#topic_list"
end
