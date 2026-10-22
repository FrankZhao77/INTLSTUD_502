<!-- AI-assisted document — see README "AI and LLM Disclaimer". -->

# Heroku pipeline

## Current deployment — read-only snapshot, 2026-10-13 UTC

- Pipeline: https://dashboard.heroku.com/pipelines/52e7deeb-2aea-451a-804a-218a215c4ab1
- Staging: https://isa-alumni-staging-frank-afc5f196de95.herokuapp.com/
  Current successful release **v27** uses commit
  `44a71f372cfc7289efacce46538fd1e2026ef763` (translation caching, PR #43).
  Its build succeeded at 2026-10-13T01:46:27Z; the release completed at
  2026-10-13T01:47:02Z.
- Staging GitHub integration is now verified as `branch=test`,
  `auto_deploy=true`, `wait_for_ci=true`. This supersedes the October 9
  `main` wiring and manual feature deployment recorded previously.
- Production: https://isa-alumni-production-8eaccc654221.herokuapp.com/
  (customer-owned). Current successful release **v7** still uses
  `7f53e23cc158ad812d2cc4ed4ffe7e83d57eceb8`; its last code deployment was
  v5 on September 28. The v6/v7 releases changed configuration, not code.
- Production GitHub integration is verified as `branch=main`,
  `auto_deploy=false`, `wait_for_ci=true`. Merging the promotion PR does
  **not** automatically deploy production.
- The pipeline currently contains only the staging app in its staging stage.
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
- Require `APP_DEPLOYMENT=production` and `PUBLIC_MANAGER_TESTING=false`
  (or unset) in production. These are required deployment settings, not
  claims that current cloud values were inspected.

## Deployment workflow

1. Merge reviewed feature PRs into `test` only after their six CI checks pass.
   Staging auto-deploys `test` after CI; inspect its successful build and
   release and match the full SHA rather than assuming the deployment ran.
2. Verify `/` and `/up`, then perform authorized normal-role smoke checks.
   Public-manager staging mode cannot prove manager/alumni/ISA authorization:
   normal-role verification needs public testing disabled in an authorized
   isolated environment. Never use real alumni data for evidence.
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

## Public manager testing

This feature is default-off and must only be enabled after code review, a
successful staging deployment/migration, and confirmation that **all staging
alumni/contact data is safe for public access and modification**. The migration
adds `users.public_test_account` with a false default; it does not promote or
register existing production users.

### Switching between manager and alumni testing

With public testing enabled, active Google sign-ins start with manager access.
The public-test banner offers **Test as alumni student** and **Test as manager**.
The selected mode belongs to the current browser session; it does not change
the account's stored role or other browser sessions. Signing out resets it.

Alumni mode enforces server-side alumni permissions, not just different buttons:
testers can browse records and edit only their own linked profile. **My profile**
offers **Create my profile** if the account is not linked yet. That creates a
real staging profile, so use disposable data. Users, request decisions, record
creation for other people, deletion, and edits to other profiles remain blocked
until the tester switches back to manager mode.

The switch endpoint is unavailable when public testing is disabled. Existing
registered users then regain their stored permissions; public-only accounts
remain blocked. Session test roles cannot enable this feature in production.
These shared-data sessions are a convenience, not normal-role UAT. Use the
isolated workspace below to exercise stored roles and request decisions.

### Isolated staging UAT workspace

**Staging only, including the code.** The `feature/staging-uat-workspace` branch
must not be merged/promoted into production, even with public testing disabled.
Do not promote the staging slug. The earlier role-preview work is also
staging-only; a blanket `test -> main` merge must not carry it into production.
Runtime guards are additional protection, not permission to ship these controls.

On staging, sign in once, choose **Open isolated UAT workspace**, then
**Create isolated UAT workspace**. `/uat_workspace` contains all 122 criteria
from the three sheets of the supplied v4 workbook, scenario instructions,
identity selection, direct authorization probes, reset, and exit.

Each workspace creates fresh application tables in a separate PostgreSQL schema.
It does not copy real accounts, contacts, or shared staging records. The same
controllers/models operate on synthetic data with ordinary stored-role and
request-approval rules; the public manager override is disabled inside it.
The database connection is pinned during requests, uses only that schema
(no `public` fallback), and restores its previous path even after exceptions.
No schema migration is added to the shared application database.

- **Manager**, **Linked alumni student**, and **Read-only ISA member** cover
  role boundaries. **Alumni student without profile** covers self-creation.
- **New applicant one/two** open the real request form. Submit as an applicant,
  switch to Manager to approve/reject, then select that applicant again.
- Older/newer pending requests, a rejected request, and a deactivated account
  cover status/ordering/denial. The manager's own pending request and the sole
  initial manager allow self-approval and last-manager checks without real users.
- Changing roles or active state affects subsequent simulated sign-ins.
  Missing features and failing behavior are not repaired or reported as passed.
- Synthetic sign-in feeds a fixed, clearly labelled identity to the existing
  callback logic. It does **not** prove actual Google authentication/consent.
  Real Google callbacks are refused while a workspace is active; exit first.
- Sign Out clears directory authentication but leaves workspace controls usable.
  **Reset** deletes only this workspace and recreates its fixtures.
  **Exit** deletes it and restores the original active staging account.

The encrypted workspace cookie expires after eight hours. Removing/tampering
with it, disabling the feature, losing the schema, or deactivating the original
account clears sandbox authentication before any ordinary account lookup.
Browsers sharing cookies share a workspace; use separate browser profiles for
independent testers. Do not enter real personal data in these workspaces.

Explicit reset/exit drops workspace schemas. Expired/lost-cookie schemas are
inaccessible but are not automatically deleted. A staging database operator may
remove expired generated schemas with `UatWorkspace.destroy!(schema)` after
checking `UatWorkspace.valid_schema?(schema)` and the creation timestamp encoded
in `uat_<unix timestamp>_<24 hex digits>`. Never drop arbitrary schemas or use
this cleanup on production.

Heroku ownership/costs, production-data preservation, office-network access,
and human training/handoff require separate customer evidence. Translation
still calls staging's real provider and can fail due to configuration or quota.
The checklist keeps the original workbook wording and identifies conflicts;
testers record their actual acceptance results in the workbook.

Deploy this branch only to `isa-alumni-staging-frank`. Existing automatic
deployment from `test` can replace a manual branch deployment; no GitHub
deployment wiring change is authorized by this feature. Check the release SHA
before an audit and redeploy the isolated branch if required.


### Historical staging verification — 2026-10-09

The following is historical evidence, not a new database inspection or proof
of current configuration. The read-only snapshot above supersedes its release
and branch information.

- Staging release v18 was recorded with `APP_DEPLOYMENT=staging` and
  `PUBLIC_MANAGER_TESTING=true`; production was v7 with the public flag unset.
  These values were not re-read during Sprint 2 promotion preparation.
- Before opening access, staging contained eight demo profiles whose contact
  rows all used `example.com` email addresses, in its separate database.
- `/up` returned the healthy page. The live login page showed the public-test
  warning, and its Google button reached Google's sign-in screen for staging.
- A transaction on the deployed app exercised registration of an unknown
  account and confirmed its public-account marker, manager access, and allowed
  login. It was rolled back and no smoke account was retained.
- This is not proof of a completed real Google login. A tester must complete
  Google authentication; any Google Cloud audience/domain restrictions remain
  outside the application flag. No Google settings were changed.
- Brakeman was updated from 8.0.6 to 8.1.0 to clear its latest-version check;
  the scan reported no warnings, and all six CI jobs passed for `ab0c5a96`.

### Activation and shutdown


1. Verify the target is `isa-alumni-staging-frank`, not the customer app. Confirm
   its Postgres attachment is distinct from production. Never restore a staging
   database backup into production.
2. Keep the production configuration restricted: `PUBLIC_MANAGER_TESTING=false`
   (or unset) and `APP_DEPLOYMENT=production`. Do not copy configuration between
   apps. Review apps default to disabled in `app.json`.
3. Deploy reviewed code and run its release migration with public testing still
   disabled. Check deployment/release success before changing access.
4. Only on the isolated staging app, activate:

   ```sh
   heroku config:set PUBLIC_MANAGER_TESTING=true APP_DEPLOYMENT=staging --app isa-alumni-staging-frank
   ```

5. Verify the public-test warning, a real previously unregistered Google account's
   manager access, and the continued rejection of unverified/disabled identities.
   Google Cloud restrictions may require separate authorized configuration;
   this flag does not bypass them. Do not alter production's Google policy.
6. Disable public access when testing ends:

   ```sh
   heroku config:set PUBLIC_MANAGER_TESTING=false --app isa-alumni-staging-frank
   ```

   Public-only accounts then lose access, including existing sessions on their
   next request. Existing registered users regain their stored role permissions.

Only the exact string `true` opts in. If it is paired with a missing or
non-`staging` deployment marker, initialization raises and the app does not
start. Both Heroku apps run `RAILS_ENV=production`; that value is deliberately
not used to distinguish them. Administrators who can change both configuration
values remain a trust boundary.

Heroku pipeline promotion copies the application slug, not source-app config vars
or database contents. Nevertheless, the testing controls are forbidden in
production source and slugs, even when disabled. Current production is not in
the staging pipeline; do not attach/promote it as part of UAT.

**Rollback:** disable the flag first. Before reverting to code that predates
the public-account check, deactivate all public-only accounts on staging through
the authorized Rails console:

```ruby
User.where(public_test_account: true).update_all(active: false, updated_at: Time.current)
```

Do this before removing the marker column or rolling back application code:
older code would otherwise treat those retained manager rows as approved users.
Do not delete accounts with ownership/audit links or run demo seeds on Heroku.

## References

- https://devcenter.heroku.com/articles/getting-started-with-rails8
- https://devcenter.heroku.com/articles/github-integration-review-apps
- https://devcenter.heroku.com/articles/heroku-ci-in-dyno-databases
