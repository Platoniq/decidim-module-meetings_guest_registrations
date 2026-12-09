# frozen_string_literal: true

module Decidim
  module MeetingsGuestRegistrations
    module Admin
      # Shows the registration form pages with the tabs of the surveys (main
      # information, questions, responses and settings) and keeps the admin in
      # the tab after saving.
      module RegistrationFormControllerOverride
        protected

        def after_update_url
          return edit_questions_meeting_registrations_form_path(meeting_id: meeting.id) if action_name == "update_questions"

          edit_meeting_registrations_form_path(meeting_id: meeting.id)
        end

        def edit_questions_template
          "decidim/meetings_guest_registrations/admin/registration_form/edit_questions"
        end

        private

        def edit_template
          "decidim/meetings_guest_registrations/admin/registration_form/edit"
        end
      end
    end
  end
end
