<!-- AI-assisted document — see README "AI and LLM Disclaimer". -->

# Heroku pipeline

## Environments and access

- Production: https://isa-alumni-production-8eaccc654221.herokuapp.com/
- Staging: https://isa-alumni-staging-frank-afc5f196de95.herokuapp.com/
- Pipeline: https://dashboard.heroku.com/pipelines/52e7deeb-2aea-451a-804a-218a215c4ab1
- Customer-facing operating instructions are in **Help → Maintaining the site**,
  including while signed out. Give incoming operators an offline copy of the
  [support note](support-handoff.md) so website downtime does not hide recovery,
  ownership, email, Translate or Google sign-in instructions.

Directory manager access does not grant Heroku, Google Cloud, Gmail or repository
administration. Existing service administrators must grant and verify access
separately. Review current resources, plans, billing and backup status in the
authorized dashboards; this guide is not evidence of completed account transfer
or a current restorable production backup.

At the December 2026 handoff, production deploys customer-owned
`christapaull/Isa-Alumni` `main` through its GitHub connection, not team-repository
`main`. The earlier inspection recorded `test` auto-deploying to staging and only
staging attached to the pipeline; that historical observation is not permission
to promote `test`. Confirm current connection/settings before every release.
Merging a PR is not proof of deployment. Wiring changes require owner approval.

Deploy with the Heroku Ruby buildpack on heroku-24. This import-map application
does not need Node, package.json or Yarn. Keep each app's configuration and database
separate; code deployment does not copy them. Never restore staging data into
production or copy a local `.env` into a deployed app.

## Branch flow and release gate

The current handoff flow is **feature branch → reviewed PR → team main**.
Gaston performs merges and customer-repository synchronization; the production
owner deploys the accepted customer `main` SHA. Require review and all six CI
checks (`scan_ruby`, `scan_js`, `lint`, `test`, `system-test`, `coverage`).
The earlier `feature/* → test → main` process is historical, not the current gate.
Verify the accepted revision in an appropriate staging environment without
importing disputed behavior from `test`; do not bypass checks.

