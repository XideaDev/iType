import AVFoundation
import ApplicationServices
import Carbon
import Cocoa
import SwiftUI

final class OnboardingWindowController: NSObject, NSWindowDelegate {
    static let shared = OnboardingWindowController()

    private var window: NSWindow?

    private override init() {
        super.init()
    }

    func showIfNeeded() {
        let settings = InputSettings.shared
        let shortVer = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let buildVer = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        let currentFullVersion = "\(shortVer) (\(buildVer))"

        if !settings.hasCompletedOnboarding {
            settings.lastLaunchedVersion = currentFullVersion
            let axGranted = AXIsProcessTrusted()
            let micGranted = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
            if axGranted && micGranted {
                settings.hasCompletedOnboarding = true
                return
            }
            show(initialStep: .addInputSource, openSettingsOnFinish: true)
            return
        }

        // Post-update check: if app version changed and Accessibility permission was invalidated
        // (due to ad-hoc signing CDHash change), clean stale TCC entry and show quick re-auth card.
        let previousVersion = settings.lastLaunchedVersion
        if previousVersion != currentFullVersion {
            settings.lastLaunchedVersion = currentFullVersion
            if !previousVersion.isEmpty && !AXIsProcessTrusted() {
                let reset = Process()
                reset.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
                reset.arguments = ["reset", "Accessibility", "com.iType.app.inputmethod.iType"]
                try? reset.run()
                reset.waitUntilExit()
                show(initialStep: .accessibility, openSettingsOnFinish: false)
            }
        }
    }

    func show(initialStep: OnboardingStep = .addInputSource, openSettingsOnFinish: Bool = true) {
        if let existing = window {
            NSApp.activate(ignoringOtherApps: true)
            existing.makeKeyAndOrderFront(nil)
            return
        }

        let contentView = OnboardingWizardView(
            initialStep: initialStep,
            openSettingsOnFinish: openSettingsOnFinish,
            onFinish: { [weak self] in
                InputSettings.shared.hasCompletedOnboarding = true
                self?.close()
                if openSettingsOnFinish {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        SettingsWindowController.shared.show()
                    }
                }
            }
        )
        let hosting = NSHostingController(rootView: contentView)

        let win = NSWindow(contentViewController: hosting)
        win.title = ""
        win.styleMask = [.titled, .closable]
        win.titlebarAppearsTransparent = false
        win.setContentSize(NSSize(width: 780, height: 500))
        win.standardWindowButton(.miniaturizeButton)?.isEnabled = false
        win.standardWindowButton(.zoomButton)?.isEnabled = false
        win.center()
        win.delegate = self

        self.window = win
        NSApp.activate(ignoringOtherApps: true)
        win.makeKeyAndOrderFront(nil)
    }

    func close() {
        window?.close()
        window?.delegate = nil
        window?.contentViewController = nil
        window = nil
    }

    func windowWillClose(_ notification: Notification) {
        let closingWindow = notification.object as? NSWindow
        DispatchQueue.main.async { [weak self, weak closingWindow] in
            guard let self else { return }
            if let win = closingWindow ?? self.window {
                win.delegate = nil
                win.contentViewController = nil
                if self.window === win {
                    self.window = nil
                }
            }
        }
    }
}

enum OnboardingStep: Int, CaseIterable {
    case addInputSource = 0
    case microphone = 1
    case voiceShortcut = 2
    case accessibility = 3

    var progress: Double {
        Double(rawValue + 1) / Double(Self.allCases.count)
    }
}

private struct OnboardingNeutralPalette {
    let isDark: Bool

    init(colorScheme: ColorScheme) {
        self.isDark = (colorScheme == .dark)
    }

    var windowBg: Color {
        isDark ? Color(red: 0.067, green: 0.067, blue: 0.075) : Color(red: 0.965, green: 0.965, blue: 0.973)
    }

    var cardBg: Color {
        isDark ? Color(red: 0.094, green: 0.094, blue: 0.106) : Color.white
    }

    var chipBg: Color {
        isDark ? Color(red: 0.122, green: 0.122, blue: 0.137) : Color(red: 0.969, green: 0.969, blue: 0.976)
    }

