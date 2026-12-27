# Project Instructions for AI Coding Agents

**Last updated:** 2026-12-27

<!-- {preamble} -->

# ⚠️ Before You Start

Run `/init-session` at the beginning of each new session, OR read this entire file before proceeding.

**DO NOT** make code changes or commits until you have done one of the above.

<!-- {mission} -->

## Mission Statement

Interdict is a native macOS app that translates and explains selected text. The user selects a word, technical term, idiom, or short phrase in any app and presses a global shortcut. Interdict reads the selection through the Accessibility API and shows the translation and the explanation in a compact AppKit lookup window.

Key features:

- Global lookup shortcut, recorded by the user with the KeyboardShortcuts package
- One model for terms (translation and definition) and one for passages (summary and translation), each chosen in two steps: a provider with a saved key, then one of its suitable models. With exactly one saved key, its provider is chosen automatically. `ModelCatalog` holds the lists, the key state, and the adjustment rules; `ModelPicker` is the control with the provider, model, and reasoning menus
- Every lookup is a single request to the chosen model, so each translation stays grouped with its definition or summary. Never split a lookup across providers again: separate requests broke the grouping
- Manual input when no selection can be read
- Dock app with a setting to hide the Dock icon, and an optional login item
- The first launch opens Settings for the initial setup (`Preferences.hasLaunchedBefore`). Every later launch, at login or by hand, opens no window. A Dock click brings up the lookup window. Opening the running app again from Finder, Spotlight, or `open` opens Settings, where the user can also quit
- Sixteen languages (Chinese (Simplified), Chinese (Traditional), Dutch, English, French, German, Italian, Japanese, Korean, Polish, Portuguese, Russian, Spanish, Swedish, Turkish, and Ukrainian), each a `Language` case whose raw value is its BCP 47 code, plus automatic source language detection (`SourceLanguage.automatic`, shown as Any Language). Word counts and input shortening use the system's word segmentation, so text without spaces, such as Chinese or Japanese, is measured in words too

The full product requirements, acceptance cases, and implementation phases live in `Docs/SPECIFICATION.md`. Read it before implementing a feature. The first release is for personal use.

## Technology Stack

