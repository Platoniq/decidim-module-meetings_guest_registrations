# frozen_string_literal: true

require "spec_helper"

describe "Registration form announcement" do
  include_context "with a component"
  let(:manifest_name) { "meetings" }
  let(:user) { create(:user, :confirmed, organization:) }
  let(:announcement) { { en: "<p>Bring your own laptop</p>" } }
  let!(:meeting) do
    create(:meeting, :published,
           component:,
           author: organization,
           registrations_enabled: true,
           registration_form_enabled: true,
           available_slots: 10,
           reserved_slots: 0,
           registration_terms: { en: "The registration terms" },
           guest_registrations_enabled: true,
           registration_form_announcement: announcement)
  end
  let(:router) { Decidim::EngineRouter.main_proxy(component) }

  before do
    create(:questionnaire_question, questionnaire: meeting.questionnaire, question_type: :short_response, body: { en: "Why do you come?" })
  end

  it "is shown above the form of unregistered users" do
    visit router.new_meeting_guest_registration_path(meeting_id: meeting.id)

    expect(page).to have_css("#registration-form-announcement", text: "Bring your own laptop")
  end

  it "is shown above the form of registered users" do
    login_as user, scope: :user
    visit router.join_meeting_registration_path(meeting_id: meeting.id)

    expect(page).to have_content("Why do you come?")
    expect(page).to have_css("#registration-form-announcement", text: "Bring your own laptop")
  end

  context "without an announcement" do
    let(:announcement) { { en: "" } }

    it "shows nothing" do
      visit router.new_meeting_guest_registration_path(meeting_id: meeting.id)

      expect(page).to have_content("Register to the meeting")
      expect(page).to have_no_css("#registration-form-announcement")
    end
  end
end
