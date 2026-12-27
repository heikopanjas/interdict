# Interdict Software Specification

## Product goal

Interdict is a native macOS app that translates and explains selected text when the user presses a global keyboard shortcut. It is designed for individual words, technical terms, idioms, and short phrases, and it also translates passages. Text with a line break or more than eight words counts as a passage: it gets a translation and a two-to-three-sentence summary. Shorter text counts as a term: it gets a translation and a definition, with up to three senses. Model lookups accept up to 12,000 characters. Longer text is not sent, and the window says so, as it does when the model's answer reaches the output limit. A compact lookup window shows the results. Claude and OpenAI answer through their APIs with the user's own keys. The user chooses one model for terms and one for passages. Each lookup is a single request to that model, so every translation stays grouped with its own definition or summary.

## Requirements and starting assumptions

| Status | Decision |
| --- | --- |
| Required | App name **Interdict**. Build the UI entirely with **AppKit** and generate the Xcode project with **XcodeGen**. |
| Required | Standard **Dock app**, with the Dock icon visible by default and a setting to hide it. Use standard AppKit menus when the app has a Dock icon. Interdict has no menu bar status item. |
| Required | Let the user choose whether Interdict launches at login. Default to off. |
| Required | Let the user choose a global lookup shortcut in Settings. Use Sindre Sorhus's **KeyboardShortcuts** package and its native AppKit recorder. |
| Required | One selectable model for terms (translation and definition) and one for passages (summary and translation). Every lookup is one request to the chosen model. |
| Starting assumption | Swift 6, macOS 15 or later, and an AppKit lookup panel centered on the screen at half of its width and height. The first release is intended for personal use. |
| Starting assumption | The languages are Chinese (Simplified), Chinese (Traditional), Dutch, English, French, German, Italian, Japanese, Korean, Polish, Portuguese, Russian, Spanish, Swedish, Turkish, and Ukrainian, identified by BCP 47 codes. The source language defaults to automatic. German is the initial choice for translation and explanation. |
| Starting assumption | Claude Haiku 5.5 is the initial model for terms and passages. OpenAI models are available once its key is saved. |

## Lookup workflow

1. The user selects a term in the active app and presses the global shortcut.
2. Interdict captures the selection before activating its own window. It displays the captured text and starts the lookup.
3. The window shows the looked-up text once, in the input field. The field shows two whole lines. While it is not being edited, longer text shows as the whole words that fit, followed by an ellipsis, and a click into the field brings back the full text, which every lookup uses. The window shows and each result as labelled blocks without the provider's name. A term shows one TRANSLATION AND DEFINITION label with numbered senses, each translation directly above its definition. A passage shows a SUMMARY block, then a TRANSLATION block. Each label has its own COPY link. Results are selectable and copyable. Escape closes the lookup window.
4. If Interdict cannot read a selection, it opens the window with a focused input field and a brief explanation. The user can type or paste text and press Return. Empty input leaves the app waiting for text. The empty field's placeholder says "Word or phrase" in the source language, such as "Wort oder Wendung" for German, and in English while the source is Any Language. It changes with the source language.
5. The lookup window has no context sentence field. The lookup layers still accept an optional context, so automatic context capture can use it later. Any context goes only to the selected providers that support it.

Opening Interdict explicitly from Finder, Spotlight, or the Dock opens or reveals the lookup window for manual entry. The title bar of the lookup window shows a language selector to the left of the Settings gear, such as "GERMAN → ENGLISH", set like the block labels and Copy links in capitals. Each language is a borderless pull-down menu of source or translation languages with the current one checked; a choice is saved at once, like the same settings in the Lookup tab, and the selector shows changes made in Settings when the window opens. The arrow swaps the two languages while the source is a specific language; with Any Language it is dimmed. The selector never changes the explanation language setting: definitions and summaries use the language set in Settings, and with Same as Translation, the default, they follow the translation language chosen here. The selector stays visible with the results, and a change while results show looks the visible text up again in the new languages. When no text was selected, or Interdict could not copy a selection with the Copy Selection Fallback, the window shows no hint text, only the empty input, because nothing selected is a normal situation. Each language name is a link that opens a menu of source or translation languages at the pointer; a choice is saved at once, like the same settings in the Lookup tab. The app's standard menu offers **New Lookup**, **Settings…**, and **Quit Interdict**. The lookup window also offers **Settings…**, so the user can reach Settings when the Dock icon is hidden. Keep Interdict running and the global shortcut active when its windows are closed. Provide a way to quit from Settings when the regular app menu is unavailable.

