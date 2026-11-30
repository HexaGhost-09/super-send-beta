# Super Send release template

This file is the quick-edit checklist for preparing a release.

## Current release: v0.2.0

| Setting | Value |
| --- | --- |
| App version | `0.2.0` |
| Android build number | `20` |
| Git branch | `feature/v0.2.0` |
| Release tag | `v0.2.0` |
| Workflow | `.github/workflows/build-release.yml` |

## Prepare the next release

1. Create a version branch from the previous version.
2. Edit `pubspec.yaml`: update `version: X.Y.Z+BUILD_NUMBER`.
3. Edit `lib/theme/app_theme.dart`: update `kAppVersion`.
4. Edit the defaults at the top of `.github/workflows/build-release.yml`:
   - `release_tag`
   - `source_ref`
5. Update this file's release table.
6. Push the branch and run CI.
7. Open **Actions → Build & Release → Run workflow**.
8. Keep the tag version exactly equal to the version in `pubspec.yaml`.

The workflow builds both an APK and an Android App Bundle, uploads both as workflow artifacts, and attaches both to a GitHub Release. It does not create a pull request or push generated files back to another branch.

## Typography

The app uses the bundled Inter family:
- Display / large titles: Bold (700)
- Section headings: Semibold (600)
- Body copy: Regular (400)
- Labels and controls: Medium (500) or Semibold (600)

SF Pro is not bundled. Apple's published SF Pro licence restricts the font to Apple-platform UI mockups and prohibits embedding it in other software. The current Inter setup provides a clean, neutral alternative for Android.

Font source already in this repository: `assets/fonts/`.
