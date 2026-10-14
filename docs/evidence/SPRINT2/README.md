# Sprint 2 screenshot evidence

57 staging screenshots: 35 of 39 requested criterion filenames and 22 supplementary captures. These are historical UAT observations, not a claim that every acceptance-criterion branch passed or a snapshot of current production. No application code is changed by this evidence publication.

## Browse by story

| Prefix | Evidence |
| --- | --- |
| `US-08` | Account administration, role changes, deactivation/reactivation, and authorization denials |
| `US-14` | Google identity verification, access-request form, submission, pending status, and validation |
| `US-15` | Manager queue, approval, decided-request UI, and unauthorized access |
| `US-16` | Position dropdown, term years, validation, removal, and chronological display |
| `US-17` | Translation, English restoration, preference persistence, personal-field exclusions, and messages |
| `NAT` | Nationality persistence and blank-value display |
| `HELP` | Manager, member, and signed-out help views |

Filenames use `US-<story>_<criterion>.png`; descriptive suffixes identify supplementary views. Open the PNG files in this directory to view or download them.

## Capture context

The capture report records real staging UI interaction, genuine Google sign-in, and synthetic alumni data. The authorized test identity's name/email appear where needed for identity evidence. Account-list captures are cropped to the authorized account or confirmation region to exclude unrelated accounts. Crops are not fabricated page content. The prior capture report records visual privacy review of all 57 images.

The staging capture baseline was source `f3fb6d4`, with public-manager testing disabled in release v30. These captures precede the later alumni-onboarding change in PR #52. Roles and account states visible in screenshots are historical and may differ from today's settings.

## Limits and missing evidence

- Missing `US-14_0.7.png` and `US-15_0.4.png`: rejection required a second authorized, unregistered Google identity; the available applicant had already been approved.
- Missing `US-15_0.6.png`: self-decision protection requires an isolated fixture with a manager and matching pending request; normal onboarding does not create that state.
- Missing `US-08_0.4.png`: last-active-manager protection was not exercised by disabling other real staging managers.
- `US-17_0.1` is not proof of translation on every page. Observed permission-denied pages were plain `Not permitted` responses without a language selector.
- Queue screenshots contained one request, so multi-request newest-first ordering was not visually exercised.
- Decided-request screenshots prove absence of decision buttons, not duplicate decision POST handling. Unauthorized-route screenshots do not prove unauthorized decision POST handling.
- Role-change screenshots do not establish linked-profile ownership behavior.
- `US-14_0.6-native-required.png` captures browser-required validation, but its native bubble was not legible. The primary `US-14_0.6.png` shows the actual server validation response after submitting the blank form with `HTMLFormElement.submit()`; no response or DOM text was manufactured.

Use these images alongside CI results and the UAT record, not as substitutes for unexercised scenarios.
