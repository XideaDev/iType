import AVFoundation
import ApplicationServices
import Cocoa
import Darwin
import Foundation

/// Cross-process Darwin notification & lightweight state bridge between the main `iType.app` IME
/// and the on-demand `iTypeSettings.app` helper (keeps 5,100+ lines of SwiftUI Settings/Onboarding
/// completely out of the resident IME process).
enum ITypeIPC {
    static let settingsChanged = "com.iType.app.ipc.settingsChanged"
    static let redeployRime = "com.iType.app.ipc.redeployRime"
    static let rimeDeployCompleted = "com.iType.app.ipc.rimeDeployCompleted"
    static let switchDictionary = "com.iType.app.ipc.switchDictionary"
    static let resetUserDB = "com.iType.app.ipc.resetUserDB"
    static let clearRimeBuildCache = "com.iType.app.ipc.clearRimeBuildCache"
    static let resetUserRanking = "com.iType.app.ipc.resetUserRanking"
    static let clearClipboard = "com.iType.app.ipc.clearClipboard"
    static let openClipboardPanel = "com.iType.app.ipc.openClipboardPanel"
    static let syncVoiceMic = "com.iType.app.ipc.syncVoiceMic"
    static let unloadLocalReranker = "com.iType.app.ipc.unloadLocalReranker"
    static let requestMetrics = "com.iType.app.ipc.requestMetrics"
    static let metricsUpdated = "com.iType.app.ipc.metricsUpdated"
    static let importBackupDone = "com.iType.app.ipc.importBackupDone"
    static let requestAccessibility = "com.iType.app.ipc.requestAccessibility"
    static let requestMicrophone = "com.iType.app.ipc.requestMicrophone"
    static let restartIME = "com.iType.app.ipc.restartIME"
    static let previewVoiceHUD = "com.iType.app.ipc.previewVoiceHUD"

    struct RuntimeMetrics: Codable {
        var sampleCount: Int
        var syncP50Ms: Double
        var syncP95Ms: Double
        var syncP99Ms: Double
        var over16msCount: Int
        var over16msRatio: Double
        var asyncAppliedCount: Int
        var asyncDroppedCount: Int
        var asyncTop1FlipCount: Int
        var summaryText: String
        var userRankingEntryCount: Int
        var localRerankerStateRaw: String
        var currentPresetRaw: String
        var accessibilityGranted: Bool?
        var micAuthStatusRaw: Int?
        var updatedAt: TimeInterval
    }

    static var parentIMEBundleURL: URL {
        #if ITYPE_SETTINGS_HELPER
        // iType.app/Contents/Helpers/iTypeSettings.app -> iType.app
        let candidate = Bundle.main.bundleURL
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        if candidate.pathExtension == "app" {
            return candidate
        }
        let userInstalled = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Input Methods/iType.app")
        if FileManager.default.fileExists(atPath: userInstalled.path) {
            return userInstalled
        }
        return URL(fileURLWithPath: "/Library/Input Methods/iType.app")
        #else
        return Bundle.main.bundleURL
        #endif
    }

    static var metricsFileURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/iType/runtime_metrics.json")
    }

    static func post(_ name: String) {
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(name as CFString),
            nil,
            nil,
            true
        )
    }

    static func observe(_ name: String, observer: AnyObject, callback: CFNotificationCallback) {
        let ptr = Unmanaged.passUnretained(observer).toOpaque()
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            ptr,
            callback,
            name as CFString,
            nil,
            .deliverImmediately
        )
    }

    static func removeAllObservers(for observer: AnyObject) {
        let ptr = Unmanaged.passUnretained(observer).toOpaque()
        CFNotificationCenterRemoveEveryObserver(CFNotificationCenterGetDarwinNotifyCenter(), ptr)
    }

    static func writeMetrics(_ metrics: RuntimeMetrics) {
        guard let data = try? JSONEncoder().encode(metrics) else { return }
        try? data.write(to: metricsFileURL, options: .atomic)
    }

    static func readMetrics() -> RuntimeMetrics? {
        guard let data = try? Data(contentsOf: metricsFileURL) else { return nil }
        return try? JSONDecoder().decode(RuntimeMetrics.self, from: data)
    }
}

#if !ITYPE_SETTINGS_HELPER
/// Launches the embedded `iTypeSettings.app` helper on demand and handles Darwin IPC commands
/// sent back from the Settings/Onboarding helper to the resident IME process.
final class SettingsHelperLauncher {
    static let shared = SettingsHelperLauncher()
    private var isListening = false

    private init() {}

