# ISA Alumni Directory

Rails 8.1 and PostgreSQL application for the International Student Association.

## Access and data model

Normal operation requires an **active account provisioned by an operator or approved by a manager**. Unknown or active unapproved verified Google identities can request access; every approved person becomes a `member`. Since Sprint 3 there are only two roles, `manager` and `member` (the old `alumni_student` and `isa_member` roles were merged into `member` by migration `20261029000001`). Removing a person's alumni record also blocks their sign-in until the record is restored. Staging can separately enable [public feature testing](#public-feature-testing-on-staging), which opens Google entry and session-only role previews; production must never enable it.

The first successful Google sign-in binds the account to Google's user ID. Later attempts with a different identity are refused. Disabling `User.active` revokes access on the next protected request, including existing sessions. Account names, roles, and existing password digests are not overwritten by Google.

Directory records use `Alumnus` (`alumni`), contacts use `ContactMethod`, and years of ISA service belong to `AlumniPosition`. The directory is ordered by last name, then first name. Missing optional information displays as "Not provided".

All three roles can search the directory by a full or partial name, regardless of case. Search matches the displayed first-name/last-name combination, preserves directory ordering, and treats `%` and `_` as literal characters. Clear restores the complete directory; unmatched queries display "No alumni found". Graduation year, country, and position filters (US-20) combine with the name search, country and position match any part of the entered text regardless of case, and the Name, Graduation year, and Country headings sort the list. Sort and filters stay in the URL.

Managers can press **Export** on the directory (US-21) to download a CSV that opens in Excel, with one row per alumnus: name, email, phone, graduation year, country, profession, and positions held. It contains exactly the alumni the current filters show, never removed records. Members receive "Not permitted". Typed text a spreadsheet would run as a formula is exported as plain text.

Members choose **Share my contact information with other members** on their profile (US-22, on by default, stored as `alumni.share_contact_info`). When it is off, the server sends other members "Not shared" instead of contact values; managers and the owner still see them, and the manager export is unaffected.

Managers can use **Add Alumni** to create directory records. First and last name are required; graduation year, contacts, and ISA history are optional. Each entered position requires a title and start year, with an optional end year. **Add position** and **Remove position** support repeated terms. Invalid submissions retain all entered values and save no partial record. Creator/updater IDs are assigned by the server; form submissions cannot assign an account owner or change audit IDs.

Position titles are typed freely because they change from year to year; managers can correct any title on the record. Use separate rows for repeated terms with different start years. End years cannot precede start years; leave the end year blank for an ongoing term displayed as **YYYY – to present**. Record pages show the most recent start year first, with saved-entry order breaking ties. Removing a row takes effect only after saving.

Managers can edit any directory record; members can edit only the record already linked to their account. Both edit-page and update requests enforce this rule. Editing preserves the record ID, account link, and creator; successful saves record the current updater. Clearing an existing contact deletes that contact, and removing a position deletes that history entry. Invalid edits save none of the changes.

Country is optional free text on create/edit forms and is stored in the `nationality` column. Managers and the linked member can update it; other members cannot. The record page and directory list show **Not provided** when it is blank, and entered country text is excluded from translation. **Current profession / employer** (US-26) is also optional free text on the same forms, shown on the record page and excluded from translation.

Members see **My profile** in the main navigation. It opens their linked active record, where **Edit** updates their details. An approved request creates that profile automatically with the requested name and graduation year. Existing or pre-registered member accounts without a linked record can choose **Create my profile** to create their own record and open the edit form. Repeated submissions reuse the same profile. If the linked profile is removed, the member cannot sign in until a manager restores it; they contact ISA to be let back in.

On create/edit forms, Enter in name, contact, and year fields does not submit the form. Save deliberately by clicking **Save** or focusing it and pressing Enter. Enter still submits the directory search.