    var subtleBg: Color {
        isDark ? Color(red: 0.114, green: 0.114, blue: 0.129) : Color(red: 0.945, green: 0.945, blue: 0.953)
    }

    var activeBg: Color {
        isDark ? Color(red: 0.957, green: 0.957, blue: 0.961) : Color(red: 0.110, green: 0.110, blue: 0.122)
    }

    var activeInk: Color {
        isDark ? Color(red: 0.078, green: 0.078, blue: 0.086) : Color(red: 0.980, green: 0.980, blue: 0.984)
    }

    var inkPrimary: Color {
        isDark ? Color(red: 0.957, green: 0.957, blue: 0.961) : Color(red: 0.078, green: 0.078, blue: 0.086)
    }

    var inkSecondary: Color {
        isDark ? Color(red: 0.631, green: 0.631, blue: 0.667) : Color(red: 0.361, green: 0.361, blue: 0.384)
    }

    var inkMuted: Color {
        isDark ? Color(red: 0.443, green: 0.443, blue: 0.478) : Color(red: 0.541, green: 0.541, blue: 0.569)
    }

    var borderHairline: Color {
        isDark ? Color.white.opacity(0.085) : Color(red: 0.902, green: 0.902, blue: 0.914)
    }

    var borderStrong: Color {
        isDark ? Color.white.opacity(0.18) : Color(red: 0.831, green: 0.831, blue: 0.847)
    }

    var borderSelected: Color {
        isDark ? Color(red: 0.894, green: 0.894, blue: 0.906) : Color(red: 0.094, green: 0.094, blue: 0.106)
    }

    var okInk: Color {
        isDark ? Color(red: 0.290, green: 0.871, blue: 0.502) : Color(red: 0.086, green: 0.639, blue: 0.290)
    }

    var cardShadow: Color {
        isDark ? Color.black.opacity(0.32) : Color.black.opacity(0.06)
    }
}

private struct OnboardingWizardView: View {
    @Environment(\.colorScheme) private var colorScheme
    let openSettingsOnFinish: Bool
    let onFinish: () -> Void

    @ObservedObject private var settings = InputSettings.shared
    @State private var step: OnboardingStep
    @State private var inputSourceAdded: Bool = Self.checkInputSourceEnabled()
    @State private var micStatus: AVAuthorizationStatus = Self.currentMicAuthStatus()
    @State private var axGranted: Bool = ClipboardManager.shared.isAccessibilityTrusted
    @State private var isRecordingShortcut = false
    @State private var shortcutMonitor: Any?

    init(initialStep: OnboardingStep = .addInputSource, openSettingsOnFinish: Bool = true, onFinish: @escaping () -> Void) {
        self.openSettingsOnFinish = openSettingsOnFinish
        self.onFinish = onFinish
        self._step = State(initialValue: initialStep)
    }

    private let pollTimer = Timer.publish(every: 0.8, on: .main, in: .common).autoconnect()

    private var micGranted: Bool { micStatus == .authorized }

    var body: some View {
        let p = OnboardingNeutralPalette(colorScheme: colorScheme)
        VStack(spacing: 0) {
            // Top neutral progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(p.subtleBg)
                    Rectangle()
                        .fill(p.activeBg)
                        .frame(width: geo.size.width * step.progress)
                        .animation(.easeInOut(duration: 0.28), value: step)
                }
            }
            .frame(height: 3)

