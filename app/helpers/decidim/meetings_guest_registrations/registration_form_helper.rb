# frozen_string_literal: true

module Decidim
  module MeetingsGuestRegistrations
    # Title and description of the registration form of a meeting. The ones of
    # the questionnaire are used when the admin filled them in. Otherwise they
    # are made from the meeting, so they follow its changes.
    module RegistrationFormHelper
      def registration_form_title(meeting)
        title = translated_attribute(meeting.questionnaire&.title)
        return title if title.present?

        t("decidim.meetings_guest_registrations.registration_form.default_title", title: present(meeting).title)
      end

      def registration_form_description?(meeting)
        translated_attribute(meeting.questionnaire&.description).present?
      end

      # i18n-tasks-use t("decidim.meetings_guest_registrations.registration_form.dates.same_day")
      # i18n-tasks-use t("decidim.meetings_guest_registrations.registration_form.dates.several_days")
      def registration_form_dates(meeting)
        start_time = meeting.start_time
        end_time = meeting.end_time
        scope = "decidim.meetings_guest_registrations.registration_form.dates"

        if start_time.to_date == end_time.to_date
          t("same_day", scope:, date: l(start_time.to_date, format: :long), start_time: l(start_time, format: "%H:%M"), end_time: l(end_time, format: "%H:%M"))
        else
          t("several_days", scope:, start: l(start_time, format: :decidim_short), end: l(end_time, format: :decidim_short))
        end
      end

      # i18n-tasks-use t("decidim.meetings_guest_registrations.registration_form.location.hybrid")
      # i18n-tasks-use t("decidim.meetings_guest_registrations.registration_form.location.online")
      def registration_form_location(meeting)
        scope = "decidim.meetings_guest_registrations.registration_form.location"
        return t("online", scope:) if meeting.online?

        place = [present(meeting).location, meeting.address].compact_blank.uniq.join(", ")
        return t("online", scope:) if place.blank? && meeting.hybrid?
        return t("hybrid", scope:, place:) if meeting.hybrid?

        place
      end
    end
  end
end
