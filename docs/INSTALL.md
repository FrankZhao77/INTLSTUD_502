# Installation guide

Install the ISA Alumni Directory locally, provision the first manager, and recover or restart the deployed service without changing application behavior.

## Prerequisites

Use Git, Ruby 3.3.14, Bundler, PostgreSQL 16, build tools, PostgreSQL development headers (`libpq-dev`), and native `libvips`. Rails 8.1 (at least 8.1.4.1) is installed from the committed Gemfile/lockfile. Use Docker/Compose or WSL on Windows for these shell commands. Node, npm, and Yarn are not required: the app uses Rails import maps. A Google OAuth web client is required for sign-in; translation is optional. Chrome 157.0.8103.78 is the CI-compatible browser for system tests.

## Local installation

1. Clone the repository and enter the project:
   ```sh
   git clone https://github.com/FrankZhao77/INTLSTUD_502.git
   cd INTLSTUD_502
   ```
2. Install Ruby 3.3.14 with rbenv plus ruby-build (or your existing asdf Ruby setup), then install the locked gems:
   ```sh
   rbenv install 3.3.14
   rbenv local 3.3.14
   gem install bundler
   bundle install
   ```
3. Start PostgreSQL 16, use a local role permitted to create development/test databases, then copy and fill the ignored environment file:
   ```sh
   cp .env.example .env
   ```
   Set the local database and Google OAuth values described below. Set `SEED_MANAGER_EMAIL` to your real Google email **before** preparing a new development database. Never use production database credentials locally.
4. Prepare the database and start the server:
   ```sh
   bin/rails db:prepare
   bin/dev
   ```
   New development databases receive demo seeds. Existing databases can be seeded deliberately with `bin/rails db:seed`; seeds refuse production execution.
