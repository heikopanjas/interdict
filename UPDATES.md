# Recent Updates & Decisions

This file is the append-only log of project decisions and notable changes, maintained by coding agents following the `recent-updates` skill. Everything below the marker line is user-owned history: slopctl never overwrites it during init or merge.

<!-- {changelog} -->

### 2026-11-28 (v0.5.0, phase 8 macos dictionary provider 17:50)

- added the macos dictionary provider, which defines the whole original term with the active system dictionaries, ignores context and languages, and reports a missing or empty entry as no match
- the placeholder provider is gone; the live registry holds the claude and dictionary providers
- end-to-end tests cover claude for translation with the dictionary for definition: one translation-only claude request, the dictionary gets the original term, each section shows its source, and either provider can fail or find nothing without blocking the other
- the spec's plain xcodegen, build, and test commands pass with developer id signing, 213 tests in 45 suites, and write nothing to the default derived data folder
- spec phase 3 is complete in code; plan phase 9 lists the checks only the user can do before 1.0.0
- version bump: 0.4.0 to 0.5.0 (MINOR - the dictionary provider is new user-visible behavior)

### 2026-11-28 (v0.4.0, phase 7 claude provider 17:48)

- added the claude provider: one messages api request per lookup with structured output, api version 2026-10-21, claude-haiku-5-5, effort low, max_tokens 2048, and no sampling, thinking, or fallback fields
- the lookup reaches claude as a json object in the user message, so the user's text cannot leave its field; the system prompt treats every field as data
- responses skip thinking blocks, keep at most three senses without context and one with context, and map refusals, max_tokens, and malformed answers to their own errors
- http errors map by error type first and status second; messages never include the key, the text, or a response body
- added the lookup settings tab for providers and languages and the claude tab, which saves, replaces, and removes the key and shows only its last four characters
- the live claude provider uses an ephemeral url session, so no response is cached on disk
- the lookup tab already offers macos dictionary, backed by the placeholder provider until phase 8
- request bodies use a small JSONValue type, so the only encoding failure, a value such as nan, is testable
- spec phase 2 is complete in code; the live claude call is a manual check in plan phase 9
- version bump: 0.3.0 to 0.4.0 (MINOR - claude lookups are new user-visible behavior)

### 2026-11-28 (v0.3.0, phase 6 selection capture 17:43)

- the shortcut reads the focused element's selected text through accessibility off the main actor, with a 0.25 second messaging timeout per call, before interdict shows or activates anything
- a captured selection is looked up right away; denied permission, no selection, and unreadable apps open manual entry with their own hint
- added the accessibility row to the general tab and the hint link, both asking for access with the prompt option and opening the privacy pane, only from a user action
- kAXTrustedCheckOptionPrompt is a global that swift 6 rejects as shared mutable state, so its documented value AXTrustedCheckOptionPrompt is used
- lookups never touch the clipboard, which a test checks for the whole shortcut flow
- version bump: 0.2.0 to 0.3.0 (MINOR - selection capture is new user-visible behavior)

### 2026-11-28 (v0.2.0, phase 5 app shell 17:40)

- added the lookup window: term and context input, results, a settings button, escape to close, and placement at a third of the screen under the pointer
- added the main menu with interdict, file, edit, and window menus, the app delegate, and the composition root AppEnvironment
- an explicit launch opens manual entry, a login launch stays quiet, reopening reveals the window, and closing the last window keeps the app running
- added the settings window with the general tab: lookup shortcut recorder, dock icon, launch at login with approval and error states, and quit
- the global shortcut ⌃⌥⌘D opens manual entry until selection capture arrives in phase 6, and both providers are placeholders that send nothing until phases 7 and 8
- window and controller types own their windows instead of subclassing nswindowcontroller, so no coder initializers need coverage
- spec phase 1 is complete in code; its manual checks are listed in plan phase 9
- version bump: 0.1.5 to 0.2.0 (MINOR - first user-visible behavior)

### 2026-11-28 (v0.1.5, phase 4 typography and text views 17:34)

