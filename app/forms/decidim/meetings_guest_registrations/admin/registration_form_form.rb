# frozen_string_literal: true

module Decidim
  module MeetingsGuestRegistrations
    module Admin
      # The main information of the registration form of a meeting. Unlike the
      # surveys, the title is optional: when it is empty the form shows one
      # made from the meeting title (see RegistrationFormHelper).
      class RegistrationFormForm < Decidim::Forms::Admin::QuestionnaireForm
        mimic :questionnaire

        clear_validators!

        validates :tos, translatable_presence: true
      end
    end
  end
end
