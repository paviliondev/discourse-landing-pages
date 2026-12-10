# frozen_string_literal: true

describe LandingPages::LandingController do
  fab!(:admin_user, :admin)

  before do
    LandingPages::Page.create({ name: "Public", path: "public", body: "body" })
    LandingPages::Page.create({ name: "Private", path: "private", group_ids: [1], body: "body" })
  end

  after do
    LandingPages::Page.find_by(:path, "public").destroy
    LandingPages::Page.find_by(:path, "private").destroy
  end

  it "shows a public page" do
    get "/public"
    expect(response.status).to eq(200)
  end

  it "shows a private page if its group restrictions are met" do
    sign_in(admin_user)
    get "/private"
    expect(response.status).to eq(200)
  end

  it "forbids access to a private page if its group restrictions are not met" do
    get "/private"
    expect(response.status).to eq(403)
  end

  it "sends back a json representation of the page" do
    get "/public.json"
    expect(response.status).to eq(200)
    expect(response.parsed_body["page"]["body"]).to eq("body")
  end

  it "lets core routes handle paths without a landing page" do
    get "/about.json"

    expect(response.status).to eq(200)
    expect(response.parsed_body).to have_key("about")
  end

  it "preserves landing routes across repeated route redraws" do
    parent = LandingPages::Page.find_by(:path, "public")
    child = LandingPages::Page.create(name: "Child", parent_id: parent.id, body: "child body")

    2.times { Rails.application.reload_routes! }

    landing_routes =
      Rails.application.routes.routes.select do |route|
        route.defaults[:controller] == "landing_pages/landing" && route.defaults[:action] == "show"
      end
    expect(landing_routes.size).to eq(2)

    get "/public/child"
    expect(response.status).to eq(200)
    expect(response.parsed_body.at("body").content.strip).to eq(child.body)

    get "/about.json"
    expect(response.status).to eq(200)
    expect(response.parsed_body).to have_key("about")

    sign_in(admin_user)
    get "/landing/page.json"
    expect(response.status).to eq(200)
    expect(response.parsed_body["pages"].pluck("id")).to include(child.id)
  end

  it "shows the normal page if the user agent is a bot even if redirect to Home Page TC is set" do
    SiteSetting.landing_redirect_to_homepages = true
    get "/public", headers: { "HTTP_USER_AGENT" => "Googlebot" }
    expect(response.status).to eq(200)
    expect(response.parsed_body.at("body").content.strip).to eq("body")
  end

  it "shows the normal page if redirect to Home Page TC is set to false" do
    SiteSetting.landing_redirect_to_homepages = false
    get "/public"
    expect(response.status).to eq(200)
    expect(response.parsed_body.at("body").content.strip).to eq("body")
  end
end
