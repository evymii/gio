import FirebaseCore
import FirebaseInAppMessaging
import FirebaseInstallations

/// Firebase In-App Messaging: popups, banners and cards you design in the Firebase console
/// (Engage → Messaging → New campaign → In-App Messaging). They appear when an Analytics event
/// fires, with no new build. Use trigger `home_open` (Home shown to a signed-in player), or
/// `check_in` / `quest_claim` (see Telemetry). Avoid `on_foreground`: it fires during the splash,
/// while messages are still suppressed, so the message is skipped on a cold start.
enum InAppMessages {
    /// UserDefaults key for the player's "Hide announcements" choice (read by @AppStorage on Home).
    static let mutedKey = "gios.announcements.muted"
    static var isMuted: Bool { UserDefaults.standard.bool(forKey: mutedKey) }

    private static var signedIn = false
    private static var onboarding = false

    /// Keep messages away from login, the first-time "pick a name" step, and players who muted them.
    static func update(signedIn: Bool, onboarding: Bool) {
        self.signedIn = signedIn
        self.onboarding = onboarding
        apply()
    }

    /// The bell menu on Home: hide or show announcements (remembered across launches).
    static func setMuted(_ muted: Bool) {
        UserDefaults.standard.set(muted, forKey: mutedKey)
        apply()
    }

    /// The bell menu's "Show announcement": unmutes, then fires the same trigger Home uses, so a
    /// campaign triggered by `home_open` shows again (still subject to its frequency limit).
    static func showAgain() {
        setMuted(false)
        guard FirebaseApp.app() != nil else { return }
        InAppMessaging.inAppMessaging().triggerEvent("home_open")
    }

    #if DEBUG
    /// Firebase shows each campaign once per frequency window and remembers it in these (SDK-internal)
    /// UserDefaults keys. Clearing them makes campaigns eligible again after the app is reopened.
    /// Debug/demo only — the key names belong to the Firebase SDK and may change.
    static func resetShownCampaigns() {
        let d = UserDefaults.standard
        ["firebase-iam-message-impressions", "firebase-iam-last-impression-timestamp",
         "firebase-iam-last-fetch-timestamp"].forEach(d.removeObject(forKey:))
    }
    #endif

    private static func apply() {
        guard FirebaseApp.app() != nil else { return }
        InAppMessaging.inAppMessaging().messageDisplaySuppressed = !signedIn || onboarding || isMuted
    }

    #if DEBUG
    /// Prints this install's ID — paste it in the console's "Test on device" to preview a campaign.
    static func printInstallationID() {
        guard FirebaseApp.app() != nil else { return }
        Task {
            if let id = try? await Installations.installations().installationID() { print("FIREBASE_INSTALLATION_ID \(id)") }
        }
    }
    #endif
}
