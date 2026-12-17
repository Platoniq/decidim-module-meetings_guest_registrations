# frozen_string_literal: true

module Decidim
  module MeetingsGuestRegistrations
    # Title and description of the registration form of a meeting: the ones of
    # the questionnaire or, while it has none, the ones made from the meeting.
    module RegistrationFormHelper
      def registration_form_title(meeting)
        title = translated_attribute(meeting.questionnaire&.title)
        return title if title.present?

        RegistrationFormDefaultsPresenter.new(meeting).title
      end

      def registration_form_description(meeting)
        description = translated_attribute(meeting.questionnaire&.description)
        description = RegistrationFormDefaultsPresenter.new(meeting).description if description.blank?

        decidim_sanitize_editor_admin(description)
      end
    end
  end
end
