<!-- AI-assisted document — see README "AI and LLM Disclaimer". -->

# Heroku pipeline

## Current deployment

- Pipeline: https://dashboard.heroku.com/pipelines/52e7deeb-2aea-451a-804a-218a215c4ab1
- Staging: https://isa-alumni-staging-frank-afc5f196de95.herokuapp.com/
- Staging source: `test`; pushes run CI and deploy automatically after GitHub
  checks pass.
- Staging resources: one Basic web dyno and one Essential-0 Postgres database,
  approximately $12/month before credits and taxes.
- Manual review apps are enabled, with automatic creation disabled. No review
  app or production resources have been provisioned; these need separate cost
  approval.
- Deployment PR #13 and Sprint 1 application PRs #8–#12 are merged into `main`.

Deploy this application using the Heroku Ruby buildpack on heroku-24. The
application uses import maps, so it does not need the guide's Node buildpack,
package.json, or Yarn installation.

## Branch flow

The intended flow is `feature -> dev -> test -> main`: `dev` is integration,
`test` is system testing and automatically deploys to Heroku staging after CI
passes, and `main` is the customer-accepted production baseline. Production
resources and promotion still require the separate setup described below.

Sprint 1 features went directly into `main`. On 2026-09-28, catch-up PRs
[#15](https://github.com/FrankZhao77/INTLSTUD_502/pull/15) (`main` into `test`)
and [#16](https://github.com/FrankZhao77/INTLSTUD_502/pull/16) (`main` into `dev`)
were opened using history-preserving merge branches. Synchronization remains
pending until those PRs merge; opening a PR does not deploy staging.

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

## References

- https://devcenter.heroku.com/articles/getting-started-with-rails8
- https://devcenter.heroku.com/articles/github-integration-review-apps
- https://devcenter.heroku.com/articles/heroku-ci-in-dyno-databases
