# frozen_string_literal: true

require "spec_helper"

module Decidim::MeetingsGuestRegistrations
  describe RegistrationFormHelper do
    let(:meeting) do
      create(:meeting,
             type_of_meeting:,
             location: { en: "Civic centre" },
             address: "Carrer Major 1",
             start_time: Time.zone.local(2027, 1, 15, 18, 0),
             end_time:)
    end
    let(:type_of_meeting) { :in_person }
    let(:end_time) { Time.zone.local(2027, 1, 15, 19, 30) }

    before do
      helper.extend(Decidim::TranslatableAttributes)
      allow(helper).to receive(:present) { |object| Decidim::Meetings::MeetingPresenter.new(object) }
    end

    describe "#registration_form_dates" do
      it "shows the day once for a meeting of one day" do
        expect(helper.registration_form_dates(meeting)).to eq("January 15, 2027, from 18:00 to 19:30")
      end

      context "when the meeting lasts several days" do
        let(:end_time) { Time.zone.local(2027, 1, 16, 13, 0) }

        it "shows the start and the end" do
          expect(helper.registration_form_dates(meeting)).to eq("from 15/01/2027 18:00 to 16/01/2027 13:00")
        end
      end
    end

    describe "#registration_form_location" do
      it "shows the place and the address" do
        expect(helper.registration_form_location(meeting)).to eq("Civic centre, Carrer Major 1")
      end

      context "when the meeting is online" do
        let(:type_of_meeting) { :online }

        it { expect(helper.registration_form_location(meeting)).to eq("Online") }
      end

      context "when the meeting is hybrid" do
        let(:type_of_meeting) { :hybrid }

        it { expect(helper.registration_form_location(meeting)).to eq("Civic centre, Carrer Major 1 and online") }

        it "is online when it has no place" do
          meeting.update!(location: { en: "" }, address: "")

          expect(helper.registration_form_location(meeting)).to eq("Online")
        end
      end
    end
  end
end
