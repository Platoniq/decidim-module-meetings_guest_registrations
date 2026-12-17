# Decidim::MeetingsGuestRegistrations

[![[CI] Lint](https://github.com/Platoniq/decidim-module-meetings_guest_registrations/actions/workflows/lint.yml/badge.svg)](https://github.com/Platoniq/decidim-module-meetings_guest_registrations/actions/workflows/lint.yml)
[![[CI] Test](https://github.com/Platoniq/decidim-module-meetings_guest_registrations/actions/workflows/test.yml/badge.svg)](https://github.com/Platoniq/decidim-module-meetings_guest_registrations/actions/workflows/test.yml)
[![Coverage Status](https://coveralls.io/repos/github/Platoniq/decidim-module-meetings_guest_registrations/badge.svg?branch=main)](https://coveralls.io/github/Platoniq/decidim-module-meetings_guest_registrations?branch=main)

Registrations to Decidim meetings for unregistered users (people without an account or without a session).

In the meetings that enable it, a visitor without session can register by giving their name and surname and email. Signed in participants keep using the regular Decidim flow.

## How it works

- All registrations, with or without account, live in `decidim_meetings_registrations`. Capacity, waiting list, registration codes, QR, the admin list and "mark as attendee" keep working on a single table.
- Guest registrations have `decidim_user_id = NULL`. Their personal data is in `decidim_meetings_guest_registrations`, one row per registration, encrypted with `Decidim::AttributeEncryptor` (based on `secret_key_base`).
- One registration per email and meeting, enforced with a unique index on a HMAC of the normalized email (the key is derived from `secret_key_base`).
- The same person cannot take two places. A guest cannot register with the email of a guest or a user already registered to the meeting. The form answers as if the registration had been made and the owner of the address gets an e-mail saying they were already registered, so the form does not reveal who attends a meeting. When a signed in user joins a meeting where they registered as a guest with the same email, the user takes over that registration: it keeps its status, code and place in the waiting list, and the guest data is deleted. Guest emails are not confirmed, so rejecting the user would let anyone block them by registering their email first. Only confirmed accounts take over a guest registration.
- Guests receive e-mails in the language they used to register and in the time zone of the organization: confirmation (with `.ics`, QR if registration codes are enabled, custom content and a cancellation link), waiting list, place obtained from the waiting list, changes of date, time or place, cancellation of the meeting (withdrawn, unpublished or trashed), the reminder before the meeting (with the custom reminder message, if any) and the confirmation of their own cancellation.
- The e-mails about a registration include, next to the cancellation link, a link to turn off the notifications of the meeting. It opens a confirmation page and nothing changes until the guest presses the button (some e-mail clients open the links). Afterwards the guest gets no e-mails about changes, cancellation or reminders of that meeting, and the registration stays active. The link uses its own `generates_token_for` purpose, so it cannot cancel the registration.
- Online and hybrid meetings: registered guests get the online meeting link by e-mail (confirmation, changes and reminder), because the meeting page only shows it to signed in or registered users when its access is restricted.
- Nothing is sent about a meeting that is no longer active (unpublished, withdrawn, hidden or trashed), apart from the cancellation itself.
- While the component or the participatory space is unpublished, the changes and the reminder are not sent (the same filter Decidim applies to followers). It is taken as temporary: no cancellation is sent. The e-mails about the guest's own registration are still sent (for example, the place after leaving the waiting list), as Decidim does for users.
- Unpublishing a meeting cancels it for guests, also while its component or space is unpublished: they get the cancellation e-mail and their registrations are deleted. If the meeting is published again, they have to register again.
- The cancellation link uses `generates_token_for`; it stops working when the registration is destroyed. A registration cannot be cancelled once the meeting has started or the attendance has been validated. In a withdrawn meeting the guest can still cancel (and so delete their data), but the waiting list is not promoted.
- Jobs and e-mails are enqueued after the transaction commits. When a job has to carry guest data (the registration no longer exists), the data is encrypted with `Decidim::AttributeEncryptor`, so it is not in clear in the logs or in the queue. Name and email are also filtered from the request logs.
- Guests never appear in the public list of attendees and do not count in the "Participants" statistic of the space.

## Admin

In the registrations settings of a meeting there is a new option, **Allow unregistered users to register to the meeting** (disabled by default). Its texts follow the ones of the surveys ("Allow unregistered users to respond to the survey").

The data protection information is the Decidim **Registration terms** field, which is already mandatory when registrations are enabled. The guest registration form shows a single checkbox ("I have read and understood the privacy policy and I accept the processing of my data.") with that text below, as the surveys do. The registration form of signed in users shows the same text below the Decidim checkbox ("By participating you accept its Terms of Service"), with or without questions: the form has no terms of service of its own. Without a registration form, the registration modal of signed in users has the same mandatory checkbox above the terms.

The option cannot be enabled when the `join` or `join_waitlist` actions require a verification available in the organization, at component or at meeting level: a guest has no account to be verified. If a verification is added later, guest registrations stop working and the registrations settings page shows a warning.

Copying a meeting copies these settings too.

### Registration form

The registration form of a meeting has the tabs of the surveys. The "Registration form" button of the registrations page opens it, and the "Manage questions" button is replaced by the tabs:

- **Main**: title and description of the form. The Decidim "Terms of service" field is not shown: the meeting **Registration terms** are used. They start with the ones made from the meeting, so the admin sees what participants will see: "Registration for" followed by the title of the meeting, and its date, time and location. They are saved as they are and do not follow later changes of the meeting (the tab reminds the admin to review the description). Unlike the surveys, the title is optional: a form saved without title or description shows the ones made from the meeting at that moment. Both apply to the form with and without session.
- **Questions**: the questions of the form (as in Decidim, including choosing a template). When unregistered users can register, the name and email they always answer are shown above the questions as fixed and mandatory fields. They are not questions of the questionnaire: they cannot be edited, removed or moved, they are not numbered, and they do not prevent choosing a template.
- **Responses**: the people who responded the registration form, registered or not, with the "User status" column (Registered / Unregistered), as the responses tab of the surveys. The detail shows the name and email (from the account, or from the guest data) and the responses. The tab shows how many people responded. Cancelled registrations do not appear, because their responses are deleted with them.
- **Settings**: the registration period ("Registrations accepted from" and "Registrations accepted until", both optional). Outside the period nobody can register, with or without an account: the button is not shown and the forms do not accept registrations. The "Join" link of the invitations sent by the admins still registers the invited user.

  The settings tab also has an **Announcement**, shown above the registration form (of guests, and of users when the meeting has a registration form), as the announcement of the surveys.

  It also has **Delete registration data**, which the admin uses when they decide (nothing is deleted automatically; the 3 months of the Decidim privacy warning are a recommendation). After a confirmation it deletes the registrations of unregistered users (name and email) and the registration form responses of every registration. Registrations of users are kept, because "Show my attendance publicly" is stored in the registration: deleting it would remove them from the public list of attendees. Guests are not e-mailed. If the meeting has not started yet, the freed places go to the waiting list. The action is in the admin log, and the questions of the form become editable again (Decidim only lets them be edited while there are no responses).

The list of registrations shows the type (registered or unregistered), and the export includes the guest data, type and the registration form responses of guests.

## Installation

Add the gem to the application's Gemfile:

```ruby
gem "decidim-meetings_guest_registrations", git: "https://github.com/Platoniq/decidim-module-meetings_guest_registrations"
```

Install and run the migrations:

```bash
bundle
bin/rails decidim_meetings_guest_registrations:install:migrations
bin/rails db:migrate
```

**Rollback warning**: rolling back `ChangeRegistrationsUserNullForGuestRegistrations` deletes every guest registration, because `decidim_user_id` cannot be `NOT NULL` again while they exist.

## Overrides

Ruby classes are extended by prepending `*Override` modules in `config.to_prepare` (see `lib/decidim/meetings_guest_registrations/engine.rb`).

Views are changed with [deface](https://github.com/spree/deface), in `app/overrides/`:

- `decidim/meetings/admin/registrations/_form`: the new option, right after "Registrations enabled", and the warning when it has no effect.
- `decidim/forms/questionnaires/_questionnaire`: the meeting "Registration terms" below the terms checkbox, instead of the terms of the questionnaire. Only for meetings.
- `decidim/forms/questionnaires/show`: the title and description of the registration form (see above), its announcement and, when the form has no questions, the "Show my attendance publicly" and terms checkboxes instead of the "No questions configured" message (Decidim does not let signed in users register to an enabled form without questions). Only for meetings.
- `decidim/meetings/admin/registrations/edit`: removes the "Manage questions" button, replaced by the tabs of the registration form.
- `decidim/meetings/admin/registrations_attendees/index`: type column, and preloading of users and guest data.

The pages of the registration form use the module templates (`app/views/decidim/meetings_guest_registrations/admin/registration_form/`), which add the tabs to the core ones. `RegistrationFormController` is extended to use them and to stay in the tab after saving.

Deface does not apply to cell templates, so the module owns copies of `decidim/meetings/join_meeting_button/show.erb`, `waitlist_button.erb` and `registration_modal.erb` (`app/cells/`). The first two are the core templates plus one branch that takes visitors to the guest form. The modal (used by signed in users when the meeting has no registration form) adds the mandatory terms checkbox, also checked by `JoinMeetingForm` and by the `create` and `join_waitlist` actions. The changes are marked with `Added by decidim-meetings_guest_registrations`.

The module cell path goes right before the decidim-meetings one, so an application copy of these templates wins over the module. If your application overrides them, add the guest branch to your copy:

```erb
<% elsif guest_registration_available? %>
  <%= link_to i18n_join_text, guest_registration_path, class: button_classes %>
```

Some overrides protect guest data from visitors without session, because the core looks registrations up by user and `user: nil` matches every guest:

- `Meeting#has_registration_for?(nil)` returns `false`.
- `MeetingsController#registration` returns `nil` without session, so the meeting page never shows a guest's registration code or QR.
- The `join`, `join_waitlist`, `leave` and `decline_invitation` permissions require a user, and `LeaveMeeting` does nothing without one. Otherwise a visitor could destroy a guest registration and the registration form responses of every guest.

Other code that queries `decidim_meetings_registrations` by user (other modules, application code) may need the same care.

The public guest pages are served by `Decidim::Meetings::GuestRegistrationsController`, routed inside the meetings component engine (`/meetings/:meeting_id/guest_registration`).

`spec/lib/overrides_spec.rb` keeps the MD5 of every overridden file of the Decidim gems. When it fails after a Decidim update, review the changes in the core file, update the matching override and then the checksum.

## Limitations

- The email is not confirmed: the place is booked when the form is sent. The form has an invisible captcha and one registration per email and meeting.
- Guests cannot turn their registration into an account.

## Testing

```bash
bundle exec rake test_app
bundle exec rspec
```

Code coverage is measured with SimpleCov (shipped with `decidim-dev`), as in Decidim: it runs when `SIMPLECOV` is set and is configured in `.simplecov`.

```bash
SIMPLECOV=true bundle exec rspec   # HTML report in coverage/index.html
```

## Linting

```bash
bundle exec rubocop
bundle exec erb_lint --lint-all   # views, cells and deface overrides
npm ci && npm run linthtml        # HTML of the same templates
```

## License

This engine is distributed under the GNU AFFERO GENERAL PUBLIC LICENSE.