- added text roles, the system font provider with new york for reading text and sf pro for interface text, and typography as the single source of fonts, colors, spacing, hyphenation, and language tags
- added the results and hint formatters, result actions as interdict-action links, and the error messages with their actions
- added the textkit 2 results view and input view, which submits on return, moves focus on tab, cancels on escape, pastes plain text only, and shows a placeholder while empty
- view tests fail if any text view falls back to textkit 1
- the right-hand side of ?? counts as its own line for coverage, so fallbacks that tests never reach were rewritten as if-let blocks
- version bump: 0.1.4 to 0.1.5 (PATCH - internal types without user-visible behavior)

### 2026-11-28 (v0.1.4, phase 3 lookup coordination 17:28)

- added the provider protocol with typed LookupError throws, provider queries, and the provider registry
- LookupJob splits a request into one combined job or one job per task, and passes the context only to providers that support it
- LookupCoordinator runs the jobs in a task group, updates each section on its own, and drops results of superseded or cancelled lookups through a generation number
- the planned SpyProvider became part of StubProvider, which records its queries, and TextRoutingProvider lets two lookups get different answers in ordering tests
- guards that could never fail were removed instead of being left uncovered, and the coordinator tests passed 20 repeated runs
- version bump: 0.1.3 to 0.1.4 (PATCH - internal types without user-visible behavior)

### 2026-11-28 (v0.1.3, phase 2 preferences and domain model 17:26)

- added languages, provider ids and capabilities, and preferences with defaults and fallbacks for unknown stored values
- added the lookup input with trimming, the request snapshot, senses, outcomes, errors, and section states
- added the keychain store for the data protection keychain item and the api key format checks
- lookup errors gained keychainUnavailable and lost the planned dictionaryUnavailable, because dictionary services has no failure path
- a dictionary merge closure only runs on key collisions and stayed uncovered, so the keychain store merges with a loop
- version bump: 0.1.2 to 0.1.3 (PATCH - internal types without user-visible behavior)

### 2026-11-28 (v0.1.2, phase 1 system boundaries 17:23)

- added protocols with empty system conformances for user defaults, the pasteboard, url opening, the activation policy, the login item, http, notifications, and apple events
- added function tables for SecItem, Accessibility, Dictionary Services, and KeyboardShortcuts registration, plus the launch context reader
- added test doubles and private user defaults and pasteboards for tests
- a reference to a static method compiles into a hidden closure that counts toward coverage, so the login items opener became a static protocol requirement that SMAppService meets, and the live shortcut registry is called with an unassigned name
- version bump: 0.1.1 to 0.1.2 (PATCH - internal types without user-visible behavior)

### 2026-11-28 (v0.1.1, phase 0 project foundation 17:20)

- added project.yml with the interdict app and unit-test targets, the shared scheme with coverage for the app target, and keyboardshortcuts pinned to 3.1.0
- every build signs with developer id application and the interdict macos profile, and the entitlements file carries only the interdict keychain group
- added build.sh with debug, test, release, and notarize modes, plus scripts/coverage-gate.sh, which fails below 100% line coverage and lists the uncovered functions
- added the placeholder app icon, rendered by scripts/make-placeholder-icon.swift, which has to be compiled because the swift interpreter cannot link appkit
- added the build and release workflows from token torch with xcodegen, the profile secret, lint, and the coverage gate, and without sparkle and pages
- symroot must be absolute: a relative value resolves inside each package checkout and breaks the keyboardshortcuts resource bundle
- the signed app with its keychain entitlement launches as the test host, so the spec's plain xcodebuild commands work as well as the ad-hoc test build
- version bump: 0.1.0 to 0.1.1 (PATCH - infrastructure without user-visible behavior)

### 2026-11-28 (v0.1.0, unattended run check 17:15)

- verified that developer id code signing, the installed profile, ssh commit signing, package access, and actionlint all work without a prompt
- input views get plain-text paste from pasteboard type restrictions instead of a paste override, so no test reads the general pasteboard
- the placeholder icon check uses assetutil instead of looking at the app
- rationale: the user is away, and any keychain, privacy, or passphrase prompt would stall the plan
- version bump: none, no code changes

### 2026-11-28 (v0.1.0, profile stays out of git and phase commits 17:12)

