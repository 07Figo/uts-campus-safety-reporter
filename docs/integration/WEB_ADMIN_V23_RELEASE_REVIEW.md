# Web Admin v2.3 release review

Review date: 22 November 2026 (Malaysia). This review covers the local working tree, including uncommitted/untracked Admin work; it is not a release from Git HEAD alone.

## Scope and changes

- Removed the requested local-preview explanation below Review shortcuts and its redundant spacing.
- Reduced the Overview hero-to-summary and summary-to-shortcuts section gaps to 20 px. Preserved the navy gradient, Total Reports, status card sizes/colours, sidebar and shortcuts.
- Recent incident reports already use `IncidentReportRepository.fetchReports` (newest first), not invented live records. They show category, truncated description, timestamp and `StatusChip`; tapping uses the existing Details loader. View all switches to Incident reports.
- Kept the video controls centred over the video, including a visible Pause icon during playback. The original seven-second photo-animation MP4, its poster and three reference photos are unchanged by this refinement.
- Updated the old explanatory-copy assertion and added 40 responsive regressions at 320/360/390/430/1440 px in Light/Dark, including blank-reply disabling, quoted parent comments and preservation of the three statistic-card borders.

## Confirmed implementation boundaries

| Area | Implementation |
| --- | --- |
| Login/session/role gate | Existing Supabase password authentication, restored session and profile role check in `admin_app.dart`; unchanged. |
| Overview/Incident reports | Existing authenticated repository reads; counts and report lists are repository-backed. Search is within the loaded page (limit 200), not a server-wide search. |
| Report Details/status | Existing `fetchReport`, private signed-photo URL resolution and confirmed status-update controls; no shared status writes performed during QA. |
| Campus Feed Management | Fictional local records; Publish/Hide/privacy review changes stay in memory. Operation feedback explicitly says no database changes. |
| Comments/Staff reply | Fictional local records; Approve/Hide/Restore/replies remain local. Staff replies are nested under the parent; blank replies disabled. |
| Media | Real reports only display their resolved authorised photo. No sample video or large empty panel is injected into a real report. The independent `admin_media_preview_main.dart` sample contains three photos, a poster and one seven-second photo animation, not actual incident footage. |
| Settings | Existing account view and session-scoped System/Light/Dark preference. No new persistence claim. |

## Verification and limits

- `flutter analyze`: no issues.
- Full `flutter test --no-pub --reporter expanded`: 136 passed.
- Admin release: `flutter build web --no-pub --release --no-wasm-dry-run -t lib/main_admin.dart --dart-define-from-file=<local-public-defines.json>`.
- Public defines are whitelisted to the URL and publishable/anon client key. Private configuration is not staged for deployment or Git. Release scan checks service-role JWTs, secret keys, private-key blocks and local environment files.
- Browser tests with intercepted fixture authentication/REST responses validate presentation and navigation only. They do not prove real Admin login, Student rejection by RLS, cross-user isolation or live database permissions.
- Real account acceptance remains pending authorised test credentials and controlled fixtures. Never use an empty report list as evidence that RLS works. No real report status/publication/comment writes are authorised by this review.
- Android device verification is outside this Web Admin browser release.

## Member 4 coordination required before live review actions

1. Agree a publication/visibility contract separate from incident status; define public-safe report fields and redaction/privacy review.
2. Define comments, stable parent/reply IDs, author display names and verified staff identity. Define moderation transitions and whether hidden-parent replies are public.
3. Approve read/write RLS, admin permission checks and an audit trail for publication/moderation/replies. Validate with controlled Student and Admin accounts before enabling any UI write adapter.
4. Finalise multiple-photo/video metadata and private Storage object ownership, permitted MIME/size limits, signed playback URLs and browser range/CORS behaviour. The current shared report model has a single `photo_path`; this release does not alter it or add upload contracts.
5. Coordinate notification/offline invalidation with Member 5 after the backend contracts are agreed. Demonstration UI currently has no durable moderation/publication/offline synchronisation.

## GitHub handoff review

