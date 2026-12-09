# frozen_string_literal: true

# The data protection information of the registrations is the "Registration
# terms" field of Decidim, so the module no longer adds its own field.
class RemoveGuestRegistrationsPrivacyTextFromMeetings < ActiveRecord::Migration[8.1]
  def change
    remove_column :decidim_meetings_meetings, :guest_registrations_privacy_text, :jsonb
  end
end