- reversed committing the provisioning profile: it is installed in xcode's provisioning profiles folder and the repository copy is deleted
- .gitignore excludes every provisionprofile file
- build.sh checks for the installed interdict macos profile, and ci decodes it from the new APPLE_PROVISIONING_PROFILE_BASE64 secret and deletes it after the run
- the user gave standing permission to commit at the end of each plan phase with the git-workflow skill, so version bumps move from every step to every phase
- rationale: the user does not want the profile in git, and phase commits let the plan run without stopping after every step
- version bump: none, no code changes

### 2026-11-28 (v0.1.0, developer id profile and keychain group 17:10)

- the user added the developer id provisioning profile interdict macos, moved to signing/Interdict_macOS.provisionprofile and committed, since it holds no secret
- every build, debug included, signs manually with developer id application and that profile, as moap does
- the entitlements file holds only keychain-access-groups with interdict's own group 8J2G689FCZ.com.panjas.interdict
- the api key moves from the login keychain to the data protection keychain in that access group, still not synchronizable
- tests run ad-hoc signed without entitlements everywhere, because macos refuses to launch an app whose restricted entitlements have no matching profile
- build.sh and ci install the profile under its uuid when it is missing
- rationale: one signature for all builds keeps accessibility and keychain access across rebuilds, and the access group removes the keychain prompt between build types
- version bump: none, no code changes

### 2026-11-28 (v0.1.0, implementation plan 17:06)

- added docs/IMPLEMENTATION_PLAN.md with ten phases of steps an agent can complete without interaction, each with a definition of done
- the plan maps the spec's three phases onto phases 0 to 8 and collects the user-only checks in phase 9
- defined four patterns that make system boundaries coverable without side effects: empty conformance extensions, function tables, read-only smoke tests, and private pasteboards and defaults
- pinned KeyboardShortcuts to 3.1.0, the newest release, which renames the default shortcut parameter to initial
- the claude contract uses api version 2026-10-21, structured outputs, effort low, no sampling or fallback fields, and maps refusals and http errors to lookup errors
- the version reaches project.yml through a preGenCommand that writes .build/Version.xcconfig from VERSION, tested with xcodegen 2.49.0
- build.sh and ci pass -derivedDataPath .build and SYMROOT so the app lands at a fixed path despite the global xcode build-location preference
- rationale: the user wants phases that can run step by step without interaction, and the 100% coverage gate needs a coverage plan for every system api
- version bump: none, no code changes

### 2026-11-28 (v0.1.0, own api key item 16:57)

- replaced the shared moap key item with interdict's own item from the start
- the key is a generic password in the login keychain, service com.panjas.interdict, account claude-api-key, not synchronizable and without an access group
- dropped the keychain-access-groups entitlement, the provisioning profiles, and the ci profile step this would have needed
- kept the protocol-wrapped SecItem adapter, the four-character display limit, and the subscription token check
- rationale: sharing moap's item needs provisioning profiles locally and in ci, which is more setup than one extra key entry is worth
- version bump: none, no code changes

### 2026-11-28 (v0.1.0, shared api key with moap 16:55)

- during development interdict reads and writes moap's anthropic key item in the shared access group 8J2G689FCZ.com.panjas.moap
- service, account, and access group stay in one keychain configuration value, so the later move to interdict's own item changes only that value
- the keychain adapter wraps SecItem behind a protocol so tests never touch the real keychain
- adopted moap's rules to show at most the key's last four characters and to reject subscription tokens before sending
- rationale: the user's key already lives in moap's item and syncs through icloud, so development needs no second copy
- version bump: none, no code changes

### 2026-11-28 (v0.1.0, typography scope and window size 16:52)

- results, input, and context fields all use textkit 2 text views
- fonts start as system fonts behind one font provider, so a bundled typeface can replace them later
- the dictionary entry stays plain text, set with the shared typography
- the lookup window opens centered on the screen with the pointer, at one third of its visible width and height, updated in the spec
- rationale: the user wants a clean, simple interface without distractions and full typographic control over all text
- version bump: none, no code changes

### 2026-11-28 (v0.1.0, textkit 2 for typography 16:48)

- adopted textkit 2 for all text layout and display, with lookup results in textkit 2 text views
- banned textkit 1 api access, because one call to layoutManager silently and permanently switches a text view to textkit 1
- styled text comes from pure formatter types with one shared style definition, so tests can check attributes without rendering
- rationale: typography is a core part of the product and needs textkit 2 paragraph, font, and layout control
- version bump: none, no code changes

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
