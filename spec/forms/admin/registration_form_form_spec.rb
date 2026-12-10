# frozen_string_literal: true

require "spec_helper"

module Decidim::MeetingsGuestRegistrations::Admin
  describe RegistrationFormForm do
    subject(:form) { described_class.from_params(questionnaire: { title:, description: { en: "" }, tos: }).with_context(current_organization: organization) }

    let(:organization) { create(:organization, available_locales: [:en]) }
    let(:title) { { en: "" } }
    let(:tos) { { en: "Form terms" } }

    it "does not require a title" do
      expect(form).to be_valid
    end

    context "without terms" do
      let(:tos) { { en: "" } }

      it { is_expected.to be_invalid }
    end
  end
end
