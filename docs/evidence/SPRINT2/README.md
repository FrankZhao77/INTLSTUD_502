# Sprint 2 screenshot evidence

57 staging screenshots: 35 of 39 requested criterion filenames and 22 supplementary captures. These are historical UAT observations, not a claim that every acceptance-criterion branch passed or a snapshot of current production. No application code is changed by this evidence publication.

## Browse by story

| Feature | Story | Open an example |
| --- | --- | --- |
| Account and role management | US-08 | [Account list](Account-and-role-management_US-08_AC-0.1.png) |
| User help | US-09 | [User guide](User-help_US-09_user.png) |
| Administrator help | US-12 | [Manager guide](Administrator-help_US-12_manager.png) |
| Request access | US-14 | [Request-access entry](Request-access_US-14_AC-0.1.png) |
| Review and approve access requests | US-15 | [Pending requests](Review-and-approve-access_US-15_AC-0.1.png) |
| Positions held and term years | US-16 | [Position dropdown](Positions-and-term-years_US-16_AC-0.1.png) |
| Language selection and translation | US-17 | [Language selector](Language-and-translation_US-17_AC-0.1.png) |
| Alumni nationality | Backlog B1; US number not assigned in the capture specification | [Nationality field](Nationality_B1_AC-0.1.png) |

Every filename starts with a readable feature name, followed by its user-story number (or B1 for nationality) and acceptance criterion where recorded. For example, `Account-and-role-management_US-08_AC-0.5-deactivated.png`. Descriptive suffixes identify supplementary views. Open the PNG files in this directory to view or download them. No new user-story number has been invented for nationality.

## Capture context

The capture report records real staging UI interaction, genuine Google sign-in, and synthetic alumni data. The authorized test identity's name/email appear where needed for identity evidence. Account-list captures are cropped to the authorized account or confirmation region to exclude unrelated accounts. Crops are not fabricated page content. The prior capture report records visual privacy review of all 57 images.

The staging capture baseline was source `f3fb6d4`, with public-manager testing disabled in release v30. These captures precede the later alumni-onboarding change in PR #52. Roles and account states visible in screenshots are historical and may differ from today's settings.

## Limits and missing evidence

- Missing **Request access, US-14 AC 0.7**, and **Review access requests, US-15 AC 0.4**: rejection required a second authorized, unregistered Google identity; the available applicant had already been approved.
- Missing **Review access requests, US-15 AC 0.6**: self-decision protection requires an isolated fixture with a manager and matching pending request; normal onboarding does not create that state.
- Missing **Account management, US-08 AC 0.4**: last-active-manager protection was not exercised by disabling other real staging managers.
- **Language and translation, US-17 AC 0.1**, is not proof of translation on every page. Observed permission-denied pages were plain `Not permitted` responses without a language selector.
- Queue screenshots contained one request, so multi-request newest-first ordering was not visually exercised.
- Decided-request screenshots prove absence of decision buttons, not duplicate decision POST handling. Unauthorized-route screenshots do not prove unauthorized decision POST handling.
- Role-change screenshots do not establish linked-profile ownership behavior.
- [Request access: browser-required validation](Request-access_US-14_AC-0.6-native-required.png) captures browser-required validation, but its native bubble was not legible. [Request access: server validation](Request-access_US-14_AC-0.6.png) shows the actual server validation response after submitting the blank form with `HTMLFormElement.submit()`; no response or DOM text was manufactured.

Use these images alongside CI results and the UAT record, not as substitutes for unexercised scenarios.
