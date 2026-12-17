# frozen_string_literal: true

module Decidim
  module MeetingsGuestRegistrations
    # The title and description of the registration form of a meeting made
    # from the meeting: "Registration for" its title, and its date, time and
    # location. The admin form starts with them, and the public pages use them
    # while the form has no title or description of its own.
    class RegistrationFormDefaultsPresenter
      include ERB::Util

      SCOPE = "decidim.meetings_guest_registrations.registration_form"

      def initialize(meeting)
        @meeting = meeting
      end

      # A hash with the text of every locale, as the translatable fields keep them.
      def titles(locales)
        locales.to_h { |locale| [locale.to_s, title(locale)] }
      end

      def descriptions(locales)
        locales.to_h { |locale| [locale.to_s, description(locale)] }
      end

      # i18n-tasks-use t("decidim.meetings_guest_registrations.registration_form.default_title")
      def title(locale = I18n.locale)
        I18n.with_locale(locale) do
          I18n.t("default_title", scope: SCOPE, title: meeting_presenter.title)
        end
      end

      # HTML, with the values escaped.
      #
      # i18n-tasks-use t("decidim.meetings_guest_registrations.registration_form.dates.label")
      # i18n-tasks-use t("decidim.meetings_guest_registrations.registration_form.location.label")
      def description(locale = I18n.locale)
        I18n.with_locale(locale) do
          paragraphs = [paragraph(I18n.t("dates.label", scope: SCOPE), dates)]
          paragraphs << paragraph(I18n.t("location.label", scope: SCOPE), location) if location.present?
          paragraphs.join
        end
      end

      # i18n-tasks-use t("decidim.meetings_guest_registrations.registration_form.dates.same_day")
      # i18n-tasks-use t("decidim.meetings_guest_registrations.registration_form.dates.several_days")
      def dates
        start_time = meeting.start_time
        end_time = meeting.end_time

        if start_time.to_date == end_time.to_date
          I18n.t("dates.same_day", scope: SCOPE, date: I18n.l(start_time.to_date, format: :long),
                                   start_time: I18n.l(start_time, format: "%H:%M"), end_time: I18n.l(end_time, format: "%H:%M"))
        else
          I18n.t("dates.several_days", scope: SCOPE, start: I18n.l(start_time, format: :decidim_short), end: I18n.l(end_time, format: :decidim_short))
        end
      end

      # i18n-tasks-use t("decidim.meetings_guest_registrations.registration_form.location.hybrid")
      # i18n-tasks-use t("decidim.meetings_guest_registrations.registration_form.location.online")
      def location
        return I18n.t("location.online", scope: SCOPE) if meeting.online?

        place = [meeting_presenter.location, meeting.address].compact_blank.uniq.join(", ")
        return I18n.t("location.online", scope: SCOPE) if place.blank? && meeting.hybrid?
        return I18n.t("location.hybrid", scope: SCOPE, place:) if meeting.hybrid?

        place
      end

      private

      attr_reader :meeting

      def meeting_presenter
        @meeting_presenter ||= Decidim::Meetings::MeetingPresenter.new(meeting)
      end

      def paragraph(label, value)
        "<p><strong>#{html_escape(label)}</strong> #{html_escape(value)}</p>"
      end
    end
  end
end
