# Sprint 3 UAT — authoritative checklist

Source: **`THIS ONE!!!!!!!.xlsx`**, the user-designated authoritative workbook. The **144 exact acceptance criteria** below are taken in workbook order from its `ALL` sheet: column A identifies the story, decimal column B identifies each criterion, and column C supplies its unchanged wording. Extraction source: root `tmp/evidence/sprint3/this-one-workbook.json` (local evidence, not a bundled attachment). The workbook itself is unchanged.

This replaces `UAT_V4_CHECKLIST.md`. The earlier **151-row v4 checklist is historical, not current compliance**; its optional-start-year contract is superseded. No acceptance or external-service completion is inferred from the earlier checklist.

## How to use this

- Record target site/environment, deployed revision, date, tester and account role before the session.
- Use controlled accounts/data and keep another active manager available. Never destroy customer data or reset a production database.
- Check a criterion only after it passes in the target environment, with a screenshot/link and a one-sentence explanation. Record **FAIL** with actual behavior and reproduction steps, or **BLOCKED** with the missing prerequisite; leave the box unchecked.
- All criteria start unchecked. This transcription does not claim that tests were run, the release was deployed, or customer acceptance was obtained. Existing local regression/browser artifacts under `tmp/evidence/sprint3/` are not deployed-site acceptance evidence or repository-hosted attachments.
- Do not treat local tests or written instructions as customer training, service ownership, costs acknowledgment, actual inbox receipt, office sign-in, independent use, or a demonstrated rollback. An authorized operator/customer must provide that evidence; access is not assumed.

## Current year contract and additional safety policy

- Position history is optional; each NEW or EDITED position requires its free-text title and real start year. A missing start year reports **is required**. The end year remains optional; a start-only term displays **to present**. This applies to manager create/edit, member own-profile forms and access requests. All-empty added rows are ignored; removal and repeated dated terms remain supported.
- Existing yearless alumni history remains readable/exportable and does not block unrelated profile edits. Editing such a term requires its real start year; never invent dates.
- Existing stored request submissions with legacy yearless positions may still approve/reject without invented years or lost data. Only transfer of an unchanged stored submission uses the internal Rails validation context `:stored_submission`; new or changed request terms validate strictly.
- Additional manager-lockout safeguards remain policy even where they go beyond workbook wording: managers cannot remove their own linked record or the last manager able to sign in. The last approved active manager cannot be demoted or deactivated. Do not remove these protections to satisfy a broad reading of “every record”.
- Deletion stays restorable: confirmation/cancellation, retained contacts/history/account links, manager-only Recently deleted and Restore, and removed-owner access restrictions remain in effect.

## Prerequisites and unresolved evidence

Use two approved active managers; a linked member; an approved member without a profile; a new Google requester; pending/rejected/deactivated accounts; and a removed linked record. Prepare blank optional fields, contacts shared/hidden, repeated/free-text dated positions, unchanged legacy yearless history and submissions, and possible name/email duplicates for Link / Keep separate.

Real Google sign-in, configured approval mail and controlled inboxes are required for external checks. Customer/operator evidence remains necessary for independent use/training, deployment and unchanged site address, subscription/add-on costs, ISA ownership and spending controls for Translate, office sign-in, release data preservation, independent setup/maintenance, durable guide delivery and post-course support responsibility. US-12 0.4 requires the guide's rollback explanation; a recipient-operated recovery drill is separate evidence, not an additional acceptance criterion. Prior closeout evidence includes actual Excel opening, customer-source logo provenance and user-reported email receipt; preserve those scopes rather than inventing customer signoff.

The 11/02 team decisions resolved deactivated-user request denial and normalized-name OR email matching. The user subsequently made this workbook authoritative for required start years and explicitly retained additional manager-lockout safeguards. The older optional-year interpretation is superseded, not an unresolved design question.

## All authoritative acceptance criteria

### US-01 — I want to sign in with my Google account and receive the permissions assigned to my role

Role: Registered user (manager or member).

- [ ] **US-01 0.1** — Given a manager has registered my email with a role, when I sign in with that Google account, then I am taken to the directory and see my name and role at the top of the page.
- [ ] **US-01 0.2** — If I cancel or the Google sign-in fails, then I see an error message and am not signed in.
- [ ] **US-01 0.3** — If I sign in with a Google account whose email has not been registered, then I see a page explaining that I need to request access (see US-14) and I am not signed in.
- [ ] **US-01 0.4** — If I am signed out and paste a direct link to an alumni record, then I am sent to the sign-in page instead of seeing the record.
- [ ] **US-01 0.5** — A Sign Out button is available on every page.
- [ ] **US-01 0.6** — After I sign out, pressing the browser's Back button does not show the directory.
### US-02 — I want to browse the alumni directory and view individual records

