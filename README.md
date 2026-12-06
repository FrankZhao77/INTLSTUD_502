# ISA Alumni Directory

The ISA Alumni Directory replaces a manually maintained spreadsheet with a private, searchable directory for the International Student Association. ISA officers act as managers; alumni and current members act as members. Members self-submit their profiles for manager approval and control whether other members can see their contact details (sharing is on by default).

**Table of contents**

- [Title and description](#isa-alumni-directory)
- [Features](#features)
- [Usage](#usage)
  - [Member walkthrough](#member-walkthrough)
  - [Manager walkthrough](#manager-walkthrough)
  - [Access and data model](#access-and-data-model)
- [Requirements](#requirements)
  - [Configuration variables](#configuration-variables)
- [Dependencies](#dependencies)
  - [Runtime and deployment gems](#runtime-and-deployment-gems)
  - [Development and test gems](#development-and-test-gems)
  - [JavaScript dependencies](#javascript-dependencies)
  - [AI libraries](#ai-libraries)
- [Installation](#installation)
  - [Docker installation](#docker-installation)
- [Setup, restart and deployment](#setup-restart-and-deployment)
  - [Page translation](#page-translation)
  - [Google OAuth configuration](#google-oauth-configuration)
    - [Provisioning an account](#provisioning-an-account)
    - [Managing accounts](#managing-accounts)
  - [Demo data](#demo-data)
- [Testing](#testing)
- [Contact](#contact)
- [Credits and acknowledgments](#credits-and-acknowledgments)
- [AI and LLM Disclaimer](#ai-and-llm-disclaimer)
  - [Safeguards to ensure AI was used safely](#safeguards-to-ensure-ai-was-used-safely)
  - [Where AI was used and how it is documented](#where-ai-was-used-and-how-it-is-documented)

## Features

- Sign in securely with a verified Google account.
- Request access with a full profile, including graduation year, optional country, profession, contacts, and ISA positions.
- Managers expand requests to review details and explicitly choose **Link and approve** or **Keep separate and approve** for possible duplicates.
- Send approval emails; approval remains valid if email delivery fails, with a manager warning.
- Browse, search by name, filter by graduation year/country/position, and sort the directory.
- Create and edit profiles with free-text positions, repeated terms, and optional start/end years.
- Choose whether contact information is shared with other members; managers and the profile owner retain access.
- Manage the two roles, **manager** and **member**, account activation, and account/profile links.
- Remove and restore records with confirmation, audit information, and safeguards for self-removal and the last active manager.
- Export the filtered directory to spreadsheet-safe CSV (managers only).
- Read role-aware in-app Help and contextual **?** explanations, including signed-out recovery instructions.
- Translate interface text using Google Cloud Translation, a 24-hour per-process cache, and exclusions for personal/entered data.
- Use the ISA-branded interface and navigation.

## Usage

Members maintain their own information; managers review access and maintain the directory.

### Member walkthrough

1. Choose **Request access**, verify your Google identity, complete the profile and sharing choice, and submit for review. Pending/rejected applicants see status; rejected applicants may submit a new request.
2. After approval, sign in with the same Google account. Browse, search, filter, and sort the Directory; open **My profile** to edit your information and positions.
3. If provisioned without a profile, choose **Create my profile** and save it. Set **Share my contact information with other members** deliberately; use **Help** or the language picker as needed.

### Manager walkthrough

1. Open **Pending requests (n)**, expand each submission, and approve or reject. For possible duplicates, verify ownership and choose **Link and approve** or **Keep separate and approve**; do not approve your own request.
2. Use **Add Alumni**, edit records, link approved member accounts, or **Export** the filtered directory. Review privacy choices before sharing an export.
3. Use **Recently deleted** to inspect and restore removed records. Use **Users** to change approved account roles or activation; maintain another approved active manager before demoting/deactivating the last one.

### Access and data model

Normal operation requires an **active account provisioned by an operator or approved by a manager**. Unknown or active unapproved verified Google identities can request access; every approved person becomes a `member`. Since Sprint 3 there are only two roles, `manager` and `member` (the old `alumni_student` and `isa_member` roles were merged into `member` by migration `20261029000001`). Removing a person's alumni record also blocks their sign-in until the record is restored.

The first successful Google sign-in binds the account to Google's user ID. Later attempts with a different identity are refused. Disabling `User.active` revokes access on the next protected request, including existing sessions. Account names, roles, and existing password digests are not overwritten by Google.

Directory records use `Alumnus` (`alumni`), contacts use `ContactMethod`, and years of ISA service belong to `AlumniPosition`. The directory is ordered by last name, then first name. Missing optional information displays as "Not provided".

Managers and members can search the Directory by a full or partial name, regardless of case. Search matches the displayed first-name/last-name combination, preserves Directory ordering, and treats `%` and `_` as literal characters. Clear restores the complete Directory; unmatched queries display "No alumni found". Graduation year, country, and position filters (US-20) combine with the name search, country and position match any part of the entered text regardless of case, and the Name, Graduation year, and Country headings sort the list. Sort and filters stay in the URL.

Managers can press **Export** on the directory (US-21) to download a CSV that opens in Excel, with one row per alumnus: name, email, phone, graduation year, country, profession, and positions held. It contains exactly the alumni the current filters show, never removed records. Members receive "Not permitted". Typed text a spreadsheet would run as a formula is exported as plain text.

Members choose **Share my contact information with other members** on their profile (US-22, on by default, stored as `alumni.share_contact_info`). When it is off, the server sends other members "Not shared" instead of contact values; managers and the owner still see them, and the manager export is unaffected.
The full access request also offers this checkbox, on by default, and stores the preference in `access_requests.share_contact_info` (migration `20261103000003`, dependent on the full-profile request migration). Approval copies it to a newly created profile. **Link** preserves the existing profile's sharing setting, whether on or off: approval never silently changes another person's recorded privacy choice. The expanded review shows the requested preference and explains this merge policy. After approval the member can change the linked profile's setting themselves.

Managers can use **Add Alumni** to create Directory records. A nonblank first name is required; last name is optional, so a single-part name does not need an invented surname. Graduation year, contacts, and ISA history are optional. Each entered position requires a free-text title; both start and end years are optional. **Add position** and **Remove position** support repeated terms, including the same title and start year. Invalid submissions retain all entered values and save no partial record. Creator/updater IDs are assigned by the server; form submissions cannot assign an account owner or change audit IDs.

Position titles are typed freely because they change from year to year; managers can correct any title on the record. Separate rows are independent history entries, even when their titles and years match. When both years are supplied, the end year cannot precede the start year. A start year alone displays **YYYY – to present**; an end year alone displays that year; neither year displays only the title. Record pages show the most recent start year first and yearless entries last, with saved-entry order breaking ties. Removing a row takes effect only after saving.

Managers can edit any directory record; members can edit only the record already linked to their account. Both edit-page and update requests enforce this rule. Editing preserves the record ID, account link, and creator; successful saves record the current updater. Clearing an existing contact deletes that contact, and removing a position deletes that history entry. Invalid edits save none of the changes.

Country is optional free text on create/edit forms and is stored in the `nationality` column. Managers and the linked member can update it; other members cannot. The record page and directory list show **Not provided** when it is blank, and entered country text is excluded from translation. **Current profession / employer** (US-26) is also optional free text on the same forms, shown on the record page and excluded from translation.

Approved members without a linked record see **Create my profile**. It opens a prefilled full profile form without saving anything until **Save**; invalid submissions retain their input. Once saved, navigation becomes **My profile** and opens the linked record. Repeated submissions reuse that profile. Approved requests create or explicitly link a profile automatically. Removed-profile members must contact ISA to regain access.

On create/edit forms, Enter in name, contact, and year fields does not submit the form. Save deliberately by clicking **Save** or focusing it and pressing Enter. Enter still submits the directory search.

**Help** in the main navigation opens the in-app user and administration guide (`/help`). While signed out, visitors can read sign-in, roles, support, and non-secret service-maintenance/recovery instructions. Signing in adds the sections that apply to the current role, including record management and account administration for managers. Reading operating instructions does not grant platform access. Small **?** buttons beside features open a short explanation with a link to the matching guide section; Escape or a click elsewhere closes one. The support address shown in the guide comes from `SUPPORT_EMAIL` when set.

Manager deletion is **restorable**, per US-07/UAT v3. Delete asks "Are you sure?"; Cancel preserves the active record. Confirm marks the alumnus removed without destroying contacts, position history, or account links. Removed records disappear from the directory and search and are inaccessible to nonmanagers, including their linked owners. Managers can open **Recently deleted** to see who removed each record and when, inspect its retained details, and press **Restore** to return it to the directory and search. Restore clears removal metadata and records the current updater. Restore a removed record before editing it.

Run migration `20260928000001_add_removal_metadata_to_alumni.rb` before deploying this revision. It adds indexed `deleted_at` and nullable `deleted_by_user_id` (foreign key to users) to `alumni`; Jesse should review this table change. It cannot recover data physically destroyed by older code. Rolling back the migration discards removal markers, so previously removed records would no longer be hidden.

Managers and future maintainers: see [the support and handoff note](docs/support-handoff.md) for contacts, costs, Google Translate ownership, email settings, and rollback.

Screenshot evidence: [browse the user-story index](SCREENSHOT_EVIDENCE.md) for
the published Sprint 1–3 captures, their provenance, and the distinction between
local demonstration, historical UI, superseded behavior, and customer acceptance.

## Requirements

Use Ruby **3.3.14**, Rails **8.1.x** (Gemfile requires at least **8.1.4.1**), and PostgreSQL **16**, matching the repository's Compose service.

- Git, Bundler, a compiler/build tools, PostgreSQL client/development headers (`libpq-dev`), and native `libvips`; Docker with Compose is an alternative local environment. On Windows, use Docker or WSL for the shell commands below.
- No Node.js, npm, or Yarn installation is required: JavaScript is delivered through Rails import maps, Turbo, and Stimulus. There is no `package.json`.
- A Google OAuth web client and its authorized callback URLs; a Google Cloud Translation API key is optional for translation, not sign-in.
- An SMTP mailbox and app password/credentials for approval emails, and authorized Heroku access for deployed operations.
- Chrome/Chromium for system tests; see [Testing](#testing).

### Configuration variables

Keep secret values in ignored local `.env` files or the deployment's configuration, never in Git or evidence.

| Variable | Purpose |
| --- | --- |
| `APP_HOST` | Deployed hostname only (no scheme/path), used for approval links. |
| `DATABASE_URL` | Deployment database connection; Heroku supplies it. Do not point local/test commands at production. |
| `GOOGLE_OAUTH_CLIENT_ID` | Google OAuth web client identifier. |
| `GOOGLE_OAUTH_CLIENT_SECRET` | OAuth client secret. |
| `GOOGLE_TRANSLATE_API_KEY` | Optional server-side Cloud Translation key restricted to that API. |
| `MAIL_FROM` | Approval-email sender. |
| `SMTP_ADDRESS` | SMTP server; with `APP_HOST`, enables production delivery. |
| `SMTP_PASSWORD` | SMTP credential; for Gmail use an app password. |
| `SMTP_PORT` | SMTP port, normally 587 with STARTTLS. |
| `SMTP_USERNAME` | SMTP login, normally the full mailbox address. |
| `SUPPORT_EMAIL` | Help/access-denial contact; omit for the configured fallback, not a blank value. |

[`.env.example`](.env.example) includes local `DATABASE_HOST`, `DATABASE_PORT`, `DATABASE_USER`, `DATABASE_PASSWORD`, `DATABASE_NAME`, Compose `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB`, and development `SEED_MANAGER_EMAIL`, `SEED_ALUMNI_EMAIL`, `SEED_MEMBER_EMAIL`. It does **not** include `DATABASE_URL` or `GOOGLE_TRANSLATE_API_KEY`; add the latter locally if using translation, and use the former only for the intended environment. Exported/container variables override `.env`.

## Dependencies

The following inventory covers every direct gem in [Gemfile](Gemfile); [Gemfile.lock](Gemfile.lock) pins transitive versions.

### Runtime and deployment gems

| Gem | Purpose |
| --- | --- |
| `rails` | Web framework and application components. |
| `propshaft` | Asset pipeline. |
| `pg` | PostgreSQL adapter. |
| `puma` | Web server. |
| `importmap-rails` | Browser ESM dependencies without a Node build. |
| `turbo-rails` | Hotwire navigation and page updates. |
| `stimulus-rails` | JavaScript controllers. |
| `jbuilder` | JSON response templates. |
| `json` | JSON encoding/decoding; 2.x preserves Rails 8.1 session compatibility. |
| `csv` | Manager directory CSV export. |
| `bcrypt` | Existing password-digest support; no password sign-in screen is exposed. |
| `omniauth` | Authentication middleware. |
| `omniauth-google-oauth2` | Google OAuth strategy. |
| `omniauth-rails_csrf_protection` | CSRF protection for authentication requests. |
| `tzinfo-data` | Time-zone data on Windows/JRuby. |
| `solid_cache` | Available database-backed cache adapter, not the translation cache. |
| `solid_queue` | Available database-backed job adapter. |
| `solid_cable` | Available database-backed Action Cable adapter. |
| `bootsnap` | Boot-time caching. |
| `kamal` | Included container-deployment tooling; Heroku uses the Ruby buildpack. |
| `thruster` | Optional HTTP caching/compression and file-serving proxy. |
| `image_processing` | Active Storage image transformations. |
| `ruby-vips` | Ruby bindings for native libvips. |

Solid gems are bundled, but the deployed configuration does not require separate Solid databases; translation uses a bounded in-process memory cache.

### Development and test gems

| Group | Gem | Purpose |
| --- | --- | --- |
| Development and test | `dotenv-rails` | Load local environment configuration. |
| Development and test | `debug` | Ruby debugger (MRI/Windows). |
| Development and test | `bundler-audit` | Check dependencies for published vulnerabilities. |
| Development and test | `brakeman` | Static Rails security analysis. |
| Development and test | `rubocop-rails-omakase` | Rails Ruby style rules and linting. |
| Development | `web-console` | Local exception-page console. |
| Test | `simplecov` | Line and branch coverage collection. |
| Test | `capybara` | Browser-level acceptance/system tests. |
| Test | `selenium-webdriver` | Drive Chrome for system tests. |

### JavaScript dependencies

There are no npm packages declared in a `package.json`. [config/importmap.rb](config/importmap.rb) pins the application, `@hotwired/turbo-rails`, `@hotwired/stimulus`, `@hotwired/stimulus-loading`, and local controllers; the Rails gems supply the Hotwire assets.

### AI libraries

There are no AI/LLM SDK libraries at runtime. Google Cloud Translation is called as a REST API, not through an AI gem or npm SDK. Development-time AI use is documented verbatim in [AI and LLM Disclaimer](#ai-and-llm-disclaimer).

## Installation

Install a local development copy with the following clean-machine steps; [the standalone installation guide](docs/INSTALL.md) includes first-manager setup, configuration, restart, and rollback.

1. Clone the repository and enter it:
   ```sh
   git clone https://github.com/FrankZhao77/INTLSTUD_502.git
   cd INTLSTUD_502
   ```
2. Install Ruby 3.3.14 with rbenv (and its ruby-build plugin), or your existing asdf Ruby setup, plus PostgreSQL 16, build tools, `libpq-dev`, and `libvips` for your OS. With rbenv:
   ```sh
   rbenv install 3.3.14
   rbenv local 3.3.14
   gem install bundler
   bundle install
   ```
3. Start PostgreSQL, create/use a local database role with permission to create development/test databases, and configure the ignored environment file:
   ```sh
   cp .env.example .env
   ```
   Fill the local database and OAuth names listed under [Configuration variables](#configuration-variables). Configure the local OAuth callback and a real `SEED_MANAGER_EMAIL` before first database preparation; never use production database credentials.
4. Prepare the database and start Rails:
   ```sh
   bin/rails db:prepare
   bin/dev
   ```
5. Open `http://localhost:3000`, sign in with the seeded manager's Google account, and follow [Usage](#usage). A new development database is seeded by `db:prepare`; on an existing database run `bin/rails db:seed` deliberately if demo accounts are needed. Production seeds are prohibited.

### Docker installation

The repository includes a Ruby 3.3 Dockerfile and PostgreSQL 16 Compose service. The Docker base tag is floating (`ruby:3.3-bookworm`); verify that its resolved Ruby matches `.ruby-version` (3.3.14) before use. The course image `paulinewade/csce431` is a historical alternative, not a replacement for the committed version requirement.

After cloning, copy `.env.example` to `.env`, fill OAuth and seed settings, and set a nonempty local `POSTGRES_PASSWORD`. Compose supplies the web container's database settings from `POSTGRES_*`; do not add a conflicting `DATABASE_URL`.

```sh
docker compose up -d db
docker compose run --rm --build web bin/rails db:prepare
docker compose up --build web
```

Open `http://localhost:3000`. Run Rails/Bundler commands inside the web container when using Docker; Compose mounts the project at `/rails`. Stop with `docker compose stop`; do not delete the database volume as a restart procedure.

## Setup, restart and deployment

Use [docs/INSTALL.md](docs/INSTALL.md) for first-run setup and restart, [the Heroku pipeline guide](docs/heroku-pipeline.md) for deployment/rollback, and [the support handoff](docs/support-handoff.md) for service ownership and recovery.

Local restart: stop the foreground server with Ctrl+C and run `bin/dev` again, or run `docker compose restart web`. An authorized Heroku operator can run `heroku restart --app isa-alumni-production` or use the app dashboard's **More → Restart all dynos**; restart does not migrate or restore data.

The December 2026 handoff flow is **feature branch → reviewed PR → team main**. Gaston performs merges and customer-repository synchronization; production deploys from the customer-owned `christapaull/Isa-Alumni` repository, not the team repository. The production owner deploys the accepted customer `main` revision and checks its release phase and SHA. Historical `feature → test → main` instructions are not permission to promote `test`; review the actual diff and customer-approved behavior.

### Page translation

The language picker covers every language and regional/script variant in Google's [Cloud Translation Basic/NMT language table](https://docs.cloud.google.com/translate/docs/languages#nmt), reviewed October 12, 2026. It uses one choice per documented language row, including separate Simplified Chinese (`zh-CN`) and Traditional Chinese (`zh-TW`) choices. Documented aliases are not duplicate choices: Chinese uses `zh-CN` rather than `zh`, Filipino uses `fil` rather than `tl`, Hebrew uses `he` rather than `iw`, and Javanese uses `jv` rather than `jw`. English restores the original page without an API call. Translation LLM/Adaptive Translation-only variants and Advanced-only romanization/transliteration are not offered.

Arabic, Divehi, Hebrew, Kurdish (Sorani), Malay (Jawi), Pashto, Persian, Punjabi (Shahmukhi), Sindhi, Urdu, Uyghur, and Yiddish use right-to-left layout; related Latin or Indic script choices retain left-to-right layout. Existing native-language labels are preserved; newly added choices use the names in Google's table.

Set `GOOGLE_TRANSLATE_API_KEY` through the deployment's secret/configuration settings and restrict that key to the **Cloud Translation API**. Translation requests originate on the Rails server, not in the browser; do not apply website-referrer restrictions to this server-side key or expose it in JavaScript.

Operators can open [Help → Maintaining the site](https://isa-alumni-production-8eaccc654221.herokuapp.com/help#maintaining), even while signed out, for complete in-app instructions: Translate setup, approval emails, support contact, Google OAuth custody and credential cutover, troubleshooting, and restart/deployment/backup/rollback procedures. The guide's contents links jump directly to each section; GitHub access is not required. Give incoming custodians an offline copy of [the support note](docs/support-handoff.md) for website outages. Service administration still requires the appropriate platform permissions. `SUPPORT_EMAIL` changes the Help/access-denial contact, not the approval-email From or Reply-To header.

The picker labels, accepted target codes, and text directions come from `config/initializers/translation_languages.rb`. Keep that shared catalog and its language integration tests aligned with the **Neural Machine Translation model** table at the source above, not the separate Translation LLM table. The backend rejects targets outside the catalog. Catalog maintenance requires no API key or live Google call; translating uncached text still requires the configured API key.

Rails caches successful translations for 24 hours in a bounded 16 MiB memory cache per process. Entries are keyed by the target language and a SHA-256 digest of the exact English source text. Repeated phrases can be reused across pages and users; each request sends only its unique cache misses to Google and preserves the original text order in its response. Provider failures and malformed responses are never cached.

The cache is temporary: deployments, restarts, expiration, and capacity eviction make entries cold again. Separate workers/dynos have separate caches, and simultaneous cold requests can each call Google. No Redis service or persistent translation database is required. The API key must remain configured even for cache hits.

Only text sent to Google consumes the project's shared character quota; adding languages does not increase that quota. Switching back to English is free. Selecting another target still requests translations from Rails, but warm cache entries avoid Google calls. A provider or quota failure on uncached text leaves the previous page language intact and shows an error; fully cached requests can still succeed. Keep the configured spending controls in place while testing.

The selected language is remembered for one year in a SameSite=Lax cookie, including across navigation and sign-out/sign-in. Menus, labels, flash messages, validation errors, static submit buttons, and confirmation prompts are translated; choosing English restores their original text. Person-entered names, contact values, position titles, search terms, and editable fields are excluded with `translate="no"` / `.notranslate`; exclusions apply to active and removed profiles and audit names. Use only synthetic records on staging.

Newly added position rows use the same translator: only inserted static labels/buttons are collected, original English is retained for reset, and typed values are not sent. Translation failures keep an honest local status message rather than calling the failing service again to translate its own error. Browser translation regressions mock the provider and OAuth to check dynamic rows, privacy, literal refresh, navigation, sign-out/sign-in, and English reset; they do not establish real Spanish quality or live provider availability.

### Google OAuth configuration

Create a Google OAuth web client, configure its consent screen and permitted test users where applicable, and set `GOOGLE_OAUTH_CLIENT_ID` and `GOOGLE_OAUTH_CLIENT_SECRET` locally or through deployment secrets.

Authorized redirect URIs must include:

- `http://localhost:3000/auth/google_oauth2/callback` for the standard local server (adjust the port if needed).
- `https://YOUR-DEPLOYED-HOST/auth/google_oauth2/callback` for deployment.

Sign-in begins through a CSRF-protected POST, not a GET link. Only provider-verified emails may authenticate. Never commit the client secret.

#### Provisioning an account

An authorized operator can use `bin/rails console` to create a registered user before their first Google sign-in:

```ruby
User.create!(first_name: "First", last_name: "Last",
             email: "actual-google-email@example.com", role: "member")
```

Use the approved role (`manager` or `member`). First name is required; last name is optional, so a single-word name is accepted. If the person already has a directory record, a manager can open its page and use **Link a member account**, selecting the approved, active member after verifying ownership. Only active unlinked profiles and approved unlinked members can be linked. The database enforces one linked profile per account; matching names or emails alone never establish ownership. Members without an existing record can use **Create my profile** after signing in.

Alternatively, share `/access_requests/new` or choose **Request access** on the sign-in page. Google verifies and pre-fills the protected email and editable name. Name and graduation year (1900–2100, expected year for current students) are required; country, profession, phone and position titles with optional years are optional. A single-word name is accepted; no surname is required. Pending and rejected applicants see their status on subsequent sign-in, not a new form. A rejected applicant can choose **Submit a new request** on that status page to file a fresh request with the same verified Google identity; the earlier rejection stays in the managers' request list. Deactivated or removed accounts must contact ISA rather than re-request access.

The shared link automatically starts Google sign-in using a CSRF-protected POST, without an extra click. A **Continue with Google** button remains available when JavaScript is disabled.

Managers open **Pending requests (n)** and expand a name to review the full submission. Approval creates or adopts an eligible account as a member with its verified Google identity and a complete profile in one transaction. Active unlinked profiles matching the normalized full name or contact email are flagged: the manager must explicitly choose a candidate and **Link and approve**, or **Keep separate and approve**. Linking preserves populated details, contacts and position terms, fills blank fields/contact types, and adds new position terms without overwriting an existing term's years. Candidate eligibility is checked again under lock. The request records the approved account, linked profile (when selected), and decision choice. Decisions are final, self-decisions are forbidden, and failures roll back the account, profile and decision together. Approval mail uses the existing post-commit send path; mail failure does not revoke approval. Apply migration `20261103000002_add_full_profile_to_access_requests.rb` after the optional-position-year migration `20261103000001` before deploying this flow.

The Google migration preserves existing password digests and makes the column nullable for accounts without a local password. There is no password sign-in screen. Restoring the old NOT NULL constraint requires addressing passwordless rows first.

#### Managing accounts

Managers can open **Users** to see each account's stored role and approval/active
status. Choose Manager or Member and press **Save** to change
an approved account's permissions on its next request or sign-in.
**Deactivate** blocks sign-in and existing sessions; **Reactivate** restores an
approved account's access without changing its stored role. Neither deletes its
alumni record. Removing an account's linked alumni record also blocks its sign-in
(status **No access (alumni record removed)**) until the record is restored. A manager
cannot remove their own record or the record of the last manager who can sign in. The last approved, active manager cannot be demoted or deactivated;
first assign another approved, active account the manager role.

**Awaiting approval** identifies unapproved accounts kept from earlier open staging
testing. They must use **Request access**, verify with Google, and obtain manager approval.
Changing their stored role or reactivating them is not approval.
Inactive accounts cannot use requests to bypass deactivation.

Approved members without a linked record can open **Create my profile**, complete
the profile form, and **Save**. Approving a full access request creates the profile
from the reviewed submission, or links an existing record when the manager explicitly
chooses it. Managers can also link an approved, unlinked member from an existing
record's **Link a member account** section.

### Demo data

`bin/rails db:seed` creates three development/test users, three alumni, contact details, and position history. It is idempotent and refuses production execution. Set `SEED_MANAGER_EMAIL`, `SEED_ALUMNI_EMAIL`, and `SEED_MEMBER_EMAIL` before seeding to use actual Google accounts. Placeholder `example.com` emails are not usable Google sign-ins. Use trusted provisioning instead of demo seeds for production.

## Testing

```sh
bin/rails test
bin/rails test:system
bin/rubocop
bin/brakeman --no-pager
```

CI eager-loads the application (`CI=true`) and combines unit/integration and system SimpleCov artifacts as `coverage-combined`. Use `CI=true PARALLEL_WORKERS=1 bin/rails test` inside Docker for equivalent eager loading with low local load. Request regressions exercise simultaneous submissions against PostgreSQL's pending-email uniqueness constraint and ensure conflicting approvals leave requests pending without changing existing accounts. The obsolete, unrouted placeholder homepage has been removed; `/` remains the authenticated alumni directory and `/up` remains the health endpoint.

System tests need Chrome/Chromium. If autodetection cannot find it, set `CHROME_BIN`; sandbox-restricted containers may also need `CHROME_NO_SANDBOX=1`. These options affect tests only.

Tests simulate the Google provider response using OmniAuth test mode; application sessions, authorization, and PostgreSQL persistence remain real. Passing these tests does not validate a deployed Google OAuth client: verify real Google sign-in separately after credentials and callback URLs are configured. Browser coverage checks sign-out followed by Back, not just HTTP cache headers.

Rails 8.1 session decoding uses the positional-options JSON API. The Gemfile constrains JSON to 2.x because JSON 3 breaks reading signed/encrypted session cookies.

[GitHub Actions CI](.github/workflows/ci.yml) runs six jobs: `scan_ruby`, `scan_js`, `lint`, `test`, `system-test`, and `coverage`. System CI pins Chrome **157.0.8103.78** and its matching driver because Capybara 3.40's wildcard storage reset fails on Chrome 158+. Keep the compatible browser for local system testing until that upstream fix is released; a documentation change does not establish deployed OAuth or email delivery.

## Contact

Contact the team or customer using the following addresses; service administration requires separate platform authorization.

| Person | Contact |
| --- | --- |
| Frank Zhao | frankzhao@tamu.edu |
| Jesse Ashen | jvashen@tamu.edu |
| Nico Rodriguez | n1ckrod@tamu.edu |
| Gaston Schweitzer | gastonhschw@tamu.edu |
| Christa Paull (ISA customer) | christapaull@tamu.edu |

## Credits and acknowledgments

The INTLSTUD-502 team delivered the directory with the International Student Association and course staff.

- **Frank Zhao — Product owner:** deployments, sort/filter, contact-sharing choice, approval email, and ISA branding.
- **Jesse Ashen — Scrum master:** Google Translate, optional position years, and the support handoff document.
- **Nico Rodriguez — Developer:** schema/ERD, roles, in-app Help, and turnover video.
- **Gaston Schweitzer — Developer:** access requests and approval, UAT forms, promotions, and turnover notebook.
- **Christa Paull — ISA customer:** requirements, feedback, acceptance, and customer service ownership.
- **Prof. Pauline Wade:** course instruction; **Kritika Singh** and **Uros Stanic:** teaching assistants.

## AI and LLM Disclaimer

AI and Large Language Models were used in the creation of this application.
The section below will detail exactly what procedures team members used in ensuring that the AI assisted code that was created and used was implemented safely, tested thoroughly, and checked over extensively. File-level comments identify AI-assisted code and point to the prompt summaries and response descriptions documented below.


### Safeguards to ensure AI was used safely

Tools like AI can be used to speed up the process of writing code, but AI can also make mistakes. AI often lacks the full understanding and context of a project, especially one as complex as this. To make sure any code that wasn't entirely made by team members was functional and didn't affect the project negatively, the following steps were taken; 
1. All changes, AI or not, are first written and tested on branches before being merged with main
   Every time a team member writes code, they are required to first ensure they are working on a feature branch, not the main branch, by running `git status` in their terminal.
   This means that when they push changes, they will not affect the main branch until they have verified and checked that the code is safe. When merging with main or making a pull request, the code will pass through the next requirement below.
2. All pull requests must pass multiple tests before being merged
   The GitHub repository used in this project has multiple tests and checks that run before any pull request can be merged. These include CI checks such as "CI / scan_js," "CI / scan_ruby" and "CI / system-test." Only once these checks have passed can code move onto the next step.
3. Pull requests must have team member approval
   Each pull request, once passing through the checks described above needs approval from at least one additional team member before it can affect the main branch. This means that any AI assisted code not only is reviewed by the initial team member and passed through many checks, but is also reviewed by another team member to ensure the code is safe, quality, and implements what the pull request says it is implementing before it can affect the main branch.
4. All AI assisted code has comments stating that it is AI assisted
   In a large repo such as this one, it can be hard to tell what code is AI and what is hand coded by a team member. File-level attribution comments identify AI-assisted code and either summarize the prompt and response or point to the primary headers. The complete task specifications are kept in the project notebook appendix.

These checks reduce risk; passing them does not guarantee correctness or security.

### Where AI was used and how it is documented

AI coding tools (oh-my-pi coding agent, running gpt-6-astra) were used to
generate portions of the application code and tests from written task
specifications prepared by the team. Affected source files carry an
"AI-assisted code" comment near the top. Three primary files —
`app/controllers/alumni_controller.rb`, `app/models/alumnus.rb`, and
`app/controllers/sessions_controller.rb` — summarize the prompts and
describe the generated responses; the remaining annotated source files
point back to those headers. The complete task specifications used as
prompts are archived in the project notebook appendix.

**Reference:** oh-my-pi coding agent, gpt-6-astra. Code generated from
team-written specifications for INTLSTUD_502, September 27–29, 2026.

The in-app help guide and "?" help buttons were generated with Claude Code
(Claude Opus 5.5) from the team's user quick guide; the prompt and response
are summarized in the header of `app/controllers/help_controller.rb`.

**Reference:** Claude Code, Claude Opus 5.5. Code generated for INTLSTUD_502,
October 11, 2026.

Sprint 3 stories from free-text positions (SCRUM-79) onward were implemented
with Claude Code (Claude Opus 5.5) from the acceptance criteria in the team's
Jira stories. The prompt and response are summarized in the header of
`app/controllers/alumni_controller.rb`.

**Reference:** Claude Code, Claude Opus 5.5. Code generated for INTLSTUD_502,
November 2026.
