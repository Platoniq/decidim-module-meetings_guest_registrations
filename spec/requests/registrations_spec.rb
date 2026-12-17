# frozen_string_literal: true

require "spec_helper"

describe "Registrations of signed in users without a registration form" do
  let(:organization) { create(:organization) }
  let(:participatory_space) { create(:participatory_process, :published, organization:) }
  let(:component) { create(:meeting_component, :published, participatory_space:) }
  let(:available_slots) { 10 }
  let(:meeting) do
    create(:meeting, :published, :with_registrations_enabled,
           component:,
           available_slots:,
           reserved_slots: 0,
           registration_form_enabled: false)
  end
  let(:user) { create(:user, :confirmed, organization:) }
  let(:router) { Decidim::EngineRouter.main_proxy(component) }
  let(:meeting_path) { Decidim::ResourceLocatorPresenter.new(meeting).path }

  before do
    host! organization.host
    login_as user, scope: :user
  end

  describe "POST create" do
    it "registers the user when the terms are accepted" do
      expect { post router.meeting_registration_path(meeting_id: meeting.id), params: { tos_agreement: "1" } }
        .to change(meeting.registrations, :count).by(1)
    end

    it "does not register the user without accepting the terms" do
      expect { post router.meeting_registration_path(meeting_id: meeting.id), params: { public_participation: "1" } }
        .not_to change(meeting.registrations, :count)

      expect(response).to redirect_to(meeting_path)
      expect(flash[:alert]).to eq("You have to accept the terms and conditions to register.")
    end

    context "when the registration period is over" do
      before { meeting.update!(registrations_end_at: 1.day.ago) }

      it "does not register the user" do
        expect { post router.meeting_registration_path(meeting_id: meeting.id), params: { tos_agreement: "1" } }
          .not_to change(meeting.registrations, :count)
      end

      it "registers an invited user" do
        create(:invite, meeting:, user:)

        expect { post router.meeting_registration_path(meeting_id: meeting.id), params: { tos_agreement: "1" } }
          .to change(meeting.registrations, :count).by(1)
      end
    end
  end

  describe "GET create, the Join link of the invitation e-mails" do
    let(:join_link) { router.meeting_registration_path(meeting_id: meeting.id) }

    context "with an invited user" do
      let!(:invite) { create(:invite, meeting:, user:, sent_at: 1.day.ago) }

      it "registers the user and accepts the invitation" do
        expect { get join_link }.to change(meeting.registrations, :count).by(1)

        expect(invite.reload.accepted_at).to be_present
      end

      it "registers the user when the registration period is over" do
        meeting.update!(registrations_end_at: 1.day.ago)

        expect { get join_link }.to change(meeting.registrations, :count).by(1)
      end
    end

    it "does not register a user without an invitation" do
      expect { get join_link }.not_to change(meeting.registrations, :count)

      expect(flash[:alert]).to eq("You have to accept the terms and conditions to register.")
    end
  end

  describe "POST join_waitlist" do
    let(:available_slots) { 1 }

    before do
      create(:registration, meeting:)
      allow(Decidim::Meetings).to receive(:waiting_list_enabled).and_return(true)
    end

    it "adds the user to the waiting list when the terms are accepted" do
      expect { post router.join_waitlist_meeting_registration_path(meeting_id: meeting.id), params: { tos_agreement: "1" } }
        .to change(meeting.registrations.waiting_list, :count).by(1)
    end

    it "does not add the user to the waiting list without accepting the terms" do
      expect { post router.join_waitlist_meeting_registration_path(meeting_id: meeting.id), params: {} }
        .not_to change(meeting.registrations, :count)

      expect(response).to redirect_to(meeting_path)
    end
  end
end
