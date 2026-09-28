# ISA Alumni Directory

Rails 8.1 and PostgreSQL application for the International Student Association.

## Access and data model

Google sign-in is restricted to **pre-registered, active accounts**. There is no public signup, role request, approval queue, or alumni self-profile creation. Roles are assigned during trusted account provisioning: `manager`, `alumni_student`, and `isa_member`.

The first successful Google sign-in binds the account to Google's user ID. Later attempts with a different identity are refused. Disabling `User.active` revokes access on the next protected request, including existing sessions. Account names, roles, and existing password digests are not overwritten by Google.

Directory records use `Alumnus` (`alumni`), contacts use `ContactMethod`, and years of ISA service belong to `AlumniPosition`. The directory is ordered by last name, then first name. Missing optional information displays as "Not provided".

All three roles can search the directory by a full or partial name, regardless of case. Search matches the displayed first-name/last-name combination, preserves directory ordering, and treats `%` and `_` as literal characters. Clear restores the complete directory; unmatched queries display "No alumni found".

Managers can use **Add Alumni** to create directory records. First and last name are required; graduation year, contacts, and ISA history are optional. Each entered position requires a position and start year, with an optional end year. **Add position** and **Remove position** support repeated terms. Invalid submissions retain all entered values and save no partial record. Creator/updater IDs are assigned by the server; form submissions cannot assign an account owner or change audit IDs.

Managers can edit any directory record; alumni students can edit only the record already linked to their account. ISA members remain read-only, even if their account is linked to a record. Both edit-page and update requests enforce this rule. Editing preserves the record ID, account link, and creator; successful saves record the current updater. Clearing an existing contact deletes that contact, and removing a position deletes that history entry. Invalid edits save none of the changes.

Alumni students with a linked, active profile see **My profile** in the main navigation. It opens their own profile from anywhere in the directory. The shortcut is hidden when no profile is linked or the linked record has been removed, and returns after restoration.

On create/edit forms, Enter in name, contact, and year fields does not submit the form. Save deliberately by clicking **Save** or focusing it and pressing Enter. Enter still submits the directory search.

Manager deletion is **restorable**, per US-07/UAT v3. Delete asks "Are you sure?"; Cancel preserves the active record. Confirm marks the alumnus removed without destroying contacts, position history, or account links. Removed records disappear from the directory and search and are inaccessible to nonmanagers, including their linked owners. Managers can open **Recently deleted** to see who removed each record and when, inspect its retained details, and press **Restore** to return it to the directory and search. Restore clears removal metadata and records the current updater. Restore a removed record before editing it.

Run migration `20260928000001_add_removal_metadata_to_alumni.rb` before deploying this revision. It adds indexed `deleted_at` and nullable `deleted_by_user_id` (foreign key to users) to `alumni`; Jesse should review this table change. It cannot recover data physically destroyed by older code. Rolling back the migration discards removal markers, so previously removed records would no longer be hidden.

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
             email: "actual-google-email@example.com", role: "isa_member")
```

Use the approved role (`manager`, `alumni_student`, or `isa_member`); users cannot choose it through the app. Both name fields are required. Link an alumni-student account to the correct existing record through `Alumnus.user`; the database enforces one linked profile per account. Do not match people automatically by name.

The Google migration preserves existing password digests and makes the column nullable for accounts without a local password. There is no password sign-in screen. Restoring the old NOT NULL constraint requires addressing passwordless rows first.

## Demo data

`bin/rails db:seed` creates three development/test users, three alumni, contact details, and position history. It is idempotent and refuses production execution. Set `SEED_MANAGER_EMAIL`, `SEED_ALUMNI_EMAIL`, and `SEED_MEMBER_EMAIL` before seeding to use actual Google accounts. Placeholder `example.com` emails are not usable Google sign-ins. Use trusted provisioning instead of demo seeds for production.

## Verification

```sh
bin/rails test
bin/rails test:system
bin/rubocop
bin/brakeman --no-pager
```

System tests need Chrome/Chromium. If autodetection cannot find it, set `CHROME_BIN`; sandbox-restricted containers may also need `CHROME_NO_SANDBOX=1`. These options affect tests only.

Tests simulate the Google provider response using OmniAuth test mode; application sessions, authorization, and PostgreSQL persistence remain real. Passing these tests does not validate a deployed Google OAuth client: verify real Google sign-in separately after credentials and callback URLs are configured. Browser coverage checks sign-out followed by Back, not just HTTP cache headers.

Rails 8.1 session decoding uses the positional-options JSON API. The Gemfile constrains JSON to 2.x because JSON 3 breaks reading signed/encrypted session cookies.