    private var helperAppURL: URL? {
        let embedded = Bundle.main.bundleURL
            .appendingPathComponent("Contents/Helpers/iTypeSettings.app", isDirectory: true)
        if FileManager.default.fileExists(atPath: embedded.path) {
            return embedded
        }
        // Development fallback: sibling build product in DerivedData
        let sibling = Bundle.main.bundleURL
            .deletingLastPathComponent()
            .appendingPathComponent("iTypeSettings.app", isDirectory: true)
        if FileManager.default.fileExists(atPath: sibling.path) {
            return sibling
        }
        return nil
    }

    func showSettings(section: String? = nil) {
        publishRuntimeMetrics()
        if let section, !section.isEmpty {
            launchHelper(arguments: ["--section=\(section)"])
        } else {
            launchHelper(arguments: ["--settings"])
        }
    }

    func showAbout() {
        publishRuntimeMetrics()
        launchHelper(arguments: ["--about"])
    }

    func showOnboarding(openSettingsOnFinish: Bool = true) {
        publishRuntimeMetrics()
        launchHelper(arguments: openSettingsOnFinish ? ["--onboarding"] : ["--onboarding-only"])
    }

    func showOnboardingIfNeeded() {
        let settings = InputSettings.shared
        let shortVer = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let buildVer = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        let currentFullVersion = "\(shortVer) (\(buildVer))"

        if !settings.hasCompletedOnboarding {
            settings.lastLaunchedVersion = currentFullVersion
            let axGranted = AXIsProcessTrusted() || CGPreflightPostEventAccess()
            let micGranted = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
            if axGranted && micGranted {
                settings.hasCompletedOnboarding = true
                return
            }
            showOnboarding(openSettingsOnFinish: true)
            return
        }

        // Post-update check: if app version changed and Accessibility permission was invalidated
        // (due to ad-hoc signing CDHash change), clean stale TCC entry and show quick re-auth card.
        let previousVersion = settings.lastLaunchedVersion
        if previousVersion != currentFullVersion {
            settings.lastLaunchedVersion = currentFullVersion
            let axGranted = AXIsProcessTrusted() || CGPreflightPostEventAccess()
            if !previousVersion.isEmpty && !axGranted {
                DispatchQueue.global(qos: .userInitiated).async {
                    let reset = Process()
                    reset.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
                    reset.arguments = ["reset", "Accessibility", "com.iType.app.inputmethod.iType"]
                    try? reset.run()
                    reset.waitUntilExit()
                    DispatchQueue.main.async {
                        self.publishRuntimeMetrics()
                        self.launchHelper(arguments: ["--onboarding-accessibility"])
                    }
                }
            }
        }
    }

    private func launchHelper(arguments: [String]) {
        guard let helperURL = helperAppURL else {
            NSLog("iType: iTypeSettings.app helper not found inside bundle")
            return
        }
        let config = NSWorkspace.OpenConfiguration()
        config.arguments = arguments
        config.activates = true
        config.createsNewApplicationInstance = false
        NSWorkspace.shared.openApplication(at: helperURL, configuration: config) { app, error in
            if let error {
                NSLog("iType: failed to launch iTypeSettings.app: %@", error.localizedDescription)
                return
            }
            if let app, !arguments.isEmpty {
                // If already running, notify via DistributedNotification so the helper switches tab/brings window front
                DispatchQueue.main.async {
                    DistributedNotificationCenter.default().postNotificationName(
                        Notification.Name("com.iType.app.helperActivate"),
                        object: arguments.first
                    )
                    app.activate()
                }
            }
        }
    }

    // MARK: - Main IME IPC Receiver

    func startIPCListener() {
        guard !isListening else { return }
        isListening = true

        let names = [
            ITypeIPC.settingsChanged,
            ITypeIPC.redeployRime,
            ITypeIPC.switchDictionary,
            ITypeIPC.resetUserDB,
            ITypeIPC.clearRimeBuildCache,
            ITypeIPC.resetUserRanking,
            ITypeIPC.clearClipboard,
            ITypeIPC.openClipboardPanel,
            ITypeIPC.syncVoiceMic,
            ITypeIPC.unloadLocalReranker,
            ITypeIPC.requestMetrics,
            ITypeIPC.importBackupDone,
            ITypeIPC.requestAccessibility,
            ITypeIPC.requestMicrophone,
            ITypeIPC.restartIME,
            ITypeIPC.previewVoiceHUD
        ]
        for name in names {
            ITypeIPC.observe(name, observer: self) { _, _, cfName, _, _ in
                guard let raw = cfName?.rawValue as String? else { return }
                DispatchQueue.main.async {
                    SettingsHelperLauncher.shared.handleIPC(raw)
                }
            }
        }
        publishRuntimeMetrics()
    }

