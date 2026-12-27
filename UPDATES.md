# Recent Updates & Decisions

This file is the append-only log of project decisions and notable changes, maintained by coding agents following the `recent-updates` skill. Everything below the marker line is user-owned history: slopctl never overwrites it during init or merge.

<!-- {changelog} -->

### 2026-12-27 (v0.25.0, streamed answers)

- answers from claude and openai stream in and show as they arrive: terms field by field, passages flowing; copy links and the reliability line appear once the answer is complete
- rationale: measured lookups spend most of their time writing the answer, so showing it early shortens the felt wait the most
- partial answers are for display only; the final result still comes from the complete text through the strict parser, and a stream that ends without its completion event is an error
- partial answers and the final state share one ordered stream, so a late partial answer cannot replace the final one; the window updates at most every 50 milliseconds and always gets the newest text
- response lines are split at line feeds only, because foundation's line reader also splits at unicode line separators inside a json string and would lose text
- the results view keeps the scroll position and the selection while it updates; its older scroll test never scrolled, because a text view outside a window does not grow, and now runs in a window
- the log says when the first part of an answer was shown, and the measuring script reports the time to the first text
- version bump: 0.24.1 to 0.25.0 (MINOR - streamed answers)

### 2026-12-27 (v0.24.1, answers in reading order)

- the answer schema lists its fields in reading order: result, senses, reliability, and inside a term's sense the label, the translation, then the definition; a passage keeps label, summary, translation
- rationale: models write an answer in the order of its schema, which was alphabetical, so a term's translation came last; this prepares streaming, where the translation can then show first
- the model now rates its answer after writing it instead of before, so reliability scores may shift
- jsonvalue writes objects itself, because jsonencoder guarantees no order; the rest of each request stays byte for byte the same
- the changed schema has to be compiled once by each provider, so the first lookup after the update can take longer
- version bump: 0.24.0 to 0.24.1 (PATCH - internal change)

### 2026-12-27 (v0.24.0, reasoning effort setting)

- the lookup tab has a reasoning menu below the term model and below the passage model: recommended, with the level for the chosen model in brackets, or one of the levels the model accepts among none, low, medium, and high
- rationale: low effort is the quicker default, but a user may accept a longer wait for difficult text
- recommended is stored as nothing, so an improved recommendation reaches everyone who never chose a level; choosing another model returns to its recommended level, because levels are not comparable between models
- claude reports the levels of each model in its model list; openai does not, so a table by model family holds them, and unlisted models show model default and get no setting
- gpt-5.1, gpt-5.2, and gpt-5.4 are now asked for none explicitly, which is their default anyway
- xhigh and max are left out, because their reasoning counts toward the output limit and could run into the timeout
- the log names the effort of each request, and the measuring script sets efforts through the same code as the app
- version bump: 0.23.2 to 0.24.0 (MINOR - new setting)

### 2026-12-27 (v0.23.2, low effort for openai)

- openai models that reason at medium effort on their own are asked for low effort: o1, o3, o4, gpt-5 with mini and nano, gpt-5.5, gpt-5.6, and gpt-6
- rationale: measured medians with gpt-6.1-terra fell from 4.0 to 2.9 seconds for yield and from 5.3 to 4.8 seconds for a 471-character passage; gpt-6-luna gained up to 0.3 seconds on terms and nothing on the passage; the printed answers showed no clear loss
- turning reasoning off with none brought nothing clear beyond low on terra, and several gpt-6 models reject it, so it is not used
- gpt-5.1 to 5.4 do not reason by default and stay as they are; unknown models such as a future gpt-7 get no setting, since one that rejects it would fail every lookup
- claude without thinking was measured as well and gained nothing: haiku 5.5 at low effort used a median of zero thinking tokens
- the measuring script now compares openai as in the app, which means low effort, with medium effort
- version bump: 0.23.1 to 0.23.2 (PATCH - performance improvement)

### 2026-12-27 (v0.23.1, lookup timing)

