<!-- AI-assisted document — see README "AI and LLM Disclaimer". -->

# Sprint 1 implementation handoff

## Repository, branches, and review order

Remote: https://github.com/FrankZhao77/INTLSTUD_502.git. Base: `main`, the branch into which schema PR #7 merged; no `dev` branch was invented. Each stage branched from its predecessor, and every PR targets `main`. Earlier-stage evidence commits were merged forward without rebasing or force-pushing. No PR was merged or approved, and nothing was pushed directly to `main`.

| Order | Branch | Open PR | Local model/integration verification | Chromium verification | Open requirements |
|---|---|---|---|---|---|
| 0 | `feature/foundation-google-oauth-directory` | [#8](https://github.com/FrankZhao77/INTLSTUD_502/pull/8) | 54 tests / 290 assertions, pass | 1 test / 6 assertions, pass | Real Google client and deployment verification; US-02 0.7 supplied by #11 |
| 1 | `feature/SCRUM-46-search-alumni` | [#9](https://github.com/FrankZhao77/INTLSTUD_502/pull/9) | 60 / 309, pass | 1 / 6, pass | Customer UAT |
| 2 | `feature/SCRUM-47-add-alumni` | [#10](https://github.com/FrankZhao77/INTLSTUD_502/pull/10) | 72 / 465, pass | 3 / 37, pass | Customer UAT |
| 3 | `feature/SCRUM-48-edit-alumni` | [#11](https://github.com/FrankZhao77/INTLSTUD_502/pull/11) | 82 / 581, pass | 4 / 49, pass | Remaining US-06/SCRUM-28 criteria belong to that story's owner |
| 4 | `feature/SCRUM-49-delete-alumni` | [#12](https://github.com/FrankZhao77/INTLSTUD_502/pull/12) | UAT v3: 95 / 804, pass | 5 / 123, pass | Jesse reviews `alumni` migration; normal PR review, no old US-07 hold |

Coverage percentage: **not measured** for any stage; SimpleCov was not configured. Passing counts are not a coverage percentage. Review/merge order is #8 → #9 → #10 → #11 → #12. UAT v3 supersedes the former US-07 confirmation hold and permanent-delete implementation. Until predecessors merge, later PRs include their cumulative changes.

## UAT v3 revision: restorable deletion on existing PR #12

Inspection confirmed #12 was open and unmerged on `feature/SCRUM-49-delete-alumni`, targeting `main`, and its old controller physically destroyed records. The new archive requires removal and restoration instead. This revision uses new commits on the same branch; no new PR, rebase, force-push, merge, or approval.

Migration `20260928000001_add_removal_metadata_to_alumni.rb` adds indexed `deleted_at` and nullable indexed `deleted_by_user_id` with a foreign key to `users`. **Schema change: Jesse to review**, because `alumni` is his table. Existing records remain active. Migration and schema dump succeeded in the isolated development database, and test database preparation applied the migration successfully.

Explicit `active`/`removed` scopes replace the destructive endpoint; no `default_scope`. Managers can view removed profiles and restore from either the profile or Recently deleted. Directory/search always exclude removed records; nonmanager show and every role's edit/update query use active records only. Removed owner links, names, contacts, history, and creators survive. Restore clears removal metadata and sets the updater. Repeated/wrong-state endpoint requests return 404 without rewriting removal metadata; nonmanagers get 403 before lookup.

### Files changed in this revision

| File | Change and reason |
|---|---|
| `db/migrate/20260928000001_add_removal_metadata_to_alumni.rb` | Added removal timestamp/index and remover FK/index |
| `db/schema.rb` | Generated migrated `alumni` columns, indexes, and FK |
| `app/models/alumnus.rb` | Added scopes, removal/restoration transitions, association, and removed-owner policy |
| `app/controllers/alumni_controller.rb` | Replaced destruction; added manager list/restore and scoped access |
| `config/routes.rb` | Added GET Recently deleted and PATCH Restore |
| `app/views/alumni/index.html.erb` | Added manager-only Recently deleted navigation |
| `app/views/alumni/show.html.erb` | Added removal audit banner and Restore instead of Edit/Delete |
| `app/views/alumni/deleted.html.erb` | Added ordered removed-record table with audit metadata and Restore |
| `test/models/alumnus_test.rb` | Added scope, data-preservation, actor, and removed-owner regressions; retained physical-destruction test |
| `test/integration/alumni_deletion_test.rb` | Updated 0.1–0.7 and added 0.8–0.10, state/access/forgery boundaries |
| `test/system/alumni_deletion_test.rb` | Updated existing browser scenario to cancel/remove/restore with intact data |
| `AGENTS.md` | Updated US-07 decision and current schema guidance |
| `README.md` | Replaced old hold/permanent-delete guidance with removal/restore and migration procedure |
| `docs/sprint-1-handoff-report.md` | Updated this report, evidence, and acceptance mapping |
| `docs/overview-agent-summary.md` | Updated the requested shareable overview summary to UAT v3 |

US-07 PNGs 0.1 and 0.3–0.7 were refreshed; 0.8–0.10 were added. Each exact path is linked in the US-07 table below. No tracked source files were deleted. Temporary preview scaffolding was removed after verification.


## Verified inspection findings and implementation decisions

- Initially the merged schema/models were present, but usable Google sign-in and alumni index/show were not. Foundation was required, not skipped.
- Rails 8.1, PostgreSQL, Minitest; local execution used Ruby 3.4.6 in `magical_haibt` (`paulinewade/csce431:sp26v1`). The repository CI also exercised its configured environment.
- Existing roles remain the string values `manager`, `alumni_student`, `isa_member`. No officer role or role-selection UI was added.
- Existing `Alumnus`, `ContactMethod`, `AlumniPosition`, and `IsaPosition` structures are retained. Names remain on `alumni`, contacts in `contact_methods`, and required start years/optional end years in position-history rows. Creator/updater references remain required.
- Only active, pre-registered Google accounts sign in. Unknown or unverified identities do not create accounts. Existing Google bindings cannot silently change. Password digests are preserved; new passwordless accounts are supported by making that column nullable.
- There is no public signup, approval workflow, or self-profile creation. Trusted operators provision accounts and link existing alumni records; users cannot choose their role or owner link through a form.
- Foundation centralizes authenticated access and reads the active user/role on every request. Private pages use no-store and browser-back protection. Search is PostgreSQL case-insensitive full/partial displayed-name matching with literal SQL wildcard characters.
- Creation and editing share a complete contacts/history form, not a partial form. Nested failures are atomic and retain entered values. Dynamic history indices must be numeric for Rails strong parameters; a browser regression caught and fixed dropped second rows.
- Editing uses one `Alumnus#editable_by?` rule: manager, or alumni student whose account owns an active record. Linked ISA members and removed-record owners are denied. The controller requires active records for edit/update even for managers: restore first. Creator/account links stay fixed; updater is server-controlled. Clearing contacts and removing history within an active profile remain supported.
- Directory Delete now sets removal timestamp/remover/updater and preserves every associated row. Recently deleted is manager-only, newest first, with who/when and Restore. Restore clears removal metadata and records its actor as updater. Existing dependent-destroy associations remain for genuine physical destruction, which this endpoint never invokes.
- Rails session decoding failed with JSON 3's removed positional-options API. JSON is constrained to 2.x; authenticated requests and browser sessions then passed.

## Commands and observed results

Executed dependencies, migrations, seeds, Rails tests, Chromium, RuboCop, and Brakeman in the existing course container. Database URLs explicitly targeted isolated `theporj_development` and `theporj_test` databases through the local PostgreSQL socket, not the user's existing application database.

Final integrated verification:

```sh
docker exec -u postgres \
  -e DATABASE_USER=postgres \
  -e 'DATABASE_URL=postgresql://postgres@localhost/theporj_test?host=/var/run/postgresql' \
  -e RAILS_ENV=test -e CHROME_NO_SANDBOX=1 -e CHROME_BIN=/usr/bin/chromium \
  -w /csce431/ThePorj magical_haibt \
  bash -lc 'bundle exec rake test test:system && bundle exec rubocop && bundle exec brakeman --no-pager'
```

Preparation additionally used `bundle exec rails db:migrate db:schema:dump` in the development database and `bundle exec rails db:prepare` in test. `bundle exec rails routes -g "deleted|restore"` returned:

```text
deleted_alumni GET   /alumni/deleted(.:format)     alumni#deleted
restore_alumnus PATCH /alumni/:id/restore(.:format) alumni#restore
```

After correcting the browser locator, `bundle exec rake test:system && bundle exec rubocop && bundle exec brakeman --no-pager` was rerun successfully; model/integration tests were unchanged.

```text
95 runs, 804 assertions, 0 failures, 0 errors, 0 skips
5 runs, 123 assertions, 0 failures, 0 errors, 0 skips
55 files inspected, no offenses detected
Brakeman: Errors 0; Security Warnings 0
```

Earlier RuboCop stages inspected 47 / 48 / 50 / 52 files respectively, with no offenses after corrections; every stage's Brakeman scan reported zero warnings. Expected authentication-failure logging and existing ActiveSupport/CRLF warnings were observed. On this Windows-mounted checkout Rails also logged `env: ruby\r: No such file or directory` from a child bin-script invocation; explicit database preparation completed and all reported tests executed successfully. The checkout line-ending issue is not a claim of clean native bin-script execution; GitHub CI uses its own checkout.

Earlier remote CI exposed a system-test navigation race: the edit test visited a record before its sign-in redirect completed. Edit and deletion scenarios retain explicit authenticated-directory synchronization. In this revision the Restore browser locator was corrected to its visible label within the matching row; its descriptive accessible label remains intact.

Live browser smoke used the actual application, sessions, authorization, forms, and PostgreSQL; only Google's external response was simulated in an ignored throwaway server. UAT v3 verification exercised native cancellation/acceptance, removal visibility through search/refresh, manager audit list/profile, profile Restore, and exact before/after snapshots of the ID, profile, contacts, and history. Both nonmanager roles were denied removed show/edit, Recently deleted, and a direct forged Restore request (403). Direct nonmanager Delete was also denied. No provider bypass was committed.

## Acceptance criteria, tests, and evidence

All rows below passed automated behavior checks. Test names are identified by their acceptance prefix or distinctive description in the named file. Screenshots were captured from the integrated stack, so some foundation/search/creation images show controls supplied by later stages. In particular, the US-02 0.7 screenshot demonstrates #11, not standalone #8. Screenshots complement, rather than replace, database invariants and authorization tests.

### Foundation: US-01

Tests: `test/integration/sessions_test.rb`, plus `test/system/authentication_test.rb` for actual browser Back.

| AC | Passing test | Evidence |
|---|---|---|
| 0.1 | `US-01 AC 0.1 registered Google accounts enter the directory with their assigned roles` | [PNG](evidence/FOUNDATION/US-01/AC-0.1.png) |
| 0.2 | `US-01 AC 0.2 canceled or failed Google sign-in clears authentication and displays an error` | [PNG](evidence/FOUNDATION/US-01/AC-0.2.png) |
| 0.3 | `US-01 AC 0.3 unregistered Google accounts are denied without creating users` | [PNG](evidence/FOUNDATION/US-01/AC-0.3.png) |
| 0.4 | `US-01 AC 0.4 signed-out deep links require sign-in` | [PNG](evidence/FOUNDATION/US-01/AC-0.4.png) |
| 0.5 | `US-01 AC 0.5 authenticated pages offer a working Sign Out button` | [PNG](evidence/FOUNDATION/US-01/AC-0.5.png) |
| 0.6 | `US-01 AC 0.6 browser Back does not reveal the directory after sign-out` | [PNG](evidence/FOUNDATION/US-01/AC-0.6.png) |

Also tested inactive/deleted users, changed Google IDs, missing/unverified email metadata, ignored external return URLs, and forged callback parameters. Real Google consent/cancellation is not proven by simulated callbacks.

### Foundation: US-02

Tests: `test/integration/alumni_directory_test.rb`; own-record policy in `test/integration/alumni_editing_test.rb`.

| AC | Passing test | Evidence |
|---|---|---|
| 0.1 | `US02 0.1 and 0.2 directory includes every alumnus ordered by last then first name` | [PNG](evidence/FOUNDATION/US-02/AC-0.1.png) |
| 0.2 | Same ordered-directory test | [PNG](evidence/FOUNDATION/US-02/AC-0.2.png) |
| 0.3 | `US02 0.3 linked record displays all contact methods and ISA position history` | [PNG](evidence/FOUNDATION/US-02/AC-0.3.png) |
| 0.4 | Both `US02 0.4` missing-details/end-year tests | [PNG](evidence/FOUNDATION/US-02/AC-0.4.png) |
| 0.5 | `US02 0.5 missing record returns 404 and a working directory link` | [PNG](evidence/FOUNDATION/US-02/AC-0.5.png) |
| 0.6 | `US02 0.6 ISA members have read only directory and record navigation` | [PNG](evidence/FOUNDATION/US-02/AC-0.6.png) |
| 0.7 | `US-06 AC 0.1 0.6 0.7 linked alumni can edit only their own record` in #11 | [PNG](evidence/FOUNDATION/US-02/AC-0.7.png) |

### SCRUM-46: US-03

Tests: `test/integration/alumni_search_test.rb`.

| AC | Passing test | Evidence |
|---|---|---|
| 0.1 | `US-03 AC 0.1 full name returns the matching person` | [PNG](evidence/SCRUM-46/AC-0.1.png) |
| 0.2 | `US-03 AC 0.2 partial names return every matching person in directory order` | [PNG](evidence/SCRUM-46/AC-0.2.png) |
| 0.3 | `US-03 AC 0.3 search ignores case` | [PNG](evidence/SCRUM-46/AC-0.3.png) |
| 0.4 | `US-03 AC 0.4 clearing the query restores the full directory` | [PNG](evidence/SCRUM-46/AC-0.4.png) |
| 0.5 | `US-03 AC 0.5 an unmatched query shows the empty state rather than a table` | [PNG](evidence/SCRUM-46/AC-0.5.png) |

Literal `%`/`_` searches also tested.

### SCRUM-47: US-04

Tests: `test/integration/alumni_creation_test.rb` and `test/system/alumni_creation_test.rb`.

| AC | Passing test | Evidence |
|---|---|---|
| 0.1 | System `US-04 AC 0.1 0.2 0.3 0.6 0.7 manager adds and corrects a record without losing history` | [PNG](evidence/SCRUM-47/AC-0.1.png) |
| 0.2 | Same browser test plus `US-04 AC 0.2 manager saves contacts graduation and multiple terms atomically` | [PNG](evidence/SCRUM-47/AC-0.2.png) |
| 0.3 | Same browser test follows the new directory entry | [PNG](evidence/SCRUM-47/AC-0.3.png) |
| 0.4 | `US-04 AC 0.4 manager can create an alumnus with only a name` | [PNG](evidence/SCRUM-47/AC-0.4.png) |
| 0.5 | `US-04 AC 0.5 blank names reject the complete submission` | [PNG](evidence/SCRUM-47/AC-0.5.png) |
| 0.6 | `US-04 AC 0.6 0.7 invalid email retains entered fields without duplicate contact inputs` | [PNG](evidence/SCRUM-47/AC-0.6.png) |
| 0.7 | Same invalid-email test and dynamic multi-position browser regression | [PNG](evidence/SCRUM-47/AC-0.7.png) |
| 0.8 | `US-04 AC 0.8 both nonmanager roles are forbidden from opening or submitting creation` | [PNG](evidence/SCRUM-47/AC-0.8.png) |

Also tested invalid/partial/duplicate history, ownership/audit injection, and foreign nested child IDs.

### SCRUM-48: US-05

Tests: `test/integration/alumni_editing_test.rb`, `test/system/alumni_editing_test.rb`, and policy cases in `test/models/alumnus_test.rb`.

| AC | Passing test | Evidence |
|---|---|---|
| 0.1 | `US-05 AC 0.1 managers see Edit on every record` | [PNG](evidence/SCRUM-48/AC-0.1.png) |
| 0.2 | `US-05 AC 0.2 edit prefills current details contacts and history` | [PNG](evidence/SCRUM-48/AC-0.2.png) |
| 0.3 | `US-05 AC 0.3 0.4 0.5 0.6 update same record and display all changed information` | [PNG](evidence/SCRUM-48/AC-0.3.png) |
| 0.4 | Same update test asserts unchanged person count and original ID | [PNG](evidence/SCRUM-48/AC-0.4.png) |
| 0.5 | Same update test reads saved profile details | [PNG](evidence/SCRUM-48/AC-0.5.png) |
| 0.6 | Same update test checks directory name/year | [PNG](evidence/SCRUM-48/AC-0.6.png) |
| 0.7 | `US-05 AC 0.7 blank names retain previous values and roll back nested deletions` | [PNG](evidence/SCRUM-48/AC-0.7.png) |
| 0.8 | `US-05 AC 0.8 other alumni and linked or unlinked ISA members cannot edit` | [PNG](evidence/SCRUM-48/AC-0.8.png) |

The browser regression corrects an invalid edit, replaces a cleared contact, removes existing history, and adds a new term without partial persistence. Own-profile editing covers US-06 0.1/0.6/0.7 only; this report does not claim the rest of US-06 complete.

### SCRUM-49: US-07, UAT v3

All 0.1–0.10 checks pass. Tests: `test/integration/alumni_deletion_test.rb`, `test/system/alumni_deletion_test.rb`, and `test/models/alumnus_test.rb`.

| AC | Passing test | Evidence |
|---|---|---|
| 0.1 | `US-07 AC 0.1 managers see Delete on every record` | [PNG](evidence/SCRUM-49/AC-0.1.png) |
| 0.2 | System `US-07 AC 0.1 0.2 0.3 0.4 0.5 0.6 0.8 0.9 cancel preserves and confirmed removal can be restored` | Dialog API observed `{open: true, type: confirm, message: "Are you sure?"}`; native-dialog screenshot remains manual |
| 0.3 | Same browser test dismisses confirmation and reloads the active record | [PNG](evidence/SCRUM-49/AC-0.3.png) |
| 0.4 | Integration `US-07 AC 0.4 0.5 0.6 removal stays hidden without destroying any information` and browser round trip | [PNG](evidence/SCRUM-49/AC-0.4.png) |
| 0.5 | Same tests plus model `US-07 AC 0.5 search and active scopes exclude removed records until restored` | [PNG](evidence/SCRUM-49/AC-0.5.png) |
| 0.6 | Same tests refresh search/directory and verify persisted removal metadata | [PNG](evidence/SCRUM-49/AC-0.6.png) |
| 0.7 | `US-07 AC 0.7 neither alumni owners nor ISA members can delete` | [PNG](evidence/SCRUM-49/AC-0.7.png) |
| 0.8 | `US-07 AC 0.8 managers see recently deleted records with remover time and newest first` | [PNG](evidence/SCRUM-49/AC-0.8.png) |
| 0.9 | `US-07 AC 0.9 restoring returns the same intact record to directory and search`, model preservation checks, browser round trip | [PNG](evidence/SCRUM-49/AC-0.9.png) |
| 0.10 | `US-07 AC 0.10 both nonmanager roles cannot list or restore removed records` | [PNG](evidence/SCRUM-49/AC-0.10.png) |

Additional tests prove removed-owner privacy and edit denial, anonymous access denial, metadata injection rejection, and missing/wrong-state endpoint behavior. Exact contact/history attributes and owner/creator data remain unchanged across removal/restoration. Native browser chrome is outside page screenshots; no substitute dialog image was fabricated.

## Complete source/document file inventory

A = added; M = modified relative to `main`. No tracked source files were deleted. This is also the file list for the author's attribution work. The 43 individual PNG files are enumerated by the evidence links above; every PNG documents its corresponding criterion.

| File | Status | Stage(s) and reason |
|---|---|---|
| `.env.example` | A | Foundation: OAuth/database/demo variable template without secrets |
| `.gitignore` | M | Foundation: allow the example while keeping secrets ignored |
| `AGENTS.md` | A | Foundation/49: project conventions and current UAT v3 schema/permissions |
| `Gemfile` | M | Foundation: OAuth, CSRF protection, dotenv, compatible JSON constraint |
| `Gemfile.lock` | M | Foundation: resolved dependency versions |
| `README.md` | M | All: setup, provisioning, permissions, removal/restore, migration, verification |
| `app/assets/stylesheets/application.css` | M | Foundation/46/47: directory, search, and shared form styling |
| `app/controllers/application_controller.rb` | M | Foundation: authenticated active-user access and private cache policy |
| `app/controllers/sessions_controller.rb` | A | Foundation: trusted Google callback, failure, logout |
| `app/controllers/alumni_controller.rb` | A | Foundation/46–49: browse/search, creation, authorized editing, soft removal/list/restore |
| `app/helpers/application_helper.rb` | M | Foundation: optional-field and role presentation |
| `app/javascript/application.js` | M | Foundation: reauthorize private back/forward-cache pages |
| `app/javascript/controllers/position_fields_controller.js` | A | 47: add/remove position rows and conditional required fields |
| `app/models/alumnus.rb` | M | Foundation/46–49: display/search, nested validation, explicit visibility scopes and transitions, editing policy |
| `app/models/user.rb` | M | Foundation: pre-registered Google identity resolution and passwordless accounts |
| `app/views/alumni/_form.html.erb` | A | 47/48: shared details/contact/history form and retained errors |
| `app/views/alumni/_position_fields.html.erb` | A | 47: complete reusable history row |
| `app/views/alumni/_search.html.erb` | A | 46: labeled GET search and Clear |
| `app/views/alumni/deleted.html.erb` | A | 49: manager-only audit list and Restore controls |
| `app/views/alumni/edit.html.erb` | A | 48: prefilled shared edit surface |
| `app/views/alumni/forbidden.html.erb` | A | 47–49: permission-denied page and navigation |
| `app/views/alumni/index.html.erb` | A | Foundation/46/47/49: active directory, search, manager Add and Recently deleted |
| `app/views/alumni/new.html.erb` | A | 47: manager creation surface |
| `app/views/alumni/not_found.html.erb` | A | Foundation: missing/deleted record page |
| `app/views/alumni/show.html.erb` | A | Foundation/48/49: retained details/history, Edit/Delete or removal banner/Restore |
| `app/views/layouts/application.html.erb` | M | Foundation: role/navigation/logout/flash/private-page layout |
| `app/views/sessions/new.html.erb` | A | Foundation: CSRF-protected Google sign-in |
| `config/initializers/omniauth.rb` | A | Foundation: Google provider configuration |
| `config/routes.rb` | M | All: login/callback/logout and staged alumni routes |
| `db/migrate/20260927000001_add_google_identity_to_users.rb` | A | Foundation: unique nullable Google UID, avatar URL, nullable password digest |
| `db/migrate/20260928000001_add_removal_metadata_to_alumni.rb` | A | 49: indexed removal timestamp and nullable indexed remover FK |
| `db/schema.rb` | M | Foundation/49: migrated Google identity and removal metadata |
| `db/seeds.rb` | M | Foundation: idempotent nonproduction demo data |
| `test/application_system_test_case.rb` | M | Foundation: Chromium path/container options |
| `test/integration/alumni_creation_test.rb` | A | 47: atomic creation, validation, permissions, nested boundaries |
| `test/integration/alumni_deletion_test.rb` | A | 49: removal/restoration, visibility, authorization, audit/data preservation |
| `test/integration/alumni_directory_test.rb` | A | Foundation/46: directory, optional data, access; obsolete no-search/no-mutation assumptions removed |
| `test/integration/alumni_editing_test.rb` | A | 48: owner policy, same-record updates, atomic failure/removal |
| `test/integration/alumni_search_test.rb` | A | 46: name matching, ordering, empty/clear, literal wildcard boundaries |
| `test/integration/sessions_test.rb` | A | Foundation: Google identity/session/security transitions |
| `test/models/alumnus_test.rb` | M | Foundation/47–49: relationships, atomic behavior, visibility/ownership and removal/restoration |
| `test/models/user_test.rb` | M | Foundation: registered identity, active state, role/name preservation |
| `test/system/alumni_creation_test.rb` | A | 47: real dynamic-row retention and name-only creation |
| `test/system/alumni_deletion_test.rb` | A | 49: native cancel/confirm and intact remove/restore round trip |
| `test/system/alumni_editing_test.rb` | A | 48: browser correction after contact/history removal failure |
| `test/system/authentication_test.rb` | A | Foundation: sign-out followed by browser Back |
| `test/test_helper.rb` | M | Foundation: isolated trusted-provider test helpers |
| `docs/sprint-1-handoff-report.md` | A | Delivery: requested combined report, AC mapping, evidence, and inventory |
| `docs/overview-agent-summary.md` | A | Delivery: shareable summary updated for restorable deletion |

## External requirements and remaining manual evidence

1. Configure an actual Google OAuth web client, consent/test users, `GOOGLE_OAUTH_CLIENT_ID`, and `GOOGLE_OAUTH_CLIENT_SECRET`. Authorized callback: `http://localhost:3000/auth/google_oauth2/callback` locally and the real HTTPS deployment host's equivalent. Credentials were absent; real Google consent/callback and deployed behavior remain unverified.
2. Provision real user emails and approved roles through the trusted console procedure in README; link alumni students to the correct existing profiles. Placeholder seeds cannot authenticate against real Google. No public registration should be enabled.
3. Run migrations in the target environment and perform real three-role sign-in/UAT. Do not run demo seeds in production. Passwordless rows must be addressed before rolling back to the old password-digest NOT NULL constraint.
4. Jesse should review the `alumni` migration in #12. The old US-07 hold is superseded by UAT v3; normal code review still applies. The migration cannot recover physically destroyed rows. Rolling it back discards removal markers and exposes retained records again. Remaining US-06/SCRUM-28 criteria are not assumed complete.
5. For the notebook, capture the native **Are you sure?** dialog (US-07 0.2) manually. The page screenshot mechanism cannot include native browser chrome. Real Google screens and deployed UAT screenshots also remain manual after credentials/deployment exist. All other listed criteria have local PNG evidence.
6. No Jira/Teams updates, customer communications, or branch-protection changes were made.

## Local cleanup

The disposable port-3001 preview server, forwarding container, and managed browser tab were stopped. The ignored smoke-server script was removed; test-only demo records were removed, restoring isolated development counts to 3 users / 3 alumni / 2 contacts / 1 history row. Temporary role/email/link changes were restored. The existing port-3000 application was not stopped. Installed container runtime dependencies and isolated test/development databases remain available. User-supplied `files.zip` and the ERD PDF were not staged or changed.