**Help** in the main navigation opens the in-app user and administration guide (`/help`). It is readable while signed out, where it covers signing in, roles, and support; once signed in it adds the sections that apply to the current role, including record management and account administration for managers. Small **?** buttons beside features open a short explanation with a link to the matching guide section; Escape or a click elsewhere closes one. The support address shown in the guide comes from `SUPPORT_EMAIL` when set.

Manager deletion is **restorable**, per US-07/UAT v3. Delete asks "Are you sure?"; Cancel preserves the active record. Confirm marks the alumnus removed without destroying contacts, position history, or account links. Removed records disappear from the directory and search and are inaccessible to nonmanagers, including their linked owners. Managers can open **Recently deleted** to see who removed each record and when, inspect its retained details, and press **Restore** to return it to the directory and search. Restore clears removal metadata and records the current updater. Restore a removed record before editing it.

Run migration `20260928000001_add_removal_metadata_to_alumni.rb` before deploying this revision. It adds indexed `deleted_at` and nullable `deleted_by_user_id` (foreign key to users) to `alumni`; Jesse should review this table change. It cannot recover data physically destroyed by older code. Rolling back the migration discards removal markers, so previously removed records would no longer be hidden.

Managers and future maintainers: see [the support and handoff note](docs/support-handoff.md) for contacts, costs, Google Translate ownership, email settings, and rollback.

## Local setup

Run Ruby, Bundler, Rails, and test commands inside the project's Docker environment. The course image is `paulinewade/csce431`; the repository also includes a Ruby 3.3 Dockerfile and PostgreSQL Compose configuration. The application requires PostgreSQL and the native `libvips` library.

1. Copy `.env.example` to `.env` and fill in local PostgreSQL settings and Google OAuth credentials. The real `.env` is ignored by Git. Existing exported/container environment variables take precedence over `.env`.
2. In the container, run:

   ```sh
   bundle install
   bin/rails db:prepare
   bin/rails server -b 0.0.0.0
   ```

For the included Compose setup, set a nonempty `POSTGRES_PASSWORD` in `.env`, then run `docker compose up --build`. Run migrations with `docker compose run --rm web bin/rails db:prepare`.

## Page translation

The language picker covers every language and regional/script variant in Google's [Cloud Translation Basic/NMT language table](https://docs.cloud.google.com/translate/docs/languages#nmt), reviewed October 12, 2026. It uses one choice per documented language row, including separate Simplified Chinese (`zh-CN`) and Traditional Chinese (`zh-TW`) choices. Documented aliases are not duplicate choices: Chinese uses `zh-CN` rather than `zh`, Filipino uses `fil` rather than `tl`, Hebrew uses `he` rather than `iw`, and Javanese uses `jv` rather than `jw`. English restores the original page without an API call. Translation LLM/Adaptive Translation-only variants and Advanced-only romanization/transliteration are not offered.

Arabic, Divehi, Hebrew, Kurdish (Sorani), Malay (Jawi), Pashto, Persian, Punjabi (Shahmukhi), Sindhi, Urdu, Uyghur, and Yiddish use right-to-left layout; related Latin or Indic script choices retain left-to-right layout. Existing native-language labels are preserved; newly added choices use the names in Google's table.

Set `GOOGLE_TRANSLATE_API_KEY` through the deployment's secret/configuration settings and restrict that key to the **Cloud Translation API**. Translation requests originate on the Rails server, not in the browser; do not apply website-referrer restrictions to this server-side key or expose it in JavaScript.

The picker labels, accepted target codes, and text directions come from `config/initializers/translation_languages.rb`. Keep that shared catalog and its language integration tests aligned with the **Neural Machine Translation model** table at the source above, not the separate Translation LLM table. The backend rejects targets outside the catalog. Catalog maintenance requires no API key or live Google call; translating uncached text still requires the configured API key.

