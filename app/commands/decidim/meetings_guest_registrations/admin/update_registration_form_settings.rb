# frozen_string_literal: true

module Decidim
  module MeetingsGuestRegistrations
    module Admin
      # Saves the settings of the registration form of a meeting.
      class UpdateRegistrationFormSettings < Decidim::Command
        def initialize(form, meeting, user)
          @form = form
          @meeting = meeting
          @user = user
        end

        def call
          return broadcast(:invalid) if form.invalid?

          Decidim.traceability.update!(meeting, user, attributes)

          broadcast(:ok)
        end

        private

        attr_reader :form, :meeting, :user

        def attributes
          {
            registrations_start_at: form.registrations_start_at,
            registrations_end_at: form.registrations_end_at,
            registration_form_announcement: form.registration_form_announcement
          }
        end
      end
    end
  end
end
