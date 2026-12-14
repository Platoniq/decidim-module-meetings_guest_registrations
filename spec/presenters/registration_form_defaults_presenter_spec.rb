# frozen_string_literal: true

require "spec_helper"

module Decidim::MeetingsGuestRegistrations
  describe RegistrationFormDefaultsPresenter do
    subject(:presenter) { described_class.new(meeting) }

    let(:meeting) do
      create(:meeting,
             title: { en: "Assembly <b>2027</b>", ca: "Assemblea" },
             type_of_meeting:,
             location: { en: "Civic centre" },
             address: "Carrer Major 1",
             start_time: Time.zone.local(2027, 1, 15, 18, 0),
             end_time:)
    end
    let(:type_of_meeting) { :in_person }
    let(:end_time) { Time.zone.local(2027, 1, 15, 19, 30) }

    describe "#title" do
      it "is made from the title of the meeting" do
        expect(presenter.title).to eq("Registration for \"Assembly <b>2027</b>\"")
      end

      it "has one per locale" do
        expect(presenter.titles([:en, :ca])).to eq("en" => "Registration for \"Assembly <b>2027</b>\"", "ca" => "Inscripció a «Assemblea»")
      end
    end

    describe "#description" do
      it "has the date, the time and the location, escaped" do
        meeting.update!(location: { en: "Civic <centre>" })

        expect(presenter.description).to eq(
          "<p><strong>Date and time:</strong> January 15, 2027, from 18:00 to 19:30</p>" \
          "<p><strong>Location:</strong> Civic &lt;centre&gt;, Carrer Major 1</p>"
        )
      end

      it "has one per locale" do
        expect(presenter.descriptions([:ca])["ca"]).to include("<strong>Data i hora:</strong>")
      end
    end

    describe "#dates" do
      it "shows the day once for a meeting of one day" do
        expect(presenter.dates).to eq("January 15, 2027, from 18:00 to 19:30")
      end

      context "when the meeting lasts several days" do
        let(:end_time) { Time.zone.local(2027, 1, 16, 13, 0) }

        it "shows the start and the end" do
          expect(presenter.dates).to eq("from 15/01/2027 18:00 to 16/01/2027 13:00")
        end
      end
    end

    describe "#location" do
      it "shows the place and the address" do
        expect(presenter.location).to eq("Civic centre, Carrer Major 1")
      end

      context "when the meeting is online" do
        let(:type_of_meeting) { :online }

        it { expect(presenter.location).to eq("Online") }
      end

      context "when the meeting is hybrid" do
        let(:type_of_meeting) { :hybrid }

        it { expect(presenter.location).to eq("Civic centre, Carrer Major 1 and online") }

        it "is online when it has no place" do
          meeting.update!(location: { en: "" }, address: "")

          expect(presenter.location).to eq("Online")
        end
      end

      context "when an in person meeting has no place" do
        before { meeting.update!(location: { en: "" }, address: "") }

        it "is not shown" do
          expect(presenter.location).to eq("")
          expect(presenter.description).not_to include("Location")
        end
      end
    end
  end
end
