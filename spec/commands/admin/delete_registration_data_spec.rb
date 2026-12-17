# frozen_string_literal: true

require "spec_helper"

module Decidim::MeetingsGuestRegistrations::Admin
  describe DeleteRegistrationData do
    subject(:command) { described_class.new(meeting, admin) }

    let(:organization) { create(:organization) }
    let(:component) { create(:meeting_component, organization:) }
    let(:admin) { create(:user, :admin, :confirmed, organization:) }
    let(:meeting) do
      create(:meeting, :published, :with_registrations_enabled, component:, guest_registrations_enabled: true, registration_form_enabled: true)
    end
    let(:question) { create(:questionnaire_question, questionnaire: meeting.questionnaire, question_type: :short_response) }
    let!(:guest) { create(:guest_registration, meeting:) }
    let!(:public_registration) { create(:registration, meeting:, public_participation: true) }
    let!(:private_registration) { create(:registration, meeting:, public_participation: false) }
    let!(:other_meeting_guest) { create(:guest_registration, meeting: create(:meeting, :published, :with_registrations_enabled, component:)) }

    before do
      create(:response, questionnaire: meeting.questionnaire, question:, user: nil, session_token: guest.session_token)
      create(:response, questionnaire: meeting.questionnaire, question:, user: public_registration.user, session_token: "user-token")
    end

    it "deletes the guests and their data" do
      expect { command.call }.to broadcast(:ok)

      expect(meeting.registrations.guests).to be_empty
      expect(Decidim::MeetingsGuestRegistrations::GuestRegistration.where(meeting:)).to be_empty
    end

    it "keeps the registrations of users and their public attendance" do
      command.call

      expect(meeting.registrations.with_user).to contain_exactly(public_registration, private_registration)
      expect(meeting.public_participants).to eq([public_registration.user])
    end

    it "deletes every registration form response" do
      command.call

      expect(meeting.questionnaire.responses).to be_empty
    end

    it "makes the questions editable again" do
      expect(meeting.questionnaire).not_to be_questions_editable

      command.call

      expect(meeting.questionnaire.reload).to be_questions_editable
    end

    it "does not touch other meetings" do
      command.call

      expect(other_meeting_guest.reload).to be_present
    end

    it "traces the action in the admin log" do
      expect { command.call }.to change(Decidim::ActionLog, :count).by(1)

      log = Decidim::ActionLog.last
      expect(log.action).to eq("delete_registration_data")
      expect(log.resource).to eq(meeting)
      expect(log.user).to eq(admin)
    end

    it "does not e-mail the guests" do
      expect { command.call }.not_to have_enqueued_mail
    end

    context "when the meeting is full and has a waiting list" do
      before do
        meeting.update!(available_slots: meeting.registrations.count, reserved_slots: 0, start_time: 1.week.from_now, end_time: 1.week.from_now + 2.hours)
        create(:registration, meeting:, status: :waiting_list)
      end

      it "promotes the waiting list to the freed slots" do
        expect { command.call }.to have_enqueued_job(Decidim::Meetings::PromoteFromWaitlistJob).with(meeting.id)
      end

      it "does not promote anybody once the meeting has started" do
        meeting.update!(start_time: 1.hour.ago, end_time: 1.hour.from_now)

        expect { command.call }.not_to have_enqueued_job(Decidim::Meetings::PromoteFromWaitlistJob)
      end
    end
  end
end
