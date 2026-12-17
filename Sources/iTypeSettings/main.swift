import Cocoa
import Foundation

final class SettingsHelperAppDelegate: NSObject, NSApplicationDelegate {
    private var closeCheckTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Request fresh live diagnostics from the resident iType IME process
        ITypeIPC.post(ITypeIPC.requestMetrics)

        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleHelperActivate(_:)),
            name: Notification.Name("com.iType.app.helperActivate"),
            object: nil
        )

        // Watch window close notifications to auto-exit cleanly so 0 bytes remain resident
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAnyWindowClosed(_:)),
            name: NSWindow.willCloseNotification,
            object: nil
        )

        let args = CommandLine.arguments
        if let sectionArg = args.first(where: { $0.hasPrefix("--section=") }) {
            let sectionID = String(sectionArg.dropFirst("--section=".count))
            SettingsWindowController.shared.show(sectionID: sectionID)
        } else if args.contains("--onboarding-accessibility") {
            OnboardingWindowController.shared.show(initialStep: .accessibility, openSettingsOnFinish: false)
        } else if args.contains("--onboarding") {
            OnboardingWindowController.shared.show(openSettingsOnFinish: true)
        } else if args.contains("--onboarding-only") {
            OnboardingWindowController.shared.show(openSettingsOnFinish: false)
        } else if args.contains("--about") {
            SettingsWindowController.shared.showAbout()
        } else {
            SettingsWindowController.shared.show()
        }
    }

    @objc private func handleHelperActivate(_ note: Notification) {
        let arg = note.object as? String ?? "--settings"
        DispatchQueue.main.async {
            ITypeIPC.post(ITypeIPC.requestMetrics)
            if arg.hasPrefix("--section=") {
                let sectionID = String(arg.dropFirst("--section=".count))
                SettingsWindowController.shared.show(sectionID: sectionID)
                return
            }
            switch arg {
            case "--about":
                SettingsWindowController.shared.showAbout()
            case "--onboarding-accessibility":
                OnboardingWindowController.shared.show(initialStep: .accessibility, openSettingsOnFinish: false)
            case "--onboarding":
                OnboardingWindowController.shared.show(openSettingsOnFinish: true)
            case "--onboarding-only":
                OnboardingWindowController.shared.show(openSettingsOnFinish: false)
            default:
                SettingsWindowController.shared.show()
            }
        }
    }

    @objc private func handleAnyWindowClosed(_ note: Notification) {
        scheduleTerminateCheckIfIdle()
    }

    private func hasActiveDownload() -> Bool {
        GrammarModelManager.shared.isDownloading
            || LocalNeuralReranker.shared.isDownloading
            || AppUpdateManager.shared.isUpdating
            || DictionaryUpdateManager.shared.states.values.contains { $0.isUpdating }
    }

    private func scheduleTerminateCheckIfIdle() {
        closeCheckTimer?.invalidate()
        closeCheckTimer = Timer.scheduledTimer(withTimeInterval: 0.6, repeats: true) { [weak self] timer in
            guard let self else {
                timer.invalidate()
                return
            }
            let hasVisibleWindow = NSApp.windows.contains { $0.isVisible }
            if hasVisibleWindow {
                timer.invalidate()
                self.closeCheckTimer = nil
                return
            }
            if !self.hasActiveDownload() {
                timer.invalidate()
                self.closeCheckTimer = nil
                NSApp.terminate(nil)
            }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            SettingsWindowController.shared.show()
        }
        return true
    }
}

if CommandLine.arguments.contains("--self-test-preview") {
    let ok = SettingsWindowController.runMiniPreviewRenderSelfTest()
    print(ok ? "SETTINGS_PREVIEW_SELF_TEST_PASSED" : "SETTINGS_PREVIEW_SELF_TEST_FAILED")
    exit(ok ? 0 : 1)
}

let app = NSApplication.shared
let helperDelegate = SettingsHelperAppDelegate()
app.delegate = helperDelegate
app.run()
