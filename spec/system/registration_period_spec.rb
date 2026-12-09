# frozen_string_literal: true

require "spec_helper"

describe "Registration period" do
  include_context "with a component"
  let(:manifest_name) { "meetings" }
  let(:user) { create(:user, :confirmed, organization:) }
  let!(:meeting) do
    create(:meeting, :published,
           component:,
           author: organization,
           registrations_enabled: true,
           available_slots: 10,
           reserved_slots: 0,
           registration_terms: { en: "The registration terms" },
           guest_registrations_enabled: true,
           registrations_start_at:,
           registrations_end_at:)
  end
  let(:registrations_start_at) { nil }
  let(:registrations_end_at) { nil }

  before { stub_geocoding_coordinates([meeting.latitude, meeting.longitude]) }

  def visit_meeting
    visit resource_locator(meeting).path
  end

  shared_examples "registrations are open" do
    it "shows the button to visitors and to users" do
      visit_meeting
      expect(page).to have_button_or_link("Register")

      login_as user, scope: :user
      visit_meeting
      expect(page).to have_button_or_link("Register")
    end
  end

  shared_examples "registrations are closed" do
    it "hides the button to visitors and to users" do
      visit_meeting
      expect(page).to have_no_link("Register")
      expect(page).to have_no_button("Register")

      login_as user, scope: :user
      visit_meeting
      expect(page).to have_no_link("Register")
      expect(page).to have_no_button("Register")
    end

    it "does not show the guest form" do
      visit Decidim::EngineRouter.main_proxy(component).new_meeting_guest_registration_path(meeting_id: meeting.id)

      expect(page).to have_content("Unregistered users cannot register to this meeting")
    end
  end

  context "without dates" do
    it_behaves_like "registrations are open"
  end

  context "when it is within the period" do
    let(:registrations_start_at) { 1.day.ago }
    let(:registrations_end_at) { 1.day.from_now }

    it_behaves_like "registrations are open"
  end

  context "when it is before the start" do
    let(:registrations_start_at) { 1.day.from_now }

    it_behaves_like "registrations are closed"
  end

  context "when it is after the end" do
    let(:registrations_end_at) { 1.day.ago }

    it_behaves_like "registrations are closed"
  end

  def have_button_or_link(text)
    have_css("a, button", text:)
  end
end