    func publishRuntimeMetrics() {
        let snap = LatencyProbe.shared.snapshot()
        let metrics = ITypeIPC.RuntimeMetrics(
            sampleCount: snap.sampleCount,
            syncP50Ms: snap.syncP50Ms,
            syncP95Ms: snap.syncP95Ms,
            syncP99Ms: snap.syncP99Ms,
            over16msCount: snap.over16msCount,
            over16msRatio: snap.over16msRatio,
            asyncAppliedCount: snap.asyncAppliedCount,
            asyncDroppedCount: snap.asyncDroppedCount,
            asyncTop1FlipCount: snap.top1FlipCount,
            summaryText: snap.summaryText,
            userRankingEntryCount: UserRankingEngine.shared.entryCount,
            localRerankerStateRaw: LocalNeuralReranker.shared.runtimeState.rawValue,
            currentPresetRaw: RimeEngine.shared.currentPreset.rawValue,
            accessibilityGranted: ClipboardManager.shared.isAccessibilityTrusted,
            micAuthStatusRaw: AVCaptureDevice.authorizationStatus(for: .audio).rawValue,
            updatedAt: Date().timeIntervalSince1970
        )
        ITypeIPC.writeMetrics(metrics)
        ITypeIPC.post(ITypeIPC.metricsUpdated)
    }

    private func handleIPC(_ name: String) {
        switch name {
        case ITypeIPC.settingsChanged:
            InputSettings.shared.reloadFromDiskAndSync(syncRimeIfNeeded: true)
            GrammarModelManager.shared.refreshInstalledModels()
            LocalNeuralReranker.shared.refreshInstallState()
            VoiceInputManager.shared.syncMicrophonePreference()
            VoiceHUDController.shared.refreshAppearanceAndLayout()
            ClipboardManager.shared.syncWithSettings()
            publishRuntimeMetrics()

        case ITypeIPC.previewVoiceHUD:
            VoiceInputManager.shared.togglePreviewDemoHUD()

        case ITypeIPC.redeployRime:
            InputSettings.shared.reloadFromDiskAndSync(syncRimeIfNeeded: false)
            GrammarModelManager.shared.refreshInstalledModels()
            InputSettings.shared.redeployCurrentPreset {
                ITypeIPC.post(ITypeIPC.rimeDeployCompleted)
            }

        case ITypeIPC.switchDictionary:
            InputSettings.shared.reloadFromDiskAndSync(syncRimeIfNeeded: false)
            let target = InputSettings.shared.selectedDictionary
            InputSettings.shared.switchDictionary(to: target) {
                ITypeIPC.post(ITypeIPC.rimeDeployCompleted)
                self.publishRuntimeMetrics()
            }

        case ITypeIPC.resetUserDB:
            InputSettings.shared.resetUserFrequencyDB {
                ITypeIPC.post(ITypeIPC.rimeDeployCompleted)
            }

        case ITypeIPC.clearRimeBuildCache:
            InputSettings.shared.clearRimeBuildCacheAndRebuild {
                ITypeIPC.post(ITypeIPC.rimeDeployCompleted)
            }

        case ITypeIPC.resetUserRanking:
            UserRankingEngine.shared.resetAll()
            EmitHistory.shared.clearAll()
            publishRuntimeMetrics()

        case ITypeIPC.clearClipboard:
            ClipboardManager.shared.clearAll()

        case ITypeIPC.openClipboardPanel:
            ClipboardPanelController.shared.show()

        case ITypeIPC.syncVoiceMic:
            InputSettings.shared.reloadFromDiskAndSync(syncRimeIfNeeded: false)
            VoiceInputManager.shared.syncMicrophonePreference()

        case ITypeIPC.unloadLocalReranker:
            LocalNeuralReranker.shared.unloadNow()
            publishRuntimeMetrics()

        case ITypeIPC.requestMetrics:
            publishRuntimeMetrics()

        case ITypeIPC.requestAccessibility:
            ClipboardManager.shared.requestAccessibilityPermission(openSystemSettings: false)
            publishRuntimeMetrics()

        case ITypeIPC.requestMicrophone:
            let status = AVCaptureDevice.authorizationStatus(for: .audio)
            if status == .notDetermined {
                AVCaptureDevice.requestAccess(for: .audio) { _ in
                    DispatchQueue.main.async {
                        VoiceInputManager.shared.syncMicrophonePreference()
                        SettingsHelperLauncher.shared.publishRuntimeMetrics()
                    }
                }
            } else {
                publishRuntimeMetrics()
            }

        case ITypeIPC.restartIME:
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                NSApp.terminate(nil)
            }

        case ITypeIPC.importBackupDone:
            InputSettings.shared.reloadFromDiskAndSync(syncRimeIfNeeded: false)
            InputSettings.shared.reloadRimeAfterBackupImport {
                ITypeIPC.post(ITypeIPC.rimeDeployCompleted)
                self.publishRuntimeMetrics()
            }

        default:
            break
        }
    }
}
#endif
