# frozen_string_literal: true

require "spec_helper"

describe "Registration form heading" do
  include_context "with a component"
  let(:manifest_name) { "meetings" }
  let(:user) { create(:user, :confirmed, organization:) }
  let!(:meeting) do
    create(:meeting, :published,
           component:,
           author: organization,
           title: { en: "Neighbourhood assembly" },
           type_of_meeting: :in_person,
           location: { en: "Civic centre" },
           address: "Carrer Major 1, Barcelona",
           start_time: Time.zone.local(2027, 1, 15, 18, 0),
           end_time: Time.zone.local(2027, 1, 15, 19, 30),
           registrations_enabled: true,
           registration_form_enabled: true,
           available_slots: 10,
           reserved_slots: 0,
           registration_terms: { en: "The registration terms" },
           guest_registrations_enabled: true)
  end
  let(:router) { Decidim::EngineRouter.main_proxy(component) }

  before do
    meeting.questionnaire.update!(title: { en: "" }, description: { en: "" }, tos: { en: "Form terms" })
    create(:questionnaire_question, questionnaire: meeting.questionnaire, question_type: :short_response, body: { en: "Why do you come?" })
  end

  shared_examples "a heading made from the meeting" do
    it "uses the title, the date and the location of the meeting" do
      expect(page).to have_css("h1", text: "Registration for \"Neighbourhood assembly\"")
      within "#registration-form-description" do
        expect(page).to have_content("Date and time: January 15, 2027, from 18:00 to 19:30")
        expect(page).to have_content("Location: Civic centre, Carrer Major 1, Barcelona")
      end
      expect(page).to have_title(/Registration for "Neighbourhood assembly"/)
    end
  end

  shared_examples "the heading written by the admin" do
    before do
      meeting.questionnaire.update!(title: { en: "Join the assembly" }, description: { en: "<p>Bring your ideas</p>" })
      refresh
    end

    it "uses the title and the description of the form" do
      expect(page).to have_css("h1", text: "Join the assembly")
      within("#registration-form-description") { expect(page).to have_content("Bring your ideas") }
      expect(page).to have_no_content("Date and time:")
    end
  end

  context "when the visitor has no session" do
    before { visit router.new_meeting_guest_registration_path(meeting_id: meeting.id) }

    it_behaves_like "a heading made from the meeting"
    it_behaves_like "the heading written by the admin"

    it "tells the forms script which path is safe to leave to" do
      expect(page).to have_css("form.guest-registration-form[data-safe-path='#{router.meeting_guest_registration_path(meeting_id: meeting.id)}']")
    end

    it "does not repeat the title of the form above the questions" do
      expect(page).to have_css("h1", count: 1)
      expect(page).to have_content("Why do you come?")
    end
  end

  context "when the visitor has a session" do
    before do
      login_as user, scope: :user
      visit router.join_meeting_registration_path(meeting_id: meeting.id)
    end

    it_behaves_like "a heading made from the meeting"
    it_behaves_like "the heading written by the admin"

    it "shows the registration terms of the meeting, not the ones of the form" do
      within ".response-questionnaire__tos" do
        expect(page).to have_content("The registration terms")
        expect(page).to have_no_content("Form terms")
      end
    end
  end
end
