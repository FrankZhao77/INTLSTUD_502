<!-- AI-assisted document — see README "AI and LLM Disclaimer". -->

# ISA Alumni Directory: support and handoff note

For ISA's current and future managers. The complete operating instructions are
also available directly in manager **Help → Maintaining the site**, including
email, Translate, support, sign-in, troubleshooting and recovery. GitHub access
is not required to use the website guide.

## Who to contact after the course ends

- Use the monitored address displayed under **Help → Getting help**.
  `SUPPORT_EMAIL` controls the Help/access-denial contact. If absent, the fallback
  is `frankzhao@tamu.edu`; a blank or whitespace-only value does not use it.
- An authorized Heroku administrator changes the contact in **Settings → Config
  Vars**. Reload Help, check its mail link, and send an ordinary test message.
- This setting does **not** configure SMTP, change `MAIL_FROM`, or set an
  approval-email Reply-To header. Replies normally go to the sending address.
- Record the post-course support owner and agreed availability in the handoff
  email. A configured address does not promise indefinite service.
- App managers handle approvals and profile corrections. Heroku, Google Cloud
  and mailbox administrators handle releases, credentials, access and billing.

## Where things are kept

- Site address: https://isa-alumni-production-8eaccc654221.herokuapp.com/
- User and administrator guide: **Help** at the top of every page of the site.
- Code: https://github.com/FrankZhao77/INTLSTUD_502
- Known issues: https://github.com/FrankZhao77/INTLSTUD_502/issues
- If repository access fails or shows 404, use the in-app guide and email its
  support contact. Ask a repository administrator for access or an offline copy.

The header highlights the current section while keeping the signed-in person's
name and role visible. A member's own record and edit form highlight **My profile**;
an unlinked member's creation form highlights **Create my profile** until saved.
**Directory**, **Users**, and **Help** highlight their respective sections.

## How to report a problem

Email the support address with the page or feature involved, what you were trying
to do, and any error message. Do not include passwords or private personal details.

## Service access and costs

At handoff, record four named custodians: Heroku; Google Cloud (identify both
OAuth and Translate projects if separate); the Gmail sender; and support emails.
Review actual resources, plans, billing responsibility and alerts with authorized
administrators. This guide does not assert that ISA already owns those accounts.
An app-manager role does not grant platform administration or transfer billing.

### Heroku (site and database)

The app and its Postgres database run on Heroku. To check costs, open the app in the
Heroku dashboard and review its resources and the account's billing page.

Inspect available backups, timestamps and retention in the app's PostgreSQL add-on.
Before schema/data work, verify a recent restorable backup and arrange a rehearsal
in an isolated database. Backups contain alumni information; restrict access.
A restore can replace data and lose changes since the backup. An authorized
database operator must plan it separately, never as a production demonstration.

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

Identical position titles and start years are allowed as independent history entries,
including entries without a start year. Edit or remove the intended entry only.
The repeated-position migration removes the old unique index; rollback refuses
when case-insensitive title/start-year duplicates with a supplied start year would
violate that index. It never deletes or rewrites histories. Do not remove real
history to force a rollback. Entries with no start year do not conflict under the
original index's NULL semantics.

### Google sign-in

Google sign-in uses an OAuth client in a Google Cloud project. Its allowed callback
URL must include `https://<site address>/auth/google_oauth2/callback`. The client ID
and secret are stored in the Heroku app's config, never in the code.

The Heroku config names are `GOOGLE_OAUTH_CLIENT_ID` and
`GOOGLE_OAUTH_CLIENT_SECRET`. These are not Translate API credentials. Moving
translation does not move OAuth. The OAuth project administrator must check the
web client's callback URI and consent-screen/audience policy for each environment.
Before rotating credentials, retain a recovery route through Heroku and verify a
real approved manager can sign in afterward.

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

### Google Translate

Use manager **Help → Set up Google Translate under ISA's account**
(`/help#translate-setup`) for the same steps on the website.

1. Sign in to Google Cloud Console with an ISA-controlled account. Create and
   select a project, then link the intended billing account.
2. Under **APIs & Services → Library**, enable **Cloud Translation API**.
3. Under **APIs & Services → Credentials**, create an API key restricted to
   **Cloud Translation API**. Do not apply website/HTTP-referrer restrictions:
   requests come from Rails on Heroku, not the browser. Keep the key private.
4. Review **Quotas & System Limits** and lower available daily character and
   per-minute/request quotas to the intended usage. Set billing budget alerts
   and recipients separately. Alerts are not hard spending caps; quotas do not
   guarantee an exact monetary ceiling.
5. In the correct Heroku app's **Settings → Config Vars**, replace
   `GOOGLE_TRANSLATE_API_KEY`. This restarts the app without a code deployment.
6. Verify non-English translation of uncached static text, then switch to English.
   Names and entered details must remain unchanged. Check the new project's API
   usage: cached text alone does not prove the replacement key works.
7. Only after verification, have the old project's administrator retire the old
   key, first checking that no other app depends on it. Record the new owner and
   billing responsibility. If ISA's project is not ready, agree on a setup owner
   and date and keep the team key until the replacement works.