Rails caches successful translations for 24 hours in a bounded 16 MiB memory cache per process. Entries are keyed by the target language and a SHA-256 digest of the exact English source text. Repeated phrases can be reused across pages and users; each request sends only its unique cache misses to Google and preserves the original text order in its response. Provider failures and malformed responses are never cached.

The cache is temporary: deployments, restarts, expiration, and capacity eviction make entries cold again. Separate workers/dynos have separate caches, and simultaneous cold requests can each call Google. No Redis service or persistent translation database is required. The API key must remain configured even for cache hits.

Only text sent to Google consumes the project's shared character quota; adding languages does not increase that quota. Switching back to English is free. Selecting another target still requests translations from Rails, but warm cache entries avoid Google calls. A provider or quota failure on uncached text leaves the previous page language intact and shows an error; fully cached requests can still succeed. Keep the configured spending controls in place while testing.

The selected language is remembered for one year in a SameSite=Lax cookie, including across navigation and sign-out/sign-in. Menus, labels, flash messages, validation errors, static submit buttons, and confirmation prompts are translated; choosing English restores their original text. Person-entered names, contact values, position titles, search terms, and editable fields are excluded with `translate="no"` / `.notranslate`; exclusions apply to active and removed profiles and audit names. Use only synthetic records on public staging.

## Google OAuth configuration

Create a Google OAuth web client, configure its consent screen and permitted test users where applicable, and set `GOOGLE_OAUTH_CLIENT_ID` and `GOOGLE_OAUTH_CLIENT_SECRET` locally or through deployment secrets.

Authorized redirect URIs must include:

- `http://localhost:3000/auth/google_oauth2/callback` for the standard local server (adjust the port if needed).
- `https://YOUR-DEPLOYED-HOST/auth/google_oauth2/callback` for deployment.

Sign-in begins through a CSRF-protected POST, not a GET link. Only provider-verified emails may authenticate. Never commit the client secret.

### Provisioning an account

An authorized operator can use `bin/rails console` to create a registered user before their first Google sign-in:

```ruby
User.create!(first_name: "First", last_name: "Last",
             email: "actual-google-email@example.com", role: "member")
```

Use the approved role (`manager` or `member`). Both name fields are required. If the person already has a directory record, an authorized operator must verify ownership and link that record through `Alumnus.user` before they create another one. The database enforces one linked profile per account; never infer ownership from matching names or contact emails. Members without an existing record can use **My profile → Create my profile** after signing in.

Alternatively, share `/access_requests/new` or choose **Request access** on the sign-in page. Google verifies and pre-fills the name and email; the requester can correct their name and provide a graduation year (1900–2100, optional if unknown). First and last names are required for the existing account model; single-name applicants should contact `SUPPORT_EMAIL` for assistance. Pending and rejected applicants see their status on subsequent sign-in, not a new form. A deactivated account cannot use this flow to regain access.

The shared link automatically starts Google sign-in using a CSRF-protected POST, without an extra click. A **Continue with Google** button remains available when JavaScript is disabled.

Managers open **Pending requests (n)** on the directory to review the newest pending requests first. Approval creates an active account with the requested role and verified Google identity in the same transaction as the decision. An active, unapproved legacy account with matching email and compatible Google identity is approved in place instead: its ID, linked profile, and audit ownership are preserved. Alumni approval creates a linked profile from the request's name and graduation year only if none exists; it never duplicates or restores an existing removed profile. A new profile records the approving manager as creator/updater. Any failure rolls back the account, profile, and decision together. ISA-member approvals create no profile; rejection grants no access. Decisions are final, and managers cannot decide their own requests. Approval also emails the requester (US-23) at their Google address with a link to the site, once per approval. The email is sent after the approval is saved, so a delivery failure leaves the approval in place and tells the manager to contact the person directly. Production sends mail only when `SMTP_ADDRESS` is configured; see `.env.example`. Existing approved accounts using **Request access** sign in with their stored role rather than registering again. Run migration `20261013000001_create_access_requests.rb` before deploying this flow; profile onboarding uses the existing schema.

