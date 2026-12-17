# frozen_string_literal: true

module Decidim
  module MeetingsGuestRegistrations
    # The registration form of signed in users does not accept responses
    # outside the registration period of the meeting, and the registration
    # without form requires accepting the terms, except from the "Join" link
    # of the invitation e-mails.
    module RegistrationsControllerOverride
      def create
        enforce_permission_to(:register, :meeting, meeting:)
        # The e-mail has no terms checkbox, and in Decidim that link does not
        # ask for them, so following it counts as accepting them.
        params[:tos_agreement] = "1" if invitation_link?
        return reject_without_terms unless join_meeting_form.valid?

        super
      end

      def join_waitlist
        enforce_permission_to(:join_waitlist, :meeting, meeting:)
        return reject_without_terms unless join_meeting_form.valid?

        super
      end

      protected

      def allow_responses?
        meeting.registrations_period_open? && super
      end

      private

      # JoinMeeting broadcasts :invalid_form for an invalid form, and the core
      # actions do not handle it, so the form is checked before.
      def join_meeting_form
        Decidim::Meetings::JoinMeetingForm.from_params(params).with_context(current_user:)
      end

      # The "Join" link of the invitation e-mails is a GET to `create`, without
      # the terms checkbox of the modal.
      def invitation_link?
        request.get? && meeting.invites.exists?(user: current_user)
      end

      def reject_without_terms
        flash[:alert] = I18n.t("decidim.meetings_guest_registrations.registrations.tos_agreement_required")
        redirect_to Decidim::ResourceLocatorPresenter.new(meeting).path
      end
    end
  end
end
