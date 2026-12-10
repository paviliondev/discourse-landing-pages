# frozen_string_literal: true

module ::LandingPages
  class Engine < ::Rails::Engine
    engine_name "landing_pages"
    isolate_namespace LandingPages
    config.eager_load_paths << root.join("lib")
  end

  PLUGIN_NAME = "discourse-landing-pages"
  PLUGIN_NAMESPACE = "landing_pages"
  PATHS_KEY = "paths"
  CATEGORY_IDS_KEY = "category_ids"

  def self.paths
    LandingPages::Cache.wrap(PATHS_KEY) { LandingPages::Page.all.map(&:path) }
  end
end
