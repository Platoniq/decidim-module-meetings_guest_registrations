# frozen_string_literal: true

module Decidim
  module MeetingsGuestRegistrations
    # Signed in users accept the meeting registration terms when they register
    # without a registration form, as they do in the form.
    module JoinMeetingFormOverride
      def self.prepended(base)
        base.class_eval do
          attribute :tos_agreement, Decidim::AttributeObject::TypeMap::Boolean

          validates :tos_agreement, allow_nil: false, acceptance: true
        end
      end
    end
  end
end