Role: Registered user (manager or member).

- [ ] **US-02 0.1** — Given I am signed in, when I open the directory, then I see every saved alumnus with their name and graduation year.
- [ ] **US-02 0.2** — Alumni are listed in alphabetical order by name.
- [ ] **US-02 0.3** — Clicking a name opens that person's full record showing name, email, phone number, graduation year, country, current profession, and ISA positions held.
- [ ] **US-02 0.4** — Any information that was left blank is shown as "Not provided" rather than as an empty space.
- [ ] **US-02 0.5** — If I open a link to a record that no longer exists, then I see "Record not found" with a link back to the directory.
- [ ] **US-02 0.6** — Given I am signed in as a member, then I do not see Add or Delete buttons anywhere in the directory.
- [ ] **US-02 0.7** — Given I am signed in as a member, then I see an Edit button only on my own record.
### US-03 — I want to search alumni by name

Role: Registered user (manager or member).

- [ ] **US-03 0.1** — Given I type a full name in the search box, then that person appears in the results.
- [ ] **US-03 0.2** — Typing part of a name shows everyone whose name contains those letters.
- [ ] **US-03 0.3** — Search works the same whether I type uppercase or lowercase letters.
- [ ] **US-03 0.4** — Clearing the search box brings back the full directory.
- [ ] **US-03 0.5** — If nothing matches, then I see "No alumni found" instead of an empty table.
### US-20 — I want to sort and filter the directory by graduation year, country, and position

Role: Registered user (manager or member).

- [ ] **US-20 0.1** — Clicking the Name, Graduation year, or Country column heading sorts the directory by that column; clicking it again reverses the order.
- [ ] **US-20 0.2** — Choosing a graduation year shows only alumni who graduated that year.
- [ ] **US-20 0.3** — Typing a country shows only alumni from that country; it matches whether I type uppercase or lowercase letters.
- [ ] **US-20 0.4** — Typing a position (for example "President") shows only alumni who held a position containing those letters.
- [ ] **US-20 0.5** — Filters and the name search work together: the results match everything I have entered.
- [ ] **US-20 0.6** — A Clear button removes all filters and brings back the full directory.
- [ ] **US-20 0.7** — If nothing matches, then I see "No alumni found" instead of an empty table.
### US-17 — I want to view the site in my own language

Role: Registered user (manager or member).

- [ ] **US-17 0.1** — A language selector is available on every page, offering the languages Google Translate supports.
- [ ] **US-17 0.2** — Choosing a language translates the page's menus, buttons, labels, messages, and instructions into that language.
- [ ] **US-17 0.3** — My chosen language stays in effect as I move between pages and after I sign in again.
- [ ] **US-17 0.4** — Alumni names, email addresses, and phone numbers are shown exactly as entered and are not translated.
- [ ] **US-17 0.5** — Error messages and confirmations appear in the chosen language.
- [ ] **US-17 0.6** — Selecting English returns the site to its original text.
### US-25 — I want the site to carry ISA branding and consistent wording

Role: Registered user (manager or member).

- [ ] **US-25 0.1** — The ISA logo supplied by the customer is shown at the top left of every page and clicking it opens the directory.
- [ ] **US-25 0.2** — The word "Directory" is capitalized consistently in the menu and page headings.
- [ ] **US-25 0.3** — The maroon and cream color scheme reviewed with the customer on 10/15/26 is used consistently on every page.
### US-14 — I want to request access after signing in with my Google account

Role: New user (current or former ISA member).

