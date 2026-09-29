<!-- AI-assisted document — see README "AI and LLM Disclaimer". -->

# Sprint 1 implementation summary for overview review

## Outcome and scope decision

Implemented the five-stage handoff against Nico's merged schema PR #7 in [FrankZhao77/INTLSTUD_502](https://github.com/FrankZhao77/INTLSTUD_502).

Gaston chose the planner's **pre-registered accounts only** approach, replacing the earlier public-signup/approval suggestion. There is no public registration, approval queue, user-selected role, or self-profile creation. Authorized operators provision accounts and link alumni students to existing profiles.

Updated for `HANDOFF_SCRUM-49.md` revision 3 / UAT v3. This supersedes the earlier permanent-deletion summary.

## PR #12 now implements restorable deletion; the old hold is superseded

The previous handoff explicitly required permanent deletion and a customer-confirmation hold. The new archive replaces that instruction: US-07 is restorable deletion, as planned by the team, and the hold comes out of PR #12. This is an implementation change, not merely removal of a warning.

Delete now sets a removal timestamp and remover identity, preserving the alumnus, contacts, position history, owner link, and creator. Managers can inspect **Recently deleted**, see who removed each record and when, and restore it. Removed records are hidden from directory/search and all nonmanager profile access; even linked owners cannot edit them. Managers must restore before editing.

**Overview review:** inspect the new `alumni` migration with Jesse, verify UAT v3 criteria 0.1–0.10, and review PR #12 after #11. There is no longer a US-07 customer-confirmation hold. No PR has been merged or approved as part of this rework.

## Delivered PRs

All five were open and targeted `main` at delivery, matching PR #7's base. Each branch was created from the preceding stage. Later PR diffs therefore include unmerged predecessors.

