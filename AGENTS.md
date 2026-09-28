# AGENTS.md — standing context for INTLSTUD_502 (CSCE 431 group project)

Read this before any task. HANDOFF_*.md files point here for durable facts. If anything here contradicts the repo, the repo wins for code facts (schema, model names, test framework) — note the difference in your report. For process rules (never merge, no attribution, PR per ticket) this file wins.

## Course
- CSCE 431 Software Engineering, Texas A&M University, Fall 2026. Semester-long group project graded via sprint rubric and a project notebook (evidence/decision record updated every sprint).
- Rubric dimensions: Compliance (feature matches acceptance criteria, deployed to customer Heroku), Correctness (100% test coverage via SimpleCov = full points), Integrity (auth/authorization working), Usability (forms show error messages), Maintainability (Rails conventions, DRY, SRP; PR review as evidence), Efficiency (burndown, equitable Jira split). Evidence rule: screenshot or link + one-sentence explanation.
- CI required: `.github/workflows/ci.yml` runs tests, RuboCop, SimpleCov on every push; tests must pass before merge; Brakeman expected in Sprint 1.
- Syllabus requires Chicago-style attribution of AI-generated code. **Gaston adds all of it himself before any PR merges.** Agents write no attribution headers, README entries, "References" sections, or comments describing what was AI-generated.

## Team and customer
- Team: INTL Student Org Development Team (INTLSTUD_502, "Team 4"). Frank Zhao — product owner. Jesse Ashen — scrum master. Nico Rodriguez. Gaston Schweitzer (GitHub `Gastonschw`).
- Customer: International Student Association (ISA), TAMU. Contact: Christa Paull, ISA Coordinator/Advisor, christapaull@tamu.edu, 979-458-8731. Sprint 1 review 9/23/26; retrospective 9/28/26.
- Entity ownership from the ERD: Gaston → `contact_methods`; Jesse → `alumni`; Frank → `users`; Nico → `alumni_positions`, `isa_positions`. Nico's schema PR #7 (merged 9/26) established the tables.

## Repositories, boards, submissions
- Group repo: see "How pushes and branches have been handled" below — the agent verifies the remote. Known names: `FrankZhao77/INTLSTUD_502` (seen in the 9/27 checkout) and `FA26-CSCE431-software-engineering/INTLSTUD-502` (course organization; may be inaccessible).
- Jira: https://tamu-team-tctc2iao.atlassian.net, project `SCRUM`. Stories US-01..US-08 = SCRUM-22..30 (US-01=22, US-02=24, US-03=25, US-04=26, US-05=27, US-07=29, US-08=30; US-06 likely 28, unverified). Sprint 1 task tickets SCRUM-46..49 are Gaston's.
- Group deliverables are PDFs uploaded to the group's MS Teams channel under `Sprint N / Documents`.

## Environment
- Docker container from image `paulinewade/csce431`, Rails 8 + PostgreSQL. All bundle/rails/test commands run inside the container: `docker exec -it <container-name> bash` (`docker ps` to find it).
- **Tests are Minitest** (`bin/rails test`, `bin/rails test:system`), per the 9/27 review of the Gemfile. Do not add RSpec.
- Secrets in a gitignored `.env` (committed `.env.example`); never in `config/environments/*.rb`.

## How pushes and branches have been handled so far (course + this project)
Course expectation (CSCE 431 CI/CD deck, Project Overview slide 19): three long-lived branches `main` ← `test` ← `dev`; feature branches off `dev`; every change goes through a pull request; GitHub Actions runs `.github/workflows/ci.yml` (tests, RuboCop, SimpleCov) on every push and PRs cannot merge unless it passes (branch protection); Heroku deploys the approved branch; `main`/`test` are the frozen baseline changed only via PR; commit small and often, merge daily, never force-push. Gaston's individual lab repo used exactly that (`feature/<name>` off `dev`, PR into `dev`, never merged by an agent).