            HStack(spacing: 0) {
                // Left column: content & primary action
                leftPanel(p: p)
                    .frame(width: 360)
                    .frame(maxHeight: .infinity)
                    .background(p.cardBg)

                Rectangle()
                    .fill(p.borderHairline)
                    .frame(width: 0.9)

                // Right column: visual illustration
                rightIllustration(p: p)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(p.windowBg)
            }
        }
        .tint(p.inkPrimary)
        .frame(width: 780, height: 500)
        .onAppear {
            refreshStatus()
        }
        .onChange(of: step) { _, newStep in
            if newStep == .microphone && Self.currentMicAuthStatus() == .notDetermined {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    requestMicrophoneAccess()
                }
            }
        }
        .onDisappear {
            stopRecordingShortcut()
        }
        .onReceive(pollTimer) { _ in
            refreshStatus()
        }
    }

    @ViewBuilder
    private func leftPanel(p: OnboardingNeutralPalette) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer()

            switch step {
            case .addInputSource:
                stepBadge(icon: .globe, p: p)
                Spacer().frame(height: 22)
                Text("添加 iType")
                    .font(.system(size: 25, weight: .semibold))
                    .foregroundStyle(p.inkPrimary)
                Spacer().frame(height: 12)
                Text("请先在「系统设置 → 键盘 → 输入法」中点击「编辑… → +」，选择「简体中文 → iType」完成添加。")
                    .font(.system(size: 13.5))
                    .foregroundStyle(p.inkSecondary)
                    .lineSpacing(4)
                Spacer().frame(height: 28)
                primaryButton(title: "打开键盘设置", p: p) {
                    openKeyboardSettings()
                }
                Spacer().frame(height: 10)
                Button {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        step = .microphone
                    }
                } label: {
                    Text("已添加，下一步")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(p.inkPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .background(
                            Capsule()
                                .fill(p.cardBg)
                                .overlay(
                                    Capsule()
                                        .stroke(p.borderStrong, lineWidth: 0.9)
                                )
                        )
                }
                .buttonStyle(.plain)

            case .microphone:
                stepBadge(icon: .mic01, p: p)
                Spacer().frame(height: 22)
                Text("开启麦克风权限")
                    .font(.system(size: 25, weight: .semibold))
                    .foregroundStyle(p.inkPrimary)
                Spacer().frame(height: 12)
                Text(micGranted
                     ? "已获得麦克风权限，点击下方按钮继续设置语音快捷键。"
                     : "iType 需要此权限才能实现语音输入功能，请在弹出的系统提示框中点击「允许」。")
                    .font(.system(size: 13.5))
                    .foregroundStyle(p.inkSecondary)
                    .lineSpacing(4)
                Spacer().frame(height: 32)
                primaryButton(title: micGranted ? "下一步" : "去授权", p: p) {
                    if micGranted {
                        withAnimation(.easeInOut(duration: 0.22)) {
                            step = .voiceShortcut
                        }
                    } else {
                        requestMicrophoneAccess()
                    }
                }
                if !micGranted {
                    Button("暂不开启，跳过") {
                        withAnimation(.easeInOut(duration: 0.22)) {
                            step = .voiceShortcut
                        }
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 12.5))
                    .foregroundStyle(p.inkMuted)
                    .padding(.top, 14)
                }

            case .voiceShortcut:
                stepBadge(icon: .keyboard, p: p)
                Spacer().frame(height: 22)
                Text("语音快捷键设置")
                    .font(.system(size: 25, weight: .semibold))
                    .foregroundStyle(p.inkPrimary)
                Spacer().frame(height: 12)
                Text("推荐使用 fn 键，也可更换为其他快捷键。")
                    .font(.system(size: 13.5))
                    .foregroundStyle(p.inkSecondary)
                Spacer().frame(height: 22)

                Button(action: toggleRecordingShortcut) {
                    HStack {
                        Spacer()
                        Text(isRecordingShortcut ? "请按下快捷键…" : displayShortcutLabel)
                            .font(.system(size: 14.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(isRecordingShortcut ? p.activeInk : p.inkPrimary)
                        Spacer()
                    }
                    .frame(height: 44)
                    .background(
                        Capsule()
                            .fill(isRecordingShortcut ? p.activeBg : p.chipBg)
                    )
                    .overlay(
                        Capsule()
                            .stroke(isRecordingShortcut ? p.activeBg : p.borderHairline, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)

                Text("点击输入框录入快捷键，最多 3 个键。")
                    .font(.system(size: 12))
                    .foregroundStyle(p.inkMuted)
                    .padding(.top, 8)
                    .padding(.leading, 6)

                Spacer().frame(height: 24)
                primaryButton(title: "下一步", p: p) {
                    stopRecordingShortcut()
                    withAnimation(.easeInOut(duration: 0.22)) {
                        step = .accessibility
                    }
                }

            case .accessibility:
                stepBadge(icon: .shieldCheck, p: p)
                Spacer().frame(height: 22)
                Text("开启辅助功能权限")
                    .font(.system(size: 25, weight: .semibold))
                    .foregroundStyle(p.inkPrimary)
                Spacer().frame(height: 12)
                Text(axGranted
                     ? "已开启辅助功能权限，点击下方按钮进入 iType 设置。"
                     : "用于划词翻译、剪贴板自动粘贴与光标位置跟随，请在系统设置中勾选「iType」。")
                    .font(.system(size: 13.5))
                    .foregroundStyle(p.inkSecondary)
                    .lineSpacing(4)
                Spacer().frame(height: 32)
                primaryButton(title: axGranted ? "进入设置" : "去授权", p: p) {
                    if axGranted {
                        onFinish()
                    } else {
                        requestAccessibilityAccess()
                    }
                }
                if !axGranted {
                    Button("稍后开启，直接进入设置") {
                        onFinish()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 12.5))
                    .foregroundStyle(p.inkMuted)
                    .padding(.top, 14)
                }
            }

            Spacer()
        }
        .padding(.horizontal, 40)
    }

    @ViewBuilder
    private func rightIllustration(p: OnboardingNeutralPalette) -> some View {
        ZStack {
            // Subtle neutral concentric rings
            ForEach(0..<4, id: \.self) { idx in
                Circle()
                    .stroke(p.inkPrimary.opacity(0.055 - Double(idx) * 0.011), lineWidth: 1)
                    .frame(width: CGFloat(140 + idx * 64), height: CGFloat(140 + idx * 64))
            }

            switch step {
            case .addInputSource:
                VStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(p.chipBg)
                            .overlay(
                                Circle()
                                    .strokeBorder(p.borderHairline, lineWidth: 0.9)
                            )
                            .frame(width: 60, height: 60)
                        HugeIconView(icon: inputSourceAdded ? .checkmarkCircle02 : .keyboard, size: 26)
                            .foregroundStyle(inputSourceAdded ? p.okInk : p.inkPrimary)
                    }

                    Text("系统设置 → 键盘 → 输入法")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(p.inkPrimary)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("1. 点击「输入法」右侧的「编辑…」")
                        Text("2. 点击左下角「+」按钮")
                        Text("3. 选择「简体中文 → iType」")
                    }
                    .font(.system(size: 12.5))
                    .foregroundStyle(p.inkSecondary)
                    .padding(14)
                    .frame(width: 260, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(p.chipBg)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(p.borderHairline, lineWidth: 0.85)
                            )
                    )
                }
                .padding(24)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(p.cardBg)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(p.borderHairline, lineWidth: 0.9)
                        )
                        .shadow(color: p.cardShadow, radius: 14, y: 6)
                )

            case .microphone:
                VStack(spacing: 14) {
                    ZStack(alignment: .bottomTrailing) {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(p.chipBg)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(p.borderHairline, lineWidth: 0.9)
                            )
                            .frame(width: 54, height: 54)
                        HugeIconView(icon: .mic01, size: 24)
                            .foregroundStyle(p.inkPrimary)
                            .frame(width: 54, height: 54)
                        Circle()
                            .fill(micGranted ? p.okInk : p.activeBg)
                            .frame(width: 20, height: 20)
                            .overlay(
                                HugeIconView(icon: micGranted ? .tick02 : .voice, size: 11)
                                    .foregroundStyle(micGranted ? Color.white : p.activeInk)
                            )
                            .offset(x: 4, y: 4)
                    }

                    Text("“iType”想访问麦克风。")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(p.inkPrimary)
                    Text("iType 需要麦克风权限，以便在您按下快捷键时录制语音进行转写。")
                        .font(.system(size: 11.5))
                        .foregroundStyle(p.inkMuted)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 230)

                    HStack(spacing: 10) {
                        Text("不允许")
                            .font(.system(size: 12))
                            .foregroundStyle(p.inkSecondary)
                            .frame(width: 98, height: 28)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(p.chipBg)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                                            .strokeBorder(p.borderHairline, lineWidth: 0.85)
                                    )
                            )
                        Text("允许")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(p.activeInk)
                            .frame(width: 98, height: 28)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(p.activeBg)
                            )
                    }
                    .padding(.top, 4)
                }
                .padding(24)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(p.cardBg)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(p.borderHairline, lineWidth: 0.9)
                        )
                        .shadow(color: p.cardShadow, radius: 14, y: 6)
                )

            case .voiceShortcut:
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        ForEach(0..<4, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(p.chipBg)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(p.borderHairline, lineWidth: 0.9)
                                )
                                .frame(width: 56, height: 48)
                        }
                    }
                    HStack(spacing: 8) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(p.activeBg)
                                .frame(width: 68, height: 64)
                                .shadow(color: p.cardShadow, radius: 10, y: 5)
                            VStack {
                                HStack {
                                    Spacer()
                                    Text(displayShortcutLabel)
                                        .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(p.activeInk)
                                }
                                Spacer()
                                HStack {
                                    HugeIconView(icon: .globe, size: 14)
                                        .foregroundStyle(p.activeInk.opacity(0.85))
                                    Spacer()
                                }
                            }
                            .padding(8)
                            .frame(width: 68, height: 64)
                        }
                        ForEach(0..<3, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(p.chipBg)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(p.borderHairline, lineWidth: 0.9)
                                )
                                .frame(width: 56, height: 56)
                        }
                    }
                }
                .padding(22)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(p.cardBg)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(p.borderHairline, lineWidth: 0.9)
                        )
                        .shadow(color: p.cardShadow, radius: 14, y: 6)
                )

            case .accessibility:
                VStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(p.chipBg)
                            .overlay(
                                Circle()
                                    .strokeBorder(p.borderHairline, lineWidth: 0.9)
                            )
                            .frame(width: 58, height: 58)
                        HugeIconView(icon: axGranted ? .checkmarkCircle02 : .shieldCheck, size: 25)
                            .foregroundStyle(axGranted ? p.okInk : p.inkPrimary)
                    }

                    Text("隐私与安全性 → 辅助功能")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(p.inkPrimary)

                    // Draggable iType.app card: user can drag directly into System Settings Accessibility list or '+' picker
                    HStack(spacing: 12) {
                        Image(nsImage: NSApp.applicationIconImage)
                            .resizable()
                            .frame(width: 32, height: 32)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("iType.app")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(p.inkPrimary)
                            HStack(spacing: 5) {
                                if axGranted {
                                    Circle()
                                        .fill(p.okInk)
                                        .frame(width: 5.5, height: 5.5)
                                }
                                Text(axGranted ? "已授权" : "按住拖动到系统设置列表")
                                    .font(.system(size: 11))
                                    .foregroundStyle(p.inkMuted)
                            }
                        }
                        Spacer()
                        HugeIconView(icon: axGranted ? .checkmarkCircle02 : .squareArrowUpRight, size: 15)
                            .foregroundStyle(axGranted ? p.okInk : p.inkSecondary)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .frame(width: 260)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(p.chipBg)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(
                                axGranted ? p.borderSelected : p.borderStrong,
                                style: StrokeStyle(lineWidth: 1, dash: axGranted ? [] : [4, 3])
                            )
                    )
                    .onDrag {
                        NSItemProvider(object: ITypeIPC.parentIMEBundleURL as NSURL)
                    }

                    if !axGranted {
                        Button {
                            NSWorkspace.shared.activateFileViewerSelecting([ITypeIPC.parentIMEBundleURL])
                        } label: {
                            HStack(spacing: 5) {
                                HugeIconView(icon: .folder01, size: 13)
                                Text("在访达中显示 iType.app")
                            }
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(p.inkSecondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(22)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(p.cardBg)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(p.borderHairline, lineWidth: 0.9)
                        )
                        .shadow(color: p.cardShadow, radius: 14, y: 6)
                )
            }
        }
    }

    private func stepBadge(icon: HugeIcon, p: OnboardingNeutralPalette) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(p.chipBg)
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(p.borderHairline, lineWidth: 0.9)
                )
                .frame(width: 42, height: 42)
            HugeIconView(icon: icon, size: 20)
                .foregroundStyle(p.inkPrimary)
        }
    }

    private func primaryButton(title: String, p: OnboardingNeutralPalette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14.5, weight: .semibold))
                .foregroundStyle(p.activeInk)
                .frame(maxWidth: .infinity)
                .frame(height: 42)
                .background(Capsule().fill(p.activeBg))
        }
        .buttonStyle(.plain)
    }

    private var displayShortcutLabel: String {
        let key = settings.shortcutVoiceHoldKey.trimmingCharacters(in: .whitespacesAndNewlines)
        return key.isEmpty ? "fn" : key
    }

    private func openKeyboardSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }

    private static func checkInputSourceEnabled() -> Bool {
        let filter = [kTISPropertyInputSourceID as String: "com.iType.app.inputmethod.iType.pinyin"] as CFDictionary
        guard let list = TISCreateInputSourceList(filter, false)?.takeRetainedValue() as? [TISInputSource] else {
            return false
        }
        return !list.isEmpty
    }

    private static func currentMicAuthStatus() -> AVAuthorizationStatus {
        #if ITYPE_SETTINGS_HELPER
        if let raw = ITypeIPC.readMetrics()?.micAuthStatusRaw,
           let status = AVAuthorizationStatus(rawValue: raw) {
            return status
        }
        return .notDetermined
        #else
        return AVCaptureDevice.authorizationStatus(for: .audio)
        #endif
    }

    private func refreshStatus() {
        #if ITYPE_SETTINGS_HELPER
        ITypeIPC.post(ITypeIPC.requestMetrics)
        #endif
        inputSourceAdded = Self.checkInputSourceEnabled()
        micStatus = Self.currentMicAuthStatus()
        axGranted = ClipboardManager.shared.isAccessibilityTrusted
    }

    private func requestMicrophoneAccess() {
        let status = Self.currentMicAuthStatus()
        if status == .notDetermined {
            #if ITYPE_SETTINGS_HELPER
            ITypeIPC.post(ITypeIPC.requestMicrophone)
            #else
            AVCaptureDevice.requestAccess(for: .audio) { _ in
                DispatchQueue.main.async {
                    micStatus = AVCaptureDevice.authorizationStatus(for: .audio)
                }
            }
            #endif
        } else if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
            NSWorkspace.shared.open(url)
        }
    }

    private func requestAccessibilityAccess() {
        ClipboardManager.shared.requestAccessibilityPermission(openSystemSettings: true)
    }

    private func toggleRecordingShortcut() {
        if isRecordingShortcut {
            stopRecordingShortcut()
            return
        }
        isRecordingShortcut = true
        VoiceInputManager.isRecordingShortcut = true
        shortcutMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { event in
            if event.type == .keyDown && event.keyCode == 0x35 {
                stopRecordingShortcut()
                return nil
            }
            if event.type == .flagsChanged {
                let modifierLabels: [UInt16: String] = [
                    63: "fn", 61: "右 ⌥", 58: "左 ⌥", 54: "右 ⌘", 55: "左 ⌘",
                    62: "右 ⌃", 59: "左 ⌃", 60: "右 ⇧", 56: "左 ⇧"
                ]
                if let label = modifierLabels[event.keyCode] {
                    settings.shortcutVoiceHoldKey = label
                    stopRecordingShortcut()
                    return nil
                }
            } else if event.type == .keyDown {
                if let formatted = VoiceShortcutFormatter.format(keyDown: event), !formatted.isEmpty {
                    settings.shortcutVoiceHoldKey = formatted
                    stopRecordingShortcut()
                    return nil
                }
            }
            return event
        }
    }

    private func stopRecordingShortcut() {
        isRecordingShortcut = false
        VoiceInputManager.isRecordingShortcut = false
        if let monitor = shortcutMonitor {
            NSEvent.removeMonitor(monitor)
            shortcutMonitor = nil
        }
    }
}
