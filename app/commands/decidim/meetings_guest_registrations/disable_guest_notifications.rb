# frozen_string_literal: true

module Decidim
  module MeetingsGuestRegistrations
    # Stops the e-mails about a meeting (changes, cancellation and reminder)
    # for a guest. The registration stays active.
    class DisableGuestNotifications < Decidim::Command
      def initialize(guest_registration)
        @guest_registration = guest_registration
      end

      def call
        guest_registration.update!(notifications_enabled: false)

        broadcast(:ok)
      end

      private

      attr_reader :guest_registration
    end
  end
end