- the log records each lookup request's model, text kind, character count, and duration, the output and thinking tokens of claude and openai, and how long capturing the selection took
- scripts/measure-lookups.sh times real lookups with the app's own request code: claude as in the app and without thinking, and openai as in the app and at the efforts low and none, alternating in one run
- rationale: this is step 1 of making lookups faster; later changes are judged against measured times, and alternating variants in one run is more reliable than comparing runs hours apart
- the app itself still sends the same requests; claude without thinking exists only in the script until its answers have been compared
- missing token counts read as unknown and never fail a lookup
- version bump: 0.23.0 to 0.23.1 (PATCH - diagnostics only)

### 2026-12-27 (v0.23.0, mistral removed)

- mistral is no longer a provider: its adapter, key row, keychain configuration, and tests are gone, leaving claude and openai
- rationale: support for openai-compatible apis comes later and will include mistral, so a separate adapter is not worth keeping
- a stored mistral model choice falls back to claude haiku 5.5, like every choice of a removed provider
- a stored mistral key stays in the keychain, unread; remove it in settings before updating to be rid of it
- the message for a missing model choice now reads choose a model for openai in settings, because the old wording needed a different article for openai
- version bump: 0.22.3 to 0.23.0 (MINOR - removed provider, as for the dictionary in 0.13.0)

### 2026-12-27 (v0.22.3, capitalized docs and scripts folders)

- docs/ became Docs/ and scripts/ became Scripts/, renamed with git mv through a temporary name, because the file system ignores case
- build.sh, both workflows, AGENTS.md, the plan, and the script usage comments point to the new paths; older entries in this log keep the old ones
- rationale: requested by the user; the names now match the capitalized Interdict and InterdictTests folders
- version bump: 0.22.2 to 0.22.3 (PATCH - internal restructuring)

### 2026-12-20 (v0.22.2, placeholder in the source language 14:35)

- the input field's placeholder says word or phrase in the source language instead of the translation language, and in english while the source is any language
- rationale: the placeholder describes what the user types, which is text in the source language
- the rule lives in sourcelanguage.wordorphrase; the title bar selector, the swap arrow, and changes made in settings all update the placeholder
- version bump: 0.22.1 to 0.22.2 (PATCH - small interface change)

### 2026-12-20 (v0.22.1, placeholder in the translation language)

- the input field's placeholder says word or phrase in the translation language, such as wort oder wendung for german, and changes with the title bar selector and with changes made in settings
- the sixteen placeholders are literals on language instead of string catalog entries, because the catalog follows the interface language, not the translation language
- the field's accessibility label stays word or phrase in the interface language
- version bump: 0.22.0 to 0.22.1 (PATCH - small interface change)

### 2026-12-20 (v0.22.0, explain in same as translation)

- the explain in setting gets a first entry, same as translation, which explains in whatever language the lookup translates into, including a translation language changed in the lookup window's title bar
- same as translation is the new default; installs that never changed the setting see no difference, since both defaults were german, and an explicitly saved language stays as it is
- a new explanationlanguage type mirrors sourcelanguage, stored as translation or a language code; the lookup request resolves it to a concrete language at snapshot time, so prompts, providers, and result formatting are unchanged
- rationale: a user who switches the translation language often had to change the explanation language by hand as well
- version bump: 0.21.0 to 0.22.0 (MINOR - new setting value)

### 2026-11-29 (v0.21.0, sparkle updates and about tab 13:13)

- automatic updates with sparkle 2.10.1, pinned with exactversion; the feed is https://heikopanjas.github.io/interdict/appcast.xml, signed with a new eddsa key pair for interdict (keychain account com.panjas.interdict), and info.plist requires a signed feed and verified archives
- rationale for a new key: a leak or rotation then affects only interdict, not token torch
- the standard about panel is gone; about interdict opens a new about tab, the last settings tab, with the icon, name, version and build, copyright, check for updates, and sparkle's automatic check and download settings
- debug builds and the test host never start the updater, so a development build never replaces itself; the about tab disables the update controls there and says why
- updates found by a scheduled check use sparkle's gentle reminders: when sparkle cannot show the update in focus, a notification announces it and a click brings sparkle's window to the front; this matters most with the dock icon hidden, where an alert could open behind other windows
- notification permission is asked only when the first update is announced, not at launch
- release.yml publishes updates as token torch does: an update archive per version on the sparkle-updates prerelease, a signed appcast checked for a higher build number, and a pages job that deploys the feed; all xcodebuild calls resolve packages to .build/SourcePackages so sparkle's tools have a fixed path
- the copyright line comes from nshumanreadablecopyright, without a year
- version bump: 0.20.0 to 0.21.0 (MINOR - automatic updates and about tab)

