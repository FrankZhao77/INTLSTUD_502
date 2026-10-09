<!-- AI-assisted document — see README "AI and LLM Disclaimer". -->

# Heroku pipeline

## Current deployment

- Pipeline: https://dashboard.heroku.com/pipelines/52e7deeb-2aea-451a-804a-218a215c4ab1
- Staging: https://isa-alumni-staging-frank-afc5f196de95.herokuapp.com/
- Intended staging source: `test`, gated by passing CI. On 2026-10-09 the
  GitHub integration was confirmed to have `branch=main`, `auto_deploy=true`,
  and `wait_for_ci=true`. Attempts to change it through the authenticated
  integration API returned HTTP 404; the setting was not changed.
- At Gaston's explicit request to open staging immediately, commit `ab0c5a96`
  from `feature/staging-public-manager-testing` (PR #34) was manually deployed
  after all six CI checks passed. Release v17 ran the public-account migration;
  release v18 enabled public testing. No branch was merged.
- Before the next automatic deployment, the integration owner must pause
  auto-deploys in the staging app's Deploy tab, bring `test` up to date through
  reviewed PRs including the public-account safeguards, then select `test`
  and retain the CI gate. Current `test` is older than the deployed code.
  A push to `main` can otherwise overwrite this manual feature deployment.
- Staging resources: one Basic web dyno and one Essential-0 Postgres database.
- Production: https://isa-alumni-production-8eaccc654221.herokuapp.com/
  (customer-owned). Its current release v7 contains code `7f53e23`.
- The inspected pipeline contains the staging app only; production is not
  attached to it. A staging-to-production pipeline promotion path is not
  currently configured.
- The two apps have distinct Postgres add-ons. Configuration and database
  contents must remain separate; a code deployment does not copy either.
- Deployment PR #13 and Sprint 1 application PRs #8–#12 are merged into `main`.

Deploy this application using the Heroku Ruby buildpack on heroku-24. The
application uses import maps, so it does not need the guide's Node buildpack,
package.json, or Yarn installation.

## Branch flow

The intended flow is `feature -> dev -> test -> main`: `dev` is integration,
`test` is system testing with staging validation, and `main` is the
customer-accepted production baseline. The current deployment wiring differs
from that intended flow, as recorded above; merging a PR alone is not proof
of deployment to either app.

Sprint 1 features went directly into `main`. On 2026-09-28, catch-up PRs
[#15](https://github.com/FrankZhao77/INTLSTUD_502/pull/15) (`main` into `test`)
and [#16](https://github.com/FrankZhao77/INTLSTUD_502/pull/16) (`main` into `dev`)
were opened using history-preserving merge branches and merged on 2026-09-28.
Their current tips still differ from the newer `main`; synchronization at that
time did not make them permanently identical.

From Sprint 2 onward, create feature branches from `dev` and target feature
PRs at `dev`. Promote reviewed work by PR `dev -> test -> main`, with passing
CI before each merge. Do not push directly to the long-lived branches.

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

## Dashboard workflow

1. Create a pipeline connected to `FrankZhao77/INTLSTUD_502`.
2. Create a staging app and attach it to the staging stage. Choose heroku-24,
   configure the settings above, and connect it to the repository.
3. Publish the reviewed deployment changes to the `test` branch. Create `dev`
   if required by the course workflow, preserving existing branches.
4. Deploy `test` to staging and inspect build and release logs. Verify `/` and
   `/up` over HTTPS. Optionally enable automatic deployments after CI passes.
5. Enable Review Apps with automatic creation/destruction options unchecked,
   as requested by the course guide. Create a review app manually using the
   dashboard's available branch or pull-request workflow. Each review database
   is isolated and billable; the CI-only `in-dyno` plan is not supported here.
6. Create a separate production app, configure its database and secrets, and
   attach it to the production stage. Promote the validated staging build.
   Keep the staging app in staging; moving it to production would remove the
   separate staging environment. Verify the production release and endpoints.

## Later updates

Merge reviewed work to `test`, validate the staging deployment, then promote
the build to production. Database contents and config vars are not promoted.
Review migrations before promotion; the release command applies migrations
to the target app's database.

OAuth requires per-app callback URLs and credentials before deployed sign-in
can be verified. Uploaded files will need persistent object storage before
use on Heroku, and Action Cable requires a configured supported backend if enabled.

## Public manager testing

This feature is default-off and must only be enabled after code review, a
successful staging deployment/migration, and confirmation that **all staging
alumni/contact data is safe for public access and modification**. The migration
adds `users.public_test_account` with a false default; it does not promote or
register existing production users.

### Live staging verification — 2026-10-09

- Staging release v18 has `APP_DEPLOYMENT=staging` and
  `PUBLIC_MANAGER_TESTING=true`; production remains at v7 with the public flag
  unset. Production code/configuration was not changed.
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
or database contents. Thus carrying this code into production does not enable
the feature. Current production is not in the staging pipeline; any future
pipeline attachment/promotion still requires the normal review and deployment
approval.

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