5. Open `http://localhost:3000`, sign in using the configured manager Google account, and follow the [member and manager walkthroughs](../README.md#usage). Run `bin/rails test` and `bin/rails test:system` only against a separate local test database when validating a code change.

## Configuration variables

The checked-in [`.env.example`](../.env.example) is a template, not a credential file. Exported/container variables override `.env`; production uses deployment configuration rather than dotenv. Never commit, print, or screenshot secret values.

| Names | Configuration |
| --- | --- |
| `DATABASE_HOST`, `DATABASE_PORT`, `DATABASE_USER`, `DATABASE_PASSWORD`, `DATABASE_NAME` | Local PostgreSQL connection; default development database is `isa_development`, test is `isa_test`. |
| `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB` | Compose database settings; use a nonempty local password. |
| `DATABASE_URL` | Deployment connection supplied by Heroku; not in `.env.example`. Rails connection URLs override/merge file configuration. Keep local/test targets isolated. |
| `GOOGLE_OAUTH_CLIENT_ID`, `GOOGLE_OAUTH_CLIENT_SECRET` | Google OAuth web client settings for the intended environment. |
| `GOOGLE_TRANSLATE_API_KEY` | Optional server-side Cloud Translation key; add it to local `.env` if needed because the template omits it. Restrict to the Cloud Translation API, not website referrers. |
| `APP_HOST` | Deployment hostname without scheme/path, for approval links. |
| `SMTP_ADDRESS`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD`, `MAIL_FROM` | Approval-email configuration; Gmail uses `smtp.gmail.com`, 587/STARTTLS, the full mailbox address, and an app password. |
| `SUPPORT_EMAIL` | Help/access-denial contact, not email From/Reply-To. Omit for the fallback; blank does not select the fallback. |
| `SEED_MANAGER_EMAIL`, `SEED_ALUMNI_EMAIL`, `SEED_MEMBER_EMAIL` | Development/test demo identities; set real Google emails to test sign-in. |

Approval succeeds even when mail fails; without `APP_HOST` and `SMTP_ADDRESS`, production delivery is disabled and managers see a warning. There is no automatic retry/resend. Verify actual inbox receipt on deployment; local tests do not establish SMTP delivery. See [approval-email operations](support-handoff.md#approval-emails).

## Google OAuth and first manager

Create a Google OAuth **web application** client, configure its consent screen/test users where applicable, and allow the exact callback URI:

- Local: `http://localhost:3000/auth/google_oauth2/callback` (adjust only if your server port differs).
- Deployment: `https://YOUR-DEPLOYED-HOST/auth/google_oauth2/callback`.

Sign-in starts with a CSRF-protected POST and accepts provider-verified emails. Use the same Google identity after the first sign-in binds the account. Never expose the OAuth secret in browser code or evidence.

For a fresh local database, set `SEED_MANAGER_EMAIL` before `db:prepare`. Demo seeds are idempotent, but do not update an already existing account's role or email; setting a new seed email later does not rename the old manager. Placeholder `example.com` accounts cannot sign in with Google.

For a non-demo environment, an authorized operator uses `bin/rails console` (on Heroku, `heroku run rails console --app isa-alumni-production`) to provision the first approved manager using the actual Google email:

```ruby
User.create!(first_name: "First", last_name: "Last",
             email: "actual-google-email@example.com", role: "manager")
```

Only create a new account when it does not already exist; inspect existing approval/active state privately rather than duplicating or bulk-approving users. Application managers are not automatically Heroku/GitHub/Google Cloud administrators. Never run demo seeds on production. Subsequent members request access and managers approve their full profiles; managers can use **Users** to promote an approved active member. Preserve at least one approved active manager. See [account provisioning and safeguards](../README.md#provisioning-an-account).

## Docker installation

The included [Dockerfile](../Dockerfile) installs native prerequisites and gems; [compose.yml](../compose.yml) provides PostgreSQL 16. Its Ruby base `ruby:3.3-bookworm` is floating: verify the resolved image matches the committed Ruby 3.3.14 requirement before using it. The historical course image `paulinewade/csce431` is not a version guarantee.

After cloning and copying `.env.example` to `.env`, configure OAuth, a real `SEED_MANAGER_EMAIL`, and a nonempty `POSTGRES_PASSWORD`. Compose passes `POSTGRES_*` to the web container as its database connection; avoid a conflicting `DATABASE_URL`.

```sh
docker compose up -d db
docker compose run --rm --build web bin/rails db:prepare
docker compose up --build web
```

Open `http://localhost:3000`. Run subsequent Rails commands inside the web container, for example `docker compose run --rm web bin/rails db:migrate`. The database lives in a named volume; never delete it as a restart or troubleshooting shortcut.

## Restart and deployment

- Native local server: Ctrl+C, then `bin/dev`.
- Compose: `docker compose restart web`; stop with `docker compose stop` without removing volumes.
- Authorized Heroku operator: `heroku restart --app isa-alumni-production`, or the app dashboard **More → Restart all dynos**. Restart clears the temporary translation cache; it does not migrate, restore, or reset the database.

Current handoff flow is **feature branch → reviewed PR → team main**. Gaston merges and synchronizes the customer repository; the production owner deploys the accepted customer `christapaull/Isa-Alumni` `main` revision using its Heroku GitHub connection. Team-repository merges alone do not deploy production. Do not promote historical `test` wholesale. Require all six CI checks, review migrations/configuration, verify backups, and record the actual deployed release/SHA. Heroku's `Procfile` release phase runs migrations; failures must be investigated, not bypassed with seeds.

See [deployment workflow](heroku-pipeline.md#deployment-workflow) and [support handoff](support-handoff.md) for access, configuration, and operational recovery. Configure secrets privately; do not copy local `.env` into Heroku.

## Rollback and recovery

Follow [Release rollback](heroku-pipeline.md#release-rollback) only with authorization and a known schema-compatible release. Prefer a reviewed revert/forward fix. Code rollback does not undo migrations or restore data and can restore obsolete config values, including `DATABASE_URL`; privately reconcile current credentials afterward. Never restore production or run down migrations merely to demonstrate turnover. Preserve evidence of actual releases, not assumed deployment success.
