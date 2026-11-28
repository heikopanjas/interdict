# Recent Updates & Decisions

This file is the append-only log of project decisions and notable changes, maintained by coding agents following the `recent-updates` skill. Everything below the marker line is user-owned history: slopctl never overwrites it during init or merge.

<!-- {changelog} -->

### 2026-11-28 (v0.1.0, testing, platform, and branches 16:47)

- chose swift testing in an xcodegen unit-test bundle hosted by the app
- interdict builds for apple silicon only, as token torch does
- work happens on develop and feature branches, and main receives releases only
- sparkle updates come after the first version, noted in the spec's future additions
- rationale: swift testing handles async code and routing matrices well and matches token torch, and arm64 only keeps the build and ci simpler
- version bump: none, no code changes

### 2026-11-28 (v0.1.0, identity, localization, and ci 16:44)

- set the bundle identifier to com.panjas.interdict and the development team to 8J2G689FCZ, with exportOptions.plist as the single source for the team id
- the ui starts in english, with all user-facing strings in a string catalog so other languages need no code changes
- the app icon starts as a placeholder in the asset catalog
- build.sh and github actions follow the token torch setup, plus an xcodegen generate step and the 100% coverage gate
- moved the version manifest from MARKETING_VERSION in project.yml to a VERSION file, as in token torch
- rationale: one release process across the user's apps, and a stable development signature keeps accessibility and keychain grants across rebuilds
- version bump: none, no code changes

### 2026-11-28 (v0.1.0, coverage gate and protocol design 16:36)

- set a hard quality gate of 100% line coverage for the interdict app target, measured with xccov
- a feature or phase is not done below 100%, and implementation plans must show how each type gets covered
- adopted protocol-oriented design with initializer injection for every system, network, storage, and component dependency
- system singletons stay inside thin protocol adapters, and test doubles live in the test target
- rationale: the user requires full coverage, and protocol seams let mocks, stubs, and spies replace every dependency in tests
- version bump: none, no code changes

### 2026-11-28 (v0.1.0, copyright without year 16:33)

- removed the year from the copyright notice in LICENSE
- rationale: the year is not legally required and would need yearly maintenance
- version bump: none, no code changes

### 2026-11-28 (v0.1.0, mit license and build output 16:32)

- licensed the project under mit and added the LICENSE file
- added .gitignore for .build/, the generated Interdict.xcodeproj/, .DS_Store, and local claude code settings
- all build output goes to .build/ through a per-user WorkspaceSettings.xcsettings that a postGenCommand in project.yml writes
- rationale: keeps derived data, logs, and package checkouts inside the project. a test showed xcodebuild ignores the shared xcshareddata copy of the setting but honors the per-user one, which also covers xcode builds without a -derivedDataPath flag
- version bump: none, no code changes

### 2026-11-28 (v0.1.0, initial setup)

- initial AGENTS.md setup, filled in from docs/SPECIFICATION.md
- recorded the mission, technology stack, development, security, testing, and documentation guidelines for interdict
- chose MARKETING_VERSION in project.yml as the version manifest, starting at 0.1.0
- license left open until the user decides, since the first release is for personal use
- rationale: future sessions get the spec's hard constraints (appkit only, xcodegen, keychain for the api key, no logging of user text) without rereading the full specification
- version bump: none, 0.1.0 is the initial version
