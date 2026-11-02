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
- Normal operation uses approved, active accounts and stored roles. Staging alone
  may enable `PUBLIC_MANAGER_TESTING=true` with `APP_DEPLOYMENT=staging`.
  Non-staging boot refuses an enabled flag; defaults and review apps leave it off.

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

## Public feature testing on staging

Use the ordinary staging URL:
https://isa-alumni-staging-frank-afc5f196de95.herokuapp.com/.
The visible **STAGING — PUBLIC FEATURE TESTING** banner distinguishes this mode
from normal approval-gated operation. There is no isolated workspace or simulator.

### Two separate entry paths

- **Enter feature testing with Google** admits any verified active identity without
  manager approval. A new account is marked `public_test_account=true`, with stored
  ISA-member role. Existing stored roles, approval markers and profile links remain
  unchanged. Deactivated accounts and conflicting identities remain blocked.
- **Request access** deliberately skips public registration/login and enters the
  real verified request form or existing status. Signed-in unapproved testers can
  use this path too. Approved users sign in normally; use another unapproved
  identity to test a new request. Pending/rejected requests do not block the
  separate public feature-testing entry.

The request form posts to `/auth/google_oauth2?entry_intent=request_access`.
The callback requires both the server session's request intent and the intent
retained by OmniAuth. Ordinary Google entry omits it, so abandoning a request page
does not trap the next normal sign-in. Do not move the intent into POST body-only
parameters: the request phase retains the query parameters for the callback.

### Roles and retained data

**Preview role → Switch role** selects Manager, Alumni student, or ISA member.
Only the current browser's user object gets the preview; other loaded accounts
and the stored role shown in **Users** remain unchanged. All three choices exercise
the real application controllers. Actions modify shared staging data, so use
synthetic directory/contact records and do not deactivate other testers.

Request approval adopts eligible legacy accounts in place and preserves their
user ID, existing profile and audit ownership. An alumni approval creates a
profile only if none exists. Another tester can approve from Manager preview;
self-approval, repeated decisions, inactive identities and binding conflicts
remain blocked. Stored approved active managers alone count for the last-manager
safeguard. Never bulk approve, unban or delete existing accounts as preparation.

Keep `users.public_test_account` and its migration. When public mode is disabled,
those unapproved accounts lose directory access and every preview is ignored;
approved users use their stored role. Public preview checks are not proof of
normal-mode approval gating, which requires separate disabled-mode verification.
Google consent-screen audience/domain/test-user restrictions still apply.

### Staging-only deployment and verification

1. Target only `isa-alumni-staging-frank`; keep its database and secrets separate
   from production. Set `APP_DEPLOYMENT=staging` and `PUBLIC_MANAGER_TESTING=true`.
   Never enable the mode or copy staging data/configuration into production.
2. Deploy the source revision and verify both the successful release and full
   slug SHA. An unmerged feature deployment is not the current Git `test` branch.
   The existing `test` auto-deploy can replace a manually deployed revision.
3. Verify the banner, open Google entry, all three role permissions, explicit
   Request access, pending/rejected status and manager approval. Check both fresh
   and legacy identities. For US18 use Alumni preview without a linked profile;
   for US15.0.8 approve a separate alumni request without a pre-existing profile.
4. Record browser evidence in the established shared evidence workflow.
   Personal operator handoffs belong in the repository root and stay locally
   excluded from Git; they are not shared screenshot evidence.
5. Distinguish real OAuth completion from synthetic callback smoke checks.
   A Google sign-in-page redirect alone is not a completed Google login.

### Local verification — 2026-10-29

- Docker Minitest: **211 runs, 2,821 assertions, no failures or errors**.
- Browser: explicit Google request entry reached the real form/status; a pending
  applicant could separately enter public testing; all three previews enforced
  the expected Users permissions; Alumni preview exposed missing-profile creation;
  another manager approved the request through the real queue.
- A production-labelled boot with public testing enabled was refused. Brakeman
  reported no warnings or errors. Google callbacks were mocked only in the
  disposable local smoke process, not in deployed web configuration.

### Deployed staging evidence — 2026-10-29

Staging release **v39** succeeded with code SHA
`339700d9a79f72dd9a8e9ebb03486da2de5e22fe`; its build and slug SHA were checked.
The public flag is enabled only on staging. Production was not modified.

| Evidence | Observed behavior |
|---|---|
| [US-01: public entry](evidence/SPRINT2/STAGING_FEATURE_TESTING/US-01-open-google-feature-testing.png) | Ordinary staging URL displays the public feature-testing banner and Google entry. |
| [US-08: role controls](evidence/SPRINT2/STAGING_FEATURE_TESTING/US-08-public-role-preview-controls.png) | Manager preview exposes management actions without persisting a manager role. |
| [US-14: real request](evidence/SPRINT2/STAGING_FEATURE_TESTING/US-14-separate-real-access-request.png) | A fresh verified identity reaches the separate request form rather than automatic public registration. |
| [US-18: profile creation](evidence/SPRINT2/STAGING_FEATURE_TESTING/US-18-public-alumni-create-profile.png) | Alumni preview exposes the real missing-profile creation action. |

Live checks additionally exercised all three previews: Users returned HTTP 200
for Manager and 403 for Alumni student/ISA member. A public tester created its
linked profile, and another automatically provisioned public tester approved
both a legacy and a fresh request through the real queue. Legacy approval retained
the existing profile; fresh alumni approval created the requested linked profile.
Stored public-entry roles remained ISA member until a real approval changed them.

Google verification was simulated only in isolated one-off Rails processes to
obtain disposable verification sessions; no OAuth mock was enabled in the web
dyno. Google credential entry itself was not automated. Exactly three disposable
accounts, two profiles and two requests were removed after verification; real
tester data was preserved. These screenshots are staging-mode evidence, not
production authorization sign-off.

### Previous cutover and rollback safety

The October 23 v37 cutover removed public testing and rotated staging's session
signing key before leaving the old isolated-workspace release. The user rejected
approval-gated staging for public feature testing; this change restores open
entry without restoring the workspace or losing real request testing.

Retain the rotated session key and the public-account marker. Do not blindly
roll back to the isolated-workspace release or restore its configuration:
old sandbox numeric user IDs could be interpreted as real account IDs.
Prefer a compatible forward deployment; never seed or restore staging data
into production, or run destructive schema rollback to change testing mode.

## References

- https://devcenter.heroku.com/articles/getting-started-with-rails8
- https://devcenter.heroku.com/articles/github-integration-review-apps
- https://devcenter.heroku.com/articles/heroku-ci-in-dyno-databases
