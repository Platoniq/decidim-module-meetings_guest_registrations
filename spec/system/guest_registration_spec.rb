# frozen_string_literal: true

require "spec_helper"

describe "Guest registration" do
  include_context "with a component"
  let(:manifest_name) { "meetings" }

  let(:available_slots) { 10 }
  let(:registration_form_enabled) { false }
  let!(:meeting) do
    create(:meeting, :published,
           component:,
           author: organization,
           registrations_enabled: true,
           registration_form_enabled:,
           available_slots:,
           reserved_slots: 0,
           registration_terms: { en: "The registration terms" },
           guest_registrations_enabled: true)
  end

  def visit_meeting
    visit resource_locator(meeting).path
  end

  def fill_in_guest_form(email: "ana@example.org")
    fill_in "Name and surname", with: "Ana Guest"
    fill_in "Email", with: email
    check "I have read and understood the privacy policy and I accept the processing of my data."
  end

  before do
    stub_geocoding_coordinates([meeting.latitude, meeting.longitude])
  end

  it "registers, receives the e-mail and cancels with the link" do
    visit_meeting
    click_on "Register"

    expect(page).to have_content("Name and surname")
    expect(page).to have_css(".guest-registration-form__terms input[type=checkbox]", count: 1)
    expect(page).to have_css(".guest-registration-form__terms label + .editor-content", text: "The registration terms")

    fill_in_guest_form
    perform_enqueued_jobs do
      click_on "Register"
      expect(page).to have_content("Your registration has been confirmed")
    end

    expect(meeting.registrations.guests.count).to eq(1)

    email = last_email
    expect(email.to).to eq(["ana@example.org"])
    cancel_link = email.html_part ? email.html_part.body.decoded[/href="([^"]+cancel[^"]+)"/, 1] : email.body.decoded[/href="([^"]+cancel[^"]+)"/, 1]
    expect(cancel_link).to be_present

    visit CGI.unescapeHTML(cancel_link).sub(%r{\Ahttps?://[^/]+}, "")
    expect(page).to have_content("Do you want to cancel your registration")

    perform_enqueued_jobs do
      click_on "Cancel my registration"
      expect(page).to have_content("Your registration has been cancelled")
    end

    expect(meeting.registrations.count).to eq(0)
    expect(last_email.subject).to include("Registration cancelled")
  end

  it "shows the form errors" do
    visit Decidim::EngineRouter.main_proxy(component).new_meeting_guest_registration_path(meeting_id: meeting.id)

    fill_in_guest_form(email: "wrong")
    click_on "Register"

    expect(page).to have_content("There was a problem with your registration")
    expect(meeting.registrations.count).to eq(0)
  end

  it "does not register the same email twice, nor reveal it" do
    create(:guest_registration, meeting:, email: "ana@example.org")

    visit Decidim::EngineRouter.main_proxy(component).new_meeting_guest_registration_path(meeting_id: meeting.id)
    fill_in_guest_form
    perform_enqueued_jobs do
      click_on "Register"
      expect(page).to have_content("Your registration has been confirmed")
    end

    expect(meeting.registrations.count).to eq(1)
    expect(last_email.to).to eq(["ana@example.org"])
    expect(last_email.subject).to include("You were already registered")
  end

  it "does not cancel once the meeting has started" do
    guest = create(:guest_registration, meeting:)
    meeting.update!(start_time: 1.hour.ago, end_time: 1.hour.from_now)

    visit Decidim::EngineRouter.main_proxy(component).cancel_meeting_guest_registration_path(meeting_id: meeting.id, token: guest.cancellation_token)

    expect(page).to have_content("This registration can no longer be cancelled")
    expect(page).to have_current_path(resource_locator(meeting).path)
    expect(meeting.registrations.count).to eq(1)
  end

  it "goes back to the meeting, not to the login, when guests are not allowed" do
    meeting.update!(guest_registrations_enabled: false)

    visit Decidim::EngineRouter.main_proxy(component).new_meeting_guest_registration_path(meeting_id: meeting.id)

    expect(page).to have_content("Unregistered users cannot register to this meeting")
    expect(page).to have_current_path(resource_locator(meeting).path)
  end

  it "rejects an invalid cancellation token" do
    visit Decidim::EngineRouter.main_proxy(component).cancel_meeting_guest_registration_path(meeting_id: meeting.id, token: "invalid")

    expect(page).to have_content("This cancellation link is not valid")
  end

  context "when the meeting has a registration form" do
    let(:registration_form_enabled) { true }
    let!(:question) { create(:questionnaire_question, questionnaire: meeting.questionnaire, question_type: :short_response, body: { en: "Why do you come?" }) }

    it "responds the questions in the same page" do
      visit Decidim::EngineRouter.main_proxy(component).new_meeting_guest_registration_path(meeting_id: meeting.id)

      expect(page).to have_content("Why do you come?")
      fill_in question.body["en"], with: "To learn"
      fill_in_guest_form
      click_on "Register"

      expect(page).to have_content("Your registration has been confirmed")
      expect(meeting.questionnaire.responses.last.body).to eq("To learn")
    end
  end

  context "when the registration form has a mandatory single option question" do
    let(:registration_form_enabled) { true }
    let!(:question) { create(:questionnaire_question, questionnaire: meeting.questionnaire, question_type: :single_option, mandatory: true, body: { en: "Will you come with a companion?" }) }
    let!(:yes_option) { create(:response_option, question:, body: { en: "Yes" }) }
    let!(:no_option) { create(:response_option, question:, body: { en: "No" }) }

    it "saves the chosen option" do
      visit Decidim::EngineRouter.main_proxy(component).new_meeting_guest_registration_path(meeting_id: meeting.id)

      choose "No"
      fill_in_guest_form
      click_on "Register"

      expect(page).to have_content("Your registration has been confirmed")
      expect(meeting.questionnaire.responses.last.choices.map(&:response_option)).to eq([no_option])
    end
  end

  context "when there are no slots left" do
    let(:available_slots) { 1 }

    before do
      create(:guest_registration, meeting:)
      allow(Decidim::Meetings).to receive(:waiting_list_enabled).and_return(true)
    end

    it "joins the waiting list" do
      visit_meeting
      click_on "Join waitlist"

      expect(page).to have_content("There are no places left")
      fill_in_guest_form
      click_on "Join the waiting list"

      expect(page).to have_content("You have been added to the waiting list")
      expect(meeting.registrations.waiting_list.count).to eq(1)
    end
  end

  context "when the user is signed in" do
    let(:user) { create(:user, :confirmed, organization:) }

    before { login_as user, scope: :user }

    it "keeps the regular flow, accepting the terms" do
      visit_meeting
      click_on "Register"

      within "#meeting-registration-confirm-#{meeting.id}" do
        expect(page).to have_content("The registration terms")
        check "By participating you accept its Terms of Service"
        click_on "Confirm"
      end

      expect(page).to have_content("You have joined the meeting successfully")
      expect(meeting.registrations.last.user).to eq(user)
    end

    it "does not register without accepting the terms" do
      visit_meeting
      click_on "Register"

      within "#meeting-registration-confirm-#{meeting.id}" do
        click_on "Confirm"
        expect(page).to have_field("By participating you accept its Terms of Service", checked: false)
      end

      expect(meeting.registrations.count).to eq(0)
    end

    it "is redirected from the guest form" do
      visit Decidim::EngineRouter.main_proxy(component).new_meeting_guest_registration_path(meeting_id: meeting.id)

      expect(page).to have_current_path(resource_locator(meeting).path)
    end
  end

  context "when guest registrations are disabled" do
    before { meeting.update!(guest_registrations_enabled: false) }

    it "opens the login modal" do
      visit_meeting
      click_on "Register"

      expect(page).to have_css("#loginModal", visible: :visible)
    end
  end

  context "when there are guests registered" do
    let!(:guest) { create(:guest_registration, meeting:, name: "Secret Guest") }

    before { component.update!(settings: { registration_code_enabled: true }) }

    it "does not show them in the meeting page, nor their code to visitors" do
      visit_meeting

      expect(page).to have_no_content("Secret Guest")
      expect(page).to have_no_content(guest.registration.code)
    end
  end
end
