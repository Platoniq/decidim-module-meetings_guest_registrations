# frozen_string_literal: true

module Decidim
  module Meetings
    module Admin
      # Added by decidim-meetings_guest_registrations.
      #
      # Responses tab of the registration form of a meeting: the people who
      # registered and responded the form, with or without an account, as in
      # the responses tab of the surveys.
      class RegistrationFormResponsesController < Admin::ApplicationController
        include Decidim::Paginable

        helper Decidim::Forms::Admin::QuestionnaireResponsesHelper
        helper_method :questionnaire

        def index
          enforce_permission_to(:update, :meeting, meeting:)

          @query = paginate(participants_query.participants)
          @participants = @query.map { |response| participant(response) }
        end

        def show
          enforce_permission_to(:update, :meeting, meeting:)

          response = participants_query.participant(params[:id].to_s)
          raise ActiveRecord::RecordNotFound if response.blank?

          @participant = participant(response)
        end

        private

        def meeting
          @meeting ||= Meeting.where(component: current_component).find(params[:meeting_id])
        end

        def questionnaire
          @questionnaire ||= meeting.questionnaire
        end

        def participants_query
          Decidim::Forms::QuestionnaireParticipants.new(questionnaire)
        end

        def participant(response)
          Decidim::MeetingsGuestRegistrations::Admin::RegistrationFormParticipantPresenter.new(participant: response)
        end
      end
    end
  end
end
