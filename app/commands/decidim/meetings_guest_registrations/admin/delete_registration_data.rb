# frozen_string_literal: true

module Decidim
  module MeetingsGuestRegistrations
    module Admin
      # Deletes the data collected by the registrations of a meeting, when an
      # admin asks for it (nothing is deleted automatically):
      #
      # - Guests: the registration, with their name and email, and their
      #   registration form responses.
      # - Users: their registration form responses. The registration is kept,
      #   because it holds "Show my attendance publicly": deleting it would
      #   remove them from the public list of attendees.
      #
      # Guests are not e-mailed: this is meant for meetings that have already
      # taken place. On an upcoming meeting, the freed slots go to the waiting
      # list, as when a guest cancels.
      class DeleteRegistrationData < Decidim::Command
        def initialize(meeting, user)
          @meeting = meeting
          @user = user
        end

        def call
          Decidim.traceability.perform_action!("delete_registration_data", meeting, user) do
            meeting.with_lock do
              meeting.questionnaire&.responses&.destroy_all
              meeting.registrations.guests.find_each(&:destroy!)
            end
            promote_from_waitlist!
          end

          broadcast(:ok)
        end

        private

        attr_reader :meeting, :user

        # Enqueued after the commit, so the job sees the free slots. Nobody is
        # promoted to a meeting that has already started, nor to a withdrawn
        # one (nothing is e-mailed about inactive meetings).
        def promote_from_waitlist!
          meeting.reload
          return if meeting.withdrawn? || meeting.start_time.past?
          return if meeting.available_slots.zero?
          return unless meeting.remaining_slots.positive?
          return unless meeting.registrations.on_waiting_list.exists?

          meeting_id = meeting.id
          MeetingsGuestRegistrations.after_commit { Decidim::Meetings::PromoteFromWaitlistJob.perform_later(meeting_id) }
        end
      end
    end
  end
end
