# frozen_string_literal: true

require "spec_helper"

describe "Registration form without questions" do
  include_context "with a component"
  let(:manifest_name) { "meetings" }
  let(:user) { create(:user, :confirmed, organization:) }
  let!(:meeting) do
    create(:meeting, :published,
           component:,
           author: organization,
           registrations_enabled: true,
           registration_form_enabled: true,
           available_slots: 10,
           reserved_slots: 0,
           registration_terms: { en: "The registration terms" },
           guest_registrations_enabled: true)
  end
  let(:router) { Decidim::EngineRouter.main_proxy(component) }

  before do
    stub_geocoding_coordinates([meeting.latitude, meeting.longitude])
    meeting.questionnaire.update!(tos: { en: "<p>The terms of the form</p>" })
    login_as user, scope: :user
    visit router.join_meeting_registration_path(meeting_id: meeting.id)
  end

  it "asks registered users to show their attendance and to accept the terms" do
    expect(page).to have_no_content("No questions configured for this form yet.")
    expect(page).to have_field("public_participation")
    expect(page).to have_field("questionnaire_tos_agreement")
    expect(page).to have_content("The registration terms")
    expect(page).to have_no_content("The terms of the form")
  end

  it "registers them and tells them so" do
    check "public_participation"
    check "questionnaire_tos_agreement"
    accept_confirm { click_on "Submit" }

    expect(page).to have_content("You have joined the meeting successfully.")
    registration = meeting.registrations.find_by(user:)
    expect(registration).to be_present
    expect(registration.public_participation).to be(true)
  end

  it "does not register them without accepting the terms" do
    accept_confirm { click_on "Submit" }

    expect(page).to have_field("questionnaire_tos_agreement")
    expect(meeting.registrations.where(user:)).to be_empty
  end
end
