# frozen_string_literal: true

module Decidim
  module MeetingsGuestRegistrations
    module Admin
      # The main information of the registration form of a meeting.
      #
      # The title and description start with the ones made from the meeting, so
      # the admin sees what the participants will see. Unlike the surveys, the
      # title is optional.
      class RegistrationFormForm < Decidim::Forms::Admin::QuestionnaireForm
        mimic :questionnaire

        clear_validators!

        validates :tos, translatable_presence: true

        def map_model(questionnaire)
          meeting = questionnaire.questionnaire_for
          return unless meeting.is_a?(Decidim::Meetings::Meeting)

          defaults = RegistrationFormDefaultsPresenter.new(meeting)
          locales = meeting.organization.available_locales

          self.title = fill_blank_locales(title, defaults.titles(locales))
          self.description = fill_blank_locales(description, defaults.descriptions(locales))
        end

        private

        def fill_blank_locales(values, defaults)
          values = (values || {}).to_h.stringify_keys
          defaults.merge(values.reject { |locale, value| value.blank? && defaults.has_key?(locale) })
        end
      end
    end
  end
end
