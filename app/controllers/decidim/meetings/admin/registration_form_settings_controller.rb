# frozen_string_literal: true

module Decidim
  module Meetings
    module Admin
      # Added by decidim-meetings_guest_registrations.
      #
      # Settings tab of the registration form of a meeting.
      class RegistrationFormSettingsController < Admin::ApplicationController
        def edit
          enforce_permission_to(:update, :meeting, meeting:)

          @form = form(Decidim::MeetingsGuestRegistrations::Admin::RegistrationFormSettingsForm).from_model(meeting)
        end

        def update
          enforce_permission_to(:update, :meeting, meeting:)

          @form = form(Decidim::MeetingsGuestRegistrations::Admin::RegistrationFormSettingsForm).from_params(params)

          Decidim::MeetingsGuestRegistrations::Admin::UpdateRegistrationFormSettings.call(@form, meeting, current_user) do
            on(:ok) do
              flash[:notice] = I18n.t("update.success", scope: "decidim.meetings_guest_registrations.admin.registration_form_settings")
              redirect_to edit_meeting_registrations_form_settings_path(meeting_id: meeting.id)
            end

            on(:invalid) do
              flash.now[:alert] = I18n.t("update.invalid", scope: "decidim.meetings_guest_registrations.admin.registration_form_settings")
              render action: "edit", status: :unprocessable_content
            end
          end
        end

        # Deletes the data collected by the registrations, when the admin asks
        # for it. Nothing is deleted automatically.
        def destroy_registration_data
          enforce_permission_to(:update, :meeting, meeting:)

          Decidim::MeetingsGuestRegistrations::Admin::DeleteRegistrationData.call(meeting, current_user) do
            on(:ok) do
              flash[:notice] = I18n.t("destroy_registration_data.success", scope: "decidim.meetings_guest_registrations.admin.registration_form_settings")
              redirect_to edit_meeting_registrations_form_settings_path(meeting_id: meeting.id)
            end
          end
        end

        private

        def meeting
          @meeting ||= Meeting.where(component: current_component).find(params[:meeting_id])
        end
      end
    end
  end
end