- [ ] **US-14 0.1** — Given my email is not yet registered, when I sign in with Google, then I see a page explaining that I need to request access, with a Request Access button.
- [ ] **US-14 0.2** — The form asks for my graduation year (or expected graduation year if I am a current member); my name is pre-filled from my Google account and can be corrected.
- [ ] **US-14 0.3** — When I submit the request, I see a confirmation that it was sent and that I will be able to sign in once a manager approves it.
- [ ] **US-14 0.4** — If I sign in again before approval, I see my request status ("waiting for approval") rather than the request form.
- [ ] **US-14 0.5** — While my request is waiting, I cannot open the directory, search, or any alumni record, including by pasting a direct link.
- [ ] **US-14 0.6** — If I leave the name blank and press Submit, then I see a message saying the name is required and my request is not sent.
- [ ] **US-14 0.7** — If my request was rejected, when I sign in I see a message saying access was not granted and who to contact.
- [ ] **US-14 0.8** — A "Request access" link is on the sign-in page, so ISA can send former students one link to join.
- [ ] **US-14 0.9** — My name and email are pre-filled from my Google account; the only thing I must enter is my graduation year.
### US-23 — I want to receive an email when my access request is approved

Role: New user (current or former ISA member).

- [ ] **US-23 0.1** — When a manager approves my request, I receive an email at my Google address telling me my access was approved.
- [ ] **US-23 0.2** — The email contains a link to the site and tells me to sign in with the same Google account I used to request access.
- [ ] **US-23 0.3** — If the email cannot be delivered, my approval still takes effect and I can sign in.
### US-18 — I want to create my own profile after my access is approved

Role: Member.

- [ ] **US-18 0.1** — Given my request was approved and no record exists for me, when I sign in, then I see a "Create my profile" link.
- [ ] **US-18 0.2** — The profile form has my name pre-filled from my Google account and asks for my phone number, graduation year, country, current profession, and ISA positions held.
- [ ] **US-18 0.3** — After I press Save, I see a confirmation and my record appears in the directory.
- [ ] **US-18 0.4** — Once my profile exists, the "Create my profile" link is replaced by a "My profile" link; I can only ever have one profile.
- [ ] **US-18 0.5** — I cannot create or edit a profile for anyone else.
- [ ] **US-18 0.6** — If a manager entered my record before I joined, a manager can link that record to my account, and I then see it as "My profile".
### US-06 — I want to update my own profile

Role: Member.

- [ ] **US-06 0.1** — Given I am signed in as a member, when I open my own record, then I see an Edit button.
- [ ] **US-06 0.2** — I can change my email, phone number, graduation year, country, current profession, and ISA positions held.
- [ ] **US-06 0.3** — After saving, my updated information shows on my record page.
- [ ] **US-06 0.4** — After saving, my updated information shows in the directory.
- [ ] **US-06 0.5** — If I type an invalid email address and press Save, then I see an error and my changes are not saved.
- [ ] **US-06 0.6** — When I view another alumnus's record, I do not see an Edit button.
- [ ] **US-06 0.7** — If I paste a link to another alumnus's Edit page, then I see a "Not permitted" message.
### US-22 — I want to choose whether my contact information is shared with other members

Role: Member.

- [ ] **US-22 0.1** — A "Share my contact information with other members" option is available when I create or edit my profile.
- [ ] **US-22 0.2** — The option is on when my profile is created; I can turn it off or on at any time and the change takes effect as soon as I save.
- [ ] **US-22 0.3** — When the option is off, other members see my name, graduation year, country, profession, and positions, but my email and phone number are shown as "Not shared".
- [ ] **US-22 0.4** — When the option is off, managers and I still see my email and phone number.
- [ ] **US-22 0.5** — My choice is shown on my own record page so I can confirm what others see.
### US-15 — I want to review access requests and approve or reject them

Role: Manager.

- [ ] **US-15 0.1** — Given I am signed in as a manager, then I see a "Pending requests" link on the directory page with the number of requests waiting.
- [ ] **US-15 0.2** — The pending list shows each requester's name, Google email, graduation year, and the date requested.
- [ ] **US-15 0.3** — When I approve a request, the person becomes a member and can sign in to the directory with that Google account.
- [ ] **US-15 0.4** — When I reject a request, the person cannot use the directory and sees the rejection message the next time they sign in.
- [ ] **US-15 0.5** — Each request can be decided only once; after a decision, the Approve and Reject buttons are no longer shown for it.
- [ ] **US-15 0.6** — I cannot approve or reject my own request.
- [ ] **US-15 0.7** — If a member opens the pending list or tries to approve a request, then they see a "Not permitted" message.
- [ ] **US-15 0.8** — When I approve a request, a directory record linked to that person is created from the request, so they can complete it themselves (see US-18).
### US-08 — I want to assign and change user roles and deactivate accounts

Role: Manager.

