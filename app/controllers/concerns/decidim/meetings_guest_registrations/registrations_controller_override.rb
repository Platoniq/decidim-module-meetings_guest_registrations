# frozen_string_literal: true

module Decidim
  module MeetingsGuestRegistrations
    # The registration form of signed in users does not accept responses
    # outside the registration period of the meeting.
    module RegistrationsControllerOverride
      protected

      def allow_responses?
        meeting.registrations_period_open? && super
      end
    end
  end
end