What is actually true of the group repo has not been verified by Claude and may differ: a review on 9/27 found the local checkout pointing at `FrankZhao77/INTLSTUD_502` with **no remote `dev` branch**, while the organization repo `FA26-CSCE431-software-engineering/INTLSTUD-502` returned 404 to the agent's token. Nico's schema PR #7 was merged 9/26.

**So: the receiver decides how to fit its workspace, and reports the choice.** At the start of the run:
1. `git remote -v`, `git fetch --all --prune`, `git branch -r`, `git log --oneline --graph --decorate --all -n 40`.
2. Look at how PR #7 was done (`gh pr view 7` if `gh` is available, otherwise the merge commit): its branch name, base branch, and whether it was squash-merged. Match that.
3. Base branch = the branch PR #7 merged into (probably `main` if there is no `dev`). Use it as the base for every PR in this run. Do not create `dev`/`test` yourself; if the course workflow is missing, say so in the report and let Gaston raise it with the team.
4. Branch names stay `feature/SCRUM-<n>-<slug>` unless the repo's existing branches follow a different convention, in which case match theirs and say so.
5. Never merge, never force-push, never push directly to the base branch. Pull the base branch first so the merged schema is in the checkout.

## Merged schema (PR #7, 9/26 — verify against `db/schema.rb`, do not regenerate)
- `User`: `has_secure_password`; the OAuth migration makes `password_digest` nullable while preserving existing digests. String `role` values are `manager`, `alumni_student`, `isa_member`; `first_name` and `last_name` are required. `active` revokes access on sign-in and subsequent authenticated requests.
- `Alumnus` (table `alumni`): `first_name`, `last_name`, `graduation_year`, `user_id` (nullable, unique account link), `created_by_user_id`, `updated_by_user_id`. US-07 adds indexed `deleted_at` and nullable `deleted_by_user_id` (FK to users). Use explicit `active`/`removed` scopes, never `default_scope`.
- `contact_methods`: `contact_type` + `contact_value` per row (per omp's 9/27 review). A nested row with a type but blank value must be skipped/removed — `reject_if: :all_blank` is not enough. **Do not add `email`/`phone`/`name` columns to `alumni`.**
- `alumni_positions` (join, with required `start_year` and optional `end_year`) / `isa_positions` (Nico). A bare multi-select of position ids cannot create valid join rows; forms need per-row position + start year. Do not restructure them.

## Domain and terminology
- Roles: manager, alumni student, ISA member. Code/Jira/scope say `manager`; the customer says "officer" for the same role.
- Permissions: manager = browse/search/view + add/edit any/delete + manage roles; alumni student = browse/search/view + edit own linked record; ISA member = browse/search/view only, never sees Add/Edit/Delete.
- Displayed "name" = `first_name` + `last_name`. Blank optional fields display as "Not provided".
- US-07 (delete) is restorable (soft delete + manager restore) per UAT v3; no longer pending. US-08 (roles) is still pending customer confirmation. Removed profiles are not visible/editable by alumni students or ISA members. Managers can view and restore them, but must restore before editing.

## Sign-in decision (9/27/2026)
Google OAuth (instructor approval obtained 9/27) built **on the existing `User` model** — not a new Devise model. **Pre-registration only**: managers create user rows; there is no self-signup, no role request, no approval queue (omp's 9/27 "account approval plan" was reviewed and NOT adopted — it conflicts with backlog B3 and pending US-08). US-01's UAT v2 criteria 0.2/0.3 mention passwords and are being reworded in a UAT v3; see `HANDOFF_FOUNDATION.md`. Roles are assigned by pre-registration: a Google account signs in only if its email matches an existing `User` row.

## Conventions learned in labs
- No `html_safe` on flash/user content. Keep the Rails 8 layout. Rails 8 + Turbo: re-render failed forms with `status: :unprocessable_entity`; use `button_to` for destructive actions.