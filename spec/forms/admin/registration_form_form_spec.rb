# frozen_string_literal: true

require "spec_helper"

module Decidim::MeetingsGuestRegistrations::Admin
  describe RegistrationFormForm do
    let(:organization) { create(:organization, available_locales: [:en, :ca]) }
    let(:participatory_process) { create(:participatory_process, organization:) }
    let(:component) { create(:meeting_component, participatory_space: participatory_process) }
    let(:meeting) do
      create(:meeting, component:, title: { en: "Assembly", ca: "Assemblea" }, start_time: Time.zone.local(2027, 1, 15, 18, 0),
                       end_time: Time.zone.local(2027, 1, 15, 19, 30))
    end
    let(:questionnaire) { meeting.questionnaire }

    describe "from params" do
      subject(:form) { described_class.from_params(questionnaire: { title: { en: "" }, description: { en: "" }, tos: }).with_context(current_organization: organization) }

      let(:tos) { { en: "Form terms" } }

      it "does not require a title" do
        expect(form).to be_valid
      end

      context "without terms" do
        let(:tos) { { en: "" } }

        it { is_expected.to be_invalid }
      end
    end

    describe "from the model" do
      subject(:form) { described_class.from_model(questionnaire) }

      before { questionnaire.update!(title: { en: "", ca: "" }, description: { en: "", ca: "" }) }

      it "starts with the title and the description made from the meeting" do
        expect(form.title).to include("en" => "Registration for \"Assembly\"", "ca" => "Inscripció a «Assemblea»")
        expect(form.description["en"]).to include("January 15, 2027, from 18:00 to 19:30")
        expect(form.description["ca"]).to include("Data i hora:")
      end

      context "when the admin wrote them" do
        before { questionnaire.update!(title: { en: "Join us", ca: "" }, description: { en: "<p>Come</p>", ca: "" }) }

        it "keeps them and fills in only the empty locales" do
          expect(form.title).to include("en" => "Join us", "ca" => "Inscripció a «Assemblea»")
          expect(form.description["en"]).to eq("<p>Come</p>")
          expect(form.description["ca"]).to include("Data i hora:")
        end
      end
    end
  end
end
