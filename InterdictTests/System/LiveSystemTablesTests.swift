import ApplicationServices
import KeyboardShortcuts
import Testing

@testable import Interdict

/// The live tables hold plain references to system functions. Building them must not call those functions.
@MainActor
struct LiveSystemTablesTests {
    @Test func liveTablesCanBeBuilt() {
        _ = SecItemAPI.live
    }

    @Test func liveShortcutRegistryAcceptsAHandler() {
        // A name without a stored shortcut registers no system hotkey, so the live call is safe to run.
        ShortcutRegistry.live.onKeyDown(KeyboardShortcuts.Name("interdictTestsUnassigned"), {})
    }

    @Test func accessibilityTrustCheckWithoutPromptIsSafe() {
        // Without options the check never prompts, so the live call is safe to run.
        _ = AccessibilityAPI.live.isProcessTrusted(nil)
    }
}