### Settings

| Setting | Behavior |
| --- | --- |
| **Lookup Shortcut** | Record a user-chosen global shortcut with `KeyboardShortcuts.RecorderCocoa`. A change applies immediately and persists across launches. The suggested initial shortcut is `⌃⌥⌘D`. If the chosen shortcut conflicts, keep the recorder usable and provide a clear way to choose another combination. |
| **Typography** | A Typography tab with every text setting TextKit 2 offers, saved across launches: reading font (New York, Georgia, Iowan Old Style, Charter, Palatino, Baskerville, Hoefler Text, SF Pro), translation weight, text size (scales all lookup window text), figures (lining or old-style, where the font has both), line spacing of definitions and summaries, paragraph spacing, character spacing of reading text, alignment (left or justified), hyphenation, and ligatures. A live preview shows a sample lookup in the chosen settings; Restore Defaults returns to the designed look. A change restyles the open lookup window at once. |
| **Show Dock Icon** | On by default. Apply changes immediately and restore the chosen setting at launch. |
| **Launch at Login** | Off by default. Reflect the actual login-item status reported by macOS. |
| **Terms, Passages** | Each is chosen in two steps in the Lookup tab: a provider, then one of its models. Providers without a saved key are disabled. The model menu lists only models that suit Interdict's API calls (see the adapters). Choosing a provider selects its preferred model: its default when listed, otherwise the first listed model. With exactly one saved key, Interdict selects that key's provider for both. The term model translates and defines terms; the passage model summarizes and translates passages. Claude Haiku 5.5 is the initial choice for both. |
| **Reasoning** | How much the term model and the passage model reason, each in a menu below its model. Recommended is the default and names the level recommended for the chosen model, such as "Recommended (Low)". The other entries are the levels the model accepts among None, Low, Medium, and High. Another model starts with its own recommended level. A model without a choice of levels shows Model Default, dimmed. |
| **Languages** | Choose Any Language (automatic detection) or one of the languages for the source. Choose the translation target and explanation language independently. The explanation language can also be Same as Translation, the default, which always uses the current translation target. |
| **API Keys** | One row per provider (Claude, OpenAI) in the API Keys tab: enter, replace, or remove the key. The row shows only the last four characters of a stored key. A saved or removed key reloads the model menus. |
| **Accessibility** | Display permission status and offer an action to open the macOS permission flow. |
| **Read Selected Text** | Off by default. When on, the shortcut reads the selected text of the active app through Accessibility. When off, Interdict reads neither the selection nor presses ⌘C; only the Clipboard Fallback, if on, supplies text. The checkbox sits directly above Copy Selection Fallback, which applies only while reading is on. |
| **Clipboard Fallback** | Off by default. Shown as "Look up the clipboard text when no selected text is available". When no selected text is available, because Read Selected Text is off or no selection was found, Interdict looks up the plain text on the clipboard. |
| **Copy Selection Fallback** | Off by default. When on, apps that do not share their selection through Accessibility get a ⌘C copy, and the previous clipboard contents are restored. |
| **About and Updates** | The last tab, About, replaces the standard About panel: **About Interdict** in the app menu opens it. It shows the icon, name, version with build number, and copyright, then **Check for Updates…** and Sparkle's two settings, automatic checks and automatic download and install. The checkboxes read and write Sparkle's own settings, and Sparkle asks for permission to check on the second launch. Debug builds never check, so the controls are disabled there with a note. |

### Dock visibility and login behavior

