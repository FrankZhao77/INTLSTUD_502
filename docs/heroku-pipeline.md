<!-- AI-assisted document — see README "AI and LLM Disclaimer". -->

# Heroku pipeline

## Deployment snapshot — 2026-11-03 UTC

- Pipeline: https://dashboard.heroku.com/pipelines/52e7deeb-2aea-451a-804a-218a215c4ab1
- Staging: https://isa-alumni-staging-frank-afc5f196de95.herokuapp.com/
  Successful release **v46** uses `ffcd1013a1d726fd235b943082834409ae051eb0`.
  GitHub integration is `branch=test`, `auto_deploy=true`, `wait_for_ci=true`.
- Production: https://isa-alumni-production-8eaccc654221.herokuapp.com/
  Successful release **v9** still uses `5e3fabf7e146f484af750c12b4e7559001a4e71b`.
  The latest release, on October 14, changed configuration rather than code.
  GitHub integration is `branch=main`, `auto_deploy=false`, `wait_for_ci=true`.
  Merging the promotion PR does **not** automatically deploy production.
- The authenticated app inventory contains production and Frank's staging app,
  not two staging apps. Only staging is attached to the pipeline; production
  cannot receive a pipeline promotion without separately approved wiring changes.
- Read-only evidence: Heroku release/slug and GitHub-integration metadata,
  pipeline couplings, config-name inventory, and `pg:backups` output.
  Production currently has **no listed backups or restores**. A restorable
  pre-release backup is a release prerequisite, not completed evidence.
- Both apps have database, OAuth and Translate config names. Neither has
  `APP_HOST`, `SMTP_ADDRESS`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD`,
  `MAIL_FROM` or `SUPPORT_EMAIL` config names. Verify effective runtime
  configuration and arrange ISA-owned mail credentials before claiming delivery.
  No secret values are published here.
- The existing authenticated production session opens Directory and Help;
  Help has no current-navigation marker yet. Staging opens the sign-in page.
  These observations do not validate the unmerged feature changes or a fresh
  OAuth login.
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
[#93](https://github.com/FrankZhao77/INTLSTUD_502/pull/93) is the Sprint 3
promotion vehicle; #38 is already merged. Keep #93 draft until integration,
staging evidence and migration readiness are complete, then request teammate
approval before an authorized teammate merges it.

Merge security [#89](https://github.com/FrankZhao77/INTLSTUD_502/pull/89) first.
The initial #93 security scan correctly fails against the old `test` dependency
versions; do not suppress it. The corrected feature heads pass all six checks.
Integrate position histories #90 before full-profile requests #80, and #80
before dependent sharing #81. Integrate header #91 and full-profile behavior
before navigation #92; preserve both implementations in shared layout conflicts.
Help #88 follows its documented workflows (#80–87 and #90). Recheck all six jobs
on the final combined `test` SHA; individual feature checks are insufficient.

`main` reports protected status and five required check contexts. The full
legacy protection endpoint is not readable by the current account, so required
review approval was not independently verified. Follow the teammate-approval
release process regardless; also require the sixth check, `coverage`.

Use [the authoritative UAT checklist](../UAT_CHECKLIST.md) for acceptance:
144 exact criteria from `THIS ONE!!!!!!!.xlsx`. The earlier 151-row v4
checklist is historical, not current compliance. All criteria remain unchecked
until target-environment acceptance; local evidence does not establish customer
training, service ownership, actual mail receipt, or production acceptance.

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
- Approval emails require the app's canonical HTTPS `APP_HOST`, `SMTP_ADDRESS`,
  `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD` and `MAIL_FROM`, using an
  ISA-owned sender. Setup steps are in `docs/support-handoff.md`. The pending
  approval-mail change disables delivery when the host or SMTP address is
  absent; approval still succeeds and the manager is warned. Actual inbox
  receipt remains a manual acceptance check.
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
   Capture and verify a restorable production backup before deployment. Review
   the intentional two-role consolidation and position-lookup conversion:
   the latter drops the lookup table after copying used titles, so descriptions,
   unused lookup rows and lookup identifiers need an archive or explicitly
   approved treatment. Do not claim every datum is preserved by the migration.
   Pending additions cover full access-request profiles, sharing preferences,
   legacy nullable position years and repeated terms. New or edited positions
   require a start year; the end year remains optional. Preserve existing
   yearless history and unchanged stored request submissions, without invented
   dates. This validation change adds no migration. Review actual database
   migration versions rather than inferring them from branch ancestry.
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
