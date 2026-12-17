# frozen_string_literal: true

module Decidim
  module MeetingsGuestRegistrations
    module Admin
      # A person who responded the registration form of a meeting, with their
      # name and email: from the account for users and from the guest data for
      # guests (linked by the session token of the responses).
      class RegistrationFormParticipantPresenter < Decidim::Forms::Admin::QuestionnaireParticipantPresenter
        def name
          registered? ? user&.name : guest_registration&.name
        end

        def email
          registered? ? user&.email : guest_registration&.email
        end

        private

        def user
          return @user if defined?(@user)

          @user = Decidim::User.find_by(id: participant.decidim_user_id)
        end

        def guest_registration
          return @guest_registration if defined?(@guest_registration)

          @guest_registration = GuestRegistration.find_by(meeting: questionnaire.questionnaire_for, session_token: participant.session_token)
        end
      end
    end
  end
end