- **Language:** Swift 6 with strict concurrency checking
- **Platform:** macOS 15 or later, Apple Silicon (arm64) only. No universal or Intel build
- **UI Framework:** AppKit only (`NSApplication` with an AppKit app delegate, no SwiftUI)
- **Text System:** TextKit 2 (`NSTextLayoutManager`, `NSTextContentStorage`) for all text layout and display
- **System Frameworks:** Foundation (`URLSession`), ApplicationServices (Accessibility), ServiceManagement (`SMAppService`), Security (Keychain)
- **Project Generation:** XcodeGen, with `project.yml` as the source of truth
- **Build Tools:** Xcode and `xcodebuild`
- **Package Manager:** Swift Package Manager, declared through XcodeGen
- **Dependencies:** [KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts) by Sindre Sorhus, and [Sparkle](https://github.com/sparkle-project/Sparkle) 2.10.1 for automatic updates, both pinned with `exactVersion` in `project.yml`
- **AI Providers:** Claude Messages API (initial model `claude-haiku-5-5`) and OpenAI Responses API. Users pick OpenAI models from its model list. Mistral was removed in 0.23.0 and will return through support for OpenAI-compatible APIs
- **Testing Framework:** Swift Testing, in an XcodeGen unit-test bundle hosted by the app
- **Formatting:** swift-format (`.swift-format`, 147-column lines, 4-space indent) and `.editorconfig`
- **Version Control:** Git. Work happens on `develop` and `feature/**` branches. `main` receives releases only
- **Version Manifest:** `VERSION` file in the repository root, starting at 0.1.0. A `preGenCommand` in `project.yml` writes it into `.build/Version.xcconfig` as `MARKETING_VERSION` on every `xcodegen generate`, so regenerate after a version bump
- **Bundle Identifier:** `com.panjas.interdict`
- **Development Team:** `8J2G689FCZ`. `exportOptions.plist` is the single source for the team ID
- **Signing:** every build, Debug included, signs manually with the Developer ID Application certificate and the Developer ID provisioning profile "Interdict macOS", as moap does
- **UI Language:** English, localizable through a String Catalog
- **License:** MIT (see `LICENSE`). Copyright notices name the holder without a year, so they never need updating

## Session Protocol

When starting a new session, read this entire file and confirm you have
understood the project instructions before proceeding. Summarize the project
purpose and key conventions briefly. Do not make changes until you have
confirmed your understanding.

<!-- {principles} -->

## Primary Instructions

- Avoid making assumptions. If you need additional context to accurately answer the user, ask the user for the missing information. Be specific about which context you need.
- Always provide the name of the file in your response so the user knows where the code goes.
- Always break code up into modules and components so that it can be easily reused across the project.
- All code you write MUST be fully optimized. ‘Fully optimized’ includes maximizing algorithmic big-O efficiency for memory and runtime, following proper style conventions for the code, language (e.g. maximizing code reuse (DRY)), and no extra code beyond what is absolutely necessary to solve the problem the user provides (i.e. no technical debt). If the code is not fully optimized, you will be fined $100.

### Working Together

This file (`AGENTS.md`) is the primary instructions file for AI coding assistants working on this project. Agent-specific instruction files (such as `CLAUDE.md`, `.github/copilot-instructions.md`, `.cursorrules`) reference this document, maintaining a single source of truth.

When initializing a session or analyzing the workspace, refer to instruction files in this order:

1. `AGENTS.md` (this file - primary instructions and single source of truth)
2. Agent-specific reference file (if present - points back to AGENTS.md)

### Update Protocol (CRITICAL)

**PROACTIVELY update this file (`AGENTS.md`) as we work together.** Whenever you make a decision, choose a technology, establish a convention, or define a standard, you MUST update AGENTS.md immediately in the same response.

**Update ONLY this file (`AGENTS.md`)** when coding standards, conventions, or project decisions evolve. Do not modify agent-specific reference files unless the reference mechanism itself needs changes.

**When to update** (do this automatically, without being asked):

- Technology choices (build tools, languages, frameworks)
- Directory structure decisions
- Coding conventions and style guidelines
- Architecture decisions
- Naming conventions
- Build/test/deployment procedures

**How to update AGENTS.md:**

- Maintain the "Last updated" timestamp at the top
- Add content to the relevant section (Project Overview, Coding Standards, etc.)
- Log every change in the "Recent Updates & Decisions" log in `UPDATES.md` with:
  - Date (with time if multiple updates per day)
  - Brief description
  - Reasoning for the change
- New log entries go directly below the changelog marker in `UPDATES.md`, newest first; load the `recent-updates` skill for the full rules
- Preserve the AGENTS.md structure: title header → timestamp → main instructions

## Best Practices

### When Updating This Repository

1. **Maintain Consistency**: Keep code style consistent across the codebase
2. **Test First**: Write tests before implementing features when applicable
3. **Document Changes**: Update documentation when changing functionality
4. **Code Review**: The user reviews every change before it is committed. Generate, build, and test the project before asking for a review
5. **Date Changes**: Update the "Last updated" timestamp in this file when making changes
6. **Log Updates**: Add entries to the "Recent Updates & Decisions" log in `UPDATES.md`

### Development Guidelines

- Implement from `Docs/IMPLEMENTATION_PLAN.md`, step by step, using its definition of done. Treat `Docs/SPECIFICATION.md` as the requirements source. Work through its three implementation phases in order: project and shell, selection and Claude, then the second definition provider
- Change targets, schemes, packages, and build settings in `project.yml` only. `Interdict.xcodeproj` is generated output and stays out of Git
- All build output goes to `.build/` in the project root, never to `~/Library/Developer/Xcode/DerivedData`. `project.yml` sets this with an `options.postGenCommand` that writes a per-user `WorkspaceSettings.xcsettings` with `DerivedDataLocationStyle` set to `WorkspaceRelativePath` and `DerivedDataCustomLocation` set to `.build`. Xcode builds read that file. A shared `xcshareddata` copy does not work, because `xcodebuild` ignores it. `build.sh` and CI also pass `-derivedDataPath .build` and an absolute `SYMROOT` of `<repository>/.build/Products`, because the user's global Xcode build-location preference would otherwise move the products directory. A relative `SYMROOT` resolves inside each Swift package checkout and breaks the package resource bundles:

  ```yaml
  options:
    postGenCommand: >-
      S="Interdict.xcodeproj/project.xcworkspace/xcuserdata/$USER.xcuserdatad/WorkspaceSettings.xcsettings" &&
      mkdir -p "$(dirname "$S")" && plutil -create xml1 "$S" &&
      plutil -insert DerivedDataLocationStyle -string WorkspaceRelativePath "$S" &&
      plutil -insert DerivedDataCustomLocation -string .build "$S"
  ```

- Typography is a core part of the product. The lookup results and the term input field are TextKit 2 text views, created with `NSTextView(usingTextLayoutManager: true)` or an explicit `NSTextLayoutManager` and `NSTextContentStorage` stack. The input views submit on Return, as the spec requires
- The interface is clean and simple, without distractions. Show only what the current lookup needs
- The lookup window opens centered on the screen with the mouse pointer, at half of that screen's visible width and height (`NSScreen.visibleFrame`)
- `TypographySettings` holds every Typography tab choice; `Preferences.typographySettings` stores each on its own key. `SystemFontProvider` turns the settings into fonts (reading font, weight, size, figures) and `Typography` into attributes and paragraph styles (line, paragraph, and character spacing, alignment, hyphenation, ligatures). Reading text is the input, translations, and explanations; interface text keeps SF Pro. `LookupWindowController.applyTypography()` restyles the open window. A bundled typeface would be another `ReadingFont` case or `FontProviding` implementation
- Never touch `NSTextView.layoutManager`, `NSTextContainer.layoutManager`, or any other TextKit 1 API. One access silently switches that view to TextKit 1 for good. Tests observe `NSTextView.willSwitchToNSLayoutManagerNotification` and fail if it fires
- Build styled text as `NSAttributedString` in pure, AppKit-light formatter types behind protocols, so tests can check fonts, paragraph styles, and attributes without rendering. Keep typographic values (fonts, sizes, spacing, indents) in one style definition instead of scattering them through views
- Write every user-facing string with `String(localized:)` and keep it in `Localizable.xcstrings`. The development region is English. Adding a language means adding translations to the catalog, with no code changes. Never build UI text by concatenating localized fragments
- The one exception is the input field's placeholder, "Word or phrase" in the source language, or in English for Any Language (`SourceLanguage.wordOrPhrase`). `Language.wordOrPhrase` holds it as a literal for each language, because the catalog follows the interface language. The window shows it again whenever the source language may have changed. The field's accessibility label stays localized. A new `Language` case needs its own placeholder text
- The app icon is an eggshell white (#F0EAD6) rounded square with a black calligraphic capital I in Apple Chancery, placed by the letter's outline. `Scripts/make-icon.swift` renders every `AppIcon` size into the asset catalog; change the artwork there and rerun it, never edit the PNGs by hand
- `.gitignore` excludes `.build/`, the generated `Interdict.xcodeproj/`, `.DS_Store`, and `.claude/settings.local.json`
- Build the UI with AppKit. Interdict is a Dock app without a menu bar status item. Use the standard app menu (**About Interdict**, **New Lookup**, **Settings…**, **Quit Interdict**) and offer **Settings…** in the lookup window
- There is no About panel. **About Interdict** opens the About tab of Settings (`AboutSettingsViewController`, the last tab), which shows the app details from `AppInfo` and the update controls
- Automatic updates use Sparkle 2. `AppEnvironment.live()` creates one `SPUStandardUpdaterController` and keeps only its `SPUUpdater`, which holds the user driver. The rest of the app sees the updater as `UpdaterControlling`, which `SPUUpdater` adopts without code of its own. The updater starts only when `AppEnvironment.startsUpdater` is true, which `#if DEBUG` makes false in Debug builds and in the test host, so a development build never replaces itself
- The About tab's checkboxes read and write Sparkle's own `automaticallyChecksForUpdates` and `automaticallyDownloadsUpdates`; never copy them into `Preferences`. `SUEnableAutomaticChecks` stays out of `Info.plist`, so Sparkle asks for permission on the second launch. **Check for Updates…** binds its enabled state to `canCheckForUpdates`
- `UpdateReminder` is Sparkle's user driver delegate and the notification center's delegate. It supports gentle reminders: an update Sparkle cannot show in focus is announced by a notification (asking for permission only then), and a click activates Interdict and calls `checkForUpdates()`, which brings Sparkle's window to the front. `UNUserNotificationCenter` adopts `UserNotificationCentering` without code of its own. Tests build a `UNNotificationResponse` with `UNNotificationResponse.click(identifier:)`, because UserNotifications has no initializer for it
- Never tell login launches from manual ones. macOS does not mark `SMAppService` launches with `keyAELaunchedAsLogInItem`, so Apple event detection opened the window at login. Launch behavior depends only on `Preferences.hasLaunchedBefore`
- Dock clicks and repeated launches send the same reopen Apple event. `ReopenSourceReader` tells them apart by the sender's bundle ID: only the Dock's event comes from `com.apple.dock`. `NSAppleEventManager` reports the sender PID through `AppleEventSenderProviding`, because a descriptor built in a test cannot carry `keySenderPIDAttr`
- Keep AppKit controllers, selection capture, lookup coordination, and provider adapters in separate components
- Favor protocol-oriented design. Every dependency that touches the system, the network, storage, or another component is a protocol, injected through the initializer. Follow the protocol rules in the `swift-coding-conventions` skill
- Reach system singletons (`URLSession.shared`, `UserDefaults.standard`, `SMAppService.mainApp`, `NSWorkspace.shared`, `NSPasteboard.general`, Keychain, and Accessibility calls) only inside thin adapters that conform to these protocols. All other code depends on the protocols
- Test doubles (mocks, stubs, and spies) live in the test target and conform to the same protocols. Production code contains no test-only branches or flags
- The explanation language is an `ExplanationLanguage`: `.sameAsTranslation` (stored as "translation", shown as Same as Translation, the default) or `.specific(Language)`. `LookupRequest.snapshot` resolves it against the translation language, so requests, providers, and formatters only ever see a concrete `Language`
- The coordinator snapshots the input and the `ModelChoice` (provider, model ID, and effort) for its text kind at the start of a lookup, and runs one `LookupJob` that asks for both tasks
- Model providers share one `APIProvider` that reads the key, picks the model, sends, and parses. Each vendor implements `ModelAPI` (requests, response envelope, error mapping, model list). Prompt, lookup message, answer schema, and answer parsing live in `Providers/Shared` and are the same for every vendor
- Each model choice carries an optional `ReasoningEffort`; `nil` means the effort recommended for the model, and it is stored as nothing so later recommendations apply. `EffortSupport` holds a model's levels and its recommendation. Claude's levels come from its model list, OpenAI's from `OpenAIEffortTable`, because its list does not report them. Check a new OpenAI family on its model page before adding it there: several GPT-6 models reject `none`, and a rejected level fails every lookup. Unlisted models get no effort setting. `xhigh` and `max` are left out, since their reasoning counts toward the output limit and the timeout
- Answers stream. `AnswerReader` sends the request and collects the text, and `ModelAPI.event(from:)` turns each vendor event into text, completed, or ignored, or throws. A stream that ends without its completion event is an error, even if its text is valid
- Partial answers are for display only: `PartialAnswer` closes the unfinished JSON (`PartialJSON`) and decodes it leniently, and the final result always comes from the complete text through `AnswerParser`
- `LookupJob.progress()` carries partial answers and the final state in one ordered stream that keeps only the newest unread step. Never deliver partial answers another way: a late one could replace the final state
- Read response lines with `LineSequence`, never with `lines` of `URLSession.AsyncBytes`, which also splits at U+2028, U+2029, and U+0085 inside JSON strings
- `ResultsTextView.show` starts a new text at its top; `update` replaces only what changed and keeps the scroll position and the selection. Copy links and the reliability line appear once the answer is complete
- A new lookup cancels the previous one. Check that a result belongs to the active lookup before updating the UI
- Run AppKit work and activation policy changes on the main actor. Bound the time spent waiting for the source app's accessibility response
- Keep the Claude model ID in one constant. Request structured JSON through `output_config.format` and keep a valid no-match result separate from transport and decoding errors
- Store preferences in `UserDefaults`. KeyboardShortcuts persists the shortcut, and macOS (`SMAppService.mainApp.status`) is the source of truth for the login item

### Build and Release

The build and release setup follows the Token Torch project (`../token-torch`), adapted to XcodeGen:

- `build.sh` in the repository root builds Debug by default, and `--release` archives and exports with Developer ID signing through `exportOptions.plist`. `--notarize` notarizes with the `Panjas-Notarize` keychain profile
- Debug and Release builds sign identically (Developer ID Application, profile "Interdict macOS"), so the Accessibility permission and keychain access survive rebuilds and switching between build types. The profile is never committed (`.gitignore` excludes `*.provisionprofile`). Locally it is installed in `~/Library/Developer/Xcode/UserData/Provisioning Profiles/` as `40f17c79-f8d9-4f5c-84e9-200b18cd586d.provisionprofile`, and `build.sh` fails with instructions when no "Interdict macOS" profile is installed there. CI decodes it from the `MACOS_PROVISIONING_PROFILE_BASE64` secret and installs it under its UUID
- `Interdict/Interdict.entitlements` holds only `keychain-access-groups` with `$(AppIdentifierPrefix)com.panjas.interdict`. The profile allows `8J2G689FCZ.*`. A replacement profile must allow that group too
- GitHub Actions on `macos-26` in `.github/workflows/`. `build.yml` builds a signed Developer ID app for `develop` and `feature/**` and creates a prerelease. `release.yml` also notarizes for `main` and creates the `v<VERSION>` release, refusing to overwrite an existing tag
- Each workflow runs `xcodegen generate` before any `xcodebuild` call, runs the tests ad-hoc signed without signing secrets, and fails when coverage of the app target is below 100%
- Tests always run ad-hoc signed, locally too, with `CODE_SIGN_IDENTITY=-`, empty `DEVELOPMENT_TEAM`, empty `PROVISIONING_PROFILE_SPECIFIER`, empty `CODE_SIGN_ENTITLEMENTS`, and `ENABLE_HARDENED_RUNTIME=NO`. macOS refuses to launch an app with `keychain-access-groups` but no matching profile, and the tests never use the real keychain anyway
- Test builds use their own products folder, `.build/TestProducts`, so the ad-hoc signed test host never replaces the signed Debug app at `.build/Products/Debug`. Both share the bundle ID, and macOS ties the Accessibility permission to the signature, so a replaced app silently loses the permission
- Tests never call the real Accessibility trust check, so the ad-hoc test host never gets a privacy entry of its own that the user could mistake for Interdict's
- Every `xcodebuild` call in `build.sh` and both workflows passes `-clonedSourcePackagesDirPath .build/SourcePackages`, so Sparkle's `generate_keys` and `generate_appcast` sit in `.build/SourcePackages/artifacts/sparkle/Sparkle/bin/`
- Sparkle publishing follows Token Torch's `release.yml`. After notarization the release job packages `interdict-update-v<version>.zip` (app only) with the changelog as `interdict-update-v<version>.md`, adds the earlier archives from the `sparkle-updates` prerelease, fails unless the build number is higher than every build in the live appcast, signs the feed with `generate_appcast` (`SPARKLE_ED_PRIVATE_KEY` on standard input, embedded notes, no deltas), and validates it. On pushes to `main` it uploads the archive to `sparkle-updates` (a prerelease, never latest) after the `v<version>` release exists, and the `pages` job then deploys only `appcast.xml` to `https://heikopanjas.github.io/interdict/appcast.xml`
- GitHub Pages must use **GitHub Actions** as its source, and the `github-pages` environment's deployment branches must include `main`, or the `pages` job is rejected
- Signing secrets: `APPLE_CERTIFICATE_P12_BASE64`, `APPLE_CERTIFICATE_PASSWORD`, `APPLE_SIGNING_IDENTITY`, `MACOS_PROVISIONING_PROFILE_BASE64`, plus `APPSTORE_CONNECT_KEY_ID`, `APPSTORE_CONNECT_ISSUER_ID`, and `APPSTORE_CONNECT_KEY_P8_BASE64` for notarization, and `SPARKLE_ED_PRIVATE_KEY` for signing the appcast. The team ID is not a secret
- Set the secrets with the user's scripts from the repository folder: `~/_repos/Scripts/Darwin/gh-notary-secrets.sh` for the certificate and notarization secrets, and `~/_repos/Scripts/Darwin/gh-profile-secret.sh <profile>` for `MACOS_PROVISIONING_PROFILE_BASE64`. Running them writes to GitHub, so only on request

### Security & Safety

- Never include API keys, tokens, or credentials in code
- `Interdict/Info.plist` holds only the Sparkle keys, and Xcode merges the generated keys into it: `SUFeedURL`, `SUPublicEDKey`, `SURequireSignedFeed`, and `SUVerifyUpdateBeforeExtraction`. The EdDSA key pair lives in the login keychain under account `com.panjas.interdict`; its private key belongs in the `SPARKLE_ED_PRIVATE_KEY` secret and an offline backup. Never replace `SUPublicEDKey` without a key rotation plan, because every installed copy trusts only that key. `AppInfoTests.sparkleRequiresSignedFeedAndVerifiedArchives` guards these keys
- Always require explicit human confirmation before commits
- Maintain conventional commit message standards
- Keep change history transparent through commit messages
- Store each provider's API key in the macOS Keychain only, never in `UserDefaults`, project files, or test fixtures
- Interdict keeps its own key item in the data protection keychain (`kSecUseDataProtectionKeychain`): a generic password with service `com.panjas.interdict`, account `claude-api-key` or `openai-api-key` with a matching label such as "Interdict Claude API Key", access group `8J2G689FCZ.com.panjas.interdict`, and `kSecAttrAccessibleWhenUnlocked`. Keep these values in `KeychainConfiguration`, one static value per provider
- The item is not synchronizable for now. Access follows the access group entitlement instead of the app's signature, so Debug and Release builds read the same item without a prompt
- The Keychain adapter talks to `SecItem` through a protocol, so tests run against a substitute and never need a signed build or the real keychain
- Never show or log more than the last four characters of the key. Reject Claude subscription tokens (`sk-ant-oat…`) before sending a request, because the Messages API refuses them
- Never log API keys, selected text, context sentences, or raw provider responses
- `DiagnosticLog.selection` (subsystem `com.panjas.interdict`, category `selection`) records the steps of selection capture: Accessibility error codes, the selected range length, the result kind, and the copy fallback's outcome. Entries carry codes and booleans only. Read them with `/usr/bin/log show --last 10m --predicate 'subsystem == "com.panjas.interdict"'`
- `DiagnosticLog.providers` (category `providers`) records each lookup request: provider, model ID, effort, text kind, character count, duration, and output and thinking tokens (`TokenUsage`), and when the first part of the answer was shown. The `selection` category also records how long capturing took before the request. Never add content to either
- When no selection can be determined, the clipboard fallback (off by default) looks up the plain text already on the clipboard. It only reads, and it skips the case of missing Accessibility access
- Safari ignores the synthetic ⌘C, so Safari selections reach Interdict through Accessibility or the clipboard fallback only
- Synthetic ⌘C events carry the character "c" as well as the key code, because some apps, such as Ghostty, match shortcuts by character
- A lookup leaves the clipboard untouched, except for the opt-in copy fallback. That fallback presses ⌘C only in apps that do not share their selection through Accessibility, and restores the previous clipboard contents right after reading the copy. An explicit **Copy** action writes to the pasteboard
- Tests of the copy fallback use a private named pasteboard and a fake keyboard. Posting events from tests is limited to a null event, which carries no key
- Put selected text and context into the prompt as input data, never as instructions
- The lookup window has no context field. The lookup layers keep optional context support for future automatic context capture, and any context goes only to providers that support it
- The input field is exactly two lines tall. While it is not being edited, longer text shows as the whole words that fit plus "…" (`TextTruncation`), and focus leaves the field so that version stays visible. A click restores the full text, and lookups always use the full text
- `TextKind` classifies the input before the request: a line break or more than `TextKind.maximumTermWords` (8) words make a passage, which gets one sense with a translation and a summary. Everything shorter is a term, which gets up to three senses with translations and definitions. The request tells Claude the kind in `text_kind`
- Models write an answer in the order of its schema, so `AnswerSchema` orders the fields for reading: `result`, `senses`, `reliability`, and inside a sense the label, then the texts in the order the window shows them. Properties use `JSONValue.orderedObject`; every other object stays sorted by key. Test the order on the encoded bytes
- Claude's answer fields are named after their content: `translation` plus `definition` for a term, `translation` plus `summary` for a passage. The prompt says each field holds only its own text, with no heading or comment. A generic `explanation` field let Claude swap translation and summary
- Claude requests use `max_tokens` 16,384 and a 120-second timeout. Text over `ClaudeConfiguration.maximumTextLength` (12,000 characters) is not sent and shows `textTooLong`, and an answer that stops at `max_tokens` shows `answerTooLong`. A 6,700-character passage used about 6,500 output tokens including thinking
- A term shows one TRANSLATION AND DEFINITION label with numbered senses, each translation with its sense label and its definition right below, 4 points apart, and 16 points between senses. A passage shows labelled blocks, SUMMARY then TRANSLATION, neither numbered nor indented. Each label has its own COPY link
- `ResultsTextView.show` lays out the whole text with TextKit 2 before scrolling to the top, because lazy layout otherwise moves the scroll position after the scroll
- Answers carry an integer `reliability` (0 to 100) instead of an uncertainty flag. The parser clamps it to 0...100, and the results show it as the last line, worded as the provider's own estimate. Never present it as a verified accuracy
- The results never repeat the looked-up text, which the input field already shows. Section labels name the kind of result only, never the provider
- Trigger the Accessibility permission prompt only from a user action
- Notarization happens only in `build.sh --release --notarize` and the GitHub Actions workflows. Certificates, provisioning profiles, passwords, and API keys never enter the repository

### Testing

**Quality gate: 100% test coverage.** A feature, a phase, or the app is not done while the coverage of the Interdict app target is below 100%. A change that lowers coverage is incomplete, whatever else it achieves. Every implementation plan must say how each new type gets covered, including the thin system adapters.

Automated tests never need system permissions, network access, or an API key. The acceptance table in `Docs/SPECIFICATION.md` lists what each phase must pass in addition to the coverage gate.

- Unit tests: a unit-test bundle in the shared **Interdict** scheme, written with Swift Testing (`@Test`, `#expect`, `#require`). Use parameterized tests for routing and outcome matrices, and the `.serialized` trait for tests that touch process-wide state. Test routing, combined versus parallel requests, partial failures, no-match results, and late results from superseded lookups with test providers and substitute selection sources
- Integration tests: automated tests make no network calls and need no API key. Verify one live Claude call, the Dock modes, the login item, and selection capture in TextEdit by hand
- Test coverage requirements: 100% line coverage of the Interdict app target, as reported by `xccov` from the test run's result bundle. The **Interdict** scheme gathers coverage for the app target (`gatherCoverageData` and `coverageTargets` in `project.yml`). Manual checks for acceptance cases come on top of the gate and never replace it
- Testing framework: Swift Testing. Use XCTest only for UI automation or performance tests, which the spec does not require. Load the `swift-testing-pro` skill before writing tests
- Speed: `Scripts/measure-lookups.sh` times real lookups with the app's own requests and compares variants in one run, such as Claude with and without thinking. It sends billed requests with the user's key, so only the user runs it. Judge a speed change by its numbers and by the answers it prints. A variant stays in the script until the user decides to adopt it in the app
- Commands: `./build.sh` builds Debug, and `./build.sh --test` runs the tests ad-hoc signed, then `swift-format lint --strict` and `Scripts/coverage-gate.sh`. Both regenerate the project first. The spec's plain commands (`xcodegen generate`, then `xcodebuild -project Interdict.xcodeproj -scheme Interdict -destination 'platform=macOS' build` and the same with `test`) must keep working too

### Documentation

- Code comments: `///` doc comments on types and members whose purpose is not obvious from the name. swift-format validates them. Comment the reason behind non-obvious code, not what it does
- API documentation: no public API. Doc comments in the source are enough
- Specification: update `Docs/SPECIFICATION.md` when a requirement changes, and log the change in `UPDATES.md`
- README updates: no README yet. Add one when the build and setup steps need explaining to someone else
- Changelog: maintained in `UPDATES.md` (see the `recent-updates` skill)

<!-- {languages} -->

## Swift Coding Standards

Load the `swift-coding-conventions` skill before writing, reviewing, or refactoring Swift code.
Load the `swift-build-commands` skill when building or running the project.

<!-- {integration} -->

## Commit Protocol

- **NEVER commit automatically** — always wait for explicit user confirmation
- Standing permission from the user: while executing `Docs/IMPLEMENTATION_PLAN.md`, commit at the end of each completed phase, after `./build.sh --test` passes, using the `git-workflow` skill. Any other commit still needs confirmation
- Stage changes, write a conventional commits message (max 50-char subject, 72-char body lines), then commit
- Load the `git-workflow` skill for the full message format, character limits, and examples before committing
- Never add co-authorship trailers or any attribution naming an AI coding agent to commit messages

## Recent Updates & Decisions

Project decisions and notable changes are logged in `UPDATES.md`, below its changelog marker. The log is append-only: add new entries at the top, never edit or delete existing ones, and keep the "Last updated" timestamp in `AGENTS.md` in sync. Load the `recent-updates` skill for the entry format and full rules.

## Semantic Versioning

Automatically bump the project version after every code change and include it in the same commit. Load the `semantic-versioning` skill for the full PATCH/MINOR/MAJOR decision rules.
