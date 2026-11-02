<!-- AI-assisted document — see README "AI and LLM Disclaimer". -->

# ISA Alumni Directory: support and handoff note

For ISA's current and future managers. Give this page to the customer at the
training walkthrough. Items marked **TEAM TO CONFIRM** must be filled in by the
team before handoff; they are not yet decided.

## Who to contact after the course ends

- Person responsible for the site after the semester: **TEAM TO CONFIRM**
- Support email shown in the app's Help guide (`SUPPORT_EMAIL` setting):
  **TEAM TO CONFIRM** that this is an address ISA keeps. Change it in the Heroku
  app's config when it changes.

## Where things are kept

- Site address: https://isa-alumni-production-8eaccc654221.herokuapp.com/
- User and administrator guide: **Help** at the top of every page of the site.
- Code: https://github.com/FrankZhao77/INTLSTUD_502
  **TEAM TO CONFIRM** who owns this repository after handoff.
- Known issues: **TEAM TO CONFIRM** where the list is kept.

## How to report a problem

Email the support address with the page or feature involved, what you were trying
to do, and any error message. Do not include passwords or private personal details.

## Services ISA pays for or owns

Confirm the current plan and cost with the customer at training; this note does
not state prices because they change.

### Heroku (site and database)

The app and its Postgres database run on Heroku. To check costs, open the app in the
Heroku dashboard and review its resources and the account's billing page.

To restore a previous version if a change causes a problem:

1. In the Heroku dashboard, open the production app and go to its activity list.
2. Choose the last release that worked and roll back to it.
3. Check that you can sign in and that the directory loads.

A rollback restores the code and settings, not the database, so new records stay.
Very old releases may not work with the current database. If unsure, ask the
responsible person first. Details are in `docs/heroku-pipeline.md`.

### Google sign-in

Google sign-in uses an OAuth client in a Google Cloud project. Its allowed callback
URL must include `https://<site address>/auth/google_oauth2/callback`. The client ID
and secret are stored in the Heroku app's config, never in the code.

### Google Translate

The language selector uses the Cloud Translation API. It currently runs on a team
member's account. To move it to an ISA-owned account:

1. Create a Google Cloud project under an ISA-owned account and enable billing.
2. Enable the **Cloud Translation API** and create an API key restricted to it. Do
   not add website restrictions, because requests come from the server.
3. Set a budget alert and a daily quota limit so costs stay under ISA's spending limit.
4. Set `GOOGLE_TRANSLATE_API_KEY` to the new key in the Heroku app's config.
5. Choose another language on the site to confirm it works.
6. Delete the old key from the team member's project.

To check usage, open the Cloud Translation API's metrics and the project's billing
report in Google Cloud. If the limit is reached, the site keeps working in English
and shows an error when translating text it has not cached.

### Approval emails

Approval emails are sent from a Gmail account ISA owns. To set it up or move it to a
new account:

1. Sign in to the ISA Gmail account and turn on 2-Step Verification.
2. In the Google Account's security settings, create an app password for this site.
3. In the Heroku app's config, set:
   - `SMTP_ADDRESS`: `smtp.gmail.com`
   - `SMTP_PORT`: `587`
   - `SMTP_USERNAME`: the full Gmail address
   - `SMTP_PASSWORD`: the app password, without spaces
   - `MAIL_FROM`: `ISA Alumni Directory <the Gmail address>`
4. Approve a test request sent from a Google account you can check, and confirm the
   email arrives. Also look in the sender's Sent folder and inbox for bounce messages.

Keep the app password out of email, chat, and Git. Changing the account's password
cancels its app passwords, so repeat steps 2 and 3 when that happens.

If email is not set up or fails to send, the approval still works and the manager sees
a message saying the email could not be sent. Tell that person directly. An email that
Gmail accepts but later bounces shows no message on the site; the bounce goes to the
Gmail inbox.

## Passing the site to next year's managers

1. A current manager opens **Users** and sets the new person's role to Manager. They
   must request access first if they do not have an account.
2. Keep at least two managers. The site refuses to remove the last active one.
3. Share this note and the site address, and show them **Help**.
4. Add the new person to the Heroku and Google Cloud accounts, and remove people who
   have left.
