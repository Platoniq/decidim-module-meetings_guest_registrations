# frozen_string_literal: true

require "spec_helper"

describe "Admin manages guest registrations" do
  let(:manifest_name) { "meetings" }
  let!(:meeting) do
    create(:meeting, :published, component: current_component, registrations_enabled: true, available_slots: 10, reserved_slots: 0,
                                 registration_terms: { en: "Terms" })
  end

  include_context "when managing a component as an admin"

  def edit_registrations_path
    Decidim::EngineRouter.admin_proxy(current_component).edit_meeting_registrations_path(meeting_id: meeting.id)
  end

  it "enables guest registrations" do
    visit edit_registrations_path

    check "Allow unregistered users to register to the meeting"
    click_on "Save"

    expect(page).to have_admin_callout("Meeting registrations settings successfully saved")
    expect(meeting.reload.guest_registrations_enabled).to be(true)
  end

  it "shows the option right after opening the registrations" do
    visit edit_registrations_path

    names = page.all(".card-section input[type='checkbox']").map { |input| input[:name] }.first(3)
    expect(names).to eq(%w(meeting[registrations_enabled] meeting[guest_registrations_enabled] meeting[registration_form_enabled]))
  end

  it "does not add a data protection field: the registration terms are used" do
    visit edit_registrations_path

    expect(page).to have_no_css("#meeting-guest_registrations_privacy_text-tabs")
    expect(page).to have_css("#meeting-registration_terms-tabs")
  end

  context "when joining requires a verification" do
    before do
      current_component.update!(permissions: { "join" => { "authorization_handlers" => { "dummy_authorization_handler" => {} } } })
    end

    it "cannot enable guest registrations" do
      visit edit_registrations_path

      check "Allow unregistered users to register to the meeting"
      click_on "Save"

      expect(page).to have_content("requires a verification")
      expect(meeting.reload.guest_registrations_enabled).to be(false)
    end
  end

  context "when the option is enabled but a verification was added later" do
    before do
      meeting.update!(guest_registrations_enabled: true)
      current_component.update!(permissions: { "join" => { "authorization_handlers" => { "dummy_authorization_handler" => {} } } })
    end

    it "warns the admin" do
      visit edit_registrations_path

      expect(page).to have_content("Registrations of unregistered users are enabled, but they are not working")
    end
  end

  context "with guests registered" do
    let!(:guest) { create(:guest_registration, meeting:, name: "Ana Guest", email: "ana@example.org") }
    let!(:user_registration) { create(:registration, meeting:) }

    def attendees_path
      Decidim::EngineRouter.admin_proxy(current_component).meeting_registrations_attendees_path(meeting_id: meeting.id)
    end

    it "lists guests and users" do
      visit attendees_path

      headers = page.all("#meeting-invites thead th").map(&:text)
      expect(headers).not_to include("Phone")
      expect(headers.index("Type")).to eq(headers.index("Email") + 1)
      expect(page.all("#meeting-invites tbody tr").size).to eq(2)

      within "tr[data-id='#{guest.registration.id}']" do
        expect(page).to have_content("Ana Guest")
        expect(page).to have_content("ana@example.org")
        expect(page).to have_content("Unregistered")
      end

      within "tr[data-id='#{user_registration.id}']" do
        expect(page).to have_content(user_registration.user.name)
        expect(page).to have_content("Registered")
      end
    end

    it "marks a guest as attendee" do
      visit attendees_path

      within "tr[data-id='#{guest.registration.id}']" do
        find("button[data-controller='dropdown']").click
        click_on "Mark as attendee"
      end

      expect(page).to have_admin_callout("Registration marked as attended successfully.")
      expect(guest.registration.reload).to be_validated
    end

    it "exports the registrations", driver: :rack_test do
      visit Decidim::EngineRouter.admin_proxy(current_component).export_meeting_registrations_path(meeting_id: meeting.id, format: "CSV")

      expect(page.response_headers["Content-Type"]).to eq("text/csv")
      expect(page.body).to include("ana@example.org")
      expect(page.body).to include(user_registration.user.email)
    end
  end
end