- Use the normal bundled-app configuration at launch. On the main thread, apply `.regular` when **Show Dock Icon** is on and `.accessory` when it is off via `NSApplication.setActivationPolicy(_:)`. Apply the saved preference during startup. If the policy change fails, show the effective state and keep the setting recoverable.
- Clicking the Dock icon brings up the lookup window. Opening the running app again, from Finder, Spotlight, or `open`, opens Settings, so Settings and **Quit Interdict** stay reachable even when the Dock icon is hidden. Both send the same reopen event, and only the Dock's comes from the Dock process. In both modes, the global shortcut opens the lookup window and its **Settings…** action can restore the Dock icon. Use standard AppKit app menus in regular mode.
- Use `SMAppService.mainApp` for **Launch at Login**. Register when the user turns the setting on and unregister when they turn it off. Read `.status` when Settings opens, after changes, and when returning from System Settings. Show **Approval Required** with an **Open Login Items Settings** action when macOS reports `.requiresApproval`. Surface registration errors and show the effective status.
- The first launch opens Settings for the initial setup. Every later launch, at login or by hand, starts the app quietly and registers the global shortcut. macOS does not mark `SMAppService` launches as login launches, so the app does not tell them apart. A launch by itself makes no provider request. Dock visibility and login registration are independent.

## Text selection and context

- Read the focused accessibility element via `kAXFocusedUIElementAttribute` and the selected text via `kAXSelectedTextAttribute`. Check trust using `AXIsProcessTrustedWithOptions`. Trigger the permission prompt only through a user action.
- Handle denied permission, an empty selection, unsupported attributes, and an unresponsive source app by showing manual input. Bound the time spent waiting for the source app and keep the UI responsive.
- The global shortcut reads only the explicit selection. Version 1 sends no sentence context. An explicit **Copy** action writes the selected result.
- When the selected text is missing, Interdict also reads the selected range and the text in it. Some apps expose only that. An empty range means nothing is selected. A missing range means the app does not share its selection, and the hint says so.
- By default, lookup leaves the clipboard untouched. The **Copy Selection Fallback** setting, off by default, lets Interdict copy the selection with ⌘C in apps that do not share it, such as some terminals. Interdict waits until the shortcut's modifier keys are released, reads the copied text, and restores the previous clipboard contents right away. When the app copies nothing, the clipboard stays untouched.
- When no selected text is available, because Read Selected Text is off or no selection was found, Interdict looks up the plain text already on the clipboard instead. The **Clipboard Fallback** setting, off by default, controls this. It reads the clipboard without changing it, and it does not apply when Accessibility access is missing, so the hint asking for that access stays visible.
- Send both capabilities the same original text and, where supported, the same supplied context. Strip surrounding whitespace as needed and preserve casing, punctuation, and internal whitespace.

## Provider routing and results

At the start of a lookup, snapshot the input and the model for its text kind: the term model for a term, the passage model for a passage. The coordination layer receives the original text, optional source language, optional context sentence, translation target, and requested explanation language, and sends them in one request that asks for the translation and the definition or summary together.

| Outcome | Required behavior |
| --- | --- |
| The model answers | Show each translation grouped with its own definition (terms) or the summary and translation blocks (passages). |
| The model finds no match or fails | Show the no-match or error state in the lookup's single section. |

The definition always concerns the **original term**, even when the explanation is in another language. The model's output is labeled as a definition for terms and a summary for passages.

With context, the model should choose the sense that fits the sentence and explain it briefly. Without context, the model can provide up to three common senses for an ambiguous term, with a translation and explanation for each sense when both tasks are requested. It can answer no match. Every answer carries a `reliability` score from 0 to 100, the model's own estimate of how likely the answer is correct, guided by bands in the prompt (90 to 100 established meaning, 70 to 89 clear meaning with alternative translations or a rare term, 40 to 69 ambiguous or specialized text, below 40 a guess). The results end with "RELIABILITY 85%, AS ESTIMATED BY CLAUDE", set in capitals like the block labels and Copy links, always naming the model provider, because the score is a self-assessment, not a verified measure.

### Claude adapter

