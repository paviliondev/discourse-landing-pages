# frozen_string_literal: true

require "open3"

RSpec.describe "Landing Pages development reload" do
  it "preserves landing-page upload validation after reloading core classes" do
    # The test environment does not reload classes, so use a separate Rails process.
    script = <<~RUBY
      upload = Struct.new(:for_landing_page, :user, :for_theme, :for_export, :errors)
      validator_class = UploadValidator

      Rails.application.reloader.reload!

      abort "UploadValidator did not reload" if UploadValidator.equal?(validator_class)

      validator = UploadValidator.new
      landing_asset = upload.new(true, nil, false, false, ActiveModel::Errors.new(nil))
      forum_attachment = upload.new(false, nil, false, false, ActiveModel::Errors.new(nil))

      abort "Landing page JSON upload was rejected after reload" unless validator.is_authorized?(landing_asset, "json")
      abort "Ordinary JSON upload was allowed after reload" if validator.is_authorized?(forum_attachment, "json")
    RUBY

    output, status =
      Open3.capture2e(
        {
          "RAILS_ENV" => "development",
          "LOAD_PLUGINS" => "discourse-landing-pages",
          "SKIP_DB_AND_REDIS" => "1",
        },
        "bin/rails",
        "runner",
        script,
        chdir: Rails.root.to_s,
      )

    expect(status).to be_success, output
  end
end
