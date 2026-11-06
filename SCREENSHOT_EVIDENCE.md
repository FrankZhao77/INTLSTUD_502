# Screenshot evidence by user story

This indexes the existing Sprint 1–2 screenshots and the newly published Sprint 3 collection. Images record the displayed state at capture time, not a claim that every criterion passed or that today's production release was verified.

## How to use this evidence

- The authoritative basis is [UAT v4](UAT_V4_CHECKLIST.md): 151 criteria. Both position years are optional, title-only positions are valid, and an end-only year is displayed alone.
- Start with the story table, then the complete inventory below. Original filenames/criterion numbers are retained for traceability, not automatically mapped to final v4 wording.
- Most Sprint 3 images use local synthetic fixture accounts. They do not establish real Google identity verification, live translation quality, delivered email, or customer acceptance.
- The existing [Sprint 2 notes](docs/evidence/SPRINT2/README.md) describe historical staging interaction and its limitations. Old roles, dropdowns and wording may differ from the current application.
- The five latest guide images were captured locally for [PR #98](https://github.com/FrankZhao77/INTLSTUD_502/pull/98), not after its production deployment.
- Training, customer-owned service accounts, billing acknowledgement and acceptance require actual handoff evidence. This publication does not invent those records or check off the UAT form.

## User-story map

| Story | Feature | Screenshot evidence | What the evidence establishes / limits |
|---|---|---|---|
| US-01 | Google sign-in | [Foundation captures](docs/evidence/FOUNDATION/US-01) | Historical sign-in screens, not a new live OAuth acceptance run. |
| US-02 | Browse and view records | [Foundation captures](docs/evidence/FOUNDATION/US-02) | Historical directory and record views. |
| US-03 | Name search | [SCRUM-46 captures](docs/evidence/SCRUM-46) | Historical full/partial search, clear and empty-result states. |
| US-04 | Add records | [SCRUM-47 captures](docs/evidence/SCRUM-47) | Historical creation and validation states; old field requirements may differ. |
| US-05 | Edit any record | [SCRUM-48 captures](docs/evidence/SCRUM-48) | Historical manager editing and validation states. |
| US-06 | Edit own profile | [Own-profile validation](docs/evidence/SPRINT3/historical/UAT_V3_US06_0.5_invalid_owner_email.png); [My profile navigation](docs/evidence/SPRINT3/historical/NAV_my_profile_desktop.png) | Local fixture captures, not exhaustive ownership-boundary proof. |
| US-07 | Remove and restore | [SCRUM-49 captures](docs/evidence/SCRUM-49); [Self-removal safeguard](docs/evidence/SPRINT3/historical/UAT_V4_self_removal_refused.png) | Historical removal/restore and later local manager-protection states. |
| US-08 | Manage roles and account access | [Sprint 3 captures](docs/evidence/SPRINT3/stories/US-08) | Local account administration, last-manager protection and denial screens. |
| US-09 | User Help | [Member guide](docs/evidence/SPRINT3/historical/HELP_member.png) | Guide content is visible; a screenshot does not prove customer independence. |
| US-10 | User training | No customer training capture supplied | Application screenshots cannot establish that a customer can train someone else. Use actual meeting/signoff evidence. |
| US-11 | Installation and ownership | [Historical production Help](docs/evidence/SPRINT3/historical/PRODUCTION_v11_HELP.png); [Translate setup instructions](docs/evidence/SPRINT3/guides/live-translate-help-desktop.png) | Neither image proves ISA ownership, billing acceptance, key transfer or office sign-in. Use actual platform/turnover evidence. |
| US-12 | Administrator Help | [Email setup](docs/evidence/SPRINT3/guides/admin-help-email-desktop.png); [Recovery instructions](docs/evidence/SPRINT3/guides/admin-help-recovery-desktop.png) | Local PR #98 guide rendering, not evidence of a performed production recovery. |
| US-13 | Manager training and support | [Administrator guide](docs/evidence/SPRINT3/guides/admin-help-recovery-desktop.png) | Guide availability is documented; customer training, named support ownership and acceptance require actual handoff evidence. |
| US-14 | Request access | [Sprint 3 captures](docs/evidence/SPRINT3/stories/US-14) | Local identity/form/submission/pending/validation states. |
| US-15 | Review access requests | [Sprint 3 captures](docs/evidence/SPRINT3/stories/US-15) | Local review, decisions, linking and self-decision protection. |
| US-16 | Position history | [Sprint 3 captures](docs/evidence/SPRINT3/stories/US-16) | Local free-text position and optional-year states; original criterion labels require the interpretation limits below. |
| US-17 | Language selection | [Sprint 3 captures](docs/evidence/SPRINT3/stories/US-17) | Local mocked-provider translation and English restoration; ES: is not real Spanish. |
| US-18 | Own profile creation and linking | [Sprint 3 captures](docs/evidence/SPRINT3/stories/US-18) | Local profile creation, authorization and explicit linking. |
| US-19 | Country of origin | [Sprint 3 captures](docs/evidence/SPRINT3/stories/US-19) | Local country display and authorization states. |
| US-20 | Sort and filter | [Sprint 3 captures](docs/evidence/SPRINT3/stories/US-20) | Local sorting directions, combined filters, empty results and clear. |
| US-21 | Spreadsheet export | [Sprint 3 captures](docs/evidence/SPRINT3/stories/US-21) | Local export controls and CSV previews, not Microsoft Excel screenshots. |
| US-22 | Contact sharing | [Sprint 3 captures](docs/evidence/SPRINT3/stories/US-22) | Local owner/member/manager privacy display states. |
| US-23 | Approval email | [Sprint 3 captures](docs/evidence/SPRINT3/stories/US-23) | Local ActionMailer previews, not Gmail receipt. |
| US-24 | Removal revokes access | [Sprint 3 captures](docs/evidence/SPRINT3/stories/US-24) | Local denial, restoration and independent-deactivation states. |
| US-25 | Branding and wording | [Sprint 3 captures](docs/evidence/SPRINT3/stories/US-25) | Shared directory captures show branding; repeated filenames are not independent evidence. |
| US-26 | Profession / employer | [Sprint 3 captures](docs/evidence/SPRINT3/stories/US-26) | Local field display, permission state and CSV preview. |

## Interpretation and provenance

### Local fixture stories

- US-17 images containing `ES:` used a mocked Google response through the real translation endpoint. This is a test marker, not real Spanish output. `US-17_0.1.png` is a permission-denial image, not proof of translation on every page.
- US-23 images are local ActionMailer test-delivery previews, not messages received from Gmail. Mail credentials or delivery setup cannot be inferred from them.
- `US-21_0.2.png`, `US-21_0.3.png` and `US-26_0.3.png` are browser previews of CSV content, not Excel screenshots.
- `US-24_0.1.png` shows removal/access-revocation feedback; `US-24_0.3.png` shows denied request entry; `US-24_0.2.png` shows sign-in after restore. The independent-deactivation image documents a separately inactive account.
- `US-18_0.6.png` shows explicit linking; a screenshot alone does not prove database uniqueness or rejection of repeated requests.
- Some source captures are byte-identical and retained under their original names because multiple stories referenced them. Repeated views are not independent test executions.

### Guide and historical captures

- `guides/` contains five local Translate/email/recovery captures for the Help work merged in PR #98. SMTP variable names and example values are instructions, not stored credentials. Support/sender addresses are public-facing contact instructions.
- `historical/` retains earlier Help, audit, UAT, navigation and publication captures. They may show intermediate behavior; none is silently upgraded to current-production evidence.
- `PRODUCTION_v11_HELP.png` records production release v11 / commit `78586629`, observed November 3, 2026. It is not a screenshot of the later PR #98 deployment. Other production/staging filenames refer to their original historical observation, not today's release.
- `final-manager-help-desktop.png` and `final-manager-help-mobile.png` came from earlier unpublished closeout guides containing Reply-To instructions. They are **not** the current main-branch mail configuration. Current Help distinguishes SUPPORT_EMAIL from From and Reply-To.

### Superseded required-year experiment

The three images in `superseded-required-years/` are retained only as a historical decision record. They show the discarded required-start-year implementation, not accepted US-16 behavior. Do not use them as v4 acceptance evidence or instructions. Their presence changes no validation or database schema.

## Complete Sprint 3 image inventory

All 131 source PNGs from the Sprint 3 screenshot collection are accounted for below. The unmodified source set contains 107 distinct image byte sequences; alias filenames remain explicit. Raw logs, mail files, backups, credentials, databases and temporary test harnesses are not part of this publication.

### guides

- [admin-help-email-desktop.png](docs/evidence/SPRINT3/guides/admin-help-email-desktop.png)
- [admin-help-email-mobile.png](docs/evidence/SPRINT3/guides/admin-help-email-mobile.png)
- [admin-help-recovery-desktop.png](docs/evidence/SPRINT3/guides/admin-help-recovery-desktop.png)
- [live-translate-help-desktop.png](docs/evidence/SPRINT3/guides/live-translate-help-desktop.png)
- [live-translate-help-mobile.png](docs/evidence/SPRINT3/guides/live-translate-help-mobile.png)

### historical

- [AUDIT_corrected_help.png](docs/evidence/SPRINT3/historical/AUDIT_corrected_help.png)
- [AUDIT_member_position_local.png](docs/evidence/SPRINT3/historical/AUDIT_member_position_local.png)
- [AUDIT_positions_local.png](docs/evidence/SPRINT3/historical/AUDIT_positions_local.png)
- [AUDIT_single_name_repeated_positions.png](docs/evidence/SPRINT3/historical/AUDIT_single_name_repeated_positions.png)
- [AUDIT_translated_prompt_private_years.png](docs/evidence/SPRINT3/historical/AUDIT_translated_prompt_private_years.png)
- [AUDIT_translation_private_payload.png](docs/evidence/SPRINT3/historical/AUDIT_translation_private_payload.png)
- [HELP_manager.png](docs/evidence/SPRINT3/historical/HELP_manager.png)
- [HELP_member.png](docs/evidence/SPRINT3/historical/HELP_member.png)
- [NAV_my_profile_desktop.png](docs/evidence/SPRINT3/historical/NAV_my_profile_desktop.png)
- [NAV_my_profile_mobile.png](docs/evidence/SPRINT3/historical/NAV_my_profile_mobile.png)
- [PR87_resolved_help.png](docs/evidence/SPRINT3/historical/PR87_resolved_help.png)
- [PR88_manager_help.png](docs/evidence/SPRINT3/historical/PR88_manager_help.png)
- [PR88_member_help.png](docs/evidence/SPRINT3/historical/PR88_member_help.png)
- [PR92_header_mobile.png](docs/evidence/SPRINT3/historical/PR92_header_mobile.png)
- [PRODUCTION_current_help.png](docs/evidence/SPRINT3/historical/PRODUCTION_current_help.png)
- [PRODUCTION_v11_HELP.png](docs/evidence/SPRINT3/historical/PRODUCTION_v11_HELP.png)
- [PUBLISH_full_profile_manager.png](docs/evidence/SPRINT3/historical/PUBLISH_full_profile_manager.png)
- [PUBLISH_removed_request_denial.png](docs/evidence/SPRINT3/historical/PUBLISH_removed_request_denial.png)
- [REMAINING_combined_manager_help.png](docs/evidence/SPRINT3/historical/REMAINING_combined_manager_help.png)
- [SCRUM-79_post77_browser.png](docs/evidence/SPRINT3/historical/SCRUM-79_post77_browser.png)
- [STAGING_MERGED_HELP.png](docs/evidence/SPRINT3/historical/STAGING_MERGED_HELP.png)
- [UAT_V3_US06_0.5_invalid_owner_email.png](docs/evidence/SPRINT3/historical/UAT_V3_US06_0.5_invalid_owner_email.png)
- [UAT_V3_US07_self_removal_guard.png](docs/evidence/SPRINT3/historical/UAT_V3_US07_self_removal_guard.png)
- [UAT_V3_US08_0.7_signin.png](docs/evidence/SPRINT3/historical/UAT_V3_US08_0.7_signin.png)
- [UAT_V3_single_name_repeated_optional_years.png](docs/evidence/SPRINT3/historical/UAT_V3_single_name_repeated_optional_years.png)
- [UAT_V4_last_manager_retained.png](docs/evidence/SPRINT3/historical/UAT_V4_last_manager_retained.png)
- [UAT_V4_member_single_word_name.png](docs/evidence/SPRINT3/historical/UAT_V4_member_single_word_name.png)
- [UAT_V4_other_manager_removed_record.png](docs/evidence/SPRINT3/historical/UAT_V4_other_manager_removed_record.png)
- [UAT_V4_removed_manager_signin_denied.png](docs/evidence/SPRINT3/historical/UAT_V4_removed_manager_signin_denied.png)
- [UAT_V4_self_removal_refused.png](docs/evidence/SPRINT3/historical/UAT_V4_self_removal_refused.png)
- [final-manager-help-desktop.png](docs/evidence/SPRINT3/historical/final-manager-help-desktop.png)
- [final-manager-help-mobile.png](docs/evidence/SPRINT3/historical/final-manager-help-mobile.png)

### stories/US-08

- [US-08_0.1.png](docs/evidence/SPRINT3/stories/US-08/US-08_0.1.png)
- [US-08_0.2.png](docs/evidence/SPRINT3/stories/US-08/US-08_0.2.png)
- [US-08_0.3.png](docs/evidence/SPRINT3/stories/US-08/US-08_0.3.png)
- [US-08_0.4.png](docs/evidence/SPRINT3/stories/US-08/US-08_0.4.png)
- [US-08_0.5.png](docs/evidence/SPRINT3/stories/US-08/US-08_0.5.png)
- [US-08_0.6.png](docs/evidence/SPRINT3/stories/US-08/US-08_0.6.png)
- [US-08_0.7.png](docs/evidence/SPRINT3/stories/US-08/US-08_0.7.png)
- [US-08_0.8.png](docs/evidence/SPRINT3/stories/US-08/US-08_0.8.png)

### stories/US-14

- [US-14_0.1.png](docs/evidence/SPRINT3/stories/US-14/US-14_0.1.png)
- [US-14_0.2.png](docs/evidence/SPRINT3/stories/US-14/US-14_0.2.png)
- [US-14_0.3.png](docs/evidence/SPRINT3/stories/US-14/US-14_0.3.png)
- [US-14_0.4.png](docs/evidence/SPRINT3/stories/US-14/US-14_0.4.png)
- [US-14_0.5.png](docs/evidence/SPRINT3/stories/US-14/US-14_0.5.png)
- [US-14_0.6.png](docs/evidence/SPRINT3/stories/US-14/US-14_0.6.png)
- [US-14_0.7.png](docs/evidence/SPRINT3/stories/US-14/US-14_0.7.png)
- [US-14_0.8.png](docs/evidence/SPRINT3/stories/US-14/US-14_0.8.png)
- [US-14_0.9.png](docs/evidence/SPRINT3/stories/US-14/US-14_0.9.png)

### stories/US-15

- [US-15_0.1.png](docs/evidence/SPRINT3/stories/US-15/US-15_0.1.png)
- [US-15_0.2.png](docs/evidence/SPRINT3/stories/US-15/US-15_0.2.png)
- [US-15_0.3.png](docs/evidence/SPRINT3/stories/US-15/US-15_0.3.png)
- [US-15_0.4.png](docs/evidence/SPRINT3/stories/US-15/US-15_0.4.png)
- [US-15_0.5.png](docs/evidence/SPRINT3/stories/US-15/US-15_0.5.png)
- [US-15_0.6.png](docs/evidence/SPRINT3/stories/US-15/US-15_0.6.png)
- [US-15_0.7.png](docs/evidence/SPRINT3/stories/US-15/US-15_0.7.png)
- [US-15_0.8.png](docs/evidence/SPRINT3/stories/US-15/US-15_0.8.png)
- [US-15_0.9-keep-separate.png](docs/evidence/SPRINT3/stories/US-15/US-15_0.9-keep-separate.png)
- [US-15_0.9-linked.png](docs/evidence/SPRINT3/stories/US-15/US-15_0.9-linked.png)
- [US-15_0.9.png](docs/evidence/SPRINT3/stories/US-15/US-15_0.9.png)

### stories/US-16

- [US-16_0.1.png](docs/evidence/SPRINT3/stories/US-16/US-16_0.1.png)
- [US-16_0.2.png](docs/evidence/SPRINT3/stories/US-16/US-16_0.2.png)
- [US-16_0.3.png](docs/evidence/SPRINT3/stories/US-16/US-16_0.3.png)
- [US-16_0.4.png](docs/evidence/SPRINT3/stories/US-16/US-16_0.4.png)
- [US-16_0.5.png](docs/evidence/SPRINT3/stories/US-16/US-16_0.5.png)
- [US-16_0.6.png](docs/evidence/SPRINT3/stories/US-16/US-16_0.6.png)
- [US-16_0.7.png](docs/evidence/SPRINT3/stories/US-16/US-16_0.7.png)
- [US-16_0.8.png](docs/evidence/SPRINT3/stories/US-16/US-16_0.8.png)

### stories/US-17

- [US-17_0.1.png](docs/evidence/SPRINT3/stories/US-17/US-17_0.1.png)
- [US-17_0.2.png](docs/evidence/SPRINT3/stories/US-17/US-17_0.2.png)
- [US-17_0.3.png](docs/evidence/SPRINT3/stories/US-17/US-17_0.3.png)
- [US-17_0.4.png](docs/evidence/SPRINT3/stories/US-17/US-17_0.4.png)
- [US-17_0.5.png](docs/evidence/SPRINT3/stories/US-17/US-17_0.5.png)
- [US-17_0.6.png](docs/evidence/SPRINT3/stories/US-17/US-17_0.6.png)
- [US-17_confirmation.png](docs/evidence/SPRINT3/stories/US-17/US-17_confirmation.png)
- [US-17_dynamic_rows.png](docs/evidence/SPRINT3/stories/US-17/US-17_dynamic_rows.png)

### stories/US-18

- [US-18_0.1.png](docs/evidence/SPRINT3/stories/US-18/US-18_0.1.png)
- [US-18_0.2.png](docs/evidence/SPRINT3/stories/US-18/US-18_0.2.png)
- [US-18_0.3.png](docs/evidence/SPRINT3/stories/US-18/US-18_0.3.png)
- [US-18_0.4.png](docs/evidence/SPRINT3/stories/US-18/US-18_0.4.png)
- [US-18_0.5.png](docs/evidence/SPRINT3/stories/US-18/US-18_0.5.png)
- [US-18_0.6.png](docs/evidence/SPRINT3/stories/US-18/US-18_0.6.png)
- [US-18_0.6_link_choice.png](docs/evidence/SPRINT3/stories/US-18/US-18_0.6_link_choice.png)

### stories/US-19

- [US-19_0.1.png](docs/evidence/SPRINT3/stories/US-19/US-19_0.1.png)
- [US-19_0.2.png](docs/evidence/SPRINT3/stories/US-19/US-19_0.2.png)
- [US-19_0.3.png](docs/evidence/SPRINT3/stories/US-19/US-19_0.3.png)

### stories/US-20

- [US-20_0.1.png](docs/evidence/SPRINT3/stories/US-20/US-20_0.1.png)
- [US-20_0.2.png](docs/evidence/SPRINT3/stories/US-20/US-20_0.2.png)
- [US-20_0.3.png](docs/evidence/SPRINT3/stories/US-20/US-20_0.3.png)
- [US-20_0.4.png](docs/evidence/SPRINT3/stories/US-20/US-20_0.4.png)
- [US-20_0.5.png](docs/evidence/SPRINT3/stories/US-20/US-20_0.5.png)
- [US-20_0.6.png](docs/evidence/SPRINT3/stories/US-20/US-20_0.6.png)
- [US-20_0.7.png](docs/evidence/SPRINT3/stories/US-20/US-20_0.7.png)
- [US-20_sort_country_asc.png](docs/evidence/SPRINT3/stories/US-20/US-20_sort_country_asc.png)
- [US-20_sort_country_desc.png](docs/evidence/SPRINT3/stories/US-20/US-20_sort_country_desc.png)
- [US-20_sort_graduation_year_asc.png](docs/evidence/SPRINT3/stories/US-20/US-20_sort_graduation_year_asc.png)
- [US-20_sort_graduation_year_desc.png](docs/evidence/SPRINT3/stories/US-20/US-20_sort_graduation_year_desc.png)
- [US-20_sort_name_asc.png](docs/evidence/SPRINT3/stories/US-20/US-20_sort_name_asc.png)
- [US-20_sort_name_desc.png](docs/evidence/SPRINT3/stories/US-20/US-20_sort_name_desc.png)

### stories/US-21

- [US-21_0.1.png](docs/evidence/SPRINT3/stories/US-21/US-21_0.1.png)
- [US-21_0.2.png](docs/evidence/SPRINT3/stories/US-21/US-21_0.2.png)
- [US-21_0.3.png](docs/evidence/SPRINT3/stories/US-21/US-21_0.3.png)
- [US-21_0.4.png](docs/evidence/SPRINT3/stories/US-21/US-21_0.4.png)
- [US-21_0.5.png](docs/evidence/SPRINT3/stories/US-21/US-21_0.5.png)

### stories/US-22

- [US-22_0.1.png](docs/evidence/SPRINT3/stories/US-22/US-22_0.1.png)
- [US-22_0.2.png](docs/evidence/SPRINT3/stories/US-22/US-22_0.2.png)
- [US-22_0.3.png](docs/evidence/SPRINT3/stories/US-22/US-22_0.3.png)
- [US-22_0.4.png](docs/evidence/SPRINT3/stories/US-22/US-22_0.4.png)
- [US-22_0.5.png](docs/evidence/SPRINT3/stories/US-22/US-22_0.5.png)

### stories/US-23

- [US-23_0.1.png](docs/evidence/SPRINT3/stories/US-23/US-23_0.1.png)
- [US-23_0.2.png](docs/evidence/SPRINT3/stories/US-23/US-23_0.2.png)

### stories/US-24

- [US-24_0.1.png](docs/evidence/SPRINT3/stories/US-24/US-24_0.1.png)
- [US-24_0.1_deactivated_message.png](docs/evidence/SPRINT3/stories/US-24/US-24_0.1_deactivated_message.png)
- [US-24_0.2.png](docs/evidence/SPRINT3/stories/US-24/US-24_0.2.png)
- [US-24_0.3.png](docs/evidence/SPRINT3/stories/US-24/US-24_0.3.png)
- [US-24_independent_deactivation.png](docs/evidence/SPRINT3/stories/US-24/US-24_independent_deactivation.png)
- [US-24_restore.png](docs/evidence/SPRINT3/stories/US-24/US-24_restore.png)

### stories/US-25

- [US-25_0.1.png](docs/evidence/SPRINT3/stories/US-25/US-25_0.1.png)
- [US-25_0.2.png](docs/evidence/SPRINT3/stories/US-25/US-25_0.2.png)
- [US-25_0.3.png](docs/evidence/SPRINT3/stories/US-25/US-25_0.3.png)

### stories/US-26

- [US-26_0.1.png](docs/evidence/SPRINT3/stories/US-26/US-26_0.1.png)
- [US-26_0.2.png](docs/evidence/SPRINT3/stories/US-26/US-26_0.2.png)
- [US-26_0.3.png](docs/evidence/SPRINT3/stories/US-26/US-26_0.3.png)

### superseded-required-years

- [required-years-browser-required.png](docs/evidence/SPRINT3/superseded-required-years/required-years-browser-required.png)
- [required-years-request-mobile.png](docs/evidence/SPRINT3/superseded-required-years/required-years-request-mobile.png)
- [required-years-retry-state.png](docs/evidence/SPRINT3/superseded-required-years/required-years-retry-state.png)
