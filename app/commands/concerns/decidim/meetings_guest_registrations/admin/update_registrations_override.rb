# frozen_string_literal: true

module Decidim
  module MeetingsGuestRegistrations
    module Admin
      # Saves the guest registration settings of a meeting.
      module UpdateRegistrationsOverride
        protected

        def attributes
          super.merge(guest_registrations_enabled: form.guest_registrations_active?)
        end
      end
    end
  end
end
