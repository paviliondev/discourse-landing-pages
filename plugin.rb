# frozen_string_literal: true

# name: discourse-landing-pages
# about: Adds landing pages to Discourse
# version: 0.5.0
# authors: Angus McLeod, Pablo Cabido
# url: https://github.com/paviliondev/discourse-landing-pages

register_asset "stylesheets/landing-pages-admin.scss"
register_asset "stylesheets/landing-pages.scss"
register_asset "stylesheets/page/page.scss"

if respond_to?(:register_svg_icon)
  register_svg_icon "floppy-disk"
  register_svg_icon "code-branch"
  register_svg_icon "code-commit"
end

add_admin_route "admin.landing_pages.title", "discourse-landing-pages", use_new_show_route: true

extend_content_security_policy(script_src: ["https://ajax.googleapis.com"])

require_relative "lib/landing_pages/engine"

after_initialize do
  # Keep patch modules stable across reloads; prepended modules outlive their constants.
  %w[
    content_security_policy
    upload_validator
    upload_creator
    user_notifications
    user_email_job
  ].each { |extension| require_relative "extensions/#{extension}" }

  # Rails keeps this block across route redraws, so register it only at boot.
  Discourse::Application.routes.prepend do
    mount ::LandingPages::Engine, at: "landing"

    get "/admin/plugins/discourse-landing-pages/main" => "landing_pages/admin#show",
        :constraints => AdminConstraint.new
    get "/:path" => "landing_pages/landing#show", :constraints => LandingPageConstraint.new
    get "/:path/:param" => "landing_pages/landing#show", :constraints => LandingPageConstraint.new
  end

  add_to_class(:site, :landing_paths) { ::LandingPages.paths }
  add_to_serializer(:site, :landing_paths) { object.landing_paths }

  reloadable_patch do
    ::ContentSecurityPolicy::Extension.singleton_class.prepend ContentSecurityPolicyLandingPagesExtension
    ::Upload.attr_accessor :for_landing_page
    ::UploadValidator.prepend UploadValidatorLandingPagesExtension
    ::UploadCreator.prepend UploadCreatorLandingPagesExtension
    ::UserNotifications.prepend UserNotificationsLandingPagesExtension
    ::Jobs::UserEmail.prepend UserEmailJobLandingPagesExtension
  end

  reloadable_patch do
    if TopicQuery.valid_options.exclude?(:definitions_only)
      TopicQuery.add_custom_filter(:definitions_only) do |topics, query|
        if query.options[:category_id] && query.options[:definitions_only]
          topics =
            topics.where(
              "topics.id in (SELECT topic_id FROM categories WHERE categories.id in (?))",
              Category.subcategory_ids(query.options[:category_id]),
            )
        end

        topics
      end
    end

    if TopicQuery.valid_options.exclude?(:filter_categories)
      TopicQuery.add_custom_filter(:filter_categories) do |topics, query|
        if query.options[:filter_categories].present?
          topics = topics.where("topics.category_id not in (?)", query.options[:filter_categories])
        end

        topics
      end
    end
  end

  full_path = "#{Rails.root}/plugins/discourse-landing-pages/assets/stylesheets/page/page.scss"
  Stylesheet::Importer.plugin_assets["landing_page"] = {
    plugin_path: self.path,
    stylesheets: Set[full_path],
  }

  add_to_class(:category, :landing_page_id) do
    (LandingPages::Cache.new(LandingPages::CATEGORY_IDS_KEY).read || {}).transform_keys(&:to_i)[
      self.id
    ]
  end

  add_to_class(:topic, :landing_page_url) do
    return nil if !category

    if category.landing_page_id && page = LandingPages::Page.find(category.landing_page_id)
      page.path + "/#{slug}"
    else
      nil
    end
  end

  add_to_serializer(
    :topic_view,
    :landing_page_url,
    include_condition: -> { object.topic.landing_page_url.present? },
  ) { object.topic.landing_page_url }
end
