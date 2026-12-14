# frozen_string_literal: true

require "spec_helper"

describe "Admin manages the registration form" do
  let(:manifest_name) { "meetings" }
  let!(:meeting) do
    create(:meeting, :published, component: current_component, registrations_enabled: true, registration_form_enabled: true,
                                 available_slots: 10, reserved_slots: 0, registration_terms: { en: "Terms" })
  end
  let(:routes) { Decidim::EngineRouter.admin_proxy(current_component) }

  include_context "when managing a component as an admin"

  describe "tabs" do
    it "replaces the questions button of the registrations page with the tabs" do
      visit routes.edit_meeting_registrations_path(meeting_id: meeting.id)

      expect(page).to have_no_link("Manage questions")
      click_on "Registration form"

      within ".main-tabs-menu" do
        expect(page).to have_css("li.is-active", text: "Main")
        click_on "Questions"
      end

      expect(page).to have_current_path(routes.edit_questions_meeting_registrations_form_path(meeting_id: meeting.id))
      expect(page).to have_css(".main-tabs-menu li.is-active", text: "Questions")
    end

    it "stays in the main tab after saving it" do
      visit routes.edit_meeting_registrations_form_path(meeting_id: meeting.id)

      fill_in_i18n(:questionnaire_title, "#questionnaire-title-tabs", en: "Registration form title")
      click_on "Save"

      expect(page).to have_admin_callout("Form successfully saved.")
      expect(page).to have_current_path(routes.edit_meeting_registrations_form_path(meeting_id: meeting.id))
      expect(translated(meeting.questionnaire.reload.title)).to eq("Registration form title")
    end

    it "stays in the questions tab after saving it" do
      visit routes.edit_questions_meeting_registrations_form_path(meeting_id: meeting.id)

      click_on "Add question"
      expect(page).to have_css(".questionnaire-question", count: 1)
      click_on "Expand all"
      within ".questionnaire-question .collapsible" do
        find("input[id$='_body_en']").fill_in(with: "Why do you come?")
      end
      click_on "Save"

      expect(page).to have_admin_callout("Form successfully saved.")
      expect(page).to have_current_path(routes.edit_questions_meeting_registrations_form_path(meeting_id: meeting.id))
      expect(meeting.questionnaire.questions.count).to eq(1)
    end
  end

  describe "title and description" do
    before do
      meeting.questionnaire.update!(title: { en: "" }, description: { en: "" })
      visit routes.edit_meeting_registrations_form_path(meeting_id: meeting.id)
    end

    it "shows the title and the description participants will see" do
      expect(find_field("questionnaire_title_en").value).to eq("Registration for \"#{translated(meeting.title)}\"")
      within("#questionnaire_description_en") { expect(page).to have_content("Date and time:") }
      expect(page).to have_content("if you change them in the meeting, review the description")
    end

    it "saves them as they are" do
      click_on "Save"

      expect(page).to have_admin_callout("Form successfully saved.")
      expect(translated(meeting.questionnaire.reload.title)).to eq("Registration for \"#{translated(meeting.title)}\"")
      expect(translated(meeting.questionnaire.description)).to include("Date and time:")
    end

    it "has no terms: the ones of the registrations settings are used" do
      expect(page).to have_no_css("#questionnaire-tos-tabs")
      expect(page).to have_content("The terms that participants accept are the \"Registration terms\"")
    end
  end

  describe "fixed fields of unregistered users" do
    def visit_questions
      visit routes.edit_questions_meeting_registrations_form_path(meeting_id: meeting.id)
    end

    context "when unregistered users can register" do
      before { meeting.update!(guest_registrations_enabled: true) }

      it "shows the name and email above the questions, without editing controls" do
        create(:questionnaire_question, questionnaire: meeting.questionnaire, body: { en: "Why do you come?" })
        visit_questions

        within "#guest-fixed-questions" do
          expect(page).to have_css("[data-guest-fixed-question='name']", text: "Name and surname*")
          expect(page).to have_css("[data-guest-fixed-question='email']", text: "Email*")
          expect(page).to have_no_button("Remove")
          expect(page).to have_no_css(".question--collapse")
          expect(page).to have_no_field
        end

        expect(page).to have_css(".questionnaire-question", text: "Why do you come?")
        question_follows = page.evaluate_script(<<~JS)
          document.getElementById("guest-fixed-questions").compareDocumentPosition(document.querySelector(".questionnaire-question")) & Node.DOCUMENT_POSITION_FOLLOWING
        JS
        expect(question_follows).to be_positive
      end

      it "does not count them as questions" do
        visit_questions

        expect(page).to have_css("#guest-fixed-questions")
        expect(page).to have_no_css(".questionnaire-question")
        expect(meeting.questionnaire.questions).to be_empty
      end
    end

    context "when unregistered users cannot register" do
      it "does not show them" do
        visit_questions

        expect(page).to have_no_css("#guest-fixed-questions")
      end
    end
  end

  describe "settings tab" do
    def visit_settings
      visit routes.edit_meeting_registrations_form_settings_path(meeting_id: meeting.id)
    end

    it "saves the registration period" do
      visit_settings
      expect(page).to have_css(".main-tabs-menu li.is-active", text: "Settings")

      fill_in_datepicker :meeting_registrations_start_at_date, with: "01/01/2030"
      fill_in_timepicker :meeting_registrations_start_at_time, with: "10:00"
      fill_in_datepicker :meeting_registrations_end_at_date, with: "10/01/2030"
      fill_in_timepicker :meeting_registrations_end_at_time, with: "20:00"
      click_on "Save"

      expect(page).to have_admin_callout("Registration form settings successfully saved.")
      expect(meeting.reload.registrations_start_at).to be_present
      expect(meeting.registrations_end_at).to be > meeting.registrations_start_at
    end

    it "does not accept an end before the start" do
      visit_settings

      fill_in_datepicker :meeting_registrations_start_at_date, with: "10/01/2030"
      fill_in_timepicker :meeting_registrations_start_at_time, with: "10:00"
      fill_in_datepicker :meeting_registrations_end_at_date, with: "01/01/2030"
      fill_in_timepicker :meeting_registrations_end_at_time, with: "10:00"
      click_on "Save"

      expect(page).to have_admin_callout("There was a problem saving the registration form settings.")
      expect(page).to have_content("must be after the start of the registrations")
      expect(meeting.reload.registrations_start_at).to be_nil
    end

    it "saves the announcement" do
      visit_settings

      fill_in_i18n_editor(:meeting_registration_form_announcement, "#meeting-registration_form_announcement-tabs", en: "Bring your own laptop")
      click_on "Save"

      expect(page).to have_admin_callout("Registration form settings successfully saved.")
      expect(translated(meeting.reload.registration_form_announcement)).to include("Bring your own laptop")
    end

    describe "registration data" do
      let!(:guest) { create(:guest_registration, meeting:) }
      let!(:registration) { create(:registration, meeting:) }

      it "deletes it after a confirmation" do
        visit_settings

        accept_confirm("Are you sure you want to delete the registration data of this meeting?") do
          within("#registration-data") { click_on "Delete registration data" }
        end

        expect(page).to have_admin_callout("The registration data has been deleted.")
        expect(meeting.registrations.reload).to eq([registration])
      end

      it "is in the admin log, next to the other actions on the meeting" do
        Decidim.traceability.update!(meeting, user, { address: "New address" })
        Decidim::MeetingsGuestRegistrations::Admin::DeleteRegistrationData.call(meeting, user)

        visit decidim_admin.logs_path
        expect(page).to have_content("deleted the registration data of the")
        expect(page).to have_content("updated the")
      end
    end
  end

  describe "responses tab" do
    let(:question) { create(:questionnaire_question, questionnaire: meeting.questionnaire, question_type: :short_response, body: { en: "Why do you come?" }) }
    let!(:guest) { create(:guest_registration, meeting:, name: "Ana Guest", email: "ana@example.org") }
    let!(:registration) { create(:registration, meeting:) }

    before do
      create(:response, questionnaire: meeting.questionnaire, question:, user: nil, session_token: guest.session_token, body: "To learn")
      create(:response, questionnaire: meeting.questionnaire, question:, user: registration.user, session_token: "user-token", body: "To share")
    end

    def visit_responses
      visit routes.meeting_registrations_form_responses_path(meeting_id: meeting.id)
    end

    it "lists the responses of registered and unregistered users" do
      visit_responses

      expect(page).to have_css(".main-tabs-menu li.is-active", text: "Responses")
      expect(page).to have_css(".main-tabs-menu .component-counter", text: "2")

      within "tr[data-session-token='#{guest.session_token}']" do
        expect(page).to have_content("Ana Guest")
        expect(page).to have_content("Unregistered")
      end

      within "tr[data-session-token='user-token']" do
        expect(page).to have_content(registration.user.name)
        expect(page).to have_content("Registered")
      end
    end

    it "shows the responses of a guest with their name and email" do
      visit_responses
      click_on "Ana Guest"

      expect(page).to have_content("ana@example.org")
      expect(page).to have_content("Unregistered")
      expect(page).to have_content("Why do you come?")
      expect(page).to have_content("To learn")
      expect(page).to have_no_content("To share")
    end

    it "is empty after deleting the registration data" do
      Decidim::MeetingsGuestRegistrations::Admin::DeleteRegistrationData.call(meeting, user)
      visit_responses

      expect(page).to have_content("Nobody has responded the registration form yet.")
      expect(page).to have_css(".main-tabs-menu .component-counter", text: "0")
    end

    it "does not show the responses of a cancelled registration" do
      Decidim::MeetingsGuestRegistrations::CancelGuestRegistration.call(guest)
      visit_responses

      expect(page).to have_no_content("Ana Guest")
      expect(page).to have_content(registration.user.name)
    end
  end
end
