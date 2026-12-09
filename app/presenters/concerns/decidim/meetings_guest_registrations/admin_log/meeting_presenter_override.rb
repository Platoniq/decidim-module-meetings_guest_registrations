# frozen_string_literal: true

module Decidim
  module MeetingsGuestRegistrations
    module AdminLog
      # Describes the deletion of the registration data in the admin log.
      module MeetingPresenterOverride
        private

        # i18n-tasks-use t("decidim.meetings_guest_registrations.admin_log.meeting.delete_registration_data")
        def action_string
          return "decidim.meetings_guest_registrations.admin_log.meeting.#{action}" if action == "delete_registration_data"

          super
        end
      end
    end
  end
end
