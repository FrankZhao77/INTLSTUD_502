<!-- AI-assisted document — see README "AI and LLM Disclaimer". -->

# Heroku pipeline

## Historical deployment snapshot — 2026-10-13 UTC

- Pipeline: https://dashboard.heroku.com/pipelines/52e7deeb-2aea-451a-804a-218a215c4ab1
- Staging: https://isa-alumni-staging-frank-afc5f196de95.herokuapp.com/
  The then-current successful release **v27** used commit
  `44a71f372cfc7289efacce46538fd1e2026ef763` (translation caching, PR #43).
  Its build succeeded at 2026-10-13T01:46:27Z; the release completed at
  2026-10-13T01:47:02Z.
- Staging GitHub integration was verified as `branch=test`,
  `auto_deploy=true`, `wait_for_ci=true`. This supersedes the October 9
  `main` wiring and manual feature deployment recorded previously.
- Production: https://isa-alumni-production-8eaccc654221.herokuapp.com/
  (customer-owned). The then-current successful release **v7** used
  `7f53e23cc158ad812d2cc4ed4ffe7e83d57eceb8`; its last code deployment was
  v5 on September 28. The v6/v7 releases changed configuration, not code.
- Production GitHub integration was verified as `branch=main`,
  `auto_deploy=false`, `wait_for_ci=true`. Merging the promotion PR does
  **not** automatically deploy production.
- The pipeline then contained only the staging app in its staging stage.
  Production is not attached; a staging-to-production pipeline promotion is
  not available without separately approved owner configuration.
- Evidence: Heroku releases, current slug commit metadata, build metadata,
  pipeline couplings, and authenticated read-only GitHub-integration metadata
  for each app UUID. No database was accessed or cloud setting changed.
  Config values were not inspected; OAuth validity, translation credentials,
  normal-role behavior, and current config-name inventory remain unverified.
- Keep each app's configuration and database separate. A deployment does not
  copy either. Never restore staging data into production.

Deploy this application using the Heroku Ruby buildpack on heroku-24. The
application uses import maps, so it does not need the guide's Node buildpack,
package.json, or Yarn installation.

## Branch flow

The agreed flow is **`feature/* -> test -> main`**. Create each feature branch
from fresh `origin/test` and target its PR at `test`. `dev` is stale and is
not an integration branch or PR target for this workflow.

Require review and all six CI checks (`scan_ruby`, `scan_js`, `lint`, `test`,
`system-test`, `coverage`) before a teammate merges. Validate the resulting
`test` SHA on staging; then use a reviewed `test -> main` promotion PR.
Do not push directly to long-lived branches. Draft
[#38](https://github.com/FrankZhao77/INTLSTUD_502/pull/38) is the promotion
vehicle, not evidence that all pending Sprint 2 work is merged or deployed.

Verify build and release SHAs after each deployment: a green PR, a branch
merge, and a successful release are distinct evidence. Production remains
behind both `main` and staging in the snapshot above.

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
- OAuth uses `GOOGLE_OAUTH_CLIENT_ID` and `GOOGLE_OAUTH_CLIENT_SECRET`, with
  each app's own Google callback allowlist. Translation uses
  `GOOGLE_TRANSLATE_API_KEY`; `SUPPORT_EMAIL` supplies the help/rejection contact.
- Approval emails use `SMTP_ADDRESS`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD`,
  and `MAIL_FROM` on each app, sent through an ISA-owned Gmail account. Setup steps
  are in `docs/support-handoff.md`. Without `SMTP_ADDRESS`, no email is attempted,
  approvals still work, and the manager is told the email could not be sent.
- Every app, including staging, uses approved, active accounts and stored roles.

## Deployment workflow

1. Merge reviewed feature PRs into `test` only after their six CI checks pass.
   Staging auto-deploys `test` after CI; inspect its successful build and
   release and match the full SHA rather than assuming the deployment ran.
2. Verify `/` and `/up`, then perform authorized normal-role smoke checks with
   real Google accounts on ordinary staging. A redirect to Google or a synthetic
   callback does not prove a completed OAuth login. Use synthetic directory
   records, never real alumni personal data, for evidence.
3. Review the full `test -> main` diff, migration inventory, per-app ENV
   requirements, and rollback compatibility before approving promotion.
4. After a teammate merges the promotion, the production owner must manually
   deploy the accepted `main` revision using the existing GitHub connection.
   Auto-deploy is off. Do not use pipeline promotion while production is
   unattached. Any wiring change is a separate owner-approved action.
5. The `Procfile` release phase runs `bundle exec rails db:migrate` against
   the target app's database before the new release serves traffic. A failed
   release must be investigated, not bypassed with seeds or schema loading.
   No operator should run migrations from this preparation task.
6. Record the successful production release, full slug/build SHA, CI links,
   and authorized post-deploy smoke evidence. Config and database contents
   are not promoted with the code.

Review apps are optional, isolated, and billable. `app.json` selects the Ruby
buildpack, heroku-24, and Essential-0 Postgres. Do not create apps, add-ons,
or pipeline attachments as part of documentation preparation.

### Release rollback

An authorized owner can select a known-good, schema-compatible release with
`heroku releases:rollback vNN --app isa-alumni-production` (replace `vNN`
only after inspecting release history). A code rollback is not a database
rollback: migrations and new request/nationality data remain. Heroku rollback
also restores the selected release's configuration, so re-check production
safety settings without printing secrets. Do not blindly choose the old v7
or run down migrations; old code may lack public-account safeguards and new
authorization behavior. Prefer a reviewed forward fix when compatibility is
uncertain. Never copy databases or seed production to recover a release.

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