- Use Foundation and `URLSession` to call `POST https://api.anthropic.com/v1/messages`. Use `claude-haiku-5-5` initially and keep the model ID in one place.
- Request structured JSON via `output_config.format`. A combined result can contain an ordered list of senses, with a translation and short explanation for each. Single-purpose requests ask only for the chosen task. Distinguish a valid no-match result from a transport or decoding failure.
- The answer schema lists its fields in reading order, because models write them in that order: the result, the senses, then the reliability. A term's sense holds its label, translation, and definition, a passage's its label, summary, and translation.
- Treat selected text and the context sentence as input data in the prompt. Use a self-contained request containing the text and language preferences.
- Use the user's existing Claude Console API key. To draw on the user's Ultra credits, the key belongs to the Console organization already linked to the subscription.
- Show actionable errors for a missing or rejected key, a usage limit, a transient network failure, or an unusable response. Key errors link to Settings. **Try Again** reruns the visible input.

### OpenAI adapter

- OpenAI uses the Responses API, `POST https://api.openai.com/v1/responses`, with structured output through `text.format`. It sends the key as a bearer token and shares Claude's prompt, lookup message, and answer schema.
- The model menus come from `GET /v1/models` and show only suitable models. Claude: models whose `capabilities` report structured outputs and low effort. OpenAI: GPT-4o, GPT-4.1, GPT-5 and later, and the o-series, without o1-mini, o1-preview, the first GPT-4o snapshot, and audio, realtime, image, search, deep-research, computer-use, and pro variants; a dated snapshot is hidden when its alias is listed; newest first.
- The recommended effort is low for Claude and for OpenAI models that reason at medium effort by default (o1, o3, o4, GPT-5 with mini and nano, GPT-5.5, GPT-5.6, and GPT-6), because lookups should be quick. It is none for GPT-5.1, GPT-5.2, and GPT-5.4, which do not reason by default. Other OpenAI models get no reasoning setting.
- OpenAI has no initial model. A lookup with no chosen model asks the user to choose one in Settings.

### Concurrency and storage

- Answers stream in from both providers, and the window shows them as they arrive. A term appears field by field, a passage flows. The scroll position and a selection stay while the text grows. COPY links and the reliability line appear once the answer is complete. An answer that breaks off is replaced by the error state.
- A new lookup supersedes the previous one. Cancel pending work when it is superseded or the lookup window closes. Before updating the UI, check that the result belongs to the active lookup. An error in one task leaves the other task free to finish.
- Store application preferences in `UserDefaults`. Use the package's shortcut persistence and macOS as the source of truth for login registration. Store each provider's API key as its own item in the macOS Keychain.
- Keep inputs and results in memory for the current session. Keep keys, selected text, context, and raw provider responses out of logs, project files, and test fixtures. Each lookup stays with the providers chosen for it.

## Project setup

- Use `project.yml` as the source of truth for targets, schemes, deployment target, build settings, and packages. Generate `Interdict.xcodeproj` from it and keep the generated project out of version control.
- Create the **Interdict** macOS app target and an XCTest target under a shared scheme named **Interdict**. Use `NSApplication` and an AppKit app delegate. Configure the Dock icon in the app asset catalog.
- Declare **KeyboardShortcuts** as a Swift package in XcodeGen. Use `KeyboardShortcuts.RecorderCocoa` in the AppKit Settings window. Register the named shortcut with the package so it can be used while other apps are active.
- Keep AppKit controllers, accessibility selection capture, lookup coordination, and provider adapters independent enough to test with substitute selection sources and providers. The Claude adapter can call the provider directly for personal use.
- Verify the first implementation on macOS with Xcode and XcodeGen. If a project already exists, use its bundle identifier and applicable project settings. Treat signing for public distribution as a separate step.

```sh
xcodegen generate
xcodebuild -project Interdict.xcodeproj -scheme Interdict -destination 'platform=macOS' build
xcodebuild -project Interdict.xcodeproj -scheme Interdict -destination 'platform=macOS' test
```

## Implementation and acceptance