- [ ] **US-08 0.1** — Given I am signed in as a manager, when I open the user list, then I see every registered user with their email, role, and status.
- [ ] **US-08 0.2** — When I change a user's role between manager and member and press Save, then I see a confirmation message.
- [ ] **US-08 0.3** — The next time that user signs in, they receive the permissions of their new role.
- [ ] **US-08 0.4** — If I try to change the last remaining manager to a member, then I see an error and the change is not saved.
- [ ] **US-08 0.5** — I can deactivate a user; a deactivated user cannot sign in and sees a message explaining who to contact.
- [ ] **US-08 0.6** — I can reactivate a deactivated user, after which they can sign in again with their previous role.
- [ ] **US-08 0.7** — A deactivated user cannot submit a new access request; they must contact ISA, and a manager reactivates them.
- [ ] **US-08 0.8** — If a member tries to open the user list, then they see a "Not permitted" message.
### US-04 — I want to create alumni records

Role: Manager.

- [ ] **US-04 0.1** — Given I am signed in as a manager, then I see an "Add Alumni" button on the directory page.
- [ ] **US-04 0.2** — When I fill in a name and the other alumni information and press Save, then I see a confirmation message.
- [ ] **US-04 0.3** — After saving, the new alumnus appears in the directory.
- [ ] **US-04 0.4** — I can save a record with only a name when I don't know the other information yet.
- [ ] **US-04 0.5** — If I leave the name blank and press Save, then the record is not created and I see a message saying the name is required.
- [ ] **US-04 0.6** — If I type an invalid email address (e.g., "john@") and press Save, then I see an error and the record is not created.
- [ ] **US-04 0.7** — When a save fails, everything I already typed stays in the form so I don't have to re-enter it.
- [ ] **US-04 0.8** — If a member tries to open the Add page, then they see a "Not permitted" message.
### US-05 — I want to edit any alumni record

Role: Manager.

- [ ] **US-05 0.1** — Given I am signed in as a manager, then I see an Edit button on every alumni record.
- [ ] **US-05 0.2** — When I press Edit, the form opens already filled in with the current information.
- [ ] **US-05 0.3** — I can change the name, email, phone number, graduation year, country, current profession, and ISA positions held.
- [ ] **US-05 0.4** — After saving, the same record is updated and no duplicate person appears in the directory.
- [ ] **US-05 0.5** — After saving, the new information shows on the record page.
- [ ] **US-05 0.6** — After saving, the new information shows in the directory.
- [ ] **US-05 0.7** — If I clear the name and press Save, then I see an error and the record keeps its previous name.
- [ ] **US-05 0.8** — If a member editing someone else's record opens an Edit page, then they see a "Not permitted" message.
### US-16 — I want to record the ISA positions a person held and the years they held them

Role: Manager or member editing a record.

- [ ] **US-16 0.1** — When adding or editing a record, the "Positions held" section lets me type the position title (for example "President" or "Treasurer"); there is no fixed list, because titles change from year to year.
- [ ] **US-16 0.2** — I can add several positions to one record, each with a start year and an optional end year.
- [ ] **US-16 0.3** — A position still held is shown as "to present" when the end year is left blank.
- [ ] **US-16 0.4** — If I enter a position but leave the start year blank and press Save, then I see a message saying the start year is required.
- [ ] **US-16 0.5** — If I enter an end year earlier than the start year and press Save, then I see an error and the record is not saved.
- [ ] **US-16 0.6** — I can remove a position from a record, and it no longer appears after saving.
- [ ] **US-16 0.7** — Positions held are displayed on the record page in order of start year, most recent first.
- [ ] **US-16 0.8** — A manager can correct the title of any position, for example to fix a misspelling.
### US-19 — I want to record an alumnus's country of origin

Role: Manager or member editing a record.

- [ ] **US-19 0.1** — A Country field is available when adding or editing a record; I can type any country name (there is no fixed list).
- [ ] **US-19 0.2** — The country is shown on the record page and in the directory list.
- [ ] **US-19 0.3** — If the country is left blank, it is shown as "Not provided".
### US-26 — I want an optional current profession / employer field

Role: Manager or member editing a record.

- [ ] **US-26 0.1** — A "Current profession / employer" field is available when adding or editing a record and can be left blank.
- [ ] **US-26 0.2** — The profession is shown on the record page; when blank it is shown as "Not provided".
- [ ] **US-26 0.3** — The profession is included in the directory export (see US-21).
### US-07 — I want to remove incorrect or duplicate alumni records and restore records removed by mistake

