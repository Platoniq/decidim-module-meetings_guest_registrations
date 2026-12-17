# frozen_string_literal: true

require "spec_helper"

describe Decidim::Meetings::Permissions do
  subject { described_class.new(user, permission_action, context).permissions.allowed? }

  let(:meeting) do
    create(:meeting, :published, :with_registrations_enabled,
           guest_registrations_enabled: true)
  end
  let(:context) { { current_component: meeting.component, meeting: } }
  let(:permission_action) { Decidim::PermissionAction.new(scope: :public, action:, subject: :meeting) }
  let(:user) { nil }

  context "when joining as guest" do
    let(:action) { :join_as_guest }

    it { is_expected.to be(true) }

    context "with a user" do
      let(:user) { create(:user, :confirmed, organization: meeting.organization) }

      it { is_expected.to be(false) }
    end

    context "when the meeting does not allow guests" do
      before { meeting.update!(guest_registrations_enabled: false) }

      it { is_expected.to be(false) }
    end

    context "when the registration period is over" do
      before { meeting.update!(registrations_end_at: 1.hour.ago) }

      it { is_expected.to be(false) }
    end
  end

  context "when a user joins outside the registration period" do
    let(:user) { create(:user, :confirmed, organization: meeting.organization) }

    context "with the join action" do
      let(:action) { :join }

      it { is_expected.to be(true) }

      context "when it is before the start of the registrations" do
        before { meeting.update!(registrations_start_at: 1.hour.from_now) }

        it { is_expected.to be(false) }
      end

      context "when it is after the end of the registrations" do
        before { meeting.update!(registrations_end_at: 1.hour.ago) }

        it { is_expected.to be(false) }
      end
    end

    context "with the join_waitlist action" do
      let(:action) { :join_waitlist }

      before do
        meeting.update!(available_slots: 1, registrations_end_at: 1.hour.ago)
        create(:registration, meeting:)
        allow(Decidim::Meetings).to receive(:waiting_list_enabled).and_return(true)
      end

      it { is_expected.to be(false) }
    end

    context "with the register action" do
      let(:action) { :register }

      it { is_expected.to be(true) }

      context "when it is before the start of the registrations" do
        before { meeting.update!(registrations_start_at: 1.hour.from_now) }

        it { is_expected.to be(false) }
      end

      context "when it is after the end of the registrations" do
        before { meeting.update!(registrations_end_at: 1.hour.ago) }

        it { is_expected.to be(false) }

        context "with an invited user" do
          before { create(:invite, meeting:, user:) }

          it { is_expected.to be(true) }
        end
      end
    end
  end

  context "when cancelling a guest registration" do
    let(:action) { :cancel_guest_registration }
    let(:guest) { create(:guest_registration, meeting:) }
    let(:context) { { current_component: meeting.component, meeting:, guest_registration: guest } }

    it { is_expected.to be(true) }

    context "without the guest registration of the link" do
      let(:guest) { nil }

      it { is_expected.to be(false) }
    end

    context "with the guest registration of another meeting" do
      let(:guest) { create(:guest_registration) }

      it { is_expected.to be(false) }
    end
  end

  context "when declining an invitation" do
    let(:action) { :decline_invitation }

    it "is not allowed without a user" do
      expect(subject).to be(false)
    end

    context "with an invited user" do
      let(:user) { create(:user, :confirmed, organization: meeting.organization) }

      before { create(:invite, meeting:, user:) }

      it { is_expected.to be(true) }
    end
  end
end