Preserved branch: `feature/m2-student-integration-20261120`.
Baseline commit: `b3c17a8794a5a2da8d57c1b237b068d82115c8fd`.
Read-only `git ls-remote` confirmed the existing integration branch at the same commit during this review; there are no new local commits. The 19 pending files below remain uncommitted.
No commit, push, merge, PR creation or Actions dispatch is part of this release task.

Pending tracked changes:

- `lib/admin/pages/report_list_page.dart`
- `lib/admin/pages/report_detail_page.dart`
- `pubspec.yaml` (sample video/poster asset declarations)

Pending new files:

- `assets/demo/admin_media_sample.mp4`
- `assets/demo/admin_media_sample_poster.jpg`
- `lib/admin/pages/admin_media_sample_page.dart`
- `lib/admin/pages/feed_management_preview_page.dart`
- `lib/admin/pages/comments_moderation_preview_page.dart`
- `lib/admin/widgets/admin_dashboard_extras.dart`
- `lib/admin/widgets/report_media_gallery.dart`
- `lib/admin_media_preview_main.dart`
- `test/admin_comments_moderation_preview_test.dart`
- `test/admin_dashboard_v23_test.dart`
- `test/admin_feed_management_preview_test.dart`
- `test/admin_media_association_test.dart`
- `test/admin_media_gallery_test.dart`
- `test/admin_video_thumbnail_test.dart`
- `test/admin_final_responsive_test.dart`
- `docs/integration/WEB_ADMIN_V23_RELEASE_REVIEW.md`

Recommended next step (requires separate Git approval): preserve this working tree, create a dedicated Member 2 Admin UI integration branch from the current baseline, explicitly stage the reviewed Admin source/assets/tests/documentation, then commit and publish that branch. Coordinate the two modified report pages with Member 4 before merging. Do not include env files, `.vercel`, build output, browser fixtures, backups or credentials. Check workflow triggers and the latest team changes before any later push; current remote-tracking refs alone do not prove the remote has not advanced.

## Deployment boundaries

Use only `jwmm04s-projects/campus-safety-admin-preview`, project ID `prj_zMMwBfghcwHeNiyq0cL5wDZgFAFL`.
Fixed Admin URL: https://campus-safety-admin-preview.vercel.app/.
Deploy the verified `main_admin.dart` static artifact, not the standalone sample entry point.
Keep https://campus-safety-reporter-preview.vercel.app/ on its existing deployment `dpl_3Tv8zDYseDFn1DScVi25JxxAQdMQ`.

Production deployment: `dpl_6zH5cqiQMRf4GKLFjn5EXaCVgqhk` (READY), immutable URL https://campus-safety-admin-preview-rkbzqkwyu-jwmm04s-projects.vercel.app/.
The fixed Admin alias serves the verified main bundle (`SHA-256: 665ab4b47ba7c86eb73ef199e49d4bf9cada64fc2b4d920f375bf940dc598cd2`), bootstrap and unchanged sample MP4.
Fresh anonymous production sessions passed Login/validation at 320/390/1440 px in Light/Dark without report reads. A real unauthenticated reports request was rejected with code `42501`. This does not establish logged-in Student/Admin RLS acceptance.
The post-deployment runtime error-log query returned zero records; this static Flutter deployment still requires browser monitoring for client errors.

Post-deployment intercepted-fixture checks passed at 320/390/1440 px: Overview and View all, report search/filter controls, Details error/Retry/success, disabled unchanged-status Save, Feed privacy confirmation and local Publish, Moderation Approve/Restore, quoted/blank-disabled Staff Reply with nested results, account/settings/theme navigation and logout. A Student-role fixture was denied before any report reads. All fixture auth/report requests were intercepted; unexpected database writes were blocked. These results are frontend-only, not real account/RLS acceptance.

The independent sample entry point was built and tested locally in Chrome: poster present, photo fullscreen/close, seven-second H.264 playback/pause/resume/end and centred overlay control. It remains separate from the production Admin entry point; no new sample route was added to real Report Details. Browser screenshots are retained outside the repository in the Codex visualizations folder `admin-v23-release-20261122`.