1. **Project and shell** — Generate the Xcode project. Implement the Dock app, lookup window, Settings, configurable global shortcut, Dock visibility, and login switch. Verify window access in both Dock modes with a test provider.
2. **Selection and Claude** — Capture the selection before activation. Add Keychain storage, single and combined Claude lookups, structured output, and result states.
3. **Second definition provider** — Added macOS Dictionary, removed again in 0.13.0 when each lookup moved to one model so translations stay grouped with their definitions.

| Case | Expected result |
| --- | --- |
| Fresh install and first launch | Settings opens. The Dock icon is visible and Launch at Login is off. Later launches open no window. A Dock click brings up the lookup window, and opening the running app again from Finder opens Settings. |
| Toggle **Show Dock Icon** | Turning it off removes the icon and turning it on restores it immediately. The preference survives a relaunch. With the icon hidden, opening the app from Finder opens Settings, and the global shortcut reaches it through the lookup window. |
| Record a different shortcut | The new shortcut works while another app is active. The old shortcut stops triggering Interdict. The new shortcut survives a relaunch. |
| Toggle **Launch at Login** | The installed app starts on the next login when enabled and macOS has approved it. With the setting off, it does not start via login-item registration. Check both with macOS window restoration disabled and verify that hiding the Dock icon does not affect login registration. |
| System Settings changes the login item | Returning to Interdict reflects the actual macOS status. Approval-required and failed registration states are visible. |
| Press the shortcut with text selected in TextEdit | The selected text appears in the lookup window. The original selection and clipboard are preserved. |
| Copy Selection Fallback on, text selected in a terminal that hides its selection | The selected text appears in the lookup window, and the clipboard holds its previous contents again. |
| No selection, denied accessibility permission, or incompatible source app | Manual input opens with a relevant hint. No provider request starts until the user supplies text and submits it. |
| Claude selected for both tasks | One HTTP request per lookup. `yield` shows up to three senses, each with its translation and explanation. |
| OpenAI model chosen for terms | One request to that model per term lookup. Each translation is grouped with its own definition. |
| Provider fails or finds no match | The section shows the error or no-match state. The chosen models remain in effect. |
| Long passage | The summary and then the translation appear while the answer is still arriving. Scrolling and selecting work meanwhile. |
| Two rapid lookups | A late result from the first lookup cannot overwrite the second. |
| Change preferences and relaunch | Model and language settings persist. Each API key can be retrieved from the Keychain, replaced, and removed. |
| Update found by a scheduled check | Sparkle shows it when it can show it in focus. Otherwise a notification announces it, and a click opens Sparkle's update window in front. Permission for notifications is asked only when the first update is announced. |
| Generate, build, and test | All three commands succeed on macOS. Automated tests for routing, partial failures, and late results use test providers and require no API key. Verify one live Claude call manually. |

## Future additions

OpenAI-compatible APIs, which will bring back Mistral, DeepL as an additional translation provider, a structured local Wiktionary dictionary, optional automatic context capture, and a cache keyed by providers, languages, input, and sentence context.

## References

- [XcodeGen project specification](https://yonaskolb.github.io/XcodeGen/Docs/ProjectSpec.html)
- [Sindre Sorhus's KeyboardShortcuts package, AppKit recorder](https://github.com/sindresorhus/KeyboardShortcuts#cocoa)
- [AppKit activation policies](https://developer.apple.com/documentation/appkit/nsapplication/activationpolicy-swift.enum)
- [Service Management and login items](https://developer.apple.com/documentation/servicemanagement/smappservice)
- [Accessibility attributes](https://developer.apple.com/documentation/applicationservices/carbon_accessibility/attributes)
- [Accessibility permission](https://developer.apple.com/documentation/applicationservices/1459186-axisprocesstrustedwithoptions)
- [Claude Messages API](https://platform.claude.com/docs/en/api/messages)
- [Claude structured outputs](https://platform.claude.com/docs/en/build-with-claude/structured-outputs)
- [Claude Haiku 5.5](https://platform.claude.com/docs/en/models/haiku-5-5/overview)
- [Claude API credits](https://platform.claude.com/docs/en/about-claude/api-credits-for-subscribers)
- [OpenAI Responses API](https://platform.openai.com/docs/api-reference/responses)