| Order | PR / branch | Delivered behavior |
|---|---|---|
| 1 | [#8 Foundation](https://github.com/FrankZhao77/INTLSTUD_502/pull/8) — `feature/foundation-google-oauth-directory` | Google sign-in for active registered users; existing roles; logout and browser-Back protection; ordered directory and full profiles; setup/provisioning docs and development seeds |
| 2 | [#9 SCRUM-46](https://github.com/FrankZhao77/INTLSTUD_502/pull/9) — `feature/SCRUM-46-search-alumni` | Case-insensitive full/partial name search, Clear, no-results state, literal `%`/`_` handling |
| 3 | [#10 SCRUM-47](https://github.com/FrankZhao77/INTLSTUD_502/pull/10) — `feature/SCRUM-47-add-alumni` | Manager-only creation; names-only saves; optional contacts/graduation year; multiple complete ISA history entries; retained input and atomic validation failures |
| 4 | [#11 SCRUM-48](https://github.com/FrankZhao77/INTLSTUD_502/pull/11) — `feature/SCRUM-48-edit-alumni` | Managers edit any record; alumni students edit only their linked record; contact clearing/history removal; same-record updates; audit/ownership protection |
| 5 | [#12 SCRUM-49](https://github.com/FrankZhao77/INTLSTUD_502/pull/12) — `feature/SCRUM-49-delete-alumni` | Manager-only soft deletion, unchanged native confirmation/cancel, Recently deleted audit list, and Restore with all data intact; UAT v3, no old scope hold |

Review order: **#8 → #9 → #10 → #11 → #12**. PR #12 was reworked with new commits on its existing branch, without rebasing, force-pushing, or creating another PR. No PR was merged or approved and nothing was pushed directly to `main`.

## Schema and authorization decisions

- Preserved `Alumnus`, `ContactMethod`, `AlumniPosition`, and `IsaPosition`; no flattened replacement schema. Names stay on alumni, contacts in contact methods, and service years in position history.
- Preserved string roles: `manager`, `alumni_student`, `isa_member`.
- Foundation migration adds nullable unique `google_uid` and `avatar_url`, and makes `password_digest` nullable without erasing existing digests. There is no password-login UI.
- US-07 migration `20260928000001_add_removal_metadata_to_alumni.rb` adds indexed `deleted_at` and nullable indexed `deleted_by_user_id` (FK to users) to Jesse's `alumni` table. Explicit `active`/`removed` scopes replace the hard-delete path; there is no `default_scope`. Genuine physical destruction retains its existing dependent associations but is not exposed by this delete action.
- Google callbacks require a verified provider email and an active pre-existing account. Unknown identities do not create users; existing Google bindings cannot silently change.
- Permissions are enforced on direct controller requests, not just by hiding controls. Linked ISA members remain read-only. Account deactivation and role changes affect subsequent requests.
- The server assigns creator/updater audit users. Forms cannot reassign account ownership or creator IDs. Foreign nested child IDs are rejected.
- Nested saves are atomic. Invalid parent/contact/history data does not partially persist; submitted values remain available for correction.
- US-02 0.7 own-profile Edit is supplied by #11, not standalone #8. The own-record work also covers US-06 0.1/0.6/0.7; the rest of US-06/SCRUM-28 is **not claimed complete**.

## Verification and fixes

Final integrated local results:

- **95 model/integration tests, 804 assertions:** all passing.
- **5 Chromium system tests, 123 assertions:** all passing.
- **RuboCop:** 55 files, no offenses.
- **Brakeman:** zero errors and warnings.
- Required GitHub checks remain `lint`, `scan_js`, `scan_ruby`, `system-test`, `test`; inspect PR #12's latest head for the current remote results.
- Coverage percentage was not measured; SimpleCov was not configured.

Live browser smoke additionally proved remove/restore preserves the same ID, all profile fields, contacts, and history; verified remover/time display; and exercised both nonmanager roles against removed show/edit, Recently deleted, and direct Restore requests. The nonmanager direct Delete denial was also rechecked. Model/integration tests cover wrong-state requests and forged removal metadata.

Three concrete defects were addressed:

1. JSON 3 broke Rails 8.1 session decoding; constrained JSON to 2.x and verified authenticated sessions.
2. Nonnumeric dynamic history indices were dropped by Rails strong parameters; switched to numeric indices and retained a multi-row browser regression.
3. CI exposed a test navigating before sign-in completed; edit/delete scenarios now wait for the authenticated directory. No production behavior or timeouts were changed for that correction.

Google's external response was simulated for local/browser tests. Application sessions, permissions, forms, and PostgreSQL persistence were real. This does **not** prove actual Google Cloud configuration or deployed sign-in.

## Remaining setup and review items

1. Configure `GOOGLE_OAUTH_CLIENT_ID`, `GOOGLE_OAUTH_CLIENT_SECRET`, consent/test users, and authorized callback URLs. Local callback: `http://localhost:3000/auth/google_oauth2/callback`; deployment needs the real HTTPS host equivalent.
2. Provision real account emails and approved roles; link alumni students to the correct existing profiles. Placeholder seed emails cannot sign in through real Google.
3. Run target-environment migrations and real three-role OAuth/UAT. Do not run demo seeds in production. Rolling back the password-digest NOT NULL change requires addressing passwordless rows first.
4. Have Jesse review the `alumni` migration and coordinate remaining US-06 work with its owner. The new migration cannot recover rows physically destroyed by old code. Rolling it back discards removal markers, making retained records visible again.
5. Capture the native “Are you sure?” dialog manually for notebook evidence. Page screenshots exclude native browser chrome. Actual Google/deployment screenshots also await real configuration.

## Evidence and workspace state

- [Detailed handoff report](sprint-1-handoff-report.md): acceptance-to-test matrix, per-stage results, complete file inventory, commands, limitations, and setup requirements.
- `docs/evidence/`: **43 PNG screenshots**, including refreshed US-07 evidence and new 0.8–0.10 captures. They show the integrated stack and may include later-stage controls; they do not establish that those controls exist on an earlier standalone PR.
- The disposable port-3001 preview, forwarding container, and browser tab were stopped; the ignored mock-provider smoke server and temporary records were removed. The existing port-3000 application was not stopped.
- Isolated development/test databases and installed container dependencies remain available. User-supplied ZIP/PDF files were not staged or changed. No Jira/Teams updates or customer communications were made.