**Historical November 4 Help and security release exception:** PR #98 is based directly on production `main`,
not on `test`, to avoid importing the disputed required-position-year change.
At the November 4 GitHub check, `main` was `78586629` (optional years), while `test`
was `de48891` (PR #95's required-year behavior); the corrective PR #97 was closed.
Do not promote `test` wholesale just to publish the Help guide. Review the actual
diff and customer-approved behavior before any later promotion. These are source
ref observations, not a fresh assertion of Heroku's deployed release.

That November release also patches Rails and its framework gems from `8.1.3.1` to
`8.1.4.1`, the fixed version required by the November 4 dependency audit.
The Gemfile requires at least `8.1.4.1` within Rails 8.1; deploy the committed
lockfile. No application behavior, schema or position-year requirements change.
Recheck all six CI jobs on the patched revision before merging; do not suppress
advisories or reuse the earlier Help-only revision's check results.

Use [the complete UAT v4 checklist](../UAT_V4_CHECKLIST.md), with 151 criteria, as
the accepted basis specified by the team/customer decision. Both position years
are optional, title-only entries are valid, and end-only years display alone.
Local evidence and unchecked checklist boxes are not customer signoff; record
actual training, ownership, email receipt and deployed acceptance separately.

Check the full code/migration diff and each environment's settings before release.
A green feature PR, merged branch and successful deployed release are three
different facts. Record their SHAs and evidence independently.

## Configuration

- `Procfile` starts Puma and runs migrations in the release phase.
- `app.json` configures review apps with their own Essential-0 Postgres database
  and generated `SECRET_KEY_BASE`. Provisioning incurs charges unless covered
  by account credits. Check the dashboard price before creating resources.
- Use `RAILS_ENV=production` for staging, review, and production apps. The Git
  branch named `test` is distinct from Rails' test environment.
- Heroku supplies `DATABASE_URL`. When present, the production configuration
  uses a single database. The application's current cache and job configuration
  does not use the separate Solid databases.
- A manually created staging/production app also needs its own Postgres add-on,
  Ruby buildpack, and `SECRET_KEY_BASE`. Set `RAILS_SERVE_STATIC_FILES=true` and
  `WEB_CONCURRENCY=1`. Never commit secrets or copy the local `.env` to Heroku.
- The directory and Google sign-in are merged into `main`. A staging login page
  alone does not verify OAuth configuration, account provisioning, or role access.
- OAuth uses `GOOGLE_OAUTH_CLIENT_ID` and `GOOGLE_OAUTH_CLIENT_SECRET`. Each app
  needs its exact `https://<hostname>/auth/google_oauth2/callback` allowlisted in
  the intended OAuth web client. Moving Translate does not move OAuth.
- Translation uses `GOOGLE_TRANSLATE_API_KEY`. Follow Help or
  [the Translate procedure](support-handoff.md#google-translate) for ISA project
  ownership, billing, API restrictions, quotas, verification and old-key retirement.
- `SUPPORT_EMAIL` sets the Help/access-denial contact. Use a monitored nonblank
  address; absent uses `frankzhao@tamu.edu`, while blank does not. It does not set
  approval-email From or Reply-To.
- Approval mail requires `APP_HOST` (hostname only), `SMTP_ADDRESS`, `SMTP_PORT`,
  `SMTP_USERNAME`, `SMTP_PASSWORD` and `MAIL_FROM`. For the selected Gmail sender,
  use `smtp.gmail.com`, port 587, the full address and a Google app password.
  See [email setup](support-handoff.md#approval-emails). Keep values free of
  surrounding whitespace. The app uses username/password SMTP with STARTTLS.
- Without `APP_HOST` and `SMTP_ADDRESS`, delivery is disabled; approval still
  succeeds and the manager is warned. SMTP failure does not reverse approval.
  There is no automatic retry/resend. Notify the person and investigate settings,
  logs, spam and bounces. Verify an actual received message after changes.
- Config updates restart the app without a code deployment. Keep secret values out
  of logs, screenshots, email, Git and acceptance evidence.
- Every app, including staging, uses approved, active accounts and stored roles.

## Deployment workflow

1. Open feature PRs against team `main`; Gaston merges after review and all six
   CI checks pass. Verify the exact accepted SHA on staging with owner-approved
   deployment settings; do not assume historical `test` auto-deployment contains it.
2. Verify `/` and `/up`, then perform authorized normal-role smoke checks with
   real Google accounts on ordinary staging. A redirect to Google or a synthetic
   callback does not prove a completed OAuth login. Use synthetic directory
   records, never real alumni personal data, for evidence.
3. Review the full accepted-revision diff, migration inventory, per-app ENV
   requirements, and rollback compatibility before approving promotion.
   Capture and verify a restorable production backup before deployment. Review
   the intentional two-role consolidation and position-lookup conversion:
   the latter drops the lookup table after copying used titles, so descriptions,
   unused lookup rows and lookup identifiers need an archive or explicitly
   approved treatment. Do not claim every datum is preserved by the migration.
   The current schema includes full access-request profiles, sharing preferences,
   optional position years and repeated terms. Review actual database migration
   versions rather than inferring them from branch ancestry.
4. After Gaston merges and synchronizes the customer repository, the production
   owner deploys the accepted customer `main` revision through the customer GitHub
   connection. Confirm current deployment settings and matching SHAs first.
   Do not substitute team `main` or pipeline promotion; any wiring change needs
   separate owner approval.
5. The `Procfile` release phase runs `bundle exec rails db:migrate` against
   the target app's database before the new release serves traffic. A failed
   release must be investigated, not bypassed with seeds or schema loading.
6. Record the successful production release, full slug/build SHA, CI links,
   and authorized post-deploy smoke evidence. Config and database contents
   are not promoted with the code.

Review apps are optional, isolated, and billable. `app.json` selects the Ruby
buildpack, heroku-24, and Essential-0 Postgres. Do not create apps, add-ons,
or pipeline attachments as part of documentation preparation.

### Backup verification

An authorized database operator checks the intended app's PostgreSQL add-on for
available backups, their timestamps and retention. Capture a recent backup before
schema/data changes and establish that it is restorable in a separate isolated
database. Restrict access to backup files and links because they contain personal
information. Do not claim a historical rehearsal establishes today's backup.

A production data restore is a separate approved operation: record the chosen
backup, affected app, expected data loss since that backup, and verification plan.
Do not run a restore merely to demonstrate handoff, reset the database, or use
seeds as a repair. Code rollback does not recover deleted database contents.

### Release rollback

Prefer a reviewed revert or forward fix and a new deployment for faulty code.
Only when necessary, an authorized owner can select a known-good, schema-compatible
release with `heroku releases:rollback vNN --app isa-alumni-production` (replace
`vNN` only after inspecting release history and planning configuration reconciliation).
A code rollback does not undo migrations, restore database contents, or reverse
add-on provisioning. It does restore old config vars, **including add-on-related
values** such as `DATABASE_URL`. Those values may be invalid after credential
rotation or an add-on change.

Before rollback, privately compare current and target-release settings and have
the relevant administrators identify the correct current service credentials.
Immediately afterward, reconcile `DATABASE_URL` and other attachment vars with the
currently provisioned resources; preserve the intended OAuth, mail, translation and
security settings. Never print secrets in evidence. Verify database connectivity,
sign-in, authorization and affected integrations, then record the resulting release.
If compatibility or correct configuration is uncertain, stop and seek a reviewed
forward fix. See the [operator procedure](support-handoff.md#heroku-site-and-database)
and [Heroku's rollback rules](https://devcenter.heroku.com/articles/releases#rollback).
Do not blindly choose old public-testing releases, run down migrations, copy
databases or seed production to recover a release.

OAuth requires per-app callback URLs and credentials before deployed sign-in
can be verified. Uploaded files will need persistent object storage before
use on Heroku, and Action Cable requires a configured supported backend if enabled.

## Earlier public feature testing (removed)

Staging used to open Google entry and session-only role previews through
`PUBLIC_MANAGER_TESTING`. That mode has been removed from the code, so the
variable has no effect and can be deleted from the staging app. The screenshots in
`docs/evidence/SPRINT2/STAGING_FEATURE_TESTING/` record how it behaved at the time.

Accounts created during that testing keep `users.public_test_account=true` and show
as **Awaiting approval**. They cannot sign in until they request access and a manager
approves them, which keeps their user ID and profile. Keep the column and its
migration, and do not bulk approve or delete those accounts.

Do not roll back to a release from before this removal while that variable is still
set, because the old code would reopen public entry. Do not roll back to the older
isolated-workspace release at all: its sandbox user IDs could be read as real account
IDs, and staging's session key was rotated to prevent that.

## References

- https://devcenter.heroku.com/articles/getting-started-with-rails8
- https://devcenter.heroku.com/articles/github-integration-review-apps
- https://devcenter.heroku.com/articles/heroku-ci-in-dyno-databases
