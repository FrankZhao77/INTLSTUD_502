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

The header highlights the current section while keeping the signed-in person's
name and role visible. A member's own record and edit form highlight **My profile**;
an unlinked member's creation form highlights **Create my profile** until saved.
**Directory**, **Users**, and **Help** highlight their respective sections.

## How to report a problem

Email the support address with the page or feature involved, what you were trying
to do, and any error message. Do not include passwords or private personal details.

## Services ISA pays for or owns

Confirm the current plan and cost with the customer at training; this note does
not state prices because they change.

### Heroku (site and database)

The app and its Postgres database run on Heroku. To check costs, open the app in the
Heroku dashboard and review its resources and the account's billing page.

To restart a stalled app without changing its release or data:

1. Confirm the app name and whether it is staging or production before changing anything.
2. Check the Heroku logs and current release. Record the error and release identifier.
3. In the app's **More** menu, choose **Restart all dynos**.
4. Check sign-in, the Directory, and one record. If the problem remains, contact the
   responsible operator rather than resetting the database.

To roll back a faulty release:

1. Record the current release and database migration version. Check which migrations
   ran with the release and whether the previous code supports the current schema.
2. Verify a recent restorable database backup exists before any schema/data work.
   A code rollback is not a database backup or a data-recovery procedure.
3. If the previous release is compatible, select it in the app's activity list and
   choose rollback. If compatibility is uncertain, stop and ask the responsible operator.
4. Check sign-in, Directory search, record display, and manager permissions.

Heroku release rollback restores code and config, not database contents. Never
reset production data to recover from a code change. The optional-position-year
migration deliberately refuses a schema rollback while yearless positions exist;
do not invent years or delete positions to force it through. The earlier free-text
position migration cannot recreate discarded lookup descriptions, unused lookup
rows, original IDs, or case variants. Recovering those requires a pre-migration
backup, not an ordinary migration rollback. See [the deployment guide](heroku-pipeline.md).

New or edited positions require a title and real start year; the end year is
optional, and a start-only term displays "to present". All-empty added rows are
ignored. Existing yearless history remains readable and exportable, and unchanged
terms do not block unrelated profile edits. Editing a legacy term requires its
real start year; removing it remains supported without inventing dates.
Identical position titles and start years are allowed as independent history
entries. Edit or remove the intended entry only.
The repeated-position migration removes the old unique index; rollback refuses
when case-insensitive title/start-year duplicates with a supplied start year would
violate that index. It never deletes or rewrites histories. Do not remove real
history to force a rollback. Entries with no start year do not conflict under the
original index's NULL semantics.

### Google sign-in

Google sign-in uses an OAuth client in a Google Cloud project. Its allowed callback
URL must include `https://<site address>/auth/google_oauth2/callback`. The client ID
and secret are stored in the Heroku app's config, never in the code.

For approved members without a profile, the verified Google display name prefills
the new-profile form for that session only. Members can correct it before saving;
sign-in never replaces saved account or profile names. If Google supplies no name,
the form uses the stored account name. Signing out clears the prefill.

Opening **Create my profile** does not create a record. The member completes the
full profile form and selects **Save**; **Cancel** leaves without saving. If the
person already appears in the Directory, a manager should open that record and
use **Link a member account** instead of creating a duplicate. Only approved,
active members without a linked profile are eligible for that action.

When approving a request by linking an existing profile, matching position titles
(ignoring case and surrounding spaces) and start years reuse the saved term.
A submitted end year fills a blank end year only; saved end years are preserved.

Already-stored requests with legacy yearless positions can still be approved or
rejected without invented dates or lost submitted history. Only transfer of an
unchanged stored submission may retain missing years through the internal Rails
validation context `:stored_submission`; newly created or changed request positions
validate strictly. Do not use this context as a general validation bypass.

Acceptance follows the 144 criteria in **`THIS ONE!!!!!!!.xlsx`** and
[the current checklist](../UAT_CHECKLIST.md), not the historical 151-row v4
checklist. Manager self-removal and last-manager lockout protections remain
additional safety policy; restorable deletion and retained history are unchanged.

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

Approval emails use the ISA-owned Gmail account and a canonical public site hostname.
To set it up or move it to a new account:

1. Sign in to the ISA Gmail account and turn on 2-Step Verification.
2. In the Google Account's security settings, create an app password for this site.
3. In the Heroku app's config, set:
   - `SMTP_ADDRESS`: `smtp.gmail.com`
   - `SMTP_PORT`: `587`
   - `SMTP_USERNAME`: the full Gmail address
   - `SMTP_PASSWORD`: the app password, without spaces
   - `MAIL_FROM`: `ISA Alumni Directory <the Gmail address>`
   - `APP_HOST`: the site's hostname, without a scheme, path, or trailing slash
4. Approve a controlled test request and check the actual inbox, sender, HTTPS
   site link, and same-Google-account instruction. Also check the sender's Sent
   folder and inbox for bounce messages. A local mail preview or test delivery
   does not prove the external service works.

Set `APP_HOST` separately for staging and production so mail never links to the
wrong environment. Links use HTTPS. Keep the app password out of email, chat,
and Git. Changing the account's password cancels its app passwords, so repeat
steps 2 and 3 when that happens.

Without both `SMTP_ADDRESS` and `APP_HOST`, production mail delivery is disabled.
Approval still succeeds and the manager sees a warning to notify the person
directly. A delivery failure likewise does not undo approval. An email that Gmail
accepts but later bounces shows no message on the site; the bounce goes to the
Gmail inbox.

### Dependency security checks

Before release, run `bundle exec bundler-audit check --update` in the project's
Docker environment. The November 2026 sanitizer advisories require Loofah 2.25.3
or later, Nokogiri 1.19.5 or later, and rails-html-sanitizer 1.7.2 or later.
Use reviewed patch updates to `Gemfile.lock`, then rerun application tests and
security checks. Do not suppress these advisories to obtain a passing result.

## Passing the site to next year's managers

1. A current manager opens **Users** and sets the new person's role to Manager. They
   must request access first if they do not have an account.
2. Keep at least two managers. The site refuses to remove the last active one.
   Deactivated people must contact ISA rather than request access again. After their
   verified Google sign-in is refused, that browser cannot reopen the request form;
   signing in with a different eligible Google account starts a fresh session.
3. Share this note and the site address, and show them **Help**.
4. Add the new person to the Heroku and Google Cloud accounts, and remove people who
   have left.

Removing a linked alumni record blocks that person's sign-in and new access
requests, including legacy public-test accounts and pending requests awaiting
approval. They must contact ISA. Restore the record to restore its access
eligibility; if the account was separately deactivated in **Users**, a manager
must also reactivate it there. Restoring a record never overrides that independent
account decision.