The Google migration preserves existing password digests and makes the column nullable for accounts without a local password. There is no password sign-in screen. Restoring the old NOT NULL constraint requires addressing passwordless rows first.

### Managing accounts

Managers can open **Users** to see each account's stored role and approval/active
status. Choose Manager or Member and press **Save** to change
an approved account's permissions on its next request or sign-in.
**Deactivate** blocks sign-in and existing sessions; **Reactivate** restores an
approved account's access without changing its stored role. Neither deletes its
alumni record. Removing an account's linked alumni record also blocks its sign-in
(status **No access (alumni record removed)**) until the record is restored. A manager
cannot remove their own record or the record of the last manager who can sign in. The last approved, active manager cannot be demoted or deactivated;
first assign another approved, active account the manager role.

**Awaiting approval** identifies retained unapproved accounts. In normal operation
they must use **Request access**, verify with Google, and obtain manager approval.
Changing their stored role or reactivating them is not approval.
Inactive accounts cannot use requests to bypass deactivation.

### Public feature testing on staging

Open the ordinary [staging URL](https://isa-alumni-staging-frank-afc5f196de95.herokuapp.com/).
The **STAGING — PUBLIC FEATURE TESTING** banner must be visible. Choose
**Enter feature testing with Google**: any verified Google identity may enter
without manager approval, except deactivated accounts and identity conflicts.
Google's consent-screen audience/domain/test-user restrictions still apply.
There is no separate simulator or testing workspace.

Use **Preview role → Switch role** to exercise Manager and Member
permissions. The preview affects only this browser session; it does
not change the stored role displayed in **Users**. New testers are stored as
unapproved members, not permanently promoted to manager. Actions still write
real staging data: use synthetic profiles and do not deactivate other testers.
Only stored approved active managers count toward the last-manager safeguard.

**Request access** is a separate test path. It verifies Google and opens the real
request form/status without automatically registering or signing in the applicant.
An unapproved public tester can also choose it after entering feature testing.
Pending or rejected requests do not prevent separate public feature entry.
Another tester in Manager preview can review the request; self-approval is blocked.
Approval adopts an existing unapproved account in place, preserving its user ID,
profile, and audit links. Already approved identities sign in normally; use an
unapproved Google identity for a new request, rather than deleting real requests.

For **US18**, a tester with no linked profile selects Member preview and
opens **My profile → Create my profile**. For **US15.0.8**, use a separate
request from an identity with no profile and approve it to verify automatic
creation. Approval must not duplicate an already-linked profile.

Enable only on the staging app with `APP_DEPLOYMENT=staging` and
`PUBLIC_MANAGER_TESTING=true`. Boot refuses this mode with any other deployment
label. Defaults remain disabled, including review apps. With the mode off,
previews are ignored, unapproved public accounts cannot enter the directory,
and approved users use their stored roles. Public-mode results are not evidence
that normal approval-gated sign-in is enforced; that boundary is checked separately.
Keep `users.public_test_account` and its migration; do not bulk approve, unban,
delete, or silently change the stored roles of existing accounts.

Production code/configuration/data must remain untouched by staging testing.
Never copy staging accounts, databases, or secrets into production. The previous
isolated-workspace sessions were invalidated by the staging secret rotation before
v37; do not reintroduce that workspace or roll back its old cookie configuration.
See [staging feature testing](docs/heroku-pipeline.md#public-feature-testing-on-staging).


## Demo data

`bin/rails db:seed` creates three development/test users, three alumni, contact details, and position history. It is idempotent and refuses production execution. Set `SEED_MANAGER_EMAIL`, `SEED_ALUMNI_EMAIL`, and `SEED_MEMBER_EMAIL` before seeding to use actual Google accounts. Placeholder `example.com` emails are not usable Google sign-ins. Use trusted provisioning instead of demo seeds for production.

## Verification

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
