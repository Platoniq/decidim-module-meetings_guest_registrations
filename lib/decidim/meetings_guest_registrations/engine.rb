# frozen_string_literal: true

require "rails"
require "decidim/core"
require "decidim/meetings"
require "deface"

module Decidim
  module MeetingsGuestRegistrations
    # Adds guest registrations to Decidim::Meetings. It does not register a
    # component: it extends the meetings component with overrides and a few
    # routes mounted inside the meetings engine.
    class Engine < ::Rails::Engine
      isolate_namespace Decidim::MeetingsGuestRegistrations

      # Routes live inside the meetings component engine so the guest pages
      # get the same component context (space, component, layout) as the
      # meeting page.
      initializer "decidim_meetings_guest_registrations.routes", before: :add_routing_paths do
        Decidim::Meetings::Engine.routes.prepend do
          resources :meetings, only: [] do
            resource :guest_registration, only: [:new, :create, :destroy] do
              get :cancel
              get :notifications
              post :disable_notifications
            end
          end
        end
      end

      # Tabs of the registration form of a meeting, as in the surveys.
      #
      # i18n-tasks-use t("decidim.meetings_guest_registrations.admin.registration_form_menu.main")
      # i18n-tasks-use t("decidim.meetings_guest_registrations.admin.registration_form_menu.questions")
      # i18n-tasks-use t("decidim.meetings_guest_registrations.admin.registration_form_menu.responses")
      # i18n-tasks-use t("decidim.meetings_guest_registrations.admin.registration_form_menu.settings")
      initializer "decidim_meetings_guest_registrations.admin_menu" do
        Decidim.menu :admin_meeting_registration_form_menu do |menu|
          routes = Decidim::EngineRouter.admin_proxy(meeting.component)

          menu.add_item :registration_form_main,
                        I18n.t("main", scope: "decidim.meetings_guest_registrations.admin.registration_form_menu"),
                        routes.edit_meeting_registrations_form_path(meeting_id: meeting.id),
                        icon_name: "bill-line",
                        active: :exclusive

          menu.add_item :registration_form_questions,
                        I18n.t("questions", scope: "decidim.meetings_guest_registrations.admin.registration_form_menu"),
                        routes.edit_questions_meeting_registrations_form_path(meeting_id: meeting.id),
                        icon_name: "question-answer-line",
                        active: :exclusive

          questionnaire = meeting.questionnaire
          responses_count = questionnaire ? Decidim::Forms::QuestionnaireParticipants.new(questionnaire).count_participants : 0
          responses_caption = I18n.t("responses", scope: "decidim.meetings_guest_registrations.admin.registration_form_menu")
          responses_caption += content_tag(:span, responses_count, class: "component-counter")

          menu.add_item :registration_form_responses,
                        responses_caption.html_safe,
                        routes.meeting_registrations_form_responses_path(meeting_id: meeting.id),
                        icon_name: "draft-line"

          menu.add_item :registration_form_settings,
                        I18n.t("settings", scope: "decidim.meetings_guest_registrations.admin.registration_form_menu"),
                        routes.edit_meeting_registrations_form_settings_path(meeting_id: meeting.id),
                        icon_name: "settings-4-line"
        end
      end

      # Tabs of the registration form that the core does not have.
      initializer "decidim_meetings_guest_registrations.admin_routes", before: :add_routing_paths do
        Decidim::Meetings::AdminEngine.routes.prepend do
          resources :meetings, only: [] do
            resource :registrations, only: [] do
              resource :form, only: [], controller: "registration_form" do
                resources :responses, only: [:index, :show], controller: "registration_form_responses"
                resource :settings, only: [:edit, :update], controller: "registration_form_settings" do
                  delete :registration_data, action: :destroy_registration_data
                end
              end
            end
          end
        end
      end

      # Our cell templates must win over the ones in decidim-meetings, but not
      # over the application ones: the path goes right before the meetings one.
      initializer "decidim_meetings_guest_registrations.cells_view_paths", after: "decidim_meetings.add_cells_view_paths" do
        paths = Cell::ViewModel.view_paths
        meetings_path = File.expand_path("app/cells", Decidim::Meetings::Engine.root)
        index = paths.index { |path| path.to_s == meetings_path } || paths.size
        paths.insert(index, File.expand_path("app/cells", root))
      end

      # Keep the personal data of guests out of the request logs.
      initializer "decidim_meetings_guest_registrations.filter_parameters" do |app|
        app.config.filter_parameters += %w(guest_registration.name guest_registration.email)
      end

      config.to_prepare do
        Decidim::Meetings::Meeting.prepend(Decidim::MeetingsGuestRegistrations::MeetingOverride)
        Decidim::Meetings::Registration.prepend(Decidim::MeetingsGuestRegistrations::RegistrationOverride)

        Decidim::Meetings::JoinMeetingForm.prepend(Decidim::MeetingsGuestRegistrations::JoinMeetingFormOverride)
        Decidim::Meetings::Admin::MeetingRegistrationsForm.prepend(Decidim::MeetingsGuestRegistrations::Admin::MeetingRegistrationsFormOverride)
        Decidim::Meetings::Admin::UpdateRegistrations.prepend(Decidim::MeetingsGuestRegistrations::Admin::UpdateRegistrationsOverride)
        Decidim::Meetings::Admin::MarkAsAttendee.prepend(Decidim::MeetingsGuestRegistrations::Admin::MarkAsAttendeeOverride)
        Decidim::Meetings::Admin::ValidateRegistrationCode.prepend(Decidim::MeetingsGuestRegistrations::Admin::ValidateRegistrationCodeOverride)
        Decidim::Meetings::Admin::UpdateMeeting.prepend(Decidim::MeetingsGuestRegistrations::NotifyGuestsOnUpdateOverride)
        Decidim::Meetings::Admin::UnpublishMeeting.prepend(Decidim::MeetingsGuestRegistrations::Admin::UnpublishMeetingOverride)
        Decidim::Meetings::Admin::RegistrationFormController.prepend(Decidim::MeetingsGuestRegistrations::Admin::RegistrationFormControllerOverride)
        Decidim::Meetings::Admin::CopyMeeting.prepend(Decidim::MeetingsGuestRegistrations::Admin::CopyMeetingOverride)
        Decidim::Meetings::UpdateMeeting.prepend(Decidim::MeetingsGuestRegistrations::NotifyGuestsOnUpdateOverride)
        Decidim::Meetings::JoinMeeting.prepend(Decidim::MeetingsGuestRegistrations::ClaimGuestRegistrationOverride)
        Decidim::Meetings::JoinWaitlist.prepend(Decidim::MeetingsGuestRegistrations::ClaimGuestRegistrationOverride)
        Decidim::Meetings::LeaveMeeting.prepend(Decidim::MeetingsGuestRegistrations::LeaveMeetingOverride)
        Decidim::Meetings::WithdrawMeeting.prepend(Decidim::MeetingsGuestRegistrations::WithdrawMeetingOverride)

        Decidim::Meetings::PromoteFromWaitlistJob.prepend(Decidim::MeetingsGuestRegistrations::PromoteFromWaitlistJobOverride)
        Decidim::Meetings::UpcomingMeetingNotificationJob.prepend(Decidim::MeetingsGuestRegistrations::UpcomingMeetingNotificationJobOverride)

        Decidim::Meetings::AdminLog::MeetingPresenter.prepend(Decidim::MeetingsGuestRegistrations::AdminLog::MeetingPresenterOverride)
        Decidim::Meetings::RegistrationPresenter.prepend(Decidim::MeetingsGuestRegistrations::RegistrationPresenterOverride)
        Decidim::Meetings::RegistrationSerializer.prepend(Decidim::MeetingsGuestRegistrations::RegistrationSerializerOverride)
        Decidim::Meetings::MeetingPermissions.prepend(Decidim::MeetingsGuestRegistrations::MeetingPermissionsOverride)
        Decidim::Meetings::RegistrationsController.prepend(Decidim::MeetingsGuestRegistrations::RegistrationsControllerOverride)
        Decidim::Meetings::RegistrationsController.helper(Decidim::MeetingsGuestRegistrations::RegistrationFormHelper)
        Decidim::Meetings::MeetingsController.prepend(Decidim::MeetingsGuestRegistrations::MeetingsControllerOverride)
        Decidim::Meetings::JoinMeetingButtonCell.prepend(Decidim::MeetingsGuestRegistrations::JoinMeetingButtonCellOverride)

        Decidim::StatsParticipantsCount.prepend(Decidim::MeetingsGuestRegistrations::StatsParticipantsCountOverride)
      end
    end
  end
end
