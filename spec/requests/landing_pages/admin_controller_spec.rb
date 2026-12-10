# frozen_string_literal: true

RSpec.describe LandingPages::AdminController do
  fab!(:admin)

  describe "#show" do
    it "renders the admin shell on direct navigation" do
      sign_in(admin)

      get "/admin/plugins/discourse-landing-pages/main"

      expect(response.status).to eq(200)
      expect(response.parsed_body.at("#main-outlet")).to be_present
    end
  end

  it "serves the page list on the mounted engine route" do
    sign_in(admin)
    page = LandingPages::Page.create(name: "Example", path: "landing-example", body: "Example")

    get "/landing/page.json"

    expect(response.status).to eq(200)
    expect(response.parsed_body["pages"].pluck("id")).to include(page.id)
  end
end