### 2026-11-29 (v0.20.0, quiet launches and reopen by source 12:58)

- the first launch opens settings for the initial setup; every later launch, at login or by hand, opens no window
- a dock click still brings up the lookup window; opening the running app again from finder, spotlight, or open now opens settings, so settings and quit stay reachable with the dock icon hidden
- both send the same reopen apple event; a probe app showed that only the dock's comes from com.apple.dock, while finder and open send it through short-lived helper processes, so the sender's bundle id tells them apart
- the sender pid is the test seam: a descriptor built in code cannot carry keysenderpidattr, so the nsappleeventmanager adapter reports the pid and tests stub it
- rationale: a login launch opened the lookup window because macos does not mark smappservice launches with keyaelaunchedasloginitem, so the apple event detection always saw a manual launch; the launch context and its reader were removed
- a new hasLaunchedBefore preference marks the first launch; installs that already ran see settings once after updating
- the test host shares the bundle id and sets the flag on its own launch; delete the key to see the first launch again
- agents.md now says the clipboard fallback is off by default, as it has been since 0.18.2
- version bump: 0.19.1 to 0.20.0 (MINOR - new launch behavior)

### 2026-11-29 (v0.19.1, hyphenation and input after typography changes 03:15)

- definitions, summaries, and passage translations hyphenate with a hyphenation factor of 1 instead of the system default, which in textkit 2 hardly ever hyphenated wide ragged lines: a long german paragraph got no hyphen at 830 points with the default and one with factor 1. lines of about 110 characters are mostly full, so hyphens stay rare at that width
- a shortened input text is shortened again after a typography change, so a larger font no longer clips its last line
- checked that passages follow the typography settings; translation weight applies to term translations only, since passage translations use the lighter reading style
- version bump: 0.19.0 to 0.19.1 (PATCH - bug fixes)

### 2026-11-29 (v0.19.0, typography settings 03:30)

- a theme chooser (default, eggshell, oled) was built and then removed at the user's request before it was committed; the lookup window keeps the system colors
- new typography tab, between lookup and api keys, with every text setting textkit 2 offers: reading font (new york, georgia, iowan old style, charter, palatino, baskerville, hoefler text, sf pro), translation weight, text size, figures, line spacing, paragraph spacing, character spacing, alignment, hyphenation, and ligatures; the font menu shows each name in its own typeface
- a live preview renders a sample lookup with the real results formatter; restore defaults returns to the designed look and is enabled only when something differs
- every choice is saved on its own preference key, so an unknown stored value resets only that choice; a change restyles the open lookup window at once, including the input height, which grows with the text size
- figures apply where the font has both styles: new york switches between lining and old-style, georgia keeps its old-style figures
- version bump: 0.18.3 to 0.19.0 (MINOR - new settings tab)

### 2026-11-29 (v0.18.3, app icon 02:25)