Role: Manager.

- [ ] **US-07 0.1** — Given I am signed in as a manager, then I see a Delete button on every alumni record.
- [ ] **US-07 0.2** — When I press Delete, I am asked "Are you sure?" before anything is deleted.
- [ ] **US-07 0.3** — If I press Cancel, then the record is not deleted.
- [ ] **US-07 0.4** — If I confirm, then the record disappears from the directory.
- [ ] **US-07 0.5** — After I confirm, the record no longer appears in search results.
- [ ] **US-07 0.6** — A deleted record stays deleted after I refresh the page.
- [ ] **US-07 0.7** — If a member tries to delete a record, then they see a "Not permitted" message.
- [ ] **US-07 0.8** — Given I am signed in as a manager, then I can open a "Recently deleted" list showing removed records.
- [ ] **US-07 0.9** — When I press Restore on a removed record, it reappears in the directory and in search results.
- [ ] **US-07 0.10** — If a member opens the "Recently deleted" list or tries to restore a record, then they see a "Not permitted" message.
### US-24 — I want removing an alumni record to also remove that person's access to the directory

Role: Manager.

- [ ] **US-24 0.1** — When I remove an alumni record that is linked to a member account, that person can no longer sign in and sees the deactivated message.
- [ ] **US-24 0.2** — When I restore the record, that person can sign in again.
- [ ] **US-24 0.3** — A person whose record was removed cannot submit a new access request; they must contact ISA, and a manager restores or reactivates them.
### US-21 — I want to export the directory to a spreadsheet

Role: Manager.

- [ ] **US-21 0.1** — Given I am signed in as a manager, then I see an Export button on the directory page.
- [ ] **US-21 0.2** — Pressing Export downloads a file that opens in Excel, with one row per alumnus and columns for name, email, phone number, graduation year, country, current profession, and positions held.
- [ ] **US-21 0.3** — The export includes everyone currently in the directory, including people who chose not to share their contact information with other members; removed records are not included.
- [ ] **US-21 0.4** — If the directory is filtered when I press Export, only the alumni shown are exported.
- [ ] **US-21 0.5** — If a member tries to export, then they see a "Not permitted" message.
### US-09 — Documentation / online help is sufficient

Role: User.

- [ ] **US-09 0.1** — Use the application independently without the help of the dev team.
- [ ] **US-09 0.2** — The in-app user guide explains how to sign in, request access, search, sort and filter the directory, create and update my own profile, choose whether to share my contact information, and change the language.
### US-10 — Training provided is sufficient

Role: User.

- [ ] **US-10 0.1** — Can train others without help of the dev team.
- [ ] **US-10 0.2** — After one walkthrough, I can show another member how to sign in, request access, search the directory, and update their own profile.
### US-11 — I want the system installed in my Heroku account

Role: Manager.

- [ ] **US-11 0.1** — The final release is deployed to the ISA-owned Heroku app and the site address has not changed.
- [ ] **US-11 0.2** — I am aware of the cost of the Heroku subscription and any add-ons.
- [ ] **US-11 0.3** — The Google Translate service is set up under an ISA-owned account with a spending limit, and I know what it costs and how to check usage.
- [ ] **US-11 0.4** — I can sign in to the live site from the ISA office.
- [ ] **US-11 0.5** — Existing records and user accounts are unchanged by the release.
### US-12 — Documentation / online help is sufficient

Role: Manager.

- [ ] **US-12 0.1** — Set up and maintain the app without the help of the dev team.
- [ ] **US-12 0.2** — The administrator guide explains what managers and members can do, and how to approve or reject access requests, change roles, and deactivate or reactivate users.
- [ ] **US-12 0.3** — The administrator guide covers adding, searching, editing, removing, and restoring alumni records, entering positions held, and exporting the directory, with screenshots.
- [ ] **US-12 0.4** — The administrator guide explains how to restore a previous version of the site if a change causes a problem.
### US-13 — Training and support provided are sufficient

Role: Manager.

- [ ] **US-13 0.1** — Can train others without help of the dev team.
- [ ] **US-13 0.2** — I know where the user guide, the administrator guide, and the site address are kept for next year's managers.
- [ ] **US-13 0.3** — I know who is responsible for the site after the course ends, how to report a problem, and where the list of known issues is kept.

## Additional requested navigation checks — outside the 144 criteria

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
