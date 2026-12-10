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
      # taken place.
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
          end

          broadcast(:ok)
        end

        private

        attr_reader :meeting, :user
      end
    end
  end
end