Monitor API usage, quotas and billing. On translation failure the previous
language remains and an error is shown; choosing English does not call Google.
Test provider-failure recovery in non-production, not by breaking the live site.

### Approval emails

The selected project mailbox is `isa.alumni.directory@gmail.com`, displayed as
**ISA Alumni Directory**. This is the sender identity, not proof of ISA ownership.
Manager **Help → Set up approval emails** (`/help#email-setup`) contains the
configuration steps without requiring repository access.

1. The mailbox custodian enables Google **2-Step Verification** and verifies
   authorized recovery access.
2. Create an app password at https://myaccount.google.com/apppasswords — not the
   normal Google password. If organizational policy hides app passwords, contact
   the mail administrator; do not disable security.
3. An authorized Heroku administrator sets these values in the intended app:
   - `SMTP_ADDRESS`: `smtp.gmail.com`
   - `SMTP_PORT`: `587` (username/password authentication with STARTTLS)
   - `SMTP_USERNAME`: `isa.alumni.directory@gmail.com`
   - `SMTP_PASSWORD`: the app password, without display spaces
   - `MAIL_FROM`: `ISA Alumni Directory <isa.alumni.directory@gmail.com>`
   - `APP_HOST`: the site's hostname, without scheme, path or trailing slash.
     Current production hostname: `isa-alumni-production-8eaccc654221.herokuapp.com`.
4. Remove leading/trailing whitespace or newlines from configuration values.
   Saving config restarts the app; no code deployment is needed.
5. Approve one authorized test request and inspect the real recipient inbox/spam
   folder, sender, HTTPS link and same-Google-account instruction. Check the
   sender's inbox for bounces. A local preview is not delivery evidence.
6. For a replacement sender, update its username, app password and authorized
   `MAIL_FROM` together. Verify receipt before retiring the old credentials.

For a TAMU or other organizational mailbox, obtain a compatible approved SMTP
service and authorized sender identity from its administrator. An OAuth-only mail
service needs a reviewed application change; changing the displayed From address
alone does not configure authenticated sending.

Set `APP_HOST` separately for staging and production so mail never links to the
wrong environment. Links use HTTPS. Keep the app password out of email, chat,
and Git. Changing the account's password cancels its app passwords, so repeat
steps 2 and 3 when that happens.

Without both `SMTP_ADDRESS` and `APP_HOST`, production mail delivery is disabled.
Approval still succeeds and the manager sees a warning to notify the person
directly. A delivery failure likewise does not undo approval. An email that Gmail
accepts but later bounces shows no message on the site; the bounce goes to the
Gmail inbox.

The app has no automatic mail retry or resend button. Notify an approved person
directly if delivery fails; do not delete/recreate or reapprove the account.

### Common problems

- **Approved, no email:** verify approval remains valid; notify the person,
  inspect SMTP/host values, whitespace and app-password validity, then check
  spam/bounces and service logs. Never share credentials or private log contents.
- **Translation fails:** choose English, then check billing, API enablement,
  key restrictions and quotas. Verify uncached text after a fix.
- **Google callback error:** the OAuth administrator checks the exact site
  hostname/redirect URI, client settings and account/audience policy.
- **Google succeeds, Directory denied:** a manager checks request approval,
  active status and removed linked profile. Restore and reactivate separately
  if both apply; changing a role does not approve access.
- **No profile or wrong link:** verify identity and existing records before
  linking; do not create duplicates or overwrite another person's account link.
- **Site down/bad release:** record the environment, release, time and error;
  follow the restart/rollback instructions. Never reset or seed production.

### Dependency security checks

Before release, run `bundle exec bundler-audit check --update` in the project's
Docker environment. The November 2026 sanitizer advisories require Loofah 2.25.3
or later, Nokogiri 1.19.5 or later, and rails-html-sanitizer 1.7.2 or later.
Use reviewed patch updates to `Gemfile.lock`, then rerun application tests and
security checks. Do not suppress these advisories to obtain a passing result.

## Passing the site to next year's managers

1. Approve the incoming person's request if necessary, then set their role to
   Manager under **Users**. Keep at least two approved, active managers.
2. Deactivated/removed users must contact ISA, not request access again. Restore
   a removed linked profile and separately reactivate its account when needed.
3. Share the site and Help links, support contact, operating documents, known
   issues and accepted handoff email. Confirm the recipient can find and use them.
4. Existing Heroku, Google Cloud, mailbox and repository administrators grant
   the appropriate platform access separately. Verify incoming sign-in, billing
   alerts, 2FA/recovery and secure credential custody before removing old access.
   Never transfer secrets through ordinary email, screenshots or GitHub issues.

Removing a linked alumni record blocks that person's sign-in and new access
requests, including legacy public-test accounts and pending requests awaiting
approval. They must contact ISA. Restore the record to restore its access
eligibility; if the account was separately deactivated in **Users**, a manager
must also reactivate it there. Restoring a record never overrides that independent
account decision.
