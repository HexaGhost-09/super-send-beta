# Super Send

**Move files. Simply.**

A clean, lightweight Android file-sharing app built with Flutter.

<p align="center">
  <a href="https://github.com/HexaGhost-09/super-send-beta/releases/latest"><img src="https://img.shields.io/github/v/release/HexaGhost-09/super-send-beta?display_name=tag&style=for-the-badge&color=ff784f" alt="Latest release"></a>
  <a href="https://github.com/HexaGhost-09/super-send-beta/releases"><img src="https://img.shields.io/github/downloads/HexaGhost-09/super-send-beta/total?style=for-the-badge&label=downloads&color=24262b" alt="Downloads"></a>
  <a href="https://github.com/HexaGhost-09/super-send-beta/actions/workflows/build-release.yml"><img src="https://img.shields.io/github/actions/workflow/status/HexaGhost-09/super-send-beta/build-release.yml?style=for-the-badge&label=build" alt="Build"></a>
  <img src="https://img.shields.io/badge/platform-Android-3ddc84?style=for-the-badge&logo=android&logoColor=white" alt="Android">
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter">
</p>

<p align="center">
  <a href="https://github.com/HexaGhost-09/super-send-beta/releases/latest"><strong>Download APK</strong></a>
  · <a href="https://github.com/HexaGhost-09/super-send-beta/releases">All releases</a>
  · <a href="https://github.com/HexaGhost-09/super-send-beta/issues">Support</a>
</p>

---

## About

Super Send is an early-stage file-sharing app focused on a simple, modern transfer experience.

## What's new in 0.0.6

- Installed apps browser with app icons and package names.
- Search installed apps by name or package.
- Select multiple apps.
- Left navigation drawer with device profile, Home, Apps and Settings.
- Android native app discovery through a Flutter platform channel.
- Transparent Android system navigation area.

## App details

| | |
|---|---|
| App name | Super Send |
| Version | 0.0.6 |
| Package ID | `com.supersend.app` |
| Platform | Android |
| Framework | Flutter + Kotlin |
| Status | Early development |

## App discovery

The Apps screen lists installed apps that expose a launcher icon. It uses Android's launcher activity query, so it does not request the broad `QUERY_ALL_PACKAGES` permission.

Selected apps can be prepared in the UI, but actual app/file transfer and device-to-device connectivity are not implemented yet.

## Download

Download the latest APK from [GitHub Releases](https://github.com/HexaGhost-09/super-send-beta/releases/latest).

Release assets:
- `Super-Send-<version>.apk`
- `Super-Send-<version>.aab`

## Run locally

```bash
git clone https://github.com/HexaGhost-09/super-send-beta.git
cd super-send-beta
flutter pub get
flutter run
```

## Build

```bash
flutter build apk --release
flutter build appbundle --release
```

## Links

- [Source code](https://github.com/HexaGhost-09/super-send-beta)
- [Releases](https://github.com/HexaGhost-09/super-send-beta/releases)
- [Issues and feedback](https://github.com/HexaGhost-09/super-send-beta/issues)

---

<p align="center"><sub>Super Send · 0.0.6</sub></p>