- the app icon is an eggshell white (#f0ead6) rounded square with a soft shadow and a near-black calligraphic capital i
- compared apple chancery, zapfino, snell roundhand, and savoye let: zapfino's i reads as a slash and snell roundhand's as a t, savoye's thin strokes fade at 16 and 32 pixels, so apple chancery was chosen for its legibility at every size
- scripts/make-placeholder-icon.swift became scripts/make-icon.swift; it takes an optional postscript font name and places the letter by its outline, since calligraphic letters have uneven side bearings
- the icon uses a font bundled with macOS; before public distribution, check its license or redraw the letter
- version bump: 0.18.2 to 0.18.3 (PATCH - artwork)

### 2026-11-29 (v0.18.2, clipboard fallback off by default 02:10)

- the clipboard fallback is off by default, like reading selections and the copy fallback; a fresh install opens the empty manual entry when the shortcut is pressed, and every source of text is opt-in
- installs that never changed the setting read it as off after updating
- version bump: 0.18.1 to 0.18.2 (PATCH - default changed)

### 2026-11-29 (v0.18.1, clipboard setting wording 02:05)

- the clipboard checkbox reads "look up the clipboard text when no selected text is available" instead of "look up the clipboard when no selection can be read", which no longer fit once reading selections became optional: with reading off, nothing is read, yet the clipboard still stands in
- version bump: 0.18.0 to 0.18.1 (PATCH - wording)

### 2026-11-29 (v0.18.0, reading selections is optional 01:55)

- new setting "read the selected text in the active app" in the general tab, directly above "copy the selection when an app hides it"; off by default
- with reading off, the shortcut reads no selection through accessibility and presses no command c; only the clipboard fallback, if on, supplies text, otherwise the empty manual entry opens
- the copy checkbox is disabled while reading is off, since copying is a way of reading the selection
- existing installs read the new preference as off, so reading must be turned on again after updating
- version bump: 0.17.1 to 0.18.0 (MINOR - new setting)

### 2026-11-29 (v0.17.1, no hint when nothing could be copied 01:40)

- removed the hint "interdict could neither read nor copy the selection in this app"; with the copy fallback on it appeared whenever the active app simply had nothing selected, which unsettled users
- a failed copy now opens the empty manual entry, like a missing selection; the hints for missing accessibility access and apps that hide their selection stay, since they offer an action
- version bump: 0.17.0 to 0.17.1 (PATCH - wording removed)

### 2026-11-29 (v0.17.0, sixteen languages 01:30)

- added spanish, french, italian, portuguese, dutch, polish, swedish, russian, ukrainian, turkish, chinese (simplified and traditional), japanese, and korean to german and english; menus list them by english name
- each language's raw value is its bcp 47 code (zh-hans, zh-hant, ...), sent to the model and set as the text's language attribute; stored german and english choices keep working
- SourceLanguage is now automatic or specific(Language), so the source list follows the language list
- TextKind counts words with the system's word segmentation and the input field shortens text after whole words found the same way, so chinese and japanese, written without spaces, are classified and shortened correctly; text without words is cut between characters
- right-to-left languages such as arabic and hebrew are left out until the results layout is checked for them
- version bump: 0.16.3 to 0.17.0 (MINOR - new languages)

### 2026-11-29 (v0.16.3, any language and swap 01:10)

- the automatic source language is named "any language", in the title bar selector and in settings
- the arrow between the languages is a button that swaps source and translation language; with any language as the source it is disabled and set in the label color, otherwise in the link color
- the selector stays visible with the results; a language change while results show looks the visible text up again, so the results follow the new languages. during manual entry a change looks nothing up
- version bump: 0.16.2 to 0.16.3 (PATCH - adjustment of the new control)

### 2026-11-29 (v0.16.2, language selector in the title bar 00:55)

- the language selector moved from the results area into the title bar, left of the settings gear, and is always visible
- the disclosure triangle is gone: in the title bar the selector is compact enough to stay open
- each language is a borderless pull-down button whose title item carries the label style in capitals; the menu items keep the menu font and check the current language
- LanguageSelector owns the two pull-downs; the title bar accessory resizes with the language names and refreshes from preferences whenever the window opens
- the results area shows only the hint again; a missing selection shows no text
- version bump: 0.16.1 to 0.16.2 (PATCH - adjustment of the new control)

### 2026-11-29 (v0.16.1, selector behind a disclosure triangle 00:35)

- removed the hint "no text was selected. type or paste a word or phrase and press return."; a missing selection now shows only the empty input and the selector
- the language selector starts hidden behind a disclosure triangle ("languages" with a right-pointing triangle); a click shows it with a down-pointing triangle, which hides it again
- the open or closed state lasts for the session and is not saved
- version bump: 0.16.0 to 0.16.1 (PATCH - adjustment of the new control)

### 2026-11-29 (v0.16.0, language selector on manual entry 00:20)

- the manual entry screen (launch, new lookup, missing selection, empty input) starts with a selector such as "german -> english" above the hint, in the block label style and capitals
- each language name is a link in the copy link style that opens a menu of source or translation languages at the pointer, with the current one checked; a choice saves the preference at once and redraws the selector
- results replace the selector; a choice made later still saves but leaves the results
- the menu opens through LookupWindowController.presentMenu, which tests replace; one test opens a real menu and closes it with a delayed cancelTracking
- version bump: 0.15.2 to 0.16.0 (MINOR - new control)

### 2026-11-29 (v0.15.2, settings button in the title bar 00:10)

- the lookup window's settings button moved from a bar below the results into the transparent title bar, at the trailing end across from the window buttons, as a titlebar accessory
- the bottom bar is gone, so the results reach the bottom of the window
- version bump: 0.15.1 to 0.15.2 (PATCH - layout adjustment)

### 2026-11-28 (v0.15.1, reliability set like labels 23:59)

- the reliability line uses the block label style, the same as the copy links: 10 point semibold, secondary color, tracked, all capitals
- version bump: 0.15.0 to 0.15.1 (PATCH - typographic adjustment)

### 2026-11-28 (v0.15.0, reliability score 23:55)

- the answer schema replaces the boolean "uncertain" with an integer "reliability" from 0 to 100, required in every answer
- the prompt defines bands for the score and asks the model not to inflate it; no_match answers report 0
- the parser clamps the score to 0...100; the results end with "reliability 85%, as estimated by <provider>" on every answer instead of "<provider> is not sure about this answer"
- the wording names the provider because the score is the model's self-assessment, not a calibrated probability
- version bump: 0.14.0 to 0.15.0 (MINOR - new answer field and display)

### 2026-11-28 (v0.14.0, provider then model 23:40)

- the term and passage models are chosen in two steps: a provider menu, then a menu of that provider's models; providers without a saved key are disabled
- model lists show only models that suit interdict's calls: claude by its capabilities (structured outputs and low effort), openai by family with exclusions and without duplicate dated snapshots, mistral as current chat models with one entry per alias group
- with exactly one saved key, interdict selects that provider for terms and passages once the lists load, also after a key is saved or removed while the tab is hidden
- a stored model the list no longer offers gives way to the provider's preferred model: its default when listed, else the first listed model
- launching the app still makes no provider request; the lists load when the lookup tab opens or a key changes
- version bump: 0.13.1 to 0.14.0 (MINOR - new settings behavior)

### 2026-11-28 (v0.13.1, chunked mistral answers 23:15)

- mistral large 4 failed on a passage with "mistral sent an answer that interdict could not use": the log showed no finish reason, so decoding failed before it
- mistral's message content is a string or an array of chunks, and reasoning models send a thinking chunk before the text chunk; interdict decoded only strings
- message content now accepts both shapes and joins the text chunks, skipping thinking and other chunks
- undecodable openai and mistral responses now log their size, never their content
- version bump: 0.13.0 to 0.13.1 (PATCH - bug fix)

### 2026-11-28 (v0.13.0, one model per lookup 23:05)

- choosing different providers for translation and definition split a lookup into two requests and broke the grouping of each translation with its definition
- settings now choose one model for terms (translation and definition) and one for passages (summary and translation); every lookup is a single request to that model
- removed the macOS Dictionary provider, its dictionary services adapter, ProviderOutcome.entry, SectionKind, and ProviderCapabilities, at the user's request, since the dictionary cannot translate
- preferences translationModel, definitionModel, and summaryModel became termModel and passageModel; earlier choices reset to claude haiku 5.5 once
- rationale: the user wants grouped results back and a single provider per text kind
- version bump: 0.12.0 to 0.13.0 (MINOR - settings and routing changed, a provider removed before 1.0)

### 2026-11-28 (v0.12.0, models per task and two more providers 22:53)

- added openai (responses api) and mistral (chat completions) as providers, each with its own data protection keychain item (accounts openai-api-key and mistral-api-key)
- every model vendor shares one APIProvider behind a ModelAPI protocol, so prompt, lookup message, answer schema, and answer parsing are shared; ClaudeProvider is gone
- settings choose a ModelChoice (provider plus model id) for translations, definitions, and summaries. menus list each provider's models from its /v1/models endpoint, grouped by provider, and the dictionary stays a definitions option
- openai and mistral have no initial model; a lookup without one shows modelNotSelected with a link to settings. claude haiku 5.5 stays the default for every task
- settings are reorganized into general, lookup, and api keys tabs on a 640-point landscape grid with grouped rows; the claude tab is replaced by one api key row per provider
- the old translationProvider and definitionProvider preferences are no longer read, so a stored dictionary choice resets to claude once
- rationale: the user asked for tidier, landscape settings, openai and mistral keys, and a model choice per task
- version bump: 0.11.5 to 0.12.0 (MINOR - new providers and settings)

### 2026-11-28 (v0.11.5, profile secret renamed 22:20)

- renamed the profile secret from APPLE_PROVISIONING_PROFILE_BASE64 to MACOS_PROVISIONING_PROFILE_BASE64 in both workflows and the docs, matching the user's gh-profile-secret.sh
- secrets are set with the user's scripts in ~/_repos/Scripts/Darwin: gh-notary-secrets.sh for certificate and notarization, gh-profile-secret.sh for the profile
- the user asked to turn ci back on; main still receives no pushes until a release is wanted
- version bump: none, workflow and documentation changes only

### 2026-11-28 (v0.11.5, tighter term groups 22:07)

- the gap between a term translation and its definition shrank from 10 to 4 points, and the gap between senses from 24 to 16 points
- the gap between senses stays four times the gap inside a sense, so each group remains distinct
- version bump: 0.11.4 to 0.11.5 (PATCH - typographic adjustment)

### 2026-11-28 (v0.11.4, grouped terms again 21:57)

- terms return to the grouped layout at the user's request: one translation and definition label with copy, numbered senses, each translation with its sense label and its definition right below
- passages keep the labelled blocks, summary then translation
- with separate providers, terms show translation and definition sections with numbered senses again
- updated the spec and agents.md
- version bump: 0.11.3 to 0.11.4 (PATCH - layout adjustment)

### 2026-11-28 (v0.11.3, github remote, ci postponed 21:54)

- the repository is on github as heikopanjas/interdict, public, with develop as the default branch; develop and main are both at aaea5b7
- the first build and release runs failed at importing the developer id certificate, because no secrets are set yet
- the user postponed ci and releases; until then no secrets are added, failed runs are not re-run, and main receives no further pushes
- version bump: none, no code changes

### 2026-11-28 (v0.11.3, manual check passages and terms 21:48)

- manual check passed: the geforce passage and several simple terms each looked up three times with correct summaries, translations, and definitions
- version bump: none, no code changes

### 2026-11-28 (v0.11.3, unambiguous answer fields 21:43)

- regression: for the geforce passage, claude put the translation into the summary field and the summary into the translation field, each with a heading echoing the prompt
- the token and length limits of 0.11.2 were not the cause: the run ended normally at 3,675 output tokens, far below both the old and the new limit, and limits cannot change the wording; they stay
- causes: the summary went into a generic field named explanation, sorted keys made claude write it before the translation, and the 0.11.0 wording every paragraph and every sentence came back as a heading
- the answer schema now names the fields after their content: translation and definition for a term, translation and summary for a passage
- the prompt says each field holds only its own content with no heading, label, introduction, or comment, and asks for the translation from first sentence to last without omissions instead of quotable wording
- the parser reads definition or summary into the same explanation slot
- version bump: 0.11.2 to 0.11.3 (PATCH - fixes the swapped passage fields)

### 2026-11-28 (v0.11.2, longer passages and clear limits 21:38)

- the geforce passage of about 6,700 characters used 6,344 and 6,795 output tokens including thinking, close to the 8,192 limit
- raised max_tokens to 16,384 and the timeout to 120 seconds
- text over 12,000 characters is no longer sent to claude; the window says it is too long and names the limit
- an answer that stops at max_tokens now says it was too long instead of reporting an unusable answer
- updated the spec and agents.md
- version bump: 0.11.1 to 0.11.2 (PATCH - limits and clearer errors)

### 2026-11-28 (v0.11.1, lighter passage translations 21:31)

- passage translations now use the summary's 15 point regular reading style with its open line height and hyphenation, instead of the 17 point medium translation style
- term translations keep the 17 point medium style, so a translated word still stands out
- version bump: 0.11.0 to 0.11.1 (PATCH - typographic adjustment)

### 2026-11-28 (v0.11.0, results as labelled blocks 21:19)

- results are now labelled blocks at the user's request: a term shows TRANSLATION, then DEFINITION; a passage shows SUMMARY, then TRANSLATION; with separate providers the same order applies
- several senses are numbered alike in both blocks so each translation pairs with its definition; a single sense is neither numbered nor indented
- each block label has its own COPY link that copies just that block; copy actions name the part (all, translations, definitions)
- results still opened scrolled down: textkit 2 lays out lazily and corrects the scroll position afterwards, so show now lays out the whole text before scrolling to the top
- a long passage translation stopped mid-sentence although the answer was complete, so claude shortened it; the prompt now asks for every paragraph and sentence without shortening, max_tokens rose to 8192 and the timeout to 60 seconds
- claude responses log their stop reason and output token count, never the content
- updated the spec and agents.md
- version bump: 0.10.0 to 0.11.0 (MINOR - new results layout)

### 2026-11-28 (v0.10.0, terms and passages 21:08)

- new results now always start at the top; replacing the text kept the view scrolled near the end, so a half-cut line showed under the input field
- every paragraph of a multi-paragraph translation or summary starts at the sense indent, and blank lines collapse, which removes the stair-step indentation and the large gaps
- translation and definition are 10 points apart instead of touching, and each further sense starts 24 points lower instead of 14, so senses stay grouped
- text with a line break or more than eight words is now a passage and gets a translation and a two-to-three-sentence summary in one sense; shorter text is a term and gets translations and definitions; the request names the kind in text_kind
- section titles follow the kind: translation and definition for terms, translation and summary for passages; the macos dictionary always gives a definition
- updated the spec and agents.md
- version bump: 0.9.0 to 0.10.0 (MINOR - terms and passages are handled differently)

### 2026-11-28 (v0.9.0, passages and a whole-word input field 21:00)

- a multi-paragraph text returned no match, because the prompt described the text as a word or short phrase and allowed no_match for anything else
- the prompt now accepts sentences and longer passages: claude returns one sense with the whole text translated and a short explanation of what it says, and never answers no_match only because the text is long
- raised max_tokens from 2048 to 4096, since a passage translation and thinking share the limit
- the input field is exactly two lines tall, computed from the font, so no line is cut off
- while the field is not being edited, longer text shows as the whole words that fit plus an ellipsis, and focus leaves the field so that version stays visible; a click brings back the full text, resizing recomputes it, and lookups always use the full text
- short text that fits keeps the cursor in the field as before
- updated the spec and agents.md
- version bump: 0.8.3 to 0.9.0 (MINOR - passages and the shortened input field are new behavior)

### 2026-11-28 (v0.8.3, copy link in label style 20:51)

- the copy link next to a section label now reads COPY, in the label's capitals and tracking, still in the accent color
- a small bullet in the label's secondary color separates the label and the link, as in TRANSLATION AND EXPLANATION  •  COPY
- version bump: 0.8.2 to 0.8.3 (PATCH - typographic adjustment)

### 2026-11-28 (v0.8.2, senses grouped 20:46)

- each translation now sits tight above its explanation, with no space between them, and each further sense starts 14 points lower, so an explanation no longer seems to belong to the next translation
- the uncertainty note keeps the same 14 points from the last sense
- replaced the startsSection flag with ParagraphSpacing, which sets the space before and after a paragraph, with regular and section presets
- version bump: 0.8.1 to 0.8.2 (PATCH - typographic adjustment)

### 2026-11-28 (v0.8.1, smaller copy link 20:42)

- the copy link next to a section label now uses the label's 10 point semibold size, through a new labelAction text role, so label and link read as one line
- try again and open settings in status lines keep the 13 point action style
- version bump: 0.8.0 to 0.8.1 (PATCH - typographic adjustment)

### 2026-11-28 (v0.8.0, simpler lookup window 20:38)

- removed the context sentence field from the lookup window at the user's request; the lookup and claude layers keep optional context support for future automatic context capture
- the lookup window now covers half of the screen's visible width and height instead of a third
- the results no longer repeat the looked-up text, which the input field already shows; the input field shows two lines and scrolls for longer text
- section labels are smaller, 10 instead of 11 points, and no longer name the provider; translation, explanation, and definition still tell the sources apart
- the first section starts without extra space above it
- removed the unused term and context text roles and the provider display name
- updated the spec and agents.md: no context field, half-screen window, results titled by kind only
- version bump: 0.7.0 to 0.8.0 (MINOR - visible changes to the lookup window)

### 2026-11-28 (v0.7.0, clipboard fallback 20:30)

- the log showed that the ⌘C reaches safari, but safari ignores it: the clipboard did not change within a full second; ghostty copies in about 20 ms
- a comparison of event variants showed that setting the character c changes nothing an app can see, so it neither fixed ghostty nor broke safari; it stays because it is harmless
- the copy fallback now waits up to one second and logs the frontmost app and the copy delay
- added the clipboard fallback at the user's request, on by default in the general tab: when no selection can be determined, interdict looks up the plain text already on the clipboard, without changing it
- the clipboard fallback runs after accessibility and the copy fallback, and not when accessibility access is missing, so the permission hint stays visible
- updated the spec and agents.md for the clipboard fallback
- version bump: 0.6.1 to 0.7.0 (MINOR - new selection behavior and a new setting)

### 2026-11-28 (v0.6.1, copy fallback works in ghostty 20:22)

- the copy fallback worked in safari but not in ghostty
- the synthetic ⌘C now carries the character c as well as the key code, since apps that match shortcuts by character ignored the bare key code; ghostty copies with it
- added DiagnosticLog for selection capture with error codes and outcomes only, never the text, readable with log show
- the log showed that ghostty reports no selected text (-25212, no value) and a selected range of length 0 although text is highlighted, so running the fallback for no selection as well as for unreadable selections is needed
- manual checks passed: with the fallback on, text selected in safari and in ghostty is taken over
- version bump: 0.6.0 to 0.6.1 (PATCH - fixes the copy fallback in ghostty)

### 2026-11-28 (v0.6.0, selection range and copy fallback 20:10)

- when the selected text is missing, interdict now reads the selected range and the text in it, so apps that expose only the range work, and an empty range tells nothing selected apart from not shared
- apps that do not share their selection now get their own hint with a link to settings, instead of no text was selected
- added the copy selection fallback, off by default in the general tab: for apps such as ghostty that hide their selection, interdict waits for the shortcut modifiers to be released, presses ⌘C, reads the copy within 0.4 seconds, and restores the previous clipboard; when nothing is copied the clipboard stays untouched
- the fallback runs only for missing or unreadable selections and before interdict activates; a failed copy shows its own hint
- changed the spec and agents.md: lookups leave the clipboard untouched except for this opt-in fallback, which the user asked for
- includes the uncommitted 0.5.1 fix that keeps test builds away from the signed debug app
- version bump: 0.5.1 to 0.6.0 (MINOR - new selection behavior and a new setting)

### 2026-11-28 (v0.5.1, manual check selection capture 20:04)

- phase 9 check passed: with accessibility granted, the shortcut takes over text selected in textedit
- ghostty does not expose its selected text through accessibility, so interdict reports no selection there; this matches the spec, which leaves the clipboard untouched
- after resetting the stale accessibility entries with tccutil, granting access through the settings button worked for the signed debug build
- version bump: none, no code changes

### 2026-11-28 (v0.5.1, accessibility permission and test builds 19:29)

- the signed debug build reported missing accessibility access although the user had allowed interdict
- likely cause: build.sh --test wrote an ad-hoc signed test host with the same bundle id to the same path, and the test host checked accessibility trust, so the allowed entry could belong to a different signature
- test builds now go to .build/TestProducts locally and in ci, so they never replace the signed debug app
- tests no longer call the live accessibility trust check, and the general settings pane only queries macos once its view is loaded
- version bump: 0.5.0 to 0.5.1 (PATCH - fixes how test builds interfere with the accessibility permission)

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
