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
end
