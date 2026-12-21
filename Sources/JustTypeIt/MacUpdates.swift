import Sparkle

/// Sparkle owns the persisted schedule, signed-feed validation, download, and install on normal quit.
@MainActor
final class MacUpdates: NSObject, SPUUpdaterDelegate {
    static let shared = MacUpdates()
    private lazy var controller = SPUStandardUpdaterController(startingUpdater: false, updaterDelegate: self, userDriverDelegate: nil)

    func start() {
        controller.updater.clearFeedURLFromUserDefaults()
        controller.startUpdater()
    }
    var enabled: Bool {
        get { controller.updater.automaticallyChecksForUpdates }
        set {
            controller.updater.automaticallyChecksForUpdates = newValue
            controller.updater.automaticallyDownloadsUpdates = newValue
        }
    }

    // Never invoke the immediate-install handler. Typing, AI work and open panels are left alone.
    func updater(_ updater: SPUUpdater, willInstallUpdateOnQuit item: SUAppcastItem, immediateInstallationBlock: @escaping () -> Void) -> Bool { true }
}
