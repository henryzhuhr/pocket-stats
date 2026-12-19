# Changelog

## [Unreleased]

## [0.1.0] - 2026-12-19

### Added

- Native iPhone and iPad dashboard with optional home telemetry.
- Offline Android prototype and separate Store and Lab builds.
- Add version synchronization, privacy checks and contribution guidelines.

### Setup and migration

First release. No migration is required for new installs. Reporting is off by default.
Users of earlier development builds must review their home server and grant consent again.

### Limitations

- Apple telemetry runs only in the foreground on the configured home Wi-Fi.
- Android is a local-only prototype. Available readings vary by device.
- Lab diagnostics require a separate build and grant no extra system privileges.

### Rollback

Disable reporting and remove the local profile. Revoke the token on the receiving server if necessary.
There is no earlier published build. If a fix is required, ship a patch with a higher build number.
