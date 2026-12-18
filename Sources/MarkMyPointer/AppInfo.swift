import AppKit

/// Product and company details. The single place to change names, links and version display.
enum AppInfo {
    static let name = "MarkMyPointer"
    static let company = "Synbus Solutions"
    static let website = URL(string: "https://synbussolutions.com")!
    static let websiteLabel = "synbussolutions.com"
    /// Latest published release. The update check reads only this one public endpoint.
    static let latestReleaseAPI = URL(string: "https://api.github.com/repos/singhsumi01/markmypointer/releases/latest")!
    static let releasesPage = URL(string: "https://github.com/singhsumi01/markmypointer/releases/latest")!
    /// How often the automatic check runs, in seconds (once a day).
    static let updateInterval: TimeInterval = 24 * 60 * 60

    /// Version comes from the bundle, which scripts/bundle.sh fills from its VERSION setting.
    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
    }
    static var build: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "–"
    }
    static var copyright: String {
        "© \(Calendar.current.component(.year, from: Date())) \(company). All rights reserved."
    }
}

/// Menu and alert copy, in one place.
enum Copy {
    static let ringOn = "Ring on"
    static let navRing = "Ring"
    static let systemFont = "System font"
    /// Shown under the app name in the Settings sidebar.
    static let sidebarTagline = "See your pointer, every time."
    static let navCursor = "Cursor"
    static let navMotion = "Motion"
    static let navWhen = "When it shows"
    static let navGeneral = "General"
    static let navAbout = "About"
    static let stepWelcome = "Welcome"
    static let stepLook = "Look"
    static let stepMotion = "Motion"
    static let stepStart = "Start"
    static let stepFinish = "Finish"
    static let skipSetup = "Skip setup"
    static let getStarted = "Get started"
    static let continueStep = "Continue"
    static let finishSetup = "Finish"
    static let back = "Back"
    static let spotlight = "Spotlight Pointer"
    static let hideSpotlight = "Hide Spotlight"
    static let copyPreset = "Copy Preset Link"
    static let checkForUpdates = "Check for Updates…"
    static let updateAvailable = "Update available"
    static let upToDateTitle = "You have the latest version"
    static let updateFailedTitle = "Could not check for updates"
    static let updateFailedDetail = "Check your internet connection and try again."
    static let viewRelease = "View Release"
    static let notNow = "Not now"
    static let applyPreset = "Apply this preset?"
    static let apply = "Apply"
    static let cancel = "Cancel"
    static let ringHidden = "Ring hidden"
    static let whenIdle = "when idle"
    static let always = "always"
    static let pressToShow = "press"
    static let showRing = "Show Ring"
    static let hideRing = "Hide Ring"
    static let settings = "Settings…"
    static let welcome = "Welcome…"
    static let quit = "Quit \(AppInfo.name)"
}
