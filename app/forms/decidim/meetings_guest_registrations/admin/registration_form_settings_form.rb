# frozen_string_literal: true

module Decidim
  module MeetingsGuestRegistrations
    module Admin
      # Settings of the registration form of a meeting, as in the settings tab
      # of the surveys.
      class RegistrationFormSettingsForm < Decidim::Form
        mimic :meeting

        attribute :registrations_start_at, Decidim::Attributes::TimeWithZone
        attribute :registrations_end_at, Decidim::Attributes::TimeWithZone
        translatable_attribute :registration_form_announcement, String

        validate :registrations_end_after_start

        private

        def registrations_end_after_start
          return if registrations_start_at.blank? || registrations_end_at.blank?
          return if registrations_end_at >= registrations_start_at

          errors.add(:registrations_end_at, :before_start)
        end
      end
    end
  end
end
