# Sprint 3 UAT v4 — complete checklist

Source: the supplied `INTLSTUD-502_Sprint3_User_Acceptance_Test_Form_v4.xlsx`. **151 official acceptance criteria**, with their exact wording, grouped below in workbook order. Five backlog exclusions follow separately. The original workbook is unchanged and is not bundled with this checklist.

## How to use this

- Record the target site/environment, deployed revision, date, tester and test account role before the session.
- Use controlled test accounts/data. Keep another active manager available before testing role changes/removal. Never destroy customer data or reset a production database.
- Check a criterion only after it passes in the target environment. For failure, add **FAIL**, actual behavior, reproduction steps and screenshot/link. For an unavailable prerequisite, write **BLOCKED** and why. Keep unchecked until resolved.
- Each accepted criterion needs a screenshot or link plus a one-sentence explanation. Do not check off customer training, costs, ownership, actual email receipt or rollback from local tests.
- **Local checked** means existing implementation/test/browser evidence is recorded, not customer or production acceptance. All checkboxes intentionally start unchecked.
- Published implementation and CI: [feature PRs targeting test](https://github.com/FrankZhao77/INTLSTUD_502/pulls?q=is%3Apr+is%3Aopen+base%3Atest); [navigation #92](https://github.com/FrankZhao77/INTLSTUD_502/pull/92); [draft promotion #93](https://github.com/FrankZhao77/INTLSTUD_502/pull/93). Local browser/regression artifacts remain under `tmp/evidence/sprint3/` in the working checkout; they are not deployed-site acceptance evidence or repository-hosted attachments.

## Prerequisites

- Two approved active managers; an ordinary member linked to a profile; an approved member without a profile; a new Google requester; pending/rejected/deactivated users; and a removed linked record.
- Controlled records with optional fields blank, contacts shared and hidden, repeated/free-text positions, optional/end-only years, and possible name/email duplicates for Link / Keep separate.
- Real Google sign-in configured for the target. Approval-email sender and inbox access for actual delivery checks. ISA operator/customer available for training, costs, ownership, office sign-in and rollback evidence.
- No access to a requested account/service is assumed. Ask the authorized owner to perform the relevant manual check if needed.

## Still awaiting customer clarification

- **US-08 0.7:** Implemented as written. Earlier customer rejection has no stated reason. Actual local denial: This account has been deactivated. Contact ISA to be let back in. Direct request-form URL redirects to /login, with no request form.
- **US-15 0.9:** Name OR email match is the team interpretation in v2/v3; flag+Link/Keep separate is confirmed. Do not label the matching basis customer-confirmed.
- **US-16 0.4:** Title-only saving follows the customer request; showing an end year alone is the team interpretation pending confirmation.

The manager-removal policy is **resolved** by v4 US-07 0.11–0.12 and US-24 0.4: another manager must remove your record; the last manager remains protected.

## Manual evidence queue

- **US-09 0.1 — Manual — evidence pending:** Independent customer use without the development team has not been observed.
- **US-10 0.1 — Manual — evidence pending:** Customer demonstrates training another person without development-team help.
- **US-10 0.2 — Manual — evidence pending:** After one walkthrough, customer teaches sign-in, requests, search and own-profile editing.
- **US-11 0.1 — Manual — evidence pending:** Owner deploys the final release to the ISA-owned app and verifies the unchanged site address.
- **US-11 0.2 — Manual — evidence pending:** Customer acknowledges Heroku subscription and add-on costs.
- **US-11 0.3 — Manual — evidence pending:** Verify ISA ownership of Translate, spending controls and customer knowledge of costs/usage.
- **US-11 0.4 — Manual — evidence pending:** Customer signs in from the ISA office.
- **US-11 0.5 — Manual — evidence pending:** Owner records pre/post-release data and account preservation against a verified restorable backup.
- **US-12 0.1 — Manual — evidence pending:** Independent operator setup and maintenance walkthrough has not been observed.
- **US-12 0.4 — Manual — evidence pending:** Recipient performs restore-a-previous-version walkthrough; written commands alone are insufficient.
- **US-13 0.1 — Manual — evidence pending:** Customer demonstrates administration training without development-team help.
- **US-13 0.2 — Manual — evidence pending:** Confirm durable delivery and recipient access to guides and site address.
- **US-13 0.3 — Manual — evidence pending:** Confirm post-course owner, problem-reporting channel and known-issues location with ISA.
- **US-23 0.1 — Manual — evidence pending:** Receive the actual approval message in the requested Google inbox; test deliveries are not receipt.
- **US-23 0.2 — Manual — evidence pending:** Inspect the received message site link and same-account instruction.
- **US-21 0.2 — Manual — evidence pending:** CSV content/download tests pass locally; opening the resulting file in Microsoft Excel has not been exercised.
- **US-25 0.1 — Manual — evidence pending:** Logo/link rendering is evidenced; provenance that this asset was supplied/approved by the customer remains pending.

## All official acceptance criteria

### US-01 — I want to sign in with my Google account and receive the permissions assigned to my role

Role: Registered user (manager or member).

- [ ] **US-01 0.1** — Given a manager has registered my email with a role, when I sign in with that Google account, then I am taken to the directory and see my name and role at the top of the page.
  - Evidence status: **Local checked**.
- [ ] **US-01 0.2** — If I cancel or the Google sign-in fails, then I see an error message and am not signed in.
  - Evidence status: **Local checked**.
- [ ] **US-01 0.3** — If I sign in with a Google account whose email has not been registered, then I see a page explaining that I need to request access (see US-14) and I am not signed in.
  - Evidence status: **Local checked**.
- [ ] **US-01 0.4** — If I am signed out and paste a direct link to an alumni record, then I am sent to the sign-in page instead of seeing the record.
  - Evidence status: **Local checked**.
- [ ] **US-01 0.5** — A Sign Out button is available on every page.
  - Evidence status: **Local checked**.
- [ ] **US-01 0.6** — After I sign out, pressing the browser's Back button does not show the directory.
  - Evidence status: **Local checked**.

### US-02 — I want to browse the alumni directory and view individual records

Role: Registered user (manager or member).

- [ ] **US-02 0.1** — Given I am signed in, when I open the directory, then I see every saved alumnus with their name and graduation year.
  - Evidence status: **Local checked**.
- [ ] **US-02 0.2** — Alumni are listed in alphabetical order by name.
  - Evidence status: **Local checked**.
- [ ] **US-02 0.3** — Clicking a name opens that person's full record showing name, email, phone number, graduation year, country, current profession, and ISA positions held.
  - Evidence status: **Local checked**.
- [ ] **US-02 0.4** — Any information that was left blank is shown as "Not provided" rather than as an empty space.
  - Evidence status: **Local checked**.
- [ ] **US-02 0.5** — If I open a link to a record that no longer exists, then I see "Record not found" with a link back to the directory.
  - Evidence status: **Local checked**.
- [ ] **US-02 0.6** — Given I am signed in as a member, then I do not see Add or Delete buttons anywhere in the directory.
  - Evidence status: **Local checked**.
- [ ] **US-02 0.7** — Given I am signed in as a member, then I see an Edit button only on my own record.
  - Evidence status: **Local checked**.

### US-03 — I want to search alumni by name

Role: Registered user (manager or member).

- [ ] **US-03 0.1** — Given I type a full name in the search box, then that person appears in the results.
  - Evidence status: **Local checked**.
- [ ] **US-03 0.2** — Typing part of a name shows everyone whose name contains those letters.
  - Evidence status: **Local checked**.
- [ ] **US-03 0.3** — Search works the same whether I type uppercase or lowercase letters.
  - Evidence status: **Local checked**.
- [ ] **US-03 0.4** — Clearing the search box brings back the full directory.
  - Evidence status: **Local checked**.
- [ ] **US-03 0.5** — If nothing matches, then I see "No alumni found" instead of an empty table.
  - Evidence status: **Local checked**.

### US-20 — I want to sort and filter the directory by graduation year, country, and position

Role: Registered user (manager or member).

- [ ] **US-20 0.1** — Clicking the Name, Graduation year, or Country column heading sorts the directory by that column; clicking it again reverses the order.
  - Evidence status: **Local checked**.
- [ ] **US-20 0.2** — Choosing a graduation year shows only alumni who graduated that year.
  - Evidence status: **Local checked**.
- [ ] **US-20 0.3** — Typing a country shows only alumni from that country; it matches whether I type uppercase or lowercase letters.
  - Evidence status: **Local checked**.
- [ ] **US-20 0.4** — Typing a position (for example "President") shows only alumni who held a position containing those letters.
  - Evidence status: **Local checked**.
- [ ] **US-20 0.5** — Filters and the name search work together: the results match everything I have entered.
  - Evidence status: **Local checked**.
- [ ] **US-20 0.6** — A Clear button removes all filters and brings back the full directory.
  - Evidence status: **Local checked**.
- [ ] **US-20 0.7** — If nothing matches, then I see "No alumni found" instead of an empty table.
  - Evidence status: **Local checked**.

### US-17 — I want to view the site in my own language

Role: Registered user (manager or member).

- [ ] **US-17 0.1** — A language selector is available on every page, offering the languages Google Translate supports.
  - Evidence status: **Local checked**.
- [ ] **US-17 0.2** — Choosing a language translates the page's menus, buttons, labels, messages, and instructions into that language.
  - Evidence status: **Local checked**.
- [ ] **US-17 0.3** — My chosen language stays in effect as I move between pages, after I refresh the page, and after I sign out and sign in again.
  - Evidence status: **Local checked**.
- [ ] **US-17 0.4** — Alumni names, email addresses, and phone numbers are shown exactly as entered and are not translated.
  - Evidence status: **Local checked**.
- [ ] **US-17 0.5** — Error messages and confirmations appear in the chosen language.
  - Evidence status: **Local checked**.
- [ ] **US-17 0.6** — Selecting English returns the site to its original text.
  - Evidence status: **Local checked**.

### US-25 — I want the site to carry ISA branding and consistent wording

Role: Registered user (manager or member).

- [ ] **US-25 0.1** — The ISA logo supplied by the customer is shown at the top left of every page and clicking it opens the directory.
  - Evidence status: **Manual — evidence pending**.
- [ ] **US-25 0.2** — The word "Directory" is capitalized consistently in the menu and page headings.
  - Evidence status: **Local checked**.
- [ ] **US-25 0.3** — The maroon and cream color scheme reviewed with the customer on 10/15/26 is used consistently on every page.
  - Evidence status: **Local checked**.

### US-14 — I want to request access after signing in with my Google account

Role: New user (current or former ISA member).

- [ ] **US-14 0.1** — Given my email is not yet registered, when I sign in with Google, then I see a page explaining that I need to request access, with a Request Access button.
  - Evidence status: **Local checked**.
- [ ] **US-14 0.2** — The request form asks for my graduation year (or expected graduation year if I am a current member), country, current profession, phone number, and the ISA positions I held with their years; my name and email are pre-filled from my Google account and the name can be corrected. Only the graduation year is required.
  - Evidence status: **Local checked**.
- [ ] **US-14 0.3** — When I submit the request, I see a confirmation that it was sent and that I will be able to sign in once a manager approves it.
  - Evidence status: **Local checked**.
- [ ] **US-14 0.4** — If I sign in again before approval, I see my request status ("waiting for approval") rather than the request form.
  - Evidence status: **Local checked**.
- [ ] **US-14 0.5** — While my request is waiting, I cannot open the directory, search, or any alumni record, including by pasting a direct link.
  - Evidence status: **Local checked**.
- [ ] **US-14 0.6** — If I leave the name blank and press Submit, then I see a message saying the name is required and my request is not sent.
  - Evidence status: **Local checked**.
- [ ] **US-14 0.7** — If my request was rejected, when I sign in I see a message saying access was not granted and who to contact.
  - Evidence status: **Local checked**.
- [ ] **US-14 0.8** — A "Request access" link is on the sign-in page, so ISA can send former students one link to join.
  - Evidence status: **Local checked**.
- [ ] **US-14 0.9** — Everything I enter in the request becomes my directory profile when a manager approves me, so I do not have to type it again (see US-15 and US-18).
  - Evidence status: **Local checked**.

### US-23 — I want to receive an email when my access request is approved

Role: New user (current or former ISA member).

- [ ] **US-23 0.1** — When a manager approves my request, I receive an email at my Google address telling me my access was approved.
  - Evidence status: **Manual — evidence pending**.
- [ ] **US-23 0.2** — The email contains a link to the site and tells me to sign in with the same Google account I used to request access.
  - Evidence status: **Manual — evidence pending**.
- [ ] **US-23 0.3** — If the email cannot be delivered, my approval still takes effect and I can sign in.
  - Evidence status: **Local checked**.

### US-18 — I want to create my own profile after my access is approved

Role: Member.

- [ ] **US-18 0.1** — Given my request was approved and no record exists for me, when I sign in, then I see a "Create my profile" link.
  - Evidence status: **Local checked**.
- [ ] **US-18 0.2** — The profile form has my name pre-filled from my Google account and asks for my phone number, graduation year, country, current profession, and ISA positions held.
  - Evidence status: **Local checked**.
- [ ] **US-18 0.3** — After I press Save, I see a confirmation and my record appears in the directory.
  - Evidence status: **Local checked**.
- [ ] **US-18 0.4** — Once my profile exists, the "Create my profile" link is replaced by a "My profile" link; I can only ever have one profile.
  - Evidence status: **Local checked**.
- [ ] **US-18 0.5** — I cannot create or edit a profile for anyone else.
  - Evidence status: **Local checked**.
- [ ] **US-18 0.6** — If a manager entered my record before I joined, a manager can link that record to my account, and I then see it as "My profile".
  - Evidence status: **Local checked**.
- [ ] **US-18 0.7** — My name may be a single word; the profile form accepts it.
  - Evidence status: **Local checked**.

### US-06 — I want to update my own profile

Role: Member.

- [ ] **US-06 0.1** — Given I am signed in as a member, when I open my own record, then I see an Edit button.
  - Evidence status: **Local checked**.
- [ ] **US-06 0.2** — I can change my email, phone number, graduation year, country, current profession, and ISA positions held.
  - Evidence status: **Local checked**.
- [ ] **US-06 0.3** — After saving, my updated information shows on my record page.
  - Evidence status: **Local checked**.
- [ ] **US-06 0.4** — After saving, my updated information shows in the directory.
  - Evidence status: **Local checked**.
- [ ] **US-06 0.5** — If I type an invalid email address and press Save, then I see an error and my changes are not saved.
  - Evidence status: **Local checked**.
- [ ] **US-06 0.6** — When I view another alumnus's record, I do not see an Edit button.
  - Evidence status: **Local checked**.
- [ ] **US-06 0.7** — If I paste a link to another alumnus's Edit page, then I see a "Not permitted" message.
  - Evidence status: **Local checked**.

### US-22 — I want to choose whether my contact information is shared with other members

Role: Member.

- [ ] **US-22 0.1** — A "Share my contact information with other members" option is available when I create or edit my profile.
  - Evidence status: **Local checked**.
- [ ] **US-22 0.2** — The option is on when my profile is created; I can turn it off or on at any time and the change takes effect as soon as I save.
  - Evidence status: **Local checked**.
- [ ] **US-22 0.3** — When the option is off, other members see my name, graduation year, country, profession, and positions, but my email and phone number are shown as "Not shared".
  - Evidence status: **Local checked**.
- [ ] **US-22 0.4** — When the option is off, managers and I still see my email and phone number.
  - Evidence status: **Local checked**.
- [ ] **US-22 0.5** — My choice is shown on my own record page so I can confirm what others see.
  - Evidence status: **Local checked**.

### US-15 — I want to review access requests and approve or reject them

Role: Manager.

- [ ] **US-15 0.1** — Given I am signed in as a manager, then I see a "Pending requests" link on the directory page with the number of requests waiting.
  - Evidence status: **Local checked**.
- [ ] **US-15 0.2** — The pending list shows one summary row per request (name, Google email, graduation year, date requested); I can expand a row to see everything the person submitted — country, profession, phone number, and positions held — before I decide.
  - Evidence status: **Local checked**.
- [ ] **US-15 0.3** — When I approve a request, the person becomes a member and can sign in to the directory with that Google account.
  - Evidence status: **Local checked**.
- [ ] **US-15 0.4** — When I reject a request, the person cannot use the directory and sees the rejection message the next time they sign in.
  - Evidence status: **Local checked**.
- [ ] **US-15 0.5** — Each request can be decided only once; after a decision, the Approve and Reject buttons are no longer shown for it.
  - Evidence status: **Local checked**.
- [ ] **US-15 0.6** — I cannot approve or reject my own request.
  - Evidence status: **Local checked**.
- [ ] **US-15 0.7** — If a member opens the pending list or tries to approve a request, then they see a "Not permitted" message.
  - Evidence status: **Local checked**.
- [ ] **US-15 0.8** — When I approve a request, a directory record linked to that person is created from everything they submitted, so they can complete or correct it themselves (see US-18).
  - Evidence status: **Local checked**.
- [ ] **US-15 0.9** — If the directory already holds a record that may be the same person (same name, or same email, as the requester — for example one a manager entered earlier), the pending request is flagged "this may be the same person as [name]" and I choose Link or Keep separate before approving; Link attaches the request to that record so no duplicate is created.
  - Evidence status: **Local checked; customer clarification pending**.

### US-08 — I want to assign and change user roles and deactivate accounts

Role: Manager.

- [ ] **US-08 0.1** — Given I am signed in as a manager, when I open the user list, then I see every registered user with their email, role, and status.
  - Evidence status: **Local checked**.
- [ ] **US-08 0.2** — When I change a user's role between manager and member and press Save, then I see a confirmation message.
  - Evidence status: **Local checked**.
- [ ] **US-08 0.3** — The next time that user signs in, they receive the permissions of their new role.
  - Evidence status: **Local checked**.
- [ ] **US-08 0.4** — If I try to change the last remaining manager to a member, then I see an error and the change is not saved.
  - Evidence status: **Local checked**.
- [ ] **US-08 0.5** — I can deactivate a user; a deactivated user cannot sign in and sees a message explaining who to contact.
  - Evidence status: **Local checked**.
- [ ] **US-08 0.6** — I can reactivate a deactivated user, after which they can sign in again with their previous role.
  - Evidence status: **Local checked**.
- [ ] **US-08 0.7** — A deactivated user cannot submit a new access request; they must contact ISA, and a manager reactivates them.
  - Evidence status: **Local checked; customer clarification pending**.
- [ ] **US-08 0.8** — If a member tries to open the user list, then they see a "Not permitted" message.
  - Evidence status: **Local checked**.

### US-04 — I want to create alumni records

Role: Manager.

- [ ] **US-04 0.1** — Given I am signed in as a manager, then I see an "Add Alumni" button on the directory page.
  - Evidence status: **Local checked**.
- [ ] **US-04 0.2** — When I fill in a name and the other alumni information and press Save, then I see a confirmation message.
  - Evidence status: **Local checked**.
- [ ] **US-04 0.3** — After saving, the new alumnus appears in the directory.
  - Evidence status: **Local checked**.
- [ ] **US-04 0.4** — I can save a record with only a name when I don't know the other information yet.
  - Evidence status: **Local checked**.
- [ ] **US-04 0.5** — If I leave the name blank and press Save, then the record is not created and I see a message saying the name is required.
  - Evidence status: **Local checked**.
- [ ] **US-04 0.6** — If I type an invalid email address (e.g., "john@") and press Save, then I see an error and the record is not created.
  - Evidence status: **Local checked**.
- [ ] **US-04 0.7** — When a save fails, everything I already typed stays in the form so I don't have to re-enter it.
  - Evidence status: **Local checked**.
- [ ] **US-04 0.8** — If a member tries to open the Add page, then they see a "Not permitted" message.
  - Evidence status: **Local checked**.
- [ ] **US-04 0.9** — A name may be a single word (for example "Madonna"); it is accepted wherever a name is entered.
  - Evidence status: **Local checked**.

### US-05 — I want to edit any alumni record

Role: Manager.

- [ ] **US-05 0.1** — Given I am signed in as a manager, then I see an Edit button on every alumni record.
  - Evidence status: **Local checked**.
- [ ] **US-05 0.2** — When I press Edit, the form opens already filled in with the current information.
  - Evidence status: **Local checked**.
- [ ] **US-05 0.3** — I can change the name, email, phone number, graduation year, country, current profession, and ISA positions held.
  - Evidence status: **Local checked**.
- [ ] **US-05 0.4** — After saving, the same record is updated and no duplicate person appears in the directory.
  - Evidence status: **Local checked**.
- [ ] **US-05 0.5** — After saving, the new information shows on the record page.
  - Evidence status: **Local checked**.
- [ ] **US-05 0.6** — After saving, the new information shows in the directory.
  - Evidence status: **Local checked**.
- [ ] **US-05 0.7** — If I clear the name and press Save, then I see an error and the record keeps its previous name.
  - Evidence status: **Local checked**.
- [ ] **US-05 0.8** — If a member editing someone else's record opens an Edit page, then they see a "Not permitted" message.
  - Evidence status: **Local checked**.

### US-16 — I want to record the ISA positions a person held and the years they held them

Role: Manager or member editing a record.

- [ ] **US-16 0.1** — When adding or editing a record, the "Positions held" section lets me type the position title (for example "President" or "Treasurer"); there is no fixed list, because titles change from year to year.
  - Evidence status: **Local checked**.
- [ ] **US-16 0.2** — I can add several positions to one record; the start year and end year are both optional.
  - Evidence status: **Local checked**.
- [ ] **US-16 0.3** — A position with a start year and no end year is shown as "to present"; a position with no years is shown with its title only.
  - Evidence status: **Local checked**.
- [ ] **US-16 0.4** — I can save a position with only its title; if I enter an end year without a start year, the end year is shown on its own.
  - Evidence status: **Local checked; customer clarification pending**.
- [ ] **US-16 0.5** — If I enter an end year earlier than the start year and press Save, then I see an error and the record is not saved.
  - Evidence status: **Local checked**.
- [ ] **US-16 0.6** — I can remove a position from a record, and it no longer appears after saving.
  - Evidence status: **Local checked**.
- [ ] **US-16 0.7** — Positions held are displayed on the record page in order of start year, most recent first; positions without a year are listed last.
  - Evidence status: **Local checked**.
- [ ] **US-16 0.8** — A manager can correct the title of any position, for example to fix a misspelling.
  - Evidence status: **Local checked**.
- [ ] **US-16 0.9** — The same position title may be recorded more than once on one record, including with the same start year (for example two separate terms); the save is not refused.
  - Evidence status: **Local checked**.

### US-19 — I want to record an alumnus's country of origin

Role: Manager or member editing a record.

- [ ] **US-19 0.1** — A Country field is available when adding or editing a record; I can type any country name (there is no fixed list).
  - Evidence status: **Local checked**.
- [ ] **US-19 0.2** — The country is shown on the record page and in the directory list.
  - Evidence status: **Local checked**.
- [ ] **US-19 0.3** — If the country is left blank, it is shown as "Not provided".
  - Evidence status: **Local checked**.

### US-26 — I want an optional current profession / employer field

Role: Manager or member editing a record.

- [ ] **US-26 0.1** — A "Current profession / employer" field is available when adding or editing a record and can be left blank.
  - Evidence status: **Local checked**.
- [ ] **US-26 0.2** — The profession is shown on the record page; when blank it is shown as "Not provided".
  - Evidence status: **Local checked**.
- [ ] **US-26 0.3** — The profession is included in the directory export (see US-21).
  - Evidence status: **Local checked**.

### US-07 — I want to remove incorrect or duplicate alumni records and restore records removed by mistake

Role: Manager.

- [ ] **US-07 0.1** — Given I am signed in as a manager, then I see a Delete button on every alumni record.
  - Evidence status: **Local checked**.
- [ ] **US-07 0.2** — When I press Delete, I am asked "Are you sure?" before anything is deleted.
  - Evidence status: **Local checked**.
- [ ] **US-07 0.3** — If I press Cancel, then the record is not deleted.
  - Evidence status: **Local checked**.
- [ ] **US-07 0.4** — If I confirm, then the record disappears from the directory.
  - Evidence status: **Local checked**.
- [ ] **US-07 0.5** — After I confirm, the record no longer appears in search results.
  - Evidence status: **Local checked**.
- [ ] **US-07 0.6** — A deleted record stays deleted after I refresh the page.
  - Evidence status: **Local checked**.
- [ ] **US-07 0.7** — If a member tries to delete a record, then they see a "Not permitted" message.
  - Evidence status: **Local checked**.
- [ ] **US-07 0.8** — Given I am signed in as a manager, then I can open a "Recently deleted" list showing removed records.
  - Evidence status: **Local checked**.
- [ ] **US-07 0.9** — When I press Restore on a removed record, it reappears in the directory and in search results.
  - Evidence status: **Local checked**.
- [ ] **US-07 0.10** — If a member opens the "Recently deleted" list or tries to restore a record, then they see a "Not permitted" message.
  - Evidence status: **Local checked**.
- [ ] **US-07 0.11** — I cannot remove the record linked to my own account; I see a message saying another manager must do it, and the record is unchanged.
  - Evidence status: **Local checked**.
- [ ] **US-07 0.12** — I cannot remove the record linked to the last remaining manager; I see an error and the record is unchanged (same rule as US-08 0.4).
  - Evidence status: **Local checked**.

### US-24 — I want removing an alumni record to also remove that person's access to the directory

Role: Manager.

- [ ] **US-24 0.1** — When I remove an alumni record that is linked to a member account, that person can no longer sign in and sees the deactivated message.
  - Evidence status: **Local checked**.
- [ ] **US-24 0.2** — When I restore the record, that person can sign in again.
  - Evidence status: **Local checked**.
- [ ] **US-24 0.3** — A person whose record was removed cannot submit a new access request; they must contact ISA, and a manager restores or reactivates them.
  - Evidence status: **Local checked**.
- [ ] **US-24 0.4** — A manager's own record, and the last remaining manager's record, cannot be removed (see US-07 0.11–0.12), so removing a record never locks ISA out of the directory.
  - Evidence status: **Local checked**.

### US-21 — I want to export the directory to a spreadsheet

Role: Manager.

- [ ] **US-21 0.1** — Given I am signed in as a manager, then I see an Export button on the directory page.
  - Evidence status: **Local checked**.
- [ ] **US-21 0.2** — Pressing Export downloads a file that opens in Excel, with one row per alumnus and columns for name, email, phone number, graduation year, country, current profession, and positions held.
  - Evidence status: **Manual — evidence pending**.
- [ ] **US-21 0.3** — The export includes everyone currently in the directory, including people who chose not to share their contact information with other members; removed records are not included.
  - Evidence status: **Local checked**.
- [ ] **US-21 0.4** — If the directory is filtered when I press Export, only the alumni shown are exported.
  - Evidence status: **Local checked**.
- [ ] **US-21 0.5** — If a member tries to export, then they see a "Not permitted" message.
  - Evidence status: **Local checked**.

### US-09 — Documentation / online help is sufficient

Role: User.

- [ ] **US-09 0.1** — Use the application independently without the help of the dev team.
  - Evidence status: **Manual — evidence pending**.
- [ ] **US-09 0.2** — The in-app user guide explains how to sign in, request access, search, sort and filter the directory, create and update my own profile, choose whether to share my contact information, and change the language.
  - Evidence status: **Local checked**.

### US-10 — Training provided is sufficient

Role: User.

- [ ] **US-10 0.1** — Can train others without help of the dev team.
  - Evidence status: **Manual — evidence pending**.
- [ ] **US-10 0.2** — After one walkthrough, I can show another member how to sign in, request access, search the directory, and update their own profile.
  - Evidence status: **Manual — evidence pending**.

### US-11 — I want the system installed in my Heroku account

Role: Manager.

- [ ] **US-11 0.1** — The final release is deployed to the ISA-owned Heroku app and the site address has not changed.
  - Evidence status: **Manual — evidence pending**.
- [ ] **US-11 0.2** — I am aware of the cost of the Heroku subscription and any add-ons.
  - Evidence status: **Manual — evidence pending**.
- [ ] **US-11 0.3** — The Google Translate service is set up under an ISA-owned account with a spending limit, and I know what it costs and how to check usage.
  - Evidence status: **Manual — evidence pending**.
- [ ] **US-11 0.4** — I can sign in to the live site from the ISA office.
  - Evidence status: **Manual — evidence pending**.
- [ ] **US-11 0.5** — Existing records and user accounts are unchanged by the release.
  - Evidence status: **Manual — evidence pending**.

### US-12 — Documentation / online help is sufficient

Role: Manager.

- [ ] **US-12 0.1** — Set up and maintain the app without the help of the dev team.
  - Evidence status: **Manual — evidence pending**.
- [ ] **US-12 0.2** — The administrator guide explains what managers and members can do, and how to approve or reject access requests, change roles, and deactivate or reactivate users.
  - Evidence status: **Local checked**.
- [ ] **US-12 0.3** — The administrator guide covers adding, searching, editing, removing, and restoring alumni records, entering positions held, and exporting the directory, with screenshots.
  - Evidence status: **Local checked**.
- [ ] **US-12 0.4** — The administrator guide explains how to restore a previous version of the site if a change causes a problem.
  - Evidence status: **Manual — evidence pending**.

### US-13 — Training and support provided are sufficient

Role: Manager.

- [ ] **US-13 0.1** — Can train others without help of the dev team.
  - Evidence status: **Manual — evidence pending**.
- [ ] **US-13 0.2** — I know where the user guide, the administrator guide, and the site address are kept for next year's managers.
  - Evidence status: **Manual — evidence pending**.
- [ ] **US-13 0.3** — I know who is responsible for the site after the course ends, how to report a problem, and where the list of known issues is kept.
  - Evidence status: **Manual — evidence pending**.

## Additional requested navigation check — not numbered in v4

- [ ] Directory is highlighted on the directory, filtered results and another person's record.
- [ ] My profile is highlighted after its redirect, while viewing/editing your own profile, after refresh and after a rejected save.
- [ ] Create my profile is highlighted before a profile exists; after successful creation, My profile remains selected.
- [ ] Users is highlighted in manager account administration; Help is highlighted on the Help page, including signed-out Help.
- [ ] Only one navigation destination is selected. Sign Out is an action, not a selected destination; the login page has no selected content destination.
- [ ] Selection has a visible high-contrast background and an accessible `aria-current="page"` marker. It remains usable on narrow/mobile screens and while using the keyboard.

## Backlog exclusions — do not treat these as missing Sprint 3 acceptance

- **B1 0.1** — A message box on the record page sends an email to that alumnus from an ISA address. (Discussed at the Sprint 2 review on 10/15/26; customer: "explore it, not required". Stretch goal: built only if time remains after the Sprint 3 stories.)
- **B2 0.1** — Not planned. Customer decision 10/15/26: a deactivated or removed person contacts ISA and a manager reactivates them (US-08 0.7, US-24 0.3).
- **B3 0.1** — Not planned. Customer decision 10/15/26: position titles are typed freely because they change from year to year; managers correct misspellings (US-16).
- **B4 0.1** — Not planned. Customer decision 10/15/26: country is typed freely; managers check it when approving requests (US-19).
- **B5 0.1** — Not planned. Customer decision 10/15/26: current and former members have the same rights, so the directory has two roles, manager and member (US-08).
