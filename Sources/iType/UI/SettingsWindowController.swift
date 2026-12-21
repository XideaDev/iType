import AVFoundation
import Cocoa
import Darwin
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Section & Navigation State

private enum SettingsSection: String, CaseIterable, Identifiable {
    case input
    case voice
    case rewrite
    case phrases
    case shortcuts
    case advanced

    var id: String { rawValue }

    var title: String {
        switch self {
        case .input: return "输入"
        case .voice: return "语音"
        case .rewrite: return "文本"
        case .phrases: return "剪贴板"
        case .shortcuts: return "快捷键"
        case .advanced: return "高级"
        }
    }

    var subtitle: String {
        switch self {
        case .input: return "拼写习惯、智能排版、Rime 词库方案"
        case .voice: return "分体语音胶囊外观、识别引擎、麦克风设置"
        case .rewrite: return "自定义模型服务商、选中文本改写、划词即时翻译"
        case .phrases: return "V 模式常用短语、本地安全剪贴板历史"
        case .shortcuts: return "点击任意键帽后按下组合键即可录制热键"
        case .advanced: return "引擎维护、系统权限、软件更新、关于信息"
        }
    }

    var icon: HugeIcon {
        switch self {
        case .input: return .keyboard
        case .voice: return .mic01
        case .rewrite: return .quillWrite01
        case .phrases: return .clipboard
        case .shortcuts: return .command
        case .advanced: return .slidersHorizontal
        }
    }

    var keywords: [String] {
        switch self {
        case .input:
            return ["输入", "智能拼写", "空格", "中英文", "数字", "符号", "括号", "引号", "顿号", "编号", "模糊拼音", "zh", "ch", "sh", "词库", "雾凇", "万象", "薄荷", "rime", "候选"]
        case .voice:
            return ["语音", "胶囊", "hub", "图标", "动效", "动画", "脉动", "涟漪", "环绕", "跃动", "呼吸", "外观", "形态", "色调", "分体", "微丸", "一体", "圆球", "坍缩", "竹节", "流体", "尾波", "豆包", "微信", "chatterfly", "千问", "八哥说", "cookie", "口癖", "口头禅", "麦克风", "音量", "提示音", "静音", "fn"]
        case .rewrite:
            return ["文本", "润色", "翻译", "改写", "提供商", "api", "openai", "deepseek", "ollama", "模型", "划词", "提示词", "书面", "英文", "要点", "顺滑"]
        case .phrases:
            return ["常用语", "短语", "vc", "剪贴板", "vj", "历史", "隐私", "密码", "保留时间"]
        case .shortcuts:
            return ["快捷键", "热键", "简繁体", "全半角", "标点", "v模式", "翻页", "分号", "引号", "command", "tab"]
        case .advanced:
            return ["高级", "数据", "备份", "导出", "导入", "重置", "词频", "语法模型", "重排", "神经", "邮箱", "容错", "权限", "辅助功能", "麦克风", "签名", "延迟", "诊断", "日志", "更新", "关于"]
        }
    }

    func matchCount(for query: String) -> Int {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return 0 }
        let terms = q.split(separator: " ").map(String.init)
        var hits = 0
        if title.lowercased().contains(q) { hits += 2 }
        for kw in keywords {
            if terms.allSatisfy({ kw.lowercased().contains($0) }) || kw.lowercased().contains(q) {
                hits += 1
            }
        }
        return hits
    }
}

private enum AdvancedSubTab: Int, CaseIterable, Identifiable {
    case engineData = 0
    case permissionsDiag = 1
    case updates = 2
    case about = 3

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .engineData: return "引擎数据"
        case .permissionsDiag: return "系统权限"
        case .updates: return "软件更新"
        case .about: return "关于 iType"
        }
    }
}

@MainActor
private final class SettingsNavigator: ObservableObject {
    static let shared = SettingsNavigator()

    @Published var section: SettingsSection = .input
    @Published var advancedTab: AdvancedSubTab = .engineData

    private init() {}

    func navigate(to sectionID: String?) {
        guard let raw = sectionID?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
              !raw.isEmpty else {
            return
        }
        switch raw {
        case "input", "dictionary":
            section = .input
        case "voice":
            section = .voice
        case "rewrite", "provider", "translate":
            section = .rewrite
        case "phrases", "phrasesandclipboard", "clipboard":
            section = .phrases
        case "shortcuts":
            section = .shortcuts
        case "advanced":
            section = .advanced
            advancedTab = .engineData
        case "updates":
            section = .advanced
            advancedTab = .updates
        case "about":
            section = .advanced
            advancedTab = .about
        default:
            if let matched = SettingsSection(rawValue: raw) {
                section = matched
            }
        }
    }
}

extension Notification.Name {
    static let iTypeSelectAboutSection = Notification.Name("com.iType.app.selectAboutSection")
    static let iTypeSelectSettingsSection = Notification.Name("com.iType.app.selectSettingsSection")
}

// MARK: - Neutral Editorial Design Tokens & Primitives

private struct TahoePalette {
    let isDark: Bool

    init(colorScheme: ColorScheme) {
        self.isDark = (colorScheme == .dark)
    }

    var windowBg: Color {
        isDark ? Color(red: 0.067, green: 0.067, blue: 0.075) : Color(red: 0.965, green: 0.965, blue: 0.973)
    }

    var sidebarBg: Color {
        isDark ? Color(red: 0.051, green: 0.051, blue: 0.059) : Color(red: 0.953, green: 0.953, blue: 0.961)
    }

    var cardBg: Color {
        isDark ? Color(red: 0.094, green: 0.094, blue: 0.106) : Color.white
    }

    /// Elevated crisp surface for active sidebar pills, active segmented pills, and selected tiles.
    var elevatedSurface: Color {
        isDark ? Color(red: 0.141, green: 0.141, blue: 0.157) : Color.white
    }

    /// Soft neutral track / recessed well (segmented control track, input field well, keycaps).
    var subtleBg: Color {
        isDark ? Color(red: 0.114, green: 0.114, blue: 0.129) : Color(red: 0.945, green: 0.945, blue: 0.953)
    }

    /// Whisper-light neutral tile / badge fill that sits cleanly on pure white cards.
    var chipBg: Color {
        isDark ? Color(red: 0.122, green: 0.122, blue: 0.137) : Color(red: 0.969, green: 0.969, blue: 0.976)
    }

    /// Clean crisp neutral button / dropdown surface.
    var buttonBg: Color {
        isDark ? Color(red: 0.125, green: 0.125, blue: 0.141) : Color.white
    }

    var hoverBg: Color {
        isDark ? Color.white.opacity(0.05) : Color.black.opacity(0.038)
    }

    var pressedBg: Color {
        isDark ? Color(red: 0.165, green: 0.165, blue: 0.184) : Color(red: 0.945, green: 0.945, blue: 0.953)
    }

    /// Restrained charcoal emphasis strictly for primary CTAs and tiny focal tags.
    var activeBg: Color {
        isDark ? Color(red: 0.957, green: 0.957, blue: 0.961) : Color(red: 0.110, green: 0.110, blue: 0.122)
    }

    var activeInk: Color {
        isDark ? Color(red: 0.078, green: 0.078, blue: 0.086) : Color(red: 0.980, green: 0.980, blue: 0.984)
    }

    var toggleOnBg: Color {
        isDark ? Color(red: 0.831, green: 0.831, blue: 0.847) : Color(red: 0.212, green: 0.212, blue: 0.231)
    }

    var toggleOffBg: Color {
        isDark ? Color(red: 0.188, green: 0.188, blue: 0.212) : Color(red: 0.871, green: 0.871, blue: 0.890)
    }

    var toggleThumbOn: Color {
        isDark ? Color(red: 0.078, green: 0.078, blue: 0.086) : Color.white
    }

    var toggleThumbOff: Color {
        isDark ? Color(red: 0.631, green: 0.631, blue: 0.667) : Color.white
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

    var borderDivider: Color {
        isDark ? Color.white.opacity(0.055) : Color(red: 0.937, green: 0.937, blue: 0.949)
    }

    var borderStrong: Color {
        isDark ? Color.white.opacity(0.16) : Color(red: 0.831, green: 0.831, blue: 0.847)
    }

    var borderSelected: Color {
        isDark ? Color(red: 0.894, green: 0.894, blue: 0.906) : Color(red: 0.094, green: 0.094, blue: 0.106)
    }

    var cardShadow: Color {
        isDark ? Color.black.opacity(0.24) : Color.black.opacity(0.028)
    }

    var pillShadow: Color {
        isDark ? Color.black.opacity(0.32) : Color.black.opacity(0.055)
    }

    var okInk: Color {
        isDark ? Color(red: 0.290, green: 0.871, blue: 0.502) : Color(red: 0.086, green: 0.639, blue: 0.290)
    }

    var warnInk: Color {
        isDark ? Color(red: 0.984, green: 0.749, blue: 0.141) : Color(red: 0.851, green: 0.467, blue: 0.024)
    }

    var errInk: Color {
        isDark ? Color(red: 0.973, green: 0.443, blue: 0.443) : Color(red: 0.863, green: 0.149, blue: 0.149)
    }
}

private struct MonochromeToggleStyle: ToggleStyle {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let p = TahoePalette(colorScheme: colorScheme)
        HStack(spacing: 8) {
            configuration.label
            Button {
                withAnimation(.spring(response: 0.22, dampingFraction: 0.86)) {
                    configuration.isOn.toggle()
                }
            } label: {
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    Capsule(style: .continuous)
                        .fill(configuration.isOn ? p.toggleOnBg : p.toggleOffBg)
                        .frame(width: 36, height: 20)
                    Circle()
                        .fill(configuration.isOn ? p.toggleThumbOn : p.toggleThumbOff)
                        .frame(width: 16, height: 16)
                        .shadow(color: Color.black.opacity(0.16), radius: 1.5, y: 0.8)
                        .padding(2)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .opacity(isEnabled ? 1.0 : 0.45)
        }
        .fixedSize(horizontal: true, vertical: false)
    }
}

private struct MonochromePrimaryButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled

    var compact: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        let p = TahoePalette(colorScheme: colorScheme)
        configuration.label
            .font(.system(size: compact ? 11.5 : 12, weight: .semibold))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .foregroundStyle(p.activeInk)
            .padding(.horizontal, compact ? 10 : 13)
            .frame(height: compact ? 26 : 30)
            .background(
                RoundedRectangle(cornerRadius: compact ? 7 : 8, style: .continuous)
                    .fill(p.activeBg)
                    .shadow(color: p.pillShadow, radius: 2, y: 1)
            )
            .opacity((isEnabled ? 1.0 : 0.45) * (configuration.isPressed ? 0.84 : 1.0))
    }
}

private struct MonochromeSecondaryButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled

    var compact: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        let p = TahoePalette(colorScheme: colorScheme)
        configuration.label
            .font(.system(size: compact ? 11.5 : 12, weight: .medium))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .foregroundStyle(p.inkPrimary)
            .padding(.horizontal, compact ? 10 : 12)
            .frame(height: compact ? 26 : 29)
            .background(
                RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                    .fill(configuration.isPressed ? p.pressedBg : p.buttonBg)
                    .overlay(
                        RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                            .strokeBorder(p.borderHairline, lineWidth: 0.9)
                    )
                    .shadow(color: p.cardShadow, radius: 1.5, y: 0.8)
            )
            .opacity(isEnabled ? 1.0 : 0.45)
    }
}

private struct MonochromeDestructiveButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled

    var compact: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        let p = TahoePalette(colorScheme: colorScheme)
        configuration.label
            .font(.system(size: compact ? 11.5 : 12, weight: .medium))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .foregroundStyle(p.errInk)
            .padding(.horizontal, compact ? 10 : 12)
            .frame(height: compact ? 26 : 29)
            .background(
                RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                    .fill(configuration.isPressed ? p.errInk.opacity(0.08) : p.buttonBg)
                    .overlay(
                        RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                            .strokeBorder(configuration.isPressed ? p.errInk.opacity(0.32) : p.borderHairline, lineWidth: 0.9)
                    )
                    .shadow(color: p.cardShadow, radius: 1.5, y: 0.8)
            )
            .opacity(isEnabled ? 1.0 : 0.45)
    }
}

private enum PillTone {
    case neutral
    case ok
    case warn
    case err
}

private struct MonochromeTagPill: View {
    @Environment(\.colorScheme) private var colorScheme

    let text: String
    var tone: PillTone = .neutral

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        let dotColor: Color? = {
            switch tone {
            case .neutral: return nil
            case .ok: return p.okInk
            case .warn: return p.warnInk
            case .err: return p.errInk
            }
        }()
        HStack(spacing: 5) {
            if let dotColor {
                Circle()
                    .fill(dotColor)
                    .frame(width: 5.5, height: 5.5)
            }
            Text(text)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(tone == .neutral ? p.inkSecondary : p.inkPrimary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(
            Capsule(style: .continuous)
                .fill(p.chipBg)
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(p.borderHairline, lineWidth: 0.8)
                )
        )
    }
}

private struct NeutralMenuOption: Identifiable, Hashable {
    let id: String
    let label: String
}

private final class NeutralMenuAnchorNSView: NSView {
    private var selectionHandler: ((String) -> Void)?

    func presentMenu(
        options: [NeutralMenuOption],
        selectedID: String,
        showDividerAfterFirst: Bool,
        onSelect: @escaping (String) -> Void
    ) {
        selectionHandler = onSelect
        let menu = NSMenu()
        menu.autoenablesItems = false
        for (idx, opt) in options.enumerated() {
            let item = NSMenuItem(title: opt.label, action: #selector(handleSelect(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = opt.id
            item.state = (opt.id == selectedID) ? .on : .off
            menu.addItem(item)
            if showDividerAfterFirst && idx == 0 && options.count > 1 {
                menu.addItem(.separator())
            }
        }
        let origin = NSPoint(x: 0, y: bounds.height + 4)
        menu.popUp(positioning: nil, at: origin, in: self)
    }

    @objc private func handleSelect(_ sender: NSMenuItem) {
        if let id = sender.representedObject as? String {
            selectionHandler?(id)
        }
    }

    override var isFlipped: Bool { true }
}

private struct NeutralMenuAnchorRepresentable: NSViewRepresentable {
    @Binding var anchorView: NeutralMenuAnchorNSView?

    func makeNSView(context: Context) -> NeutralMenuAnchorNSView {
        let v = NeutralMenuAnchorNSView()
        DispatchQueue.main.async { anchorView = v }
        return v
    }

    func updateNSView(_ nsView: NeutralMenuAnchorNSView, context: Context) {
        if anchorView !== nsView {
            DispatchQueue.main.async { anchorView = nsView }
        }
    }
}

private struct NeutralMenuPicker: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled

    let selectedLabel: String
    let options: [NeutralMenuOption]
    let selectedID: String
    var showDividerAfterFirst: Bool = false
    let onSelect: (String) -> Void

    @State private var anchorView: NeutralMenuAnchorNSView?
    @State private var isHovered = false

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        Button {
            anchorView?.presentMenu(
                options: options,
                selectedID: selectedID,
                showDividerAfterFirst: showDividerAfterFirst,
                onSelect: onSelect
            )
        } label: {
            HStack(spacing: 6) {
                Text(selectedLabel)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(p.inkPrimary)
                    .lineLimit(1)
                HugeIconView(icon: .arrowDown01, size: 11.5)
                    .foregroundStyle(p.inkMuted)
            }
            .padding(.horizontal, 10)
            .frame(height: 27)
            .background(
                RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                    .fill(isHovered ? p.chipBg : p.buttonBg)
                    .overlay(
                        RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                            .strokeBorder(isHovered ? p.borderStrong : p.borderHairline, lineWidth: 0.9)
                    )
                    .shadow(color: p.cardShadow, radius: 1.5, y: 0.8)
            )
            .background(NeutralMenuAnchorRepresentable(anchorView: $anchorView))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .fixedSize(horizontal: true, vertical: false)
        .opacity(isEnabled ? 1.0 : 0.45)
        .onHover { inside in isHovered = inside }
    }
}

private struct NeutralSlider: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled

    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double? = nil

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        let span = max(0.0001, range.upperBound - range.lowerBound)
        let fraction = min(1.0, max(0.0, (value - range.lowerBound) / span))

        GeometryReader { geo in
            let thumbSize: CGFloat = 14
            let trackWidth = max(1, geo.size.width - thumbSize)
            let thumbX = trackWidth * CGFloat(fraction)

            ZStack(alignment: .leading) {
                Capsule(style: .continuous)
                    .fill(p.toggleOffBg)
                    .frame(height: 3.5)
                    .padding(.horizontal, thumbSize * 0.5)

                Capsule(style: .continuous)
                    .fill(p.toggleOnBg)
                    .frame(width: max(4, thumbX + thumbSize * 0.5), height: 3.5)
                    .padding(.leading, thumbSize * 0.5)

                Circle()
                    .fill(Color.white)
                    .overlay(
                        Circle()
                            .strokeBorder(p.borderStrong, lineWidth: 0.9)
                    )
                    .shadow(color: Color.black.opacity(0.14), radius: 2, y: 1)
                    .frame(width: thumbSize, height: thumbSize)
                    .offset(x: thumbX)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        guard isEnabled else { return }
                        let rawX = min(max(0, gesture.location.x - thumbSize * 0.5), trackWidth)
                        let pct = Double(rawX / trackWidth)
                        var next = range.lowerBound + pct * span
                        if let step, step > 0 {
                            next = (next / step).rounded() * step
                        }
                        value = min(range.upperBound, max(range.lowerBound, next))
                    }
            )
        }
        .frame(height: 20)
        .opacity(isEnabled ? 1.0 : 0.45)
    }
}

private struct NeutralLinearProgressBar: View {
    @Environment(\.colorScheme) private var colorScheme
    let value: Double

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        let clamped = min(1.0, max(0.0, value))
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule(style: .continuous)
                    .fill(p.subtleBg)
                Capsule(style: .continuous)
                    .fill(p.toggleOnBg)
                    .frame(width: max(4, geo.size.width * CGFloat(clamped)))
            }
        }
        .frame(height: 4)
    }
}

private struct TahoeCardHeader<Trailing: View>: View {
    @Environment(\.colorScheme) private var colorScheme

    let title: String
    @ViewBuilder var trailing: Trailing

    init(_ title: String, @ViewBuilder trailing: () -> Trailing = { EmptyView() }) {
        self.title = title
        self.trailing = trailing()
    }

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        HStack(alignment: .center) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(p.inkMuted)
            Spacer(minLength: 8)
            trailing
        }
        .padding(.horizontal, 2)
        .padding(.bottom, 7)
    }
}

private struct TahoeCard<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    @ViewBuilder var content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        VStack(spacing: 0) {
            content
        }
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(p.cardBg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(p.borderHairline, lineWidth: 0.9)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .shadow(color: p.cardShadow, radius: 4, y: 1.5)
    }
}

private struct TahoeRow<Accessory: View>: View {
    @Environment(\.colorScheme) private var colorScheme

    let title: String
    let subtitle: String?
    var badge: String? = nil
    var showDivider: Bool = true
    var isSearchHighlighted: Bool = false
    @ViewBuilder var accessory: Accessory

    init(
        _ title: String,
        subtitle: String? = nil,
        badge: String? = nil,
        showDivider: Bool = true,
        isSearchHighlighted: Bool = false,
        @ViewBuilder accessory: () -> Accessory
    ) {
        self.title = title
        self.subtitle = subtitle
        self.badge = badge
        self.showDivider = showDivider
        self.isSearchHighlighted = isSearchHighlighted
        self.accessory = accessory()
    }

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: 2.5) {
                    HStack(spacing: 7) {
                        Text(title)
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(p.inkPrimary)
                        if let badge, !badge.isEmpty {
                            MonochromeTagPill(text: badge)
                        }
                    }
                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.system(size: 11.5))
                            .foregroundStyle(p.inkMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 10)
                accessory
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12.5)
            .background(isSearchHighlighted ? p.chipBg : Color.clear)
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(isSearchHighlighted ? p.borderSelected : Color.clear, lineWidth: 1.2)
                    .padding(2.5)
            )

            if showDivider {
                Rectangle()
                    .fill(p.borderDivider)
                    .frame(height: 0.8)
                    .padding(.leading, 16)
            }
        }
    }
}

private struct MonochromeSegmentedControl<Option: Hashable & Identifiable>: View {
    @Environment(\.colorScheme) private var colorScheme

    let options: [Option]
    let title: (Option) -> String
    @Binding var selection: Option

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        HStack(spacing: 2) {
            ForEach(options) { opt in
                let isSelected = (opt == selection)
                Button {
                    selection = opt
                } label: {
                    Text(title(opt))
                        .font(.system(size: 11.5, weight: isSelected ? .semibold : .medium))
                        .foregroundStyle(isSelected ? p.inkPrimary : p.inkMuted)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4.5)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(isSelected ? p.elevatedSurface : Color.clear)
                                .shadow(color: isSelected ? p.pillShadow : .clear, radius: 2.5, y: 1)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .strokeBorder(isSelected ? p.borderHairline : Color.clear, lineWidth: 0.6)
                                )
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2.5)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(p.subtleBg)
        )
    }
}

private struct SettingRowTitle: View {
    let title: String
    let subtitle: String?

    init(_ title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 13.5, weight: .medium))
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct KeycapBadge: View {
    @Environment(\.colorScheme) private var colorScheme
    let text: String
    var minWidth: CGFloat = 28

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        Text(text)
            .font(.system(size: 11.5, weight: .medium, design: .monospaced))
            .foregroundStyle(p.inkPrimary)
            .padding(.horizontal, 8)
            .padding(.vertical, 3.5)
            .frame(minWidth: minWidth)
            .background(
                RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                    .fill(p.chipBg)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                            .strokeBorder(p.borderHairline, lineWidth: 0.85)
                    )
            )
    }
}

private struct SettingsControlPillBackground: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    var isHighlighted: Bool = false

    func body(content: Content) -> some View {
        let p = TahoePalette(colorScheme: colorScheme)
        content
            .frame(height: 27)
            .background(
                RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                    .fill(isHighlighted ? p.activeBg : p.buttonBg)
                    .overlay(
                        RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                            .strokeBorder(isHighlighted ? p.activeBg : p.borderHairline, lineWidth: 0.9)
                    )
                    .shadow(color: p.cardShadow, radius: 1.5, y: 0.8)
            )
    }
}

// MARK: - Shortcut Recorder Controls

private struct HotKeyRecorderControl: View {
    @Environment(\.colorScheme) private var colorScheme
    @Binding var hotKey: HotKeyConfig?
    let defaultHotKey: HotKeyConfig

    @State private var isRecording = false
    @State private var eventMonitor: Any?

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        HStack(spacing: 6) {
            Button {
                isRecording ? stopRecording() : startRecording()
            } label: {
                Text(isRecording ? "请按下组合键…" : (hotKey?.displayString ?? "点击录制"))
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(
                        isRecording
                            ? p.activeInk
                            : (hotKey == nil ? p.inkMuted : p.inkPrimary)
                    )
                    .lineLimit(1)
                    .padding(.horizontal, 12)
                    .frame(minWidth: 112, maxHeight: .infinity, alignment: .center)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .modifier(SettingsControlPillBackground(isHighlighted: isRecording))

            Button {
                stopRecording()
                hotKey = (hotKey == nil) ? defaultHotKey : nil
            } label: {
                HugeIconView(icon: hotKey == nil ? .refresh : .cancel01, size: 13)
                    .foregroundStyle(p.inkSecondary)
                    .frame(width: 27, height: 27)
                    .background(
                        RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                            .fill(p.buttonBg)
                            .overlay(
                                RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                                    .strokeBorder(p.borderHairline, lineWidth: 0.9)
                            )
                            .shadow(color: p.cardShadow, radius: 1.5, y: 0.8)
                    )
            }
            .buttonStyle(.plain)
            .help(hotKey == nil ? "恢复默认快捷键" : "清除快捷键")
        }
        .onDisappear { stopRecording() }
    }

    private func startRecording() {
        stopRecording()
        isRecording = true
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 0x35 {
                stopRecording()
                return nil
            }
            if let captured = HotKeyConfig.from(event: event) {
                hotKey = captured
                stopRecording()
                return nil
            }
            return nil
        }
    }

    private func stopRecording() {
        isRecording = false
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }
}

private struct ClearableShortcutBadge: View {
    @Environment(\.colorScheme) private var colorScheme
    @Binding var shortcutText: String
    let defaultText: String

    @State private var isRecording = false
    @State private var eventMonitor: Any?
    @State private var pendingSingleModifierCode: UInt16?

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        HStack(spacing: 6) {
            Button {
                isRecording ? stopRecording() : startRecording()
            } label: {
                Text(isRecording ? "请按下按键…" : (shortcutText.isEmpty ? "点击录制" : shortcutText))
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(
                        isRecording
                            ? p.activeInk
                            : (shortcutText.isEmpty ? p.inkMuted : p.inkPrimary)
                    )
                    .lineLimit(1)
                    .padding(.horizontal, 12)
                    .frame(minWidth: 112, maxHeight: .infinity, alignment: .center)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .modifier(SettingsControlPillBackground(isHighlighted: isRecording))

            Button {
                stopRecording()
                shortcutText = shortcutText.isEmpty ? defaultText : ""
            } label: {
                HugeIconView(icon: shortcutText.isEmpty ? .refresh : .cancel01, size: 13)
                    .foregroundStyle(p.inkSecondary)
                    .frame(width: 27, height: 27)
                    .background(
                        RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                            .fill(p.buttonBg)
                            .overlay(
                                RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                                    .strokeBorder(p.borderHairline, lineWidth: 0.9)
                            )
                            .shadow(color: p.cardShadow, radius: 1.5, y: 0.8)
                    )
            }
            .buttonStyle(.plain)
            .help(shortcutText.isEmpty ? "恢复默认快捷键 (\(defaultText))" : "清除快捷键")
        }
        .onDisappear { stopRecording() }
    }

    private func startRecording() {
        stopRecording()
        isRecording = true
        pendingSingleModifierCode = nil
        VoiceInputManager.isRecordingShortcut = true

        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { event in
            if event.type == .keyDown {
                pendingSingleModifierCode = nil
                if event.keyCode == 0x35 {
                    stopRecording()
                    return nil
                }
                if let formatted = VoiceShortcutFormatter.format(keyDown: event) {
                    shortcutText = formatted
                    stopRecording()
                    return nil
                }
                NSSound.beep()
                return nil
            }

            if event.type == .flagsChanged {
                let code = VoiceShortcutFormatter.canonicalModifierKeyCode(event.keyCode)
                guard let modLabel = VoiceShortcutFormatter.singleModifierKeyCodes[code] else { return nil }
                let isPressed: Bool
                switch code {
                case 63: isPressed = event.modifierFlags.contains(.function)
                case 61, 58: isPressed = event.modifierFlags.contains(.option)
                case 54, 55: isPressed = event.modifierFlags.contains(.command)
                case 62, 59: isPressed = event.modifierFlags.contains(.control)
                case 60, 56: isPressed = event.modifierFlags.contains(.shift)
                default: isPressed = false
                }
                if isPressed {
                    pendingSingleModifierCode = (pendingSingleModifierCode == nil) ? code : 0xFFFF
                } else if pendingSingleModifierCode == code {
                    shortcutText = modLabel
                    stopRecording()
                }
                return nil
            }
            return event
        }
    }

    private func stopRecording() {
        isRecording = false
        pendingSingleModifierCode = nil
        VoiceInputManager.isRecordingShortcut = false
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }
}

private struct TranslateShortcutRecorder: View {
    @Environment(\.colorScheme) private var colorScheme
    @Binding var shortcutText: String
    let defaultText: String

    @State private var isRecording = false
    @State private var eventMonitor: Any?
    @State private var downModCode: UInt16?
    @State private var downModAt = Date.distantPast
    @State private var lastTapModCode: UInt16?
    @State private var lastTapAt = Date.distantPast

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        HStack(spacing: 6) {
            Button {
                isRecording ? stopRecording() : startRecording()
            } label: {
                Text(isRecording ? "双击修饰键或组合键…" : (shortcutText.isEmpty ? "点击录制" : shortcutText))
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(
                        isRecording
                            ? p.activeInk
                            : (shortcutText.isEmpty ? p.inkMuted : p.inkPrimary)
                    )
                    .lineLimit(1)
                    .padding(.horizontal, 12)
                    .frame(minWidth: 112, maxHeight: .infinity, alignment: .center)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .modifier(SettingsControlPillBackground(isHighlighted: isRecording))

            Button {
                stopRecording()
                shortcutText = shortcutText.isEmpty ? defaultText : ""
            } label: {
                HugeIconView(icon: shortcutText.isEmpty ? .refresh : .cancel01, size: 13)
                    .foregroundStyle(p.inkSecondary)
                    .frame(width: 27, height: 27)
                    .background(
                        RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                            .fill(p.buttonBg)
                            .overlay(
                                RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                                    .strokeBorder(p.borderHairline, lineWidth: 0.9)
                            )
                            .shadow(color: p.cardShadow, radius: 1.5, y: 0.8)
                    )
            }
            .buttonStyle(.plain)
            .help(shortcutText.isEmpty ? "恢复默认 (\(defaultText))" : "清除快捷键")
        }
        .onDisappear { stopRecording() }
    }

    private func startRecording() {
        stopRecording()
        isRecording = true
        downModCode = nil
        lastTapModCode = nil
        TranslateManager.isRecordingShortcut = true

        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { event in
            if event.type == .keyDown {
                downModCode = nil
                lastTapModCode = nil
                if event.keyCode == 0x35 {
                    stopRecording()
                    return nil
                }
                if let formatted = VoiceShortcutFormatter.format(keyDown: event) {
                    shortcutText = formatted
                    stopRecording()
                    return nil
                }
                NSSound.beep()
                return nil
            }

            if event.type == .flagsChanged {
                let code = VoiceShortcutFormatter.canonicalModifierKeyCode(event.keyCode)
                guard let modLabel = VoiceShortcutFormatter.singleModifierKeyCodes[code] else { return nil }
                let pressed = TranslateShortcutHelper.isModifierPressed(code: code, flags: event.modifierFlags)
                let now = Date()
                if pressed {
                    if downModCode == nil {
                        downModCode = code
                        downModAt = now
                    } else {
                        downModCode = 0xFFFF
                        lastTapModCode = nil
                    }
                } else if downModCode == code {
                    let pressDuration = now.timeIntervalSince(downModAt)
                    downModCode = nil
                    guard pressDuration < 0.35 else {
                        lastTapModCode = nil
                        return nil
                    }
                    if lastTapModCode == code && now.timeIntervalSince(lastTapAt) < 0.45 {
                        shortcutText = "\(TranslateShortcutHelper.doubleTapPrefix)\(modLabel)"
                        stopRecording()
                    } else {
                        lastTapModCode = code
                        lastTapAt = now
                    }
                }
                return nil
            }
            return event
        }
    }

    private func stopRecording() {
        isRecording = false
        downModCode = nil
        lastTapModCode = nil
        TranslateManager.isRecordingShortcut = false
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }
}

// MARK: - Minimal Text Input Field

private struct MinimalInputField: View {
    @Environment(\.colorScheme) private var colorScheme
    @Binding var text: String
    var prompt: String = ""
    var isSecure: Bool = false
    var isMonospaced: Bool = false
    var onSubmit: (() -> Void)? = nil

    @FocusState private var isFocused: Bool

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        Group {
            if isSecure {
                SecureField("", text: $text, prompt: prompt.isEmpty ? nil : Text(prompt))
            } else {
                TextField("", text: $text, prompt: prompt.isEmpty ? nil : Text(prompt))
            }
        }
        .labelsHidden()
        .textFieldStyle(.plain)
        .focusEffectDisabled()
        .multilineTextAlignment(.leading)
        .font(isMonospaced ? .system(size: 12.5, design: .monospaced) : .system(size: 12.5))
        .focused($isFocused)
        .onSubmit { onSubmit?() }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                .fill(p.buttonBg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                .strokeBorder(isFocused ? p.borderSelected : p.borderHairline, lineWidth: isFocused ? 1.2 : 0.9)
        )
    }
}

// MARK: - 1. 输入与词库

private struct DiscoveredDictFile: Identifiable {
    let id: String
    let filename: String
    let displayName: String
    let formattedSize: String
}

private enum CandidatePreviewSample: String, CaseIterable, Identifiable {
    case mixed
    case number
    case slash
    case fuzzy

    var id: String { rawValue }

    var label: String {
        switch self {
        case .mixed: return "中英混输"
        case .number: return "中数混输"
        case .slash: return "/? 顿号"
        case .fuzzy: return "模糊拼音"
        }
    }
}

private struct InputAndDictionarySectionView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject var settings = InputSettings.shared
    @ObservedObject var dictUpdater = DictionaryUpdateManager.shared

    let searchQuery: String

    @State private var previewSample: CandidatePreviewSample = .mixed
    @State private var highlightedCandidateIndex: Int = 0
    @State private var showAutoPairSheet = false
    @State private var showFuzzyPinyinSheet = false
    @State private var showDictFilesDrawer = false
    @State private var switchingTarget: DictionaryPreset?
    @State private var statusMessage: String?
    @State private var isRedeploying = false

    private static let friendlyDictNames: [String: String] = [
        "8105.dict.yaml": "8105 常用字表",
        "41448.dict.yaml": "41448 大字表",
        "base.dict.yaml": "基础词库（base）",
        "ext.dict.yaml": "扩展词库（ext）",
        "tencent.dict.yaml": "腾讯词向量（tencent）",
        "others.dict.yaml": "其他补充（others）",
        "zi.dict.yaml": "单字字表（zi）",
        "jichu.dict.yaml": "基础词库（jichu）",
        "cuoyin.dict.yaml": "错音错字（cuoyin）",
        "duoyin.dict.yaml": "多音兼容（duoyin）",
        "diming.dict.yaml": "地名词库（diming）",
        "mingren.dict.yaml": "名人词库（mingren）",
        "yiren.dict.yaml": "艺人词库（yiren）",
        "yixue.dict.yaml": "医学词库（yixue）",
        "huaxue.dict.yaml": "化学词库（huaxue）",
        "yaopin.dict.yaml": "药品词库（yaopin）",
        "lianxiang.dict.yaml": "联想词库（lianxiang）",
        "custom_simple.dict.yaml": "自定义短语（custom_simple）",
        "rime_mint.chars.dict.yaml": "单字字表（rime_mint.chars）",
        "rime_mint.base.dict.yaml": "基础词库（rime_mint.base）",
        "rime_mint.correlation.dict.yaml": "错音错字（correlation）",
        "rime_mint.compatible.dict.yaml": "多音兼容（compatible）",
        "rime_mint.places.dict.yaml": "地名词库（places）",
        "rime_mint.artists.dict.yaml": "艺人姓名（artists）",
        "rime_mint.famous.dict.yaml": "名人姓名（famous）",
        "other_kaomoji.dict.yaml": "颜文字表情（other_kaomoji）",
        "rime_ice.others.dict.yaml": "雾凇纠错补充（rime_ice.others）"
    ]

    private func isMatch(_ text: String) -> Bool {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        return !q.isEmpty && text.localizedCaseInsensitiveContains(q)
    }

    private var previewContent: (committed: String, marked: String, candidates: [String]) {
        switch previewSample {
        case .mixed:
            let head = settings.autoSpaceChineseEnglish ? "使用 iType 输入法 · " : "使用iType输入法 · "
            return (head, "xie dai ma", ["写代码", "写代吗", "携带", "谢", "协"])
        case .number:
            let head = settings.autoSpaceChineseNumber ? "今天完成 3 项优化 · " : "今天完成3项优化 · "
            let time = settings.autoConvertSymbols ? "12:00" : "12：00"
            return (head, time, [time, "12点", "十二点", "十二", "1200"])
        case .slash:
            let head = settings.slashToEnumerationComma ? "输入、语音、词库 · " : "输入/语音/词库 · "
            return (head, "ci ku", ["词库", "此刻", "刺客", "次", "此"])
        case .fuzzy:
            let head = settings.fuzzyPinyinEnabled ? "模糊匹配中 · " : "严格全拼 · "
            let cands = settings.fuzzyPinyinEnabled
                ? ["知道", "指导", "自豪", "制造", "字号"]
                : ["知道", "指导", "直道", "之交", "至道"]
            return (head, "zhi dao", cands)
        }
    }

    private var pairBadgeText: String {
        guard settings.autoPairEnabled else { return "已关闭" }
        let selected = SymbolPair.all.filter { settings.enabledPairIDs.contains($0.id) }
        if selected.isEmpty { return "未勾选" }
        return selected.prefix(3).map { "\($0.open)\($0.close)" }.joined(separator: " ")
    }

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        VStack(alignment: .leading, spacing: 18) {
            // 1. Pinned Live Candidate Preview Card
            TahoeCard {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        HStack(spacing: 6) {
                            HugeIconView(icon: .keyboard, size: 14)
                                .foregroundStyle(p.inkSecondary)
                            Text("实时候选栏联动预览")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(p.inkSecondary)
                        }
                        Spacer()
                        MonochromeSegmentedControl(
                            options: CandidatePreviewSample.allCases,
                            title: { $0.label },
                            selection: $previewSample
                        )
                        .onChange(of: previewSample) { _, _ in
                            highlightedCandidateIndex = 0
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 4) {
                            Text(previewContent.committed)
                                .font(.system(size: 13))
                                .foregroundStyle(p.inkPrimary)
                            Text(previewContent.marked)
                                .font(.system(size: 12.5, design: .monospaced))
                                .foregroundStyle(p.inkPrimary)
                                .padding(.horizontal, 2)
                                .overlay(
                                    Rectangle()
                                        .fill(p.inkPrimary)
                                        .frame(height: 1.5),
                                    alignment: .bottom
                                )
                        }

                        HStack(spacing: 6) {
                            ForEach(Array(previewContent.candidates.enumerated()), id: \.offset) { idx, word in
                                let isFirst = (idx == highlightedCandidateIndex)
                                Button {
                                    highlightedCandidateIndex = idx
                                } label: {
                                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                                        Text("\(idx + 1).")
                                            .font(.system(size: 11))
                                            .opacity(0.6)
                                        Text(word)
                                            .font(.system(size: 13, weight: isFirst ? .semibold : .regular))
                                    }
                                    .foregroundStyle(isFirst ? p.activeInk : p.inkPrimary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3.5)
                                    .background(
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .fill(isFirst ? p.activeBg : Color.clear)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(p.cardBg)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .strokeBorder(p.borderHairline, lineWidth: 0.9)
                                )
                                .shadow(color: p.cardShadow, radius: 4, y: 1.5)
                        )
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(p.chipBg)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(p.borderHairline, lineWidth: 0.8)
                            )
                    )
                }
                .padding(14)
            }

            // 2. Input Rules & Typography
            VStack(alignment: .leading, spacing: 0) {
                TahoeCardHeader("输入规则与排版") {
                    MonochromeTagPill(text: settings.selectedDictionary.displayName)
                }
                TahoeCard {
                    TahoeRow(
                        "智能拼写",
                        subtitle: "精准匹配候选词并启用整句补全，提升连续打字效率",
                        isSearchHighlighted: isMatch("智能拼写 smartSpelling")
                    ) {
                        Toggle("", isOn: $settings.smartSpelling)
                            .labelsHidden()
                            .toggleStyle(MonochromeToggleStyle())
                    }

                    TahoeRow(
                        "中文与英文间自动添加空格",
                        subtitle: "上屏混合短语时自动保留优雅间距（示例：使用 iType 输入法）",
                        isSearchHighlighted: isMatch("中英文 自动空格")
                    ) {
                        Toggle("", isOn: $settings.autoSpaceChineseEnglish)
                            .labelsHidden()
                            .toggleStyle(MonochromeToggleStyle())
                    }

                    TahoeRow(
                        "中文与数字间自动添加空格",
                        subtitle: "上屏带数字表达时自动分隔（示例：今天完成 3 项优化）",
                        isSearchHighlighted: isMatch("中文数字 自动空格")
                    ) {
                        Toggle("", isOn: $settings.autoSpaceChineseNumber)
                            .labelsHidden()
                            .toggleStyle(MonochromeToggleStyle())
                    }

                    TahoeRow(
                        "符号自动转换",
                        subtitle: "数字间部分符号自动处理为英文半角标点，例如 12：00 替换为 12:00",
                        isSearchHighlighted: isMatch("符号自动转换 标点")
                    ) {
                        Toggle("", isOn: $settings.autoConvertSymbols)
                            .labelsHidden()
                            .toggleStyle(MonochromeToggleStyle())
                    }

                    TahoeRow(
                        "符号自动成对补全",
                        subtitle: "自动补全成对符号的右半部分并将光标置入其中",
                        badge: pairBadgeText,
                        isSearchHighlighted: isMatch("符号自动成对补全 括号 引号")
                    ) {
                        HStack(spacing: 8) {
                            Button(settings.autoPairEnabled ? "配置" : "设置…") {
                                showAutoPairSheet = true
                            }
                            .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                            Toggle("", isOn: $settings.autoPairEnabled)
                                .labelsHidden()
                                .toggleStyle(MonochromeToggleStyle())
                        }
                    }

                    TahoeRow(
                        "输入中文时，将「/?」按键替换为 、",
                        subtitle: "适合中文列举场景快速打出顿号",
                        isSearchHighlighted: isMatch("顿号 斜杠")
                    ) {
                        Toggle("", isOn: $settings.slashToEnumerationComma)
                            .labelsHidden()
                            .toggleStyle(MonochromeToggleStyle())
                    }

                    TahoeRow(
                        "自动编号",
                        subtitle: "输入编号后换行自动填充下一序号，例如输入 1. 后自动填充 2.",
                        isSearchHighlighted: isMatch("自动编号 列表")
                    ) {
                        Toggle("", isOn: $settings.autoNumbering)
                            .labelsHidden()
                            .toggleStyle(MonochromeToggleStyle())
                    }

                    TahoeRow(
                        "模糊拼音",
                        subtitle: "支持声母与韵母自定义映射，修改后自动重新部署",
                        badge: settings.fuzzyPinyinEnabled ? "已启用 \(settings.fuzzyRules.count) 组" : "已关闭",
                        showDivider: false,
                        isSearchHighlighted: isMatch("模糊拼音 zh ch sh n l")
                    ) {
                        HStack(spacing: 8) {
                            Button("设置…") {
                                showFuzzyPinyinSheet = true
                            }
                            .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                            Toggle("", isOn: $settings.fuzzyPinyinEnabled)
                                .labelsHidden()
                                .toggleStyle(MonochromeToggleStyle())
                        }
                    }
                }
            }

            // 3. Shared Rime Dictionaries
            VStack(alignment: .leading, spacing: 8) {
                TahoeCardHeader("词库切换与热更新（共享 itype_shared.userdb）") {
                    HStack(spacing: 10) {
                        Toggle(isOn: $settings.autoUpdateDictionaries) {
                            Text("自动更新词库")
                                .font(.system(size: 11.5))
                                .foregroundStyle(p.inkSecondary)
                        }
                        .toggleStyle(MonochromeToggleStyle())

                        Button {
                            dictUpdater.checkAllUpdates(autoApplyIfEnabled: false)
                        } label: {
                            HStack(spacing: 5) {
                                if dictUpdater.isCheckingAll {
                                    ProgressView().controlSize(.mini)
                                } else {
                                    HugeIconView(icon: .refresh, size: 13)
                                }
                                Text(dictUpdater.isCheckingAll ? "检查中…" : "检查词库更新")
                            }
                        }
                        .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                        .disabled(dictUpdater.isCheckingAll)
                    }
                }

                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 10),
                        GridItem(.flexible(), spacing: 10),
                        GridItem(.flexible(), spacing: 10)
                    ],
                    spacing: 10
                ) {
                    ForEach([DictionaryPreset.rimeIce, .wanxiang, .ohMyRime]) { preset in
                        dictionaryCard(preset, p: p)
                    }
                }

                if settings.isSwitchingDictionary {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("正在切换并部署「\(switchingTarget?.displayName ?? settings.selectedDictionary.displayName)」，首次编译索引约需数秒…")
                            .font(.system(size: 11.5))
                            .foregroundStyle(p.inkSecondary)
                    }
                    .padding(.top, 2)
                } else if let statusMessage {
                    Text(statusMessage)
                        .font(.system(size: 11.5))
                        .foregroundStyle(p.inkSecondary)
                        .padding(.top, 2)
                }

                TahoeCard {
                    VStack(spacing: 0) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.16)) {
                                showDictFilesDrawer.toggle()
                            }
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("词库目录、词表详情与手动部署（\(settings.selectedDictionary.displayName)）")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(p.inkPrimary)
                                    Text(RimeEngine.shared.userDataDir(for: settings.selectedDictionary))
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundStyle(p.inkMuted)
                                        .lineLimit(1)
                                }
                                Spacer()
                                HugeIconView(icon: showDictFilesDrawer ? .arrowUp01 : .arrowDown01, size: 14)
                                    .foregroundStyle(p.inkSecondary)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if showDictFilesDrawer {
                            Rectangle().fill(p.borderDivider).frame(height: 0.8)
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 8) {
                                    Button {
                                        let url = URL(fileURLWithPath: RimeEngine.shared.userDataDir(for: settings.selectedDictionary))
                                        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
                                        NSWorkspace.shared.open(url)
                                    } label: {
                                        HStack(spacing: 5) {
                                            HugeIconView(icon: .folder01, size: 13)
                                            Text("在访达中打开用户目录")
                                        }
                                    }
                                    .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))

                                    Button {
                                        redeployCurrentDictionary()
                                    } label: {
                                        HStack(spacing: 5) {
                                            if isRedeploying {
                                                ProgressView().controlSize(.mini)
                                            } else {
                                                HugeIconView(icon: .refresh, size: 13)
                                            }
                                            Text("重新部署当前词库")
                                        }
                                    }
                                    .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                                    .disabled(settings.isSwitchingDictionary || isRedeploying)

                                    Spacer()
                                }

                                let files = discoveredDictFiles(for: settings.selectedDictionary)
                                if files.isEmpty {
                                    Text("未检测到词表文件")
                                        .font(.system(size: 12))
                                        .foregroundStyle(p.inkMuted)
                                } else {
                                    VStack(spacing: 4) {
                                        ForEach(files) { item in
                                            HStack {
                                                Text(item.displayName)
                                                    .font(.system(size: 12))
                                                    .foregroundStyle(p.inkPrimary)
                                                Text(item.filename)
                                                    .font(.system(size: 11, design: .monospaced))
                                                    .foregroundStyle(p.inkMuted)
                                                Spacer()
                                                Text(item.formattedSize)
                                                    .font(.system(size: 11, design: .monospaced))
                                                    .foregroundStyle(p.inkSecondary)
                                            }
                                            .padding(.vertical, 3)
                                        }
                                    }
                                    .padding(10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(p.subtleBg)
                                    )
                                }
                            }
                            .padding(14)
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showAutoPairSheet) {
            AutoPairSheet(settings: settings)
        }
        .sheet(isPresented: $showFuzzyPinyinSheet) {
            FuzzyPinyinSheet(settings: settings)
        }
        .onAppear {
            dictUpdater.refreshLocalStates()
        }
    }

    @ViewBuilder
    private func dictionaryCard(_ preset: DictionaryPreset, p: TahoePalette) -> some View {
        let isSelected = (settings.selectedDictionary == preset)
        let isAvailable = RimeEngine.shared.isPresetAvailable(preset)
        let isThisSwitching = settings.isSwitchingDictionary && switchingTarget == preset
        let st = dictUpdater.state(for: preset)

        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                Text(preset.displayName)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(p.inkPrimary)
                Spacer(minLength: 4)
                if isThisSwitching {
                    ProgressView().controlSize(.mini)
                } else if isSelected {
                    MonochromeTagPill(text: "使用中", tone: .ok)
                } else if !isAvailable {
                    MonochromeTagPill(text: "未内置", tone: .warn)
                } else {
                    MonochromeTagPill(text: "可用", tone: .neutral)
                }
            }

            Text(preset.subtitle)
                .font(.system(size: 11))
                .foregroundStyle(p.inkMuted)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)

            HStack {
                Text("本机: \(st.localVersion)")
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(p.inkMuted)
                    .lineLimit(1)
                Spacer()
                if st.isUpdating || st.isChecking {
                    ProgressView().controlSize(.mini)
                } else if st.hasUpdate {
                    Button("更新") {
                        Task { await dictUpdater.updateDictionary(preset) }
                    }
                    .buttonStyle(MonochromePrimaryButtonStyle(compact: true))
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(p.cardBg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(isSelected ? p.borderSelected : p.borderHairline, lineWidth: isSelected ? 1.35 : 0.9)
        )
        .shadow(color: isSelected ? p.pillShadow : p.cardShadow, radius: isSelected ? 4 : 3, y: 1.5)
        .contentShape(Rectangle())
        .onTapGesture {
            if !isSelected && isAvailable && !settings.isSwitchingDictionary && !isRedeploying {
                selectPreset(preset)
            }
        }
    }

    private func selectPreset(_ preset: DictionaryPreset) {
        switchingTarget = preset
        statusMessage = nil
        settings.switchDictionary(to: preset) {
            switchingTarget = nil
            statusMessage = "已切换至「\(preset.displayName)」，在任意应用中直接输入即可生效"
        }
    }

    private func redeployCurrentDictionary() {
        isRedeploying = true
        let preset = settings.selectedDictionary
        statusMessage = "正在重新部署「\(preset.displayName)」…"
        DispatchQueue.global(qos: .userInitiated).async {
            settings.writeRimeCustomYAML(for: preset)
            RimeEngine.shared.deploy(waitForMaintenance: true)
            DispatchQueue.main.async {
                isRedeploying = false
                statusMessage = "「\(preset.displayName)」已重新部署完成"
            }
        }
    }

    private func discoveredDictFiles(for preset: DictionaryPreset) -> [DiscoveredDictFile] {
        let dir = (RimeEngine.shared.sharedDataDir(for: preset) as NSString)
            .appendingPathComponent(preset.dictSubdirectory)
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: dir) else {
            return []
        }
        return names
            .filter { $0.hasSuffix(".dict.yaml") }
            .sorted()
            .compactMap { filename in
                let fullPath = (dir as NSString).appendingPathComponent(filename)
                let size = (try? FileManager.default.attributesOfItem(atPath: fullPath)[.size] as? Int64) ?? 0
                let sizeText = ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
                let label = Self.friendlyDictNames[filename] ?? filename.replacingOccurrences(of: ".dict.yaml", with: "")
                return DiscoveredDictFile(
                    id: "\(preset.rawValue)/\(filename)",
                    filename: filename,
                    displayName: label,
                    formattedSize: sizeText
                )
            }
    }
}

private struct AutoPairSheet: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject var settings: InputSettings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("成对符号补全清单")
                    .font(.system(size: 15, weight: .semibold))
                Spacer()
                Button { dismiss() } label: {
                    HugeIconView(icon: .cancel01, size: 15)
                        .foregroundStyle(p.inkSecondary)
                }
                .buttonStyle(.plain)
            }

            TahoeCard {
                TahoeRow("启用符号自动补全", showDivider: false) {
                    Toggle("", isOn: $settings.autoPairEnabled)
                        .labelsHidden()
                        .toggleStyle(MonochromeToggleStyle())
                }
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(SymbolPair.all) { pair in
                    let isOn = settings.enabledPairIDs.contains(pair.id)
                    Button {
                        if isOn {
                            settings.enabledPairIDs.remove(pair.id)
                        } else {
                            settings.enabledPairIDs.insert(pair.id)
                        }
                    } label: {
                        HStack {
                            Text(pair.label)
                                .font(.system(size: 12.5, weight: isOn ? .semibold : .medium))
                            Spacer()
                            HugeIconView(icon: isOn ? .checkmarkCircle02 : .plusSign, size: 14)
                                .foregroundStyle(isOn ? p.inkPrimary : p.inkMuted)
                        }
                        .foregroundStyle(isOn ? p.inkPrimary : p.inkSecondary)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(isOn ? p.elevatedSurface : p.chipBg)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .strokeBorder(isOn ? p.borderSelected : p.borderHairline, lineWidth: isOn ? 1.25 : 0.85)
                                )
                                .shadow(color: isOn ? p.pillShadow : .clear, radius: 2.5, y: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(!settings.autoPairEnabled)
                    .opacity(settings.autoPairEnabled ? 1.0 : 0.45)
                }
            }

            HStack {
                Spacer()
                Button("完成") { dismiss() }
                    .buttonStyle(MonochromePrimaryButtonStyle())
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 440)
        .background(p.windowBg)
    }
}

private struct FuzzyPinyinSheet: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject var settings: InputSettings
    @Environment(\.dismiss) private var dismiss

    private let initialRules = FuzzyPinyinRule.allCases.filter { $0.isInitial }
    private let finalRules = FuzzyPinyinRule.allCases.filter { !$0.isInitial }

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("模糊拼音组合设置")
                    .font(.system(size: 15, weight: .semibold))
                Spacer()
                Button { dismiss() } label: {
                    HugeIconView(icon: .cancel01, size: 15)
                        .foregroundStyle(p.inkSecondary)
                }
                .buttonStyle(.plain)
            }

            TahoeCard {
                TahoeRow("启用模糊拼音", subtitle: "修改后将自动重新部署生效", showDivider: false) {
                    Toggle("", isOn: $settings.fuzzyPinyinEnabled)
                        .labelsHidden()
                        .toggleStyle(MonochromeToggleStyle())
                }
            }

            Text("声母模糊音")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(p.inkMuted)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(initialRules) { rule in
                    fuzzyButton(rule, p: p)
                }
            }

            Text("韵母模糊音")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(p.inkMuted)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(finalRules) { rule in
                    fuzzyButton(rule, p: p)
                }
            }

            HStack {
                Spacer()
                Button("完成") { dismiss() }
                    .buttonStyle(MonochromePrimaryButtonStyle())
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 470)
        .background(p.windowBg)
    }

    private func fuzzyButton(_ rule: FuzzyPinyinRule, p: TahoePalette) -> some View {
        let isOn = settings.fuzzyRules.contains(rule)
        return Button {
            if isOn {
                settings.fuzzyRules.remove(rule)
            } else {
                settings.fuzzyRules.insert(rule)
            }
        } label: {
            HStack {
                Text(rule.label)
                    .font(.system(size: 12, weight: isOn ? .semibold : .medium, design: .monospaced))
                Spacer()
                HugeIconView(icon: isOn ? .checkmarkCircle02 : .plusSign, size: 13.5)
                    .foregroundStyle(isOn ? p.inkPrimary : p.inkMuted)
            }
            .foregroundStyle(isOn ? p.inkPrimary : p.inkSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isOn ? p.elevatedSurface : p.chipBg)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(isOn ? p.borderSelected : p.borderHairline, lineWidth: isOn ? 1.25 : 0.85)
                    )
                    .shadow(color: isOn ? p.pillShadow : .clear, radius: 2.5, y: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(!settings.fuzzyPinyinEnabled)
        .opacity(settings.fuzzyPinyinEnabled ? 1.0 : 0.45)
    }
}

// MARK: - 2. 语音输入（含 Hub 图标与外观定制）

private struct VoiceCookieSheet: View {
    @Environment(\.colorScheme) private var colorScheme
    let channel: VoiceCloudChannel
    let onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var cookieText: String = ""
    @State private var errorMessage: String?

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                VoiceChannelIconView(channel: channel, isActive: true, size: 32, cornerRadius: 8)
                VStack(alignment: .leading, spacing: 3) {
                    Text("配置「\(channel.displayName)」登录 Cookie")
                        .font(.system(size: 14.5, weight: .semibold))
                    Text(channel.cookieHint)
                        .font(.system(size: 12))
                        .foregroundStyle(p.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                ZStack(alignment: .topLeading) {
                    TextEditor(text: $cookieText)
                        .font(.system(size: 12, design: .monospaced))
                        .scrollContentBackground(.hidden)
                        .padding(8)
                        .frame(height: 100)

                    if cookieText.isEmpty {
                        Text("在此粘贴完整的 Cookie 字符串…（仅作用于识别请求，不会更改胶囊图标）")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(p.inkMuted)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 10)
                            .allowsHitTesting(false)
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(p.chipBg)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(errorMessage != nil ? p.errInk : p.borderHairline, lineWidth: 0.9)
                )

                if let errorMessage {
                    HStack(spacing: 5) {
                        HugeIconView(icon: .alertCircle, size: 13)
                        Text(errorMessage)
                    }
                    .font(.system(size: 11.5))
                    .foregroundStyle(p.errInk)
                }

                if let urlStr = channel.loginURLString, let url = URL(string: urlStr) {
                    Button {
                        NSWorkspace.shared.open(url)
                    } label: {
                        HStack(spacing: 5) {
                            HugeIconView(icon: .globe, size: 13)
                            Text("在浏览器打开官方登录页")
                            HugeIconView(icon: .squareArrowUpRight, size: 12)
                        }
                    }
                    .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                }
            }

            Divider()

            HStack(spacing: 8) {
                if VoiceInputManager.shared.hasAccountCookie(for: channel) {
                    Button("清除已保存登录") {
                        _ = VoiceInputManager.shared.setAccountCookie("", for: channel)
                        onSaved()
                        dismiss()
                    }
                    .buttonStyle(MonochromeDestructiveButtonStyle())
                }
                Spacer()
                Button("取消") { dismiss() }
                    .buttonStyle(MonochromeSecondaryButtonStyle())
                    .keyboardShortcut(.cancelAction)

                Button("验证并保存") {
                    if VoiceInputManager.shared.setAccountCookie(cookieText, for: channel) {
                        onSaved()
                        dismiss()
                    } else {
                        errorMessage = "未检测到有效的登录 Cookie 字段，请检查后重试"
                    }
                }
                .buttonStyle(MonochromePrimaryButtonStyle())
                .keyboardShortcut(.defaultAction)
                .disabled(cookieText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 470)
        .background(p.windowBg)
    }
}

private struct VoiceSectionView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject var settings = InputSettings.shared
    @ObservedObject var voice = VoiceInputManager.shared

    let searchQuery: String

    @State private var microphones: [VoiceMicrophoneDevice] = VoiceMicrophoneDevice.all()
    @State private var systemSounds: [String] = VoiceSystemSoundPlayer.availableSystemSounds()
    @State private var editingCookieChannel: VoiceCloudChannel?
    @State private var cookieRefreshTick: Int = 0

    private func isMatch(_ text: String) -> Bool {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        return !q.isEmpty && text.localizedCaseInsensitiveContains(q)
    }

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        let _ = cookieRefreshTick

        VStack(alignment: .leading, spacing: 18) {
            // 1. Voice Hub Style, Icon & Appearance Customizer (Decoupled from ASR)
            VStack(alignment: .leading, spacing: 0) {
                TahoeCardHeader("语音胶囊形态与外观（与识别通道解耦）") {
                    HStack(spacing: 8) {
                        MonochromeTagPill(text: "\(settings.voiceHubCapsuleStyle.codeTag) \(settings.voiceHubCapsuleStyle.displayName) · \(settings.voiceHubIcon.displayName)")
                        Button {
                            VoiceInputManager.shared.togglePreviewDemoHUD()
                        } label: {
                            HStack(spacing: 5) {
                                HugeIconView(icon: .voice, size: 13)
                                Text("桌面预览语音胶囊")
                            }
                        }
                        .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                    }
                }

                TahoeCard {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 8) {
                            HugeIconView(icon: .infoCircle, size: 14)
                                .foregroundStyle(p.inkMuted)
                            Text("可随时切换 3 套开源流派胶囊形态；图标与动效均与豆包、微信、千问等底层识别通道解耦。")
                                .font(.system(size: 11.5))
                                .foregroundStyle(p.inkSecondary)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(p.chipBg)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .strokeBorder(p.borderHairline, lineWidth: 0.8)
                                )
                        )

                        // Capsule Style Switcher (06 Default / 03 / 04) + Live Preview
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("胶囊形态")
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundStyle(p.inkPrimary)
                                    Text(settings.voiceHubCapsuleStyle.subtitle)
                                        .font(.system(size: 11))
                                        .foregroundStyle(p.inkMuted)
                                        .lineLimit(1)
                                }

                                Spacer(minLength: 8)

                                VoiceHubMiniLivePreview(
                                    capsuleStyle: settings.voiceHubCapsuleStyle,
                                    icon: settings.voiceHubIcon,
                                    badgeStyle: settings.voiceHubBadgeStyle,
                                    tone: settings.voiceHubCapsuleTone,
                                    animation: settings.voiceHubIconAnimation,
                                    waveStyle: settings.voiceHubWaveStyle,
                                    monolithLead: settings.voiceMonolithLeadStyle,
                                    orbRing: settings.voiceOrbRingStyle
                                )
                            }

                            LazyVGrid(
                                columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3),
                                spacing: 8
                            ) {
                                ForEach(VoiceHubCapsuleStyle.allCases) { style in
                                    let active = (settings.voiceHubCapsuleStyle == style)
                                    Button {
                                        settings.voiceHubCapsuleStyle = style
                                    } label: {
                                        VStack(alignment: .leading, spacing: 6) {
                                            HStack(spacing: 6) {
                                                HugeIconView(icon: style.previewIcon, size: 15)
                                                    .foregroundStyle(active ? p.inkPrimary : p.inkSecondary)
                                                Text("\(style.codeTag) \(style.displayName)")
                                                    .font(.system(size: 12, weight: .semibold))
                                                    .foregroundStyle(active ? p.inkPrimary : p.inkSecondary)
                                                    .lineLimit(1)
                                                Spacer(minLength: 0)
                                                if style == .splitPro {
                                                    Text("默认")
                                                        .font(.system(size: 9.5, weight: .semibold))
                                                        .foregroundStyle(active ? p.activeInk : p.inkMuted)
                                                        .padding(.horizontal, 5.5)
                                                        .padding(.vertical, 1.5)
                                                        .background(
                                                            Capsule()
                                                                .fill(active ? p.activeBg : p.subtleBg)
                                                        )
                                                }
                                            }
                                            Text(style.subtitle)
                                                .font(.system(size: 10))
                                                .foregroundStyle(p.inkMuted)
                                                .lineLimit(2)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                        .frame(maxWidth: .infinity, minHeight: 58, alignment: .topLeading)
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 9)
                                        .background(
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .fill(active ? p.elevatedSurface : p.chipBg)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                        .strokeBorder(active ? p.borderSelected : p.borderHairline, lineWidth: active ? 1.35 : 0.85)
                                                )
                                                .shadow(color: active ? p.pillShadow : .clear, radius: 3, y: 1.5)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        Rectangle().fill(p.borderDivider).frame(height: 0.8)

                        // Hub Icon Grid (Shared across all 3 capsule styles)
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Hub 图标")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(p.inkPrimary)

                            LazyVGrid(
                                columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5),
                                spacing: 8
                            ) {
                                ForEach(VoiceHubIconOption.allCases) { option in
                                    let active = (settings.voiceHubIcon == option)
                                    Button {
                                        settings.voiceHubIcon = option
                                    } label: {
                                        VStack(spacing: 6) {
                                            HugeIconView(icon: option.hugeIcon, size: 18)
                                            Text(option.displayName)
                                                .font(.system(size: 10.5, weight: active ? .semibold : .medium))
                                                .lineLimit(1)
                                        }
                                        .foregroundStyle(active ? p.inkPrimary : p.inkSecondary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 9)
                                        .padding(.horizontal, 4)
                                        .background(
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .fill(active ? p.elevatedSurface : p.chipBg)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                        .strokeBorder(active ? p.borderSelected : p.borderHairline, lineWidth: active ? 1.3 : 0.85)
                                                )
                                                .shadow(color: active ? p.pillShadow : .clear, radius: 2.5, y: 1)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        Rectangle().fill(p.borderDivider).frame(height: 0.8)

                        // Style-specific fine-tuning options
                        if settings.voiceHubCapsuleStyle == .splitPro {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 16) {
                                    HStack(spacing: 8) {
                                        Text("声波形态")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(p.inkSecondary)
                                        MonochromeSegmentedControl(
                                            options: VoiceHubWaveStyle.allCases,
                                            title: { $0.displayName },
                                            selection: $settings.voiceHubWaveStyle
                                        )
                                    }
                                    Spacer(minLength: 8)
                                    HStack(spacing: 8) {
                                        Text("出字尾部伴随微声波")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(p.inkSecondary)
                                        Toggle("", isOn: $settings.voiceHubTailWave)
                                            .labelsHidden()
                                            .toggleStyle(MonochromeToggleStyle())
                                    }
                                }

                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text("圆球动效")
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(p.inkPrimary)
                                        Spacer()
                                        Text(
                                            settings.voiceHubBadgeStyle == .hidden
                                                ? "当前为「仅留声波」形态，切换实心或线条即可显示圆球动效"
                                                : settings.voiceHubIconAnimation.subtitle
                                        )
                                        .font(.system(size: 11))
                                        .foregroundStyle(p.inkMuted)
                                        .lineLimit(1)
                                    }

                                    TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: settings.voiceHubBadgeStyle == .hidden)) { timeline in
                                        let cardT = CGFloat(timeline.date.timeIntervalSinceReferenceDate)
                                        let cardRms: CGFloat = 0.50 + 0.28 * sin(cardT * 3.8)
                                        let effectiveCardBadge: VoiceHubBadgeStyle = (settings.voiceHubBadgeStyle == .hidden) ? .solid : settings.voiceHubBadgeStyle

                                        LazyVGrid(
                                            columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3),
                                            spacing: 8
                                        ) {
                                            ForEach(VoiceHubIconAnimation.allCases) { anim in
                                                let active = (settings.voiceHubIconAnimation == anim)
                                                let cardIsDarkSurface = (colorScheme == .dark)
                                                Button {
                                                    settings.voiceHubIconAnimation = anim
                                                } label: {
                                                    HStack(spacing: 8) {
                                                        VoiceAnimationCardBadgeView(
                                                            icon: settings.voiceHubIcon,
                                                            badgeStyle: effectiveCardBadge,
                                                            animation: anim,
                                                            isDarkSurface: cardIsDarkSurface,
                                                            time: cardT,
                                                            rms: cardRms
                                                        )
                                                        VStack(alignment: .leading, spacing: 2) {
                                                            Text(anim.displayName)
                                                                .font(.system(size: 12, weight: .semibold))
                                                                .foregroundStyle(active ? p.inkPrimary : p.inkSecondary)
                                                                .lineLimit(1)
                                                            Text(anim.subtitle)
                                                                .font(.system(size: 10))
                                                                .foregroundStyle(p.inkMuted)
                                                                .lineLimit(1)
                                                        }
                                                        Spacer(minLength: 0)
                                                    }
                                                    .frame(maxWidth: .infinity, alignment: .leading)
                                                    .padding(.horizontal, 10)
                                                    .padding(.vertical, 8)
                                                    .background(
                                                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                                                            .fill(active ? p.elevatedSurface : p.chipBg)
                                                            .overlay(
                                                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                                                    .strokeBorder(active ? p.borderSelected : p.borderHairline, lineWidth: active ? 1.3 : 0.85)
                                                            )
                                                            .shadow(color: active ? p.pillShadow : .clear, radius: 2.5, y: 1)
                                                    )
                                                }
                                                .buttonStyle(.plain)
                                            }
                                        }
                                        .opacity(settings.voiceHubBadgeStyle == .hidden ? 0.50 : 1.0)
                                    }
                                }

                                HStack(spacing: 16) {
                                    HStack(spacing: 8) {
                                        Text("圆球样式")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(p.inkSecondary)
                                        MonochromeSegmentedControl(
                                            options: VoiceHubBadgeStyle.allCases,
                                            title: { $0.displayName },
                                            selection: $settings.voiceHubBadgeStyle
                                        )
                                    }
                                    Spacer(minLength: 8)
                                    HStack(spacing: 8) {
                                        Text("胶囊色调")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(p.inkSecondary)
                                        MonochromeSegmentedControl(
                                            options: VoiceHubCapsuleTone.allCases,
                                            title: { $0.displayName },
                                            selection: $settings.voiceHubCapsuleTone
                                        )
                                    }
                                }
                            }
                        } else if settings.voiceHubCapsuleStyle == .monolithBar {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 16) {
                                    HStack(spacing: 8) {
                                        Text("前导样式")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(p.inkSecondary)
                                        MonochromeSegmentedControl(
                                            options: VoiceMonolithLeadStyle.allCases,
                                            title: { $0.displayName },
                                            selection: $settings.voiceMonolithLeadStyle
                                        )
                                    }
                                    Spacer(minLength: 8)
                                    HStack(spacing: 8) {
                                        Text("胶囊色调")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(p.inkSecondary)
                                        MonochromeSegmentedControl(
                                            options: VoiceHubCapsuleTone.allCases,
                                            title: { $0.displayName },
                                            selection: $settings.voiceHubCapsuleTone
                                        )
                                    }
                                }

                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("待命底边微横条 (42×5pt)")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(p.inkPrimary)
                                        Text("未录音时在屏幕底部保留 42×5pt 极细休眠指示条，点击可直接开启听写")
                                            .font(.system(size: 11))
                                            .foregroundStyle(p.inkMuted)
                                    }
                                    Spacer()
                                    Toggle("", isOn: $settings.voiceMonolithIdleBar)
                                        .labelsHidden()
                                        .toggleStyle(MonochromeToggleStyle())
                                }
                                .padding(.top, 2)
                            }
                        } else {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 16) {
                                    HStack(spacing: 8) {
                                        Text("声学外环")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(p.inkSecondary)
                                        MonochromeSegmentedControl(
                                            options: VoiceOrbRingStyle.allCases,
                                            title: { $0.displayName },
                                            selection: $settings.voiceOrbRingStyle
                                        )
                                    }
                                    Spacer(minLength: 8)
                                    HStack(spacing: 8) {
                                        Text("胶囊色调")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(p.inkSecondary)
                                        MonochromeSegmentedControl(
                                            options: VoiceHubCapsuleTone.allCases,
                                            title: { $0.displayName },
                                            selection: $settings.voiceHubCapsuleTone
                                        )
                                    }
                                }

                                Text("聆听态仅显示 36pt 独立声学流体球，识别出第一个字后平滑向右液态展开为 32pt 字幕胶囊。")
                                    .font(.system(size: 11))
                                    .foregroundStyle(p.inkMuted)
                            }
                        }
                    }
                    .padding(16)
                }
            }

            // 2. Cloud ASR Channels (using neutral monochrome Hugeicons)
            VStack(alignment: .leading, spacing: 0) {
                TahoeCardHeader("语音识别引擎（切换通道不影响 Hub 图标）") {
                    MonochromeTagPill(text: "当前通道：\(settings.voicePrimaryChannel.displayName)")
                }
                TahoeCard {
                    ForEach(Array(VoiceCloudChannel.allCases.enumerated()), id: \.element.id) { idx, channel in
                        let isPrimary = (settings.voicePrimaryChannel == channel)
                        let hasCookie = voice.hasAccountCookie(for: channel)
                        let isLast = (idx == VoiceCloudChannel.allCases.count - 1)

                        VStack(spacing: 0) {
                            HStack(spacing: 12) {
                                VoiceChannelIconView(channel: channel, isActive: isPrimary, size: 30, cornerRadius: 8)

                                VStack(alignment: .leading, spacing: 2.5) {
                                    HStack(spacing: 7) {
                                        Text(channel.displayName)
                                            .font(.system(size: 13.5, weight: isPrimary ? .semibold : .medium))
                                            .foregroundStyle(p.inkPrimary)
                                        if channel.requiresAccountCookie {
                                            MonochromeTagPill(
                                                text: hasCookie ? "已配置凭据" : "需登录 Cookie",
                                                tone: hasCookie ? .ok : .warn
                                            )
                                        } else {
                                            MonochromeTagPill(text: "免登录就绪", tone: isPrimary ? .ok : .neutral)
                                        }
                                    }
                                    Text(channel.subtitle)
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(p.inkMuted)
                                }

                                Spacer(minLength: 8)

                                if channel.requiresAccountCookie {
                                    Button {
                                        editingCookieChannel = channel
                                    } label: {
                                        HStack(spacing: 4) {
                                            HugeIconView(icon: .key01, size: 12.5)
                                            Text(hasCookie ? "修改 Cookie" : "配置 Cookie")
                                        }
                                    }
                                    .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                                }

                                MonochromeTagPill(
                                    text: isPrimary ? "当前通道" : "点击启用",
                                    tone: isPrimary ? .ok : .neutral
                                )
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if channel.requiresAccountCookie && !hasCookie {
                                    editingCookieChannel = channel
                                } else {
                                    settings.voicePrimaryChannel = channel
                                    voice.prewarm(channel: channel)
                                }
                            }

                            if !isLast {
                                Rectangle()
                                    .fill(p.borderDivider)
                                    .frame(height: 0.8)
                                    .padding(.leading, 58)
                            }
                        }
                    }
                }
            }

            // 3. Hotkeys, Mic & Filler Settings
            VStack(alignment: .leading, spacing: 0) {
                TahoeCardHeader("收音与口癖处理")
                TahoeCard {
                    TahoeRow(
                        "按住说话热键",
                        subtitle: "按住说话，松手自动上屏",
                        isSearchHighlighted: isMatch("按住说话 fn")
                    ) {
                        HStack(spacing: 10) {
                            ClearableShortcutBadge(shortcutText: $settings.shortcutVoiceHoldKey, defaultText: "fn")
                            Toggle("", isOn: $settings.shortcutVoiceHold)
                                .labelsHidden()
                                .toggleStyle(MonochromeToggleStyle())
                        }
                    }

                    TahoeRow(
                        "点按开启语音输入",
                        subtitle: "按下即开始持续收音，按任意键或点击取消结束",
                        isSearchHighlighted: isMatch("启动语音 快捷键 fn 空格")
                    ) {
                        HStack(spacing: 10) {
                            ClearableShortcutBadge(shortcutText: $settings.shortcutVoiceStartKey, defaultText: "fn 空格")
                            Toggle("", isOn: $settings.shortcutVoiceStart)
                                .labelsHidden()
                                .toggleStyle(MonochromeToggleStyle())
                        }
                    }

                    TahoeRow(
                        "自动剔除口头禅与犹豫词",
                        subtitle: "自动清理「嗯、那个、就是说、对就是这样」等冗余语气词",
                        isSearchHighlighted: isMatch("口癖 口头禅")
                    ) {
                        Toggle("", isOn: $settings.voiceRemoveFillers)
                            .labelsHidden()
                            .toggleStyle(MonochromeToggleStyle())
                    }

                    TahoeRow(
                        "静音自动结束",
                        subtitle: "点按或免提模式下检测到连续静音后自动停止收音",
                        isSearchHighlighted: isMatch("静音 自动结束")
                    ) {
                        HStack(spacing: 10) {
                            if settings.voiceSilenceAutoStop {
                                NeutralSlider(
                                    value: $settings.voiceSilenceDuration,
                                    range: 0.8...4.0,
                                    step: 0.1
                                )
                                .frame(width: 110)
                                Text(String(format: "%.1f 秒", settings.voiceSilenceDuration))
                                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                                    .foregroundStyle(p.inkSecondary)
                                    .frame(width: 44, alignment: .trailing)
                            }
                            Toggle("", isOn: $settings.voiceSilenceAutoStop)
                                .labelsHidden()
                                .toggleStyle(MonochromeToggleStyle())
                        }
                    }

                    TahoeRow(
                        "录音时降低系统媒体音量",
                        subtitle: "减少背景音乐或视频干扰，结束收音后自动恢复",
                        isSearchHighlighted: isMatch("降低音量 背景音乐")
                    ) {
                        HStack(spacing: 10) {
                            if settings.voiceDuckVolumeEnabled {
                                NeutralSlider(
                                    value: $settings.voiceDuckVolumePercent,
                                    range: 10...100,
                                    step: 5
                                )
                                .frame(width: 110)
                                Text("-\(Int(settings.voiceDuckVolumePercent))%")
                                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                                    .foregroundStyle(p.inkSecondary)
                                    .frame(width: 44, alignment: .trailing)
                            }
                            Toggle("", isOn: $settings.voiceDuckVolumeEnabled)
                                .labelsHidden()
                                .toggleStyle(MonochromeToggleStyle())
                        }
                    }

                    TahoeRow(
                        "麦克风设备",
                        isSearchHighlighted: isMatch("麦克风 设备")
                    ) {
                        let micOptions = [NeutralMenuOption(id: "", label: "系统默认麦克风")]
                            + microphones.map { NeutralMenuOption(id: $0.id, label: $0.name) }
                        let currentMicLabel = micOptions.first(where: { $0.id == settings.voiceMicrophoneUID })?.label ?? "系统默认麦克风"
                        NeutralMenuPicker(
                            selectedLabel: currentMicLabel,
                            options: micOptions,
                            selectedID: settings.voiceMicrophoneUID,
                            showDividerAfterFirst: !microphones.isEmpty
                        ) { newID in
                            settings.voiceMicrophoneUID = newID
                            VoiceInputManager.shared.syncMicrophonePreference()
                        }
                    }

                    TahoeRow(
                        "麦克风后台预热",
                        subtitle: "麦克风保持低功耗就绪状态，实现 0ms 即按即录",
                        showDivider: false,
                        isSearchHighlighted: isMatch("麦克风 预热 常驻")
                    ) {
                        Toggle("", isOn: $settings.voiceAlwaysOnMic)
                            .labelsHidden()
                            .toggleStyle(MonochromeToggleStyle())
                            .onChange(of: settings.voiceAlwaysOnMic) { _, enabled in
                                VoiceInputManager.shared.handleAlwaysOnSettingChanged(enabled)
                            }
                    }
                }
            }

            // 4. Sound Cues
            VStack(alignment: .leading, spacing: 0) {
                TahoeCardHeader("提示音")
                TahoeCard {
                    TahoeRow("启用阶段提示音", subtitle: "录音开始、识别处理或失败时播放轻提示音") {
                        Toggle("", isOn: $settings.voiceSoundEnabled)
                            .labelsHidden()
                            .toggleStyle(MonochromeToggleStyle())
                    }
                    soundCueRow(title: "录音开始", subtitle: "开始录入语音时", selection: $settings.voiceSoundStart, showDivider: true)
                    soundCueRow(title: "识别完成", subtitle: "录音结束进入识别或上屏", selection: $settings.voiceSoundStop, showDivider: true)
                    soundCueRow(title: "识别异常", subtitle: "网络失败、超时或无语音内容时", selection: $settings.voiceSoundError, showDivider: false)
                }
            }
        }
        .sheet(item: $editingCookieChannel) { channel in
            VoiceCookieSheet(channel: channel) {
                cookieRefreshTick &+= 1
            }
        }
        .onAppear {
            microphones = VoiceMicrophoneDevice.all()
            systemSounds = VoiceSystemSoundPlayer.availableSystemSounds()
        }
    }

    @ViewBuilder
    private func soundCueRow(title: String, subtitle: String, selection: Binding<String>, showDivider: Bool) -> some View {
        let current = selection.wrappedValue
        let soundOptions = [NeutralMenuOption(id: "", label: "不发声")]
            + systemSounds.map { NeutralMenuOption(id: $0, label: $0) }
        TahoeRow(title, subtitle: subtitle, showDivider: showDivider) {
            HStack(spacing: 8) {
                NeutralMenuPicker(
                    selectedLabel: current.isEmpty ? "不发声" : current,
                    options: soundOptions,
                    selectedID: current,
                    showDividerAfterFirst: !systemSounds.isEmpty
                ) { newSound in
                    selection.wrappedValue = newSound
                }

                Button {
                    VoiceSystemSoundPlayer.play(named: current)
                } label: {
                    HStack(spacing: 4) {
                        HugeIconView(icon: .volumeHigh, size: 13)
                        Text("试听")
                    }
                }
                .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                .disabled(current.isEmpty || !settings.voiceSoundEnabled)
            }
            .disabled(!settings.voiceSoundEnabled)
        }
    }
}

// MARK: - Shared Monochrome Orb Canvas Renderer & Live Mini Previews

private enum VoiceOrbCanvasRenderer {
    private static func makeTaperedOrbitCrescentPath(
        center: CGPoint,
        radius: CGFloat,
        tailAngle: CGFloat,
        headAngle: CGFloat,
        maxHalfWidth: CGFloat,
        steps: Int = 44
    ) -> Path {
        var p = Path()
        for i in 0...steps {
            let u = CGFloat(i) / CGFloat(steps)
            let a = tailAngle + (headAngle - tailAngle) * u
            let hw = maxHalfWidth * pow(u, 0.85)
            let pt = CGPoint(x: center.x + (radius + hw) * cos(a), y: center.y + (radius + hw) * sin(a))
            if i == 0 {
                p.move(to: pt)
            } else {
                p.addLine(to: pt)
            }
        }
        let dirSign: CGFloat = (headAngle >= tailAngle) ? 1.0 : -1.0
        let normalX = cos(headAngle)
        let normalY = sin(headAngle)
        let tangentX = -sin(headAngle) * dirSign
        let tangentY = cos(headAngle) * dirSign
        let hx = center.x + radius * normalX
        let hy = center.y + radius * normalY
        let capSteps = 10
        for j in 1..<capSteps {
            let phi = (CGFloat(j) / CGFloat(capSteps)) * .pi
            let pt = CGPoint(
                x: hx + maxHalfWidth * (cos(phi) * normalX + sin(phi) * tangentX),
                y: hy + maxHalfWidth * (cos(phi) * normalY + sin(phi) * tangentY)
            )
            p.addLine(to: pt)
        }
        for i in stride(from: steps, through: 0, by: -1) {
            let u = CGFloat(i) / CGFloat(steps)
            let a = tailAngle + (headAngle - tailAngle) * u
            let hw = maxHalfWidth * pow(u, 0.85)
            let pt = CGPoint(x: center.x + (radius - hw) * cos(a), y: center.y + (radius - hw) * sin(a))
            p.addLine(to: pt)
        }
        p.closeSubpath()
        return p
    }

    static func drawAnimatedOrb(
        ctx: inout GraphicsContext,
        center: CGPoint,
        badgeSize: CGFloat,
        icon: HugeIcon,
        badgeStyle: VoiceHubBadgeStyle,
        animation: VoiceHubIconAnimation,
        isDarkSurface: Bool,
        t: CGFloat,
        rms: CGFloat
    ) {
        guard badgeStyle != .hidden else { return }

        let capsuleBg = isDarkSurface
            ? Color(.sRGB, red: 0.086, green: 0.086, blue: 0.102)
            : Color(.sRGB, red: 0.988, green: 0.988, blue: 0.992)
        let borderColor = isDarkSurface
            ? Color.white.opacity(0.16)
            : Color(.sRGB, red: 0.035, green: 0.035, blue: 0.043).opacity(0.12)
        let borderStrong = isDarkSurface
            ? Color.white.opacity(0.28)
            : Color(.sRGB, red: 0.035, green: 0.035, blue: 0.043).opacity(0.22)
        let badgeTopBg = isDarkSurface
            ? Color(.sRGB, red: 1.000, green: 1.000, blue: 1.000)
            : Color(.sRGB, red: 0.137, green: 0.137, blue: 0.157)
        let badgeBottomBg = isDarkSurface
            ? Color(.sRGB, red: 0.894, green: 0.894, blue: 0.906)
            : Color(.sRGB, red: 0.043, green: 0.043, blue: 0.055)
        let badgeInkNS = isDarkSurface
            ? NSColor(srgbRed: 0.067, green: 0.067, blue: 0.078, alpha: 1.0)
            : NSColor(srgbRed: 0.980, green: 0.980, blue: 0.988, alpha: 1.0)
        let inkColor = isDarkSurface
            ? Color(.sRGB, red: 0.957, green: 0.957, blue: 0.961)
            : Color(.sRGB, red: 0.067, green: 0.067, blue: 0.078)
        let inkNS = isDarkSurface
            ? NSColor(srgbRed: 0.957, green: 0.957, blue: 0.961, alpha: 1.0)
            : NSColor(srgbRed: 0.067, green: 0.067, blue: 0.078, alpha: 1.0)

        let ratio = badgeSize / 24.0
        let baseRect = CGRect(
            x: center.x - badgeSize * 0.5,
            y: center.y - badgeSize * 0.5,
            width: badgeSize,
            height: badgeSize
        )
        let tintNS = (badgeStyle == .solid) ? badgeInkNS : inkNS
        let baseIconPt = 12.0 * ratio
        let resolvedIcon = ctx.resolve(
            Image(nsImage: HugeIcons.tintedImage(icon, size: baseIconPt, color: tintNS))
                .interpolation(.high)
        )

        func drawCore(rect: CGRect, skipOutline: Bool = false, contentOpacity: Double = 1.0) {
            let p = Path(ellipseIn: rect)
            if badgeStyle == .solid {
                ctx.fill(
                    p,
                    with: .linearGradient(
                        Gradient(colors: [badgeTopBg.opacity(contentOpacity), badgeBottomBg.opacity(contentOpacity)]),
                        startPoint: CGPoint(x: rect.midX, y: rect.minY),
                        endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                    )
                )
            } else {
                ctx.fill(p, with: .color(capsuleBg))
                if !skipOutline {
                    ctx.stroke(Path(ellipseIn: rect.insetBy(dx: 0.5, dy: 0.5)), with: .color(borderStrong.opacity(contentOpacity)), lineWidth: 0.95)
                }
            }
            let iconS: CGFloat = 12.0 * (rect.width / 24.0)
            ctx.draw(resolvedIcon, in: CGRect(x: rect.midX - iconS * 0.5, y: rect.midY - iconS * 0.5, width: iconS, height: iconS))
        }

        switch animation {
        case .none:
            drawCore(rect: baseRect)

        case .pulse:
            let phase = (t * 0.86).truncatingRemainder(dividingBy: 1.0)
            let eased = 1.0 - pow(1.0 - phase, 2.2)
            let expand = (1.25 + 3.05 * eased) * ratio
            let env = sin(phase * .pi) * pow(1.0 - phase, 0.65)
            if env > 0.004 {
                let endRadius = badgeSize * 0.5 + expand
                let auraRect = CGRect(x: center.x - endRadius, y: center.y - endRadius, width: endRadius * 2, height: endRadius * 2)
                ctx.fill(
                    Path(ellipseIn: auraRect),
                    with: .radialGradient(
                        Gradient(colors: [
                            inkColor.opacity(env * (0.15 + 0.16 * rms)),
                            inkColor.opacity(0.0)
                        ]),
                        center: center,
                        startRadius: badgeSize * 0.45,
                        endRadius: endRadius
                    )
                )
                ctx.stroke(
                    Path(ellipseIn: baseRect.insetBy(dx: -expand, dy: -expand)),
                    with: .color(inkColor.opacity(env * (0.28 + 0.24 * rms))),
                    lineWidth: (1.0 - 0.35 * eased) * max(0.85, ratio)
                )
            }
            let scale = 1.0 + 0.038 * rms
            drawCore(rect: CGRect(
                x: center.x - badgeSize * scale * 0.5,
                y: center.y - badgeSize * scale * 0.5,
                width: badgeSize * scale,
                height: badgeSize * scale
            ))

        case .ripple:
            for k in 0..<2 {
                let phase = (t * 0.56 + CGFloat(k) * 0.5).truncatingRemainder(dividingBy: 1.0)
                let eased = 1.0 - pow(1.0 - phase, 2.2)
                let expand = (1.15 + 3.15 * eased) * ratio
                let alpha = sin(phase * .pi) * pow(1.0 - phase, 0.75) * (0.30 + 0.22 * rms)
                if alpha > 0.004 {
                    ctx.stroke(
                        Path(ellipseIn: baseRect.insetBy(dx: -expand, dy: -expand)),
                        with: .color(inkColor.opacity(alpha)),
                        lineWidth: (1.05 - 0.45 * eased) * max(0.85, ratio)
                    )
                }
            }
            drawCore(rect: baseRect)

        case .orbit:
            let isOutline = (badgeStyle == .outline)
            drawCore(rect: baseRect, skipOutline: isOutline)
            let trackRect = isOutline ? baseRect.insetBy(dx: 0.5, dy: 0.5) : baseRect.insetBy(dx: -1.6 * ratio, dy: -1.6 * ratio)
            let trackRadius = min(trackRect.width, trackRect.height) * 0.5
            ctx.stroke(Path(ellipseIn: trackRect), with: .color(borderColor), lineWidth: isOutline ? 0.85 : 0.75)

            // SwiftUI Canvas y grows downward: increasing radians moves clockwise cleanly.
            let headAngle = -.pi * 0.5 + (t * 0.68).truncatingRemainder(dividingBy: 1.0) * 2.0 * .pi
            let tailSpan = (0.28 + 0.07 * rms) * 2.0 * .pi
            let tailAngle = headAngle - tailSpan
            let peakAlpha: CGFloat = isOutline ? 0.90 : 0.84

            let hx = center.x + trackRadius * cos(headAngle)
            let hy = center.y + trackRadius * sin(headAngle)
            let tx = center.x + trackRadius * cos(tailAngle)
            let ty = center.y + trackRadius * sin(tailAngle)

            let crescent = makeTaperedOrbitCrescentPath(
                center: center,
                radius: trackRadius,
                tailAngle: tailAngle,
                headAngle: headAngle,
                maxHalfWidth: 0.74 * max(0.85, ratio)
            )
            ctx.fill(
                crescent,
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: inkColor.opacity(0.0), location: 0.0),
                        .init(color: inkColor.opacity(peakAlpha * 0.35), location: 0.45),
                        .init(color: inkColor.opacity(peakAlpha), location: 1.0)
                    ]),
                    startPoint: CGPoint(x: tx, y: ty),
                    endPoint: CGPoint(x: hx, y: hy)
                )
            )

            let haloR: CGFloat = 1.9 * max(0.85, ratio)
            let beadR: CGFloat = 1.05 * max(0.85, ratio)
            ctx.fill(Path(ellipseIn: CGRect(x: hx - haloR, y: hy - haloR, width: haloR * 2, height: haloR * 2)), with: .color(inkColor.opacity(0.18)))
            ctx.fill(Path(ellipseIn: CGRect(x: hx - beadR, y: hy - beadR, width: beadR * 2, height: beadR * 2)), with: .color(inkColor.opacity(0.98)))

        case .bounce:
            let u = (t * 0.96).truncatingRemainder(dividingBy: 1.0)
            let arc = pow(sin(u * .pi), 1.35)
            let lift = arc * (1.2 + 1.35 * rms) * ratio

            let shadowW = (11.5 - 4.5 * arc) * ratio
            let shadowAlpha = max(0.05, 0.22 - 0.14 * arc)
            let yShadow = baseRect.maxY + 1.7 * ratio
            ctx.fill(
                Path(ellipseIn: CGRect(x: center.x - shadowW * 0.5, y: yShadow - 0.9, width: shadowW, height: 1.8)),
                with: .color(inkColor.opacity(shadowAlpha * 0.45))
            )
            let innerW = shadowW * 0.72
            ctx.fill(
                Path(ellipseIn: CGRect(x: center.x - innerW * 0.5, y: yShadow - 0.55, width: innerW, height: 1.1)),
                with: .color(inkColor.opacity(shadowAlpha))
            )

            let movedRect = CGRect(
                x: center.x - badgeSize * 0.5,
                y: center.y - lift - badgeSize * 0.5,
                width: badgeSize,
                height: badgeSize
            )
            drawCore(rect: movedRect)

        case .breathe:
            let b = pow(0.5 - 0.5 * cos(t * 1.9), 1.15)
            let endRadius = badgeSize * 0.5 + (3.2 + 1.4 * b) * ratio
            let auraRect = CGRect(x: center.x - endRadius, y: center.y - endRadius, width: endRadius * 2, height: endRadius * 2)
            ctx.fill(
                Path(ellipseIn: auraRect),
                with: .radialGradient(
                    Gradient(stops: [
                        .init(color: inkColor.opacity(0.18 + 0.22 * b), location: 0.0),
                        .init(color: inkColor.opacity(0.07 + 0.11 * b), location: 0.55),
                        .init(color: inkColor.opacity(0.0), location: 1.0)
                    ]),
                    center: center,
                    startRadius: badgeSize * 0.44,
                    endRadius: endRadius
                )
            )

            let scale = 0.98 + 0.035 * b
            let sRect = CGRect(
                x: center.x - badgeSize * scale * 0.5,
                y: center.y - badgeSize * scale * 0.5,
                width: badgeSize * scale,
                height: badgeSize * scale
            )
            drawCore(rect: sRect, contentOpacity: 0.94 + 0.06 * b)
        }
    }
}

private struct VoiceAnimationCardBadgeView: View {
    let icon: VoiceHubIconOption
    let badgeStyle: VoiceHubBadgeStyle
    let animation: VoiceHubIconAnimation
    let isDarkSurface: Bool
    let time: CGFloat
    let rms: CGFloat

    var body: some View {
        Canvas { ctx, size in
            VoiceOrbCanvasRenderer.drawAnimatedOrb(
                ctx: &ctx,
                center: CGPoint(x: size.width * 0.5, y: size.height * 0.5),
                badgeSize: 20,
                icon: icon.hugeIcon,
                badgeStyle: badgeStyle,
                animation: animation,
                isDarkSurface: isDarkSurface,
                t: time,
                rms: rms
            )
        }
        .frame(width: 30, height: 30)
    }
}

private struct VoiceHubMiniLivePreview: View {
    @Environment(\.colorScheme) private var colorScheme
    let capsuleStyle: VoiceHubCapsuleStyle
    let icon: VoiceHubIconOption
    let badgeStyle: VoiceHubBadgeStyle
    let tone: VoiceHubCapsuleTone
    let animation: VoiceHubIconAnimation
    let waveStyle: VoiceHubWaveStyle
    let monolithLead: VoiceMonolithLeadStyle
    let orbRing: VoiceOrbRingStyle

    private var isDark: Bool {
        switch tone {
        case .dark: return true
        case .light: return false
        case .auto: return colorScheme == .dark
        }
    }

    var body: some View {
        let shouldTick = (capsuleStyle != .splitPro) || (badgeStyle != .hidden && animation != .none) || (waveStyle == .bars) || (waveStyle == .crest)

        let capsuleBg = isDark
            ? Color(.sRGB, red: 0.086, green: 0.086, blue: 0.102)
            : Color(.sRGB, red: 0.988, green: 0.988, blue: 0.992)
        let borderColor = isDark
            ? Color.white.opacity(0.14)
            : Color(.sRGB, red: 0.035, green: 0.035, blue: 0.043).opacity(0.11)
        let badgeTopBg = isDark
            ? Color(.sRGB, red: 1.000, green: 1.000, blue: 1.000)
            : Color(.sRGB, red: 0.137, green: 0.137, blue: 0.157)
        let badgeBottomBg = isDark
            ? Color(.sRGB, red: 0.894, green: 0.894, blue: 0.906)
            : Color(.sRGB, red: 0.043, green: 0.043, blue: 0.055)
        let badgeInkNS = isDark
            ? NSColor(srgbRed: 0.067, green: 0.067, blue: 0.078, alpha: 1.0)
            : NSColor(srgbRed: 0.980, green: 0.980, blue: 0.988, alpha: 1.0)
        let inkColor = isDark
            ? Color(.sRGB, red: 0.957, green: 0.957, blue: 0.961)
            : Color(.sRGB, red: 0.067, green: 0.067, blue: 0.078)
        let inkNS = isDark
            ? NSColor(srgbRed: 0.957, green: 0.957, blue: 0.961, alpha: 1.0)
            : NSColor(srgbRed: 0.067, green: 0.067, blue: 0.078, alpha: 1.0)

        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !shouldTick)) { timeline in
            let t = CGFloat(timeline.date.timeIntervalSinceReferenceDate)
            let rms: CGFloat = 0.50 + 0.28 * sin(t * 3.8)

            Canvas { ctx, size in
                switch capsuleStyle {
                case .splitPro:
                    VoiceOrbCanvasRenderer.drawAnimatedOrb(
                        ctx: &ctx,
                        center: CGPoint(x: 17, y: size.height * 0.5),
                        badgeSize: 24,
                        icon: icon.hugeIcon,
                        badgeStyle: badgeStyle,
                        animation: animation,
                        isDarkSurface: isDark,
                        t: t,
                        rms: rms
                    )

                    let pillOriginX: CGFloat = (badgeStyle == .hidden) ? 4 : 33.5
                    let pillRect = CGRect(x: pillOriginX, y: (size.height - 24) * 0.5, width: 48, height: 24)
                    let pillPath = Capsule().path(in: pillRect.insetBy(dx: 0.425, dy: 0.425))
                    ctx.fill(pillPath, with: .color(capsuleBg))
                    ctx.stroke(pillPath, with: .color(borderColor), lineWidth: 0.85)

                    if waveStyle == .bars {
                        drawMiniAcousticBars(in: pillRect, barCount: 9, bandOffset: 1, barW: 1.8, gap: 1.8, minH: 2.8, maxAdd: 8.6, t: t, rms: rms, color: inkColor.opacity(0.84), ctx: ctx)
                    } else {
                        drawMiniCrestWave(in: pillRect, t: t, rms: rms, color: inkColor.opacity(0.80), ctx: ctx)
                    }

                case .monolithBar:
                    let pillRect = CGRect(x: (size.width - 66) * 0.5, y: (size.height - 23) * 0.5, width: 66, height: 23)
                    let pillPath = Capsule().path(in: pillRect.insetBy(dx: 0.425, dy: 0.425))
                    ctx.fill(pillPath, with: .color(capsuleBg))
                    ctx.stroke(pillPath, with: .color(borderColor), lineWidth: 0.85)

                    let barsArea: CGRect
                    if monolithLead == .icon {
                        let resolved = ctx.resolve(
                            Image(nsImage: HugeIcons.tintedImage(icon.hugeIcon, size: 11.5, color: inkNS))
                                .interpolation(.high)
                        )
                        ctx.draw(resolved, in: CGRect(x: pillRect.minX + 8.5, y: pillRect.midY - 5.75, width: 11.5, height: 11.5))
                        barsArea = CGRect(x: pillRect.minX + 25.5, y: pillRect.minY, width: 32, height: pillRect.height)
                    } else {
                        let b = 0.5 + 0.5 * sin(t * (2.0 * .pi / 1.3))
                        let dotS: CGFloat = 5.5 * (0.90 + 0.18 * b)
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: pillRect.minX + 12 - dotS * 0.5, y: pillRect.midY - dotS * 0.5, width: dotS, height: dotS)),
                            with: .color(inkColor.opacity(0.45 + 0.55 * b))
                        )
                        barsArea = CGRect(x: pillRect.minX + 21, y: pillRect.minY, width: 36, height: pillRect.height)
                    }
                    drawMiniAcousticBars(in: barsArea, barCount: 11, bandOffset: 0, barW: 1.6, gap: 1.4, minH: 2.6, maxAdd: 9.2, t: t, rms: rms, color: inkColor.opacity(0.84), ctx: ctx)

                case .morphingOrb:
                    let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                    if orbRing == .concentric {
                        for k in 0..<3 {
                            let phase = (t * 0.62 + CGFloat(k) / 3.0).truncatingRemainder(dividingBy: 1.0)
                            let eased = 1.0 - pow(1.0 - phase, 2.3)
                            let r = 13.5 + eased * 6.8
                            let fadeIn = min(1.0, phase / 0.16)
                            let alpha = fadeIn * pow(1.0 - phase, 1.4) * (0.28 + 0.30 * rms)
                            if alpha > 0.004 {
                                ctx.stroke(
                                    Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)),
                                    with: .color(inkColor.opacity(alpha)),
                                    lineWidth: 1.05 - 0.55 * eased
                                )
                            }
                        }
                    } else {
                        let layerAlphas: [CGFloat] = [0.36, 0.20, 0.09]
                        let layerWidths: [CGFloat] = [1.05, 0.80, 0.60]
                        for layer in 0..<3 {
                            let baseR: CGFloat = 14.0 + CGFloat(layer) * 2.4 + rms * 1.5
                            var path = Path()
                            let pts = 96
                            for i in 0...pts {
                                let a = (CGFloat(i) / CGFloat(pts)) * .pi * 2.0
                                let wobble = sin(a * 3.0 + t * 3.8 + CGFloat(layer) * 0.9) * (0.78 * rms + 0.26)
                                    + cos(a * 5.0 - t * 2.7 + CGFloat(layer) * 0.5) * (0.42 * rms)
                                let r = baseR + wobble
                                let pt = CGPoint(x: center.x + cos(a) * r, y: center.y + sin(a) * r)
                                if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
                            }
                            path.closeSubpath()
                            ctx.stroke(
                                path,
                                with: .color(inkColor.opacity(layerAlphas[layer])),
                                style: StrokeStyle(lineWidth: layerWidths[layer], lineJoin: .round)
                            )
                        }
                    }

                    let coreRect = CGRect(x: center.x - 13, y: center.y - 13, width: 26, height: 26)
                    let p = Path(ellipseIn: coreRect)
                    ctx.fill(
                        p,
                        with: .linearGradient(
                            Gradient(colors: [badgeTopBg, badgeBottomBg]),
                            startPoint: CGPoint(x: coreRect.midX, y: coreRect.minY),
                            endPoint: CGPoint(x: coreRect.midX, y: coreRect.maxY)
                        )
                    )
                    let resolvedIcon = ctx.resolve(
                        Image(nsImage: HugeIcons.tintedImage(icon.hugeIcon, size: 12, color: badgeInkNS))
                            .interpolation(.high)
                    )
                    ctx.draw(resolvedIcon, in: CGRect(x: center.x - 6, y: center.y - 6, width: 12, height: 12))
                }
            }
            .frame(width: 86, height: 40)
        }
    }

    private func drawMiniAcousticBars(
        in rect: CGRect,
        barCount: Int,
        bandOffset: Int,
        barW: CGFloat,
        gap: CGFloat,
        minH: CGFloat,
        maxAdd: CGFloat,
        t: CGFloat,
        rms: CGFloat,
        color: Color,
        ctx: GraphicsContext
    ) {
        let totalW = CGFloat(barCount) * barW + CGFloat(max(0, barCount - 1)) * gap
        let startX = rect.midX - totalW * 0.5
        for k in 0..<barCount {
            let bandIdx = min(10, max(0, bandOffset + k))
            let symDist = abs(CGFloat(bandIdx) - 5.0) / 5.0
            let envelope = 1.0 - 0.52 * symDist * symDist
            let osc = 0.55 + 0.45 * sin(t * (6.2 + CGFloat(bandIdx) * 0.45) + CGFloat(bandIdx) * 0.9)
            let val = max(0.14, min(1.0, (0.32 + 0.68 * rms) * envelope * osc))
            let h = minH + val * maxAdd
            let barRect = CGRect(x: startX + CGFloat(k) * (barW + gap), y: rect.midY - h * 0.5, width: barW, height: h)
            ctx.fill(Capsule().path(in: barRect), with: .color(color))
        }
    }

    private func drawMiniCrestWave(in rect: CGRect, t: CGFloat, rms: CGFloat, color: Color, ctx: GraphicsContext) {
        let waveStartX = rect.minX + 9
        let waveW = rect.width - 18
        let midY = rect.midY
        let amp: CGFloat = 2.0 + 2.2 * rms
        var wavePath = Path()
        let steps = 40
        for i in 0...steps {
            let u = CGFloat(i) / CGFloat(steps)
            let x = waveStartX + u * waveW
            let y: CGFloat
            if u <= 0.85 {
                let s = u / 0.85
                let edge: CGFloat = 0.12
                let env: CGFloat
                if s < edge { env = 0.5 - 0.5 * cos(.pi * s / edge) }
                else if s > 1.0 - edge { env = 0.5 - 0.5 * cos(.pi * (1.0 - s) / edge) }
                else { env = 1.0 }
                y = midY + amp * env * sin(s * 3.0 * .pi - t * 4.6)
            } else {
                y = midY
            }
            let pt = CGPoint(x: x, y: y)
            if i == 0 { wavePath.move(to: pt) } else { wavePath.addLine(to: pt) }
        }
        ctx.stroke(wavePath, with: .color(color), style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round))
    }

    private func clockwiseCirclePath(in rect: CGRect) -> Path {
        let r = min(rect.width, rect.height) * 0.5
        let center = CGPoint(x: rect.midX, y: rect.midY)
        var p = Path()
        p.addArc(center: center, radius: r, startAngle: .degrees(-90), endAngle: .degrees(270), clockwise: false)
        return p
    }
}

// MARK: - 3. 润色与翻译（提供商 + 快速改写 + 划词翻译）

private enum ProviderEditorSession: Identifiable {
    case create(AIProviderConfig)
    case edit(AIProviderConfig)

    var id: UUID {
        switch self {
        case .create(let p), .edit(let p): return p.id
        }
    }

    var isNew: Bool {
        if case .create = self { return true }
        return false
    }

    var initialProvider: AIProviderConfig {
        switch self {
        case .create(let p), .edit(let p): return p
        }
    }
}

private struct RewriteAndTranslateSectionView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject var settings = InputSettings.shared

    let searchQuery: String

    @State private var editorSession: ProviderEditorSession?

    private struct ModelOption: Identifiable, Hashable {
        let providerID: UUID
        let providerName: String
        let modelID: String
        var id: String { "\(providerID.uuidString)::\(modelID)" }
        var label: String { "\(providerName) · \(modelID)" }
    }

    private var availableModelOptions: [ModelOption] {
        var result: [ModelOption] = []
        for provider in settings.aiProviders {
            for model in provider.selectedModels where !model.isEmpty {
                result.append(ModelOption(providerID: provider.id, providerName: provider.displayTitle, modelID: model))
            }
        }
        return result
    }

    private var selectedRewriteModelKey: Binding<String> {
        Binding(
            get: {
                if let pid = settings.rewriteProviderID, !settings.rewriteModelID.isEmpty {
                    let key = "\(pid.uuidString)::\(settings.rewriteModelID)"
                    if availableModelOptions.contains(where: { $0.id == key }) { return key }
                }
                return availableModelOptions.first?.id ?? ""
            },
            set: { newKey in
                if let opt = availableModelOptions.first(where: { $0.id == newKey }) {
                    settings.rewriteProviderID = opt.providerID
                    settings.rewriteModelID = opt.modelID
                }
            }
        )
    }

    private var selectedTranslateModelKey: Binding<String> {
        Binding(
            get: {
                if let pid = settings.translateProviderID, !settings.translateModelID.isEmpty {
                    let key = "\(pid.uuidString)::\(settings.translateModelID)"
                    if availableModelOptions.contains(where: { $0.id == key }) { return key }
                }
                return availableModelOptions.first?.id ?? ""
            },
            set: { newKey in
                if let opt = availableModelOptions.first(where: { $0.id == newKey }) {
                    settings.translateProviderID = opt.providerID
                    settings.translateModelID = opt.modelID
                }
            }
        )
    }

    private func isMatch(_ text: String) -> Bool {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        return !q.isEmpty && text.localizedCaseInsensitiveContains(q)
    }

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        VStack(alignment: .leading, spacing: 18) {
            // 1. AI Providers
            VStack(alignment: .leading, spacing: 0) {
                TahoeCardHeader("文本处理服务商（OpenAI 兼容接口）") {
                    Button {
                        editorSession = .create(.defaultProvider)
                    } label: {
                        HStack(spacing: 5) {
                            HugeIconView(icon: .plusSign, size: 13)
                            Text("新建提供商")
                        }
                    }
                    .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                }

                TahoeCard {
                    if settings.aiProviders.isEmpty {
                        VStack(spacing: 10) {
                            HugeIconView(icon: .server, size: 24)
                                .foregroundStyle(p.inkMuted)
                            Text("尚未添加文本处理服务商")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(p.inkPrimary)
                            Text("添加一个 OpenAI 兼容接口（或本地 Ollama），即可用于快速改写与划词即时翻译。")
                                .font(.system(size: 11.5))
                                .foregroundStyle(p.inkMuted)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: 380)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                    } else {
                        ForEach(Array(settings.aiProviders.enumerated()), id: \.element.id) { idx, provider in
                            let isLast = (idx == settings.aiProviders.count - 1)
                            let hasKey = !provider.apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            let isLocal = provider.baseURL.lowercased().contains("localhost") || provider.baseURL.contains("127.0.0.1")
                            let isReady = !provider.selectedModels.isEmpty && (hasKey || isLocal)

                            VStack(spacing: 0) {
                                HStack(spacing: 12) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(isReady ? p.elevatedSurface : p.chipBg)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                    .strokeBorder(isReady ? p.borderSelected : p.borderHairline, lineWidth: isReady ? 1.15 : 0.85)
                                            )
                                            .shadow(color: isReady ? p.pillShadow : .clear, radius: 2, y: 1)
                                            .frame(width: 30, height: 30)
                                        HugeIconView(icon: isLocal ? .cpu : .cloud, size: 15)
                                            .foregroundStyle(isReady ? p.inkPrimary : p.inkSecondary)
                                    }

                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack(spacing: 7) {
                                            Text(provider.displayTitle)
                                                .font(.system(size: 13.5, weight: .medium))
                                                .foregroundStyle(p.inkPrimary)
                                            MonochromeTagPill(
                                                text: !provider.selectedModels.isEmpty
                                                    ? "已接入 \(provider.selectedModels.count) 个模型"
                                                    : (hasKey ? "未选模型" : "待配置密钥"),
                                                tone: isReady ? .ok : (hasKey ? .neutral : .warn)
                                            )
                                        }
                                        Text(provider.baseURL.isEmpty ? "未填写基础 URL" : provider.baseURL)
                                            .font(.system(size: 11, design: .monospaced))
                                            .foregroundStyle(p.inkMuted)
                                            .lineLimit(1)
                                            .truncationMode(.middle)
                                    }

                                    Spacer(minLength: 8)

                                    Button("编辑") {
                                        editorSession = .edit(provider)
                                    }
                                    .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))

                                    Button {
                                        settings.deleteProvider(id: provider.id)
                                    } label: {
                                        HugeIconView(icon: .delete02, size: 14)
                                            .foregroundStyle(p.inkSecondary)
                                            .frame(width: 26, height: 26)
                                    }
                                    .buttonStyle(.plain)
                                    .help("删除提供商")
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                                .contentShape(Rectangle())
                                .onTapGesture { editorSession = .edit(provider) }

                                if !isLast {
                                    Rectangle()
                                        .fill(p.borderDivider)
                                        .frame(height: 0.8)
                                        .padding(.leading, 58)
                                }
                            }
                        }
                    }
                }
            }

            // 2. Quick Rewrite
            VStack(alignment: .leading, spacing: 0) {
                TahoeCardHeader("快速改写")
                TahoeCard {
                    TahoeRow(
                        "启用快速改写",
                        subtitle: "选中文本或在输入框完成后按下快捷键立即弹出中性改写浮窗",
                        isSearchHighlighted: isMatch("快速改写 润色")
                    ) {
                        Toggle("", isOn: $settings.rewriteEnabled)
                            .labelsHidden()
                            .toggleStyle(MonochromeToggleStyle())
                    }

                    TahoeRow("改写快捷键", subtitle: "支持双击修饰键（如双击 右 ⌘）或任意组合键") {
                        TranslateShortcutRecorder(shortcutText: $settings.rewriteShortcutKey, defaultText: "双击 右 ⌘")
                    }

                    TahoeRow("快速改写模型", subtitle: "用于快捷键选中文本或输入框快速改写润色") {
                        if availableModelOptions.isEmpty {
                            MonochromeTagPill(text: "未配置模型", tone: .warn)
                        } else {
                            let currentKey = selectedRewriteModelKey.wrappedValue
                            let currentLabel = availableModelOptions.first(where: { $0.id == currentKey })?.label ?? availableModelOptions[0].label
                            NeutralMenuPicker(
                                selectedLabel: currentLabel,
                                options: availableModelOptions.map { NeutralMenuOption(id: $0.id, label: $0.label) },
                                selectedID: currentKey
                            ) { newKey in
                                selectedRewriteModelKey.wrappedValue = newKey
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("改写系统提示词")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(p.inkPrimary)
                            Spacer()
                            Button("恢复默认") {
                                settings.rewriteSystemPrompt = InputSettings.defaultRewriteSystemPrompt
                            }
                            .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                            .disabled(settings.rewriteSystemPrompt == InputSettings.defaultRewriteSystemPrompt)
                        }
                        TextEditor(text: $settings.rewriteSystemPrompt)
                            .font(.system(size: 12, design: .monospaced))
                            .frame(minHeight: 100)
                            .scrollContentBackground(.hidden)
                            .padding(8)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(p.chipBg)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .strokeBorder(p.borderHairline, lineWidth: 0.85)
                                    )
                            )
                    }
                    .padding(14)
                }
            }

            // 3. Selection Translate
            VStack(alignment: .leading, spacing: 0) {
                TahoeCardHeader("划词即时翻译")
                TahoeCard {
                    TahoeRow(
                        "启用快速翻译",
                        subtitle: "选中文本后按下快捷键直接弹出中性悬浮译文卡片",
                        isSearchHighlighted: isMatch("翻译 划词")
                    ) {
                        Toggle("", isOn: $settings.translateEnabled)
                            .labelsHidden()
                            .toggleStyle(MonochromeToggleStyle())
                    }

                    TahoeRow("翻译快捷键", subtitle: "支持双击修饰键（如双击 左 ⌘）或任意组合键") {
                        TranslateShortcutRecorder(shortcutText: $settings.translateShortcutKey, defaultText: "双击 左 ⌘")
                    }

                    TahoeRow("翻译模型") {
                        if availableModelOptions.isEmpty {
                            MonochromeTagPill(text: "未配置模型", tone: .warn)
                        } else {
                            let currentKey = selectedTranslateModelKey.wrappedValue
                            let currentLabel = availableModelOptions.first(where: { $0.id == currentKey })?.label ?? availableModelOptions[0].label
                            NeutralMenuPicker(
                                selectedLabel: currentLabel,
                                options: availableModelOptions.map { NeutralMenuOption(id: $0.id, label: $0.label) },
                                selectedID: currentKey
                            ) { newKey in
                                selectedTranslateModelKey.wrappedValue = newKey
                            }
                        }
                    }

                    HStack(spacing: 12) {
                        let langOptions = TranslateLanguage.allCases.map { NeutralMenuOption(id: $0.rawValue, label: $0.displayName) }
                        VStack(spacing: 10) {
                            HStack {
                                Text("第一语言（默认目标）")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(p.inkPrimary)
                                Spacer()
                                NeutralMenuPicker(
                                    selectedLabel: settings.translatePrimaryLanguage.displayName,
                                    options: langOptions,
                                    selectedID: settings.translatePrimaryLanguage.rawValue
                                ) { raw in
                                    if let lang = TranslateLanguage(rawValue: raw) {
                                        settings.translatePrimaryLanguage = lang
                                    }
                                }
                            }

                            HStack {
                                Text("第二语言（互译方向）")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(p.inkPrimary)
                                Spacer()
                                NeutralMenuPicker(
                                    selectedLabel: settings.translateSecondaryLanguage.displayName,
                                    options: langOptions,
                                    selectedID: settings.translateSecondaryLanguage.rawValue
                                ) { raw in
                                    if let lang = TranslateLanguage(rawValue: raw) {
                                        settings.translateSecondaryLanguage = lang
                                    }
                                }
                            }
                        }

                        Button {
                            let first = settings.translatePrimaryLanguage
                            settings.translatePrimaryLanguage = settings.translateSecondaryLanguage
                            settings.translateSecondaryLanguage = first
                        } label: {
                            HugeIconView(icon: .refresh, size: 14)
                        }
                        .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                        .help("交换第一语言与第二语言顺序")
                    }
                    .padding(16)
                }
            }
        }
        .sheet(item: $editorSession) { session in
            ProviderEditorSheet(
                initialProvider: session.initialProvider,
                isNew: session.isNew,
                onSave: { settings.upsertProvider($0) },
                onDelete: session.isNew ? nil : { settings.deleteProvider(id: session.initialProvider.id) }
            )
        }
        .onAppear {
            if settings.rewriteModelID.isEmpty, let first = availableModelOptions.first {
                settings.rewriteProviderID = first.providerID
                settings.rewriteModelID = first.modelID
            }
            if settings.translateModelID.isEmpty, let first = availableModelOptions.first {
                settings.translateProviderID = first.providerID
                settings.translateModelID = first.modelID
            }
        }
    }
}

private struct ProviderEditorSheet: View {
    @Environment(\.colorScheme) private var colorScheme
    let isNew: Bool
    let onSave: (AIProviderConfig) -> Void
    let onDelete: (() -> Void)?

    @Environment(\.dismiss) private var dismiss

    @State private var draft: AIProviderConfig
    @State private var showAPIKey = false
    @State private var isFetchingModels = false
    @State private var fetchError: String?
    @State private var modelSearchText = ""
    @State private var manualModelID = ""

    init(
        initialProvider: AIProviderConfig,
        isNew: Bool,
        onSave: @escaping (AIProviderConfig) -> Void,
        onDelete: (() -> Void)? = nil
    ) {
        self.isNew = isNew
        self.onSave = onSave
        self.onDelete = onDelete
        _draft = State(initialValue: initialProvider)
    }

    private var allModels: [String] {
        var result = draft.availableModels
        let existing = Set(result)
        for m in draft.selectedModels where !existing.contains(m) {
            result.insert(m, at: 0)
        }
        return result
    }

    private var filteredModels: [String] {
        let query = modelSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return allModels }
        return allModels.filter { $0.localizedCaseInsensitiveContains(query) }
    }

    private var canSave: Bool {
        !draft.baseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(isNew ? "新建提供商" : "编辑提供商")
                        .font(.system(size: 15, weight: .semibold))
                    Text("配置 OpenAI 兼容接口地址、密钥、自定义请求标头及可用模型")
                        .font(.system(size: 11.5))
                        .foregroundStyle(p.inkMuted)
                }
                Spacer()
                Button { dismiss() } label: {
                    HugeIconView(icon: .cancel01, size: 15)
                        .foregroundStyle(p.inkSecondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 12)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    TahoeCard {
                        TahoeRow("名称") {
                            MinimalInputField(text: $draft.name, prompt: "例如 OpenAI / DeepSeek / Ollama")
                                .frame(width: 320)
                        }
                        TahoeRow("基础 URL") {
                            MinimalInputField(text: $draft.baseURL, prompt: "https://api.openai.com/v1", isMonospaced: true)
                                .frame(width: 320)
                        }
                        TahoeRow("API 密钥", showDivider: false) {
                            HStack(spacing: 6) {
                                MinimalInputField(
                                    text: $draft.apiKey,
                                    prompt: "sk-...",
                                    isSecure: !showAPIKey,
                                    isMonospaced: true
                                )
                                Button { showAPIKey.toggle() } label: {
                                    HugeIconView(icon: showAPIKey ? .viewOff : .view, size: 15)
                                        .foregroundStyle(p.inkSecondary)
                                        .frame(width: 26, height: 26)
                                }
                                .buttonStyle(.plain)
                            }
                            .frame(width: 320)
                        }
                    }

                    TahoeCard {
                        TahoeRow("自定义请求标头", subtitle: "随每个请求发送并覆盖同名默认标头", showDivider: !draft.headers.isEmpty) {
                            Button("添加标头") {
                                draft.headers.append(AIProviderHeader())
                            }
                            .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                        }
                        ForEach($draft.headers) { $header in
                            HStack(spacing: 8) {
                                MinimalInputField(text: $header.key, prompt: "Header 名称", isMonospaced: true)
                                MinimalInputField(text: $header.value, prompt: "Header 值", isMonospaced: true)
                                Button {
                                    let targetID = header.id
                                    draft.headers.removeAll { $0.id == targetID }
                                } label: {
                                    HugeIconView(icon: .minusSign, size: 14)
                                        .foregroundStyle(p.errInk)
                                        .frame(width: 24, height: 24)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                        }
                    }

                    TahoeCard {
                        VStack(alignment: .leading, spacing: 10) {
                            let visibleModels = filteredModels
                            let selectedSet = Set(draft.selectedModels)
                            let allVisibleSelected = !visibleModels.isEmpty && visibleModels.allSatisfy { selectedSet.contains($0) }

                            HStack(spacing: 8) {
                                if isFetchingModels {
                                    ProgressView().controlSize(.small)
                                    Text("正在获取模型列表…")
                                        .font(.system(size: 12))
                                        .foregroundStyle(p.inkSecondary)
                                } else {
                                    HugeIconView(icon: .key01, size: 14)
                                        .foregroundStyle(p.inkSecondary)
                                    Text(allModels.isEmpty
                                         ? "点击右侧从 GET /models 获取模型列表，或手动添加"
                                         : "已接入 \(draft.selectedModels.count) / \(allModels.count) 个模型")
                                        .font(.system(size: 12))
                                        .foregroundStyle(p.inkSecondary)
                                }
                                Spacer()
                                if !visibleModels.isEmpty {
                                    Button(allVisibleSelected ? "取消全选" : "全选") {
                                        toggleSelectAll(visibleModels: visibleModels, selectAll: !allVisibleSelected)
                                    }
                                    .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                                }
                                Button(allModels.isEmpty ? "获取模型" : "刷新列表") {
                                    fetchModels()
                                }
                                .buttonStyle(MonochromePrimaryButtonStyle(compact: true))
                                .disabled(isFetchingModels || !canSave)
                            }

                            if let fetchError {
                                Text(fetchError)
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(p.errInk)
                            }

                            if !allModels.isEmpty {
                                MinimalInputField(text: $modelSearchText, prompt: "搜索模型 ID…")
                                ScrollView {
                                    LazyVStack(alignment: .leading, spacing: 3) {
                                        ForEach(visibleModels, id: \.self) { modelID in
                                            let isOn = selectedSet.contains(modelID)
                                            Button {
                                                toggleModel(modelID, selected: !isOn)
                                            } label: {
                                                HStack(spacing: 8) {
                                                    HugeIconView(icon: isOn ? .checkmarkCircle02 : .plusSign, size: 13.5)
                                                        .foregroundStyle(isOn ? p.inkPrimary : p.inkMuted)
                                                    Text(modelID)
                                                        .font(.system(size: 12, weight: isOn ? .semibold : .regular, design: .monospaced))
                                                        .foregroundStyle(isOn ? p.inkPrimary : p.inkSecondary)
                                                        .lineLimit(1)
                                                    Spacer()
                                                }
                                                .padding(.horizontal, 9)
                                                .padding(.vertical, 5.5)
                                                .background(
                                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                        .fill(isOn ? p.elevatedSurface : Color.clear)
                                                        .overlay(
                                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                                .strokeBorder(isOn ? p.borderSelected : Color.clear, lineWidth: 1.05)
                                                        )
                                                )
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                                .frame(minHeight: 90, maxHeight: 170)
                            }

                            HStack(spacing: 8) {
                                MinimalInputField(
                                    text: $manualModelID,
                                    prompt: "手动输入模型 ID，例如 deepseek-chat",
                                    isMonospaced: true,
                                    onSubmit: addManualModel
                                )
                                Button("添加模型") { addManualModel() }
                                    .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                                    .disabled(manualModelID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            }
                        }
                        .padding(14)
                    }
                }
                .padding(18)
            }

            Divider()

            HStack(spacing: 10) {
                if let onDelete {
                    Button("删除提供商") {
                        onDelete()
                        dismiss()
                    }
                    .buttonStyle(MonochromeDestructiveButtonStyle())
                }
                Spacer()
                Button("取消") { dismiss() }
                    .buttonStyle(MonochromeSecondaryButtonStyle())
                    .keyboardShortcut(.cancelAction)
                Button(isNew ? "创建" : "保存") {
                    var cleaned = draft
                    cleaned.name = cleaned.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    cleaned.baseURL = cleaned.baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
                    cleaned.headers = cleaned.headers.filter {
                        !$0.key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        || !$0.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    }
                    onSave(cleaned)
                    dismiss()
                }
                .buttonStyle(MonochromePrimaryButtonStyle())
                .disabled(!canSave)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .frame(width: 570, height: 590)
        .background(p.windowBg)
    }

    private func fetchModels() {
        let snapshot = draft
        isFetchingModels = true
        fetchError = nil
        Task {
            do {
                let models = try await AIModelFetcher.fetchModels(for: snapshot)
                await MainActor.run {
                    isFetchingModels = false
                    draft.availableModels = models
                }
            } catch {
                await MainActor.run {
                    isFetchingModels = false
                    fetchError = error.localizedDescription
                }
            }
        }
    }

    private func toggleModel(_ modelID: String, selected: Bool) {
        if selected {
            if !draft.selectedModels.contains(modelID) { draft.selectedModels.append(modelID) }
        } else {
            draft.selectedModels.removeAll { $0 == modelID }
        }
    }

    private func toggleSelectAll(visibleModels: [String], selectAll: Bool) {
        var set = Set(draft.selectedModels)
        if selectAll {
            for m in visibleModels { set.insert(m) }
        } else {
            for m in visibleModels { set.remove(m) }
        }
        draft.selectedModels = allModels.filter { set.contains($0) }
    }

    private func addManualModel() {
        let trimmed = manualModelID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if !draft.availableModels.contains(trimmed) { draft.availableModels.insert(trimmed, at: 0) }
        if !draft.selectedModels.contains(trimmed) { draft.selectedModels.append(trimmed) }
        manualModelID = ""
    }
}

// MARK: - 4. 常用语与剪贴板

private struct PhrasesAndClipboardSectionView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject var settings = InputSettings.shared
    @ObservedObject var clipboard = ClipboardManager.shared

    let searchQuery: String

    @State private var showAddPhraseSheet = false
    @State private var editingPhrase: CustomPhrase?
    @State private var importMessage: String?

    private func isMatch(_ text: String) -> Bool {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        return !q.isEmpty && text.localizedCaseInsensitiveContains(q)
    }

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        VStack(alignment: .leading, spacing: 18) {
            // 1. Custom Phrases
            VStack(alignment: .leading, spacing: 0) {
                TahoeCardHeader("V 模式常用语（输入 vc 或触发码快速调出）") {
                    HStack(spacing: 8) {
                        Button("导入系统短语") {
                            let count = settings.importSystemTextReplacements()
                            importMessage = count > 0 ? "已导入 \(count) 条系统短语" : "没有新的系统短语可导入"
                        }
                        .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))

                        Button {
                            showAddPhraseSheet = true
                        } label: {
                            HStack(spacing: 4) {
                                HugeIconView(icon: .plusSign, size: 13)
                                Text("新增常用语")
                            }
                        }
                        .buttonStyle(MonochromePrimaryButtonStyle(compact: true))
                    }
                }

                TahoeCard {
                    if settings.customPhrases.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 10) {
                                Text("1 云南省昆明市五华区翠湖南路 18 号")
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundStyle(p.inkPrimary)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(
                                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                                            .fill(p.elevatedSurface)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                    .strokeBorder(p.borderSelected, lineWidth: 1.15)
                                            )
                                            .shadow(color: p.cardShadow, radius: 2, y: 1)
                                    )
                                Text("2 云南省")
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(p.inkMuted)
                            }
                            Text("添加常用语后，输入触发码或内容前 3 字首字母即可直接上屏；在输入法下按 v + c 可浏览全部。")
                                .font(.system(size: 12))
                                .foregroundStyle(p.inkMuted)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                    } else {
                        ForEach(Array(settings.customPhrases.enumerated()), id: \.element.id) { idx, phrase in
                            let isLast = (idx == settings.customPhrases.count - 1)
                            VStack(spacing: 0) {
                                HStack(spacing: 10) {
                                    KeycapBadge(text: phrase.code.isEmpty ? "自动" : phrase.code, minWidth: 46)
                                    Text(phrase.content)
                                        .font(.system(size: 13))
                                        .foregroundStyle(p.inkPrimary)
                                        .lineLimit(2)
                                    Spacer()
                                    Button {
                                        editingPhrase = phrase
                                    } label: {
                                        HugeIconView(icon: .edit02, size: 14)
                                            .foregroundStyle(p.inkSecondary)
                                            .frame(width: 26, height: 26)
                                    }
                                    .buttonStyle(.plain)
                                    .help("编辑")

                                    Button {
                                        settings.removePhrase(id: phrase.id)
                                    } label: {
                                        HugeIconView(icon: .delete02, size: 14)
                                            .foregroundStyle(p.inkSecondary)
                                            .frame(width: 26, height: 26)
                                    }
                                    .buttonStyle(.plain)
                                    .help("删除")
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)

                                if !isLast {
                                    Rectangle()
                                        .fill(p.borderDivider)
                                        .frame(height: 0.8)
                                        .padding(.leading, 16)
                                }
                            }
                        }
                    }
                }

                if let importMessage {
                    Text(importMessage)
                        .font(.system(size: 11.5))
                        .foregroundStyle(p.inkSecondary)
                        .padding(.top, 6)
                }
            }

            // 2. Clipboard History
            VStack(alignment: .leading, spacing: 0) {
                TahoeCardHeader("剪贴板历史与隐私过滤（输入 vj 快速回贴）") {
                    MonochromeTagPill(text: "ConcealedType 自动跳过密码")
                }
                TahoeCard {
                    TahoeRow(
                        "启用历史剪贴板记录",
                        subtitle: "自动排除 1Password / 钥匙串标记的敏感内容，保留文本、图像与链接",
                        isSearchHighlighted: isMatch("剪贴板 隐私 密码")
                    ) {
                        Toggle("", isOn: $settings.clipboardEnabled)
                            .labelsHidden()
                            .toggleStyle(MonochromeToggleStyle())
                    }

                    TahoeRow("打开剪贴板快捷键", subtitle: "全局呼出独立剪贴板弹窗") {
                        HotKeyRecorderControl(hotKey: $settings.clipboardHotKey, defaultHotKey: .defaultClipboard)
                    }

                    TahoeRow("剪贴板保留时间", subtitle: "自动清理超过保留期限的历史条目") {
                        NeutralMenuPicker(
                            selectedLabel: settings.clipboardRetentionDays.displayName,
                            options: ClipboardRetentionDays.allCases.map { NeutralMenuOption(id: String($0.rawValue), label: $0.displayName) },
                            selectedID: String(settings.clipboardRetentionDays.rawValue)
                        ) { raw in
                            if let val = Int(raw), let opt = ClipboardRetentionDays(rawValue: val) {
                                settings.clipboardRetentionDays = opt
                            }
                        }
                        .disabled(!settings.clipboardEnabled)
                    }

                    TahoeRow(
                        "独立剪贴板面板预览",
                        subtitle: clipboard.entries.isEmpty ? "当前暂无记录" : "本地已保存 \(clipboard.entries.count) 条历史记录",
                        showDivider: !clipboard.entries.isEmpty
                    ) {
                        Button("打开剪贴板窗口") {
                            ClipboardPanelController.shared.show()
                        }
                        .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                        .disabled(!settings.clipboardEnabled)
                    }

                    if !clipboard.entries.isEmpty {
                        let recent = Array(clipboard.entries.prefix(3))
                        ForEach(Array(recent.enumerated()), id: \.element.id) { idx, entry in
                            HStack(spacing: 10) {
                                MonochromeTagPill(text: entry.kind.displayName)
                                Text(entry.listTitle)
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundStyle(p.inkPrimary)
                                    .lineLimit(1)
                                Spacer()
                                if let app = entry.sourceAppName, !app.isEmpty {
                                    Text(app)
                                        .font(.system(size: 11))
                                        .foregroundStyle(p.inkMuted)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 9)
                            .opacity(settings.clipboardEnabled ? 1.0 : 0.45)

                            if idx < recent.count - 1 {
                                Rectangle().fill(p.borderDivider).frame(height: 0.8).padding(.leading, 16)
                            }
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showAddPhraseSheet) {
            PhraseEditorSheet(phrase: nil) { code, content in
                settings.addPhrase(code: code, content: content)
            }
        }
        .sheet(item: $editingPhrase) { phrase in
            PhraseEditorSheet(phrase: phrase) { code, content in
                var updated = phrase
                updated.code = code
                updated.content = content
                settings.updatePhrase(updated)
            }
        }
    }
}

private struct PhraseEditorSheet: View {
    @Environment(\.colorScheme) private var colorScheme
    let phrase: CustomPhrase?
    let onSave: (String, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var content: String
    @State private var code: String
    @State private var userEditedCode: Bool
    @FocusState private var isContentFocused: Bool

    init(phrase: CustomPhrase?, onSave: @escaping (String, String) -> Void) {
        self.phrase = phrase
        self.onSave = onSave
        _content = State(initialValue: phrase?.content ?? "")
        _code = State(initialValue: phrase?.code ?? "")
        _userEditedCode = State(initialValue: phrase != nil)
    }

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        VStack(alignment: .leading, spacing: 14) {
            Text(phrase == nil ? "新增常用语" : "编辑常用语")
                .font(.system(size: 15, weight: .semibold))

            TahoeCard {
                VStack(spacing: 0) {
                    HStack(alignment: .top, spacing: 12) {
                        Text("内容")
                            .font(.system(size: 13))
                            .foregroundStyle(p.inkSecondary)
                            .frame(width: 48, alignment: .leading)
                            .padding(.top, 4)

                        ZStack(alignment: .topLeading) {
                            TextEditor(text: $content)
                                .font(.system(size: 13))
                                .scrollContentBackground(.hidden)
                                .focused($isContentFocused)
                                .frame(height: 64)
                                .onChange(of: content) { _, newValue in
                                    if !userEditedCode {
                                        code = CustomPhrase.suggestedCode(for: newValue)
                                    }
                                }
                            if content.isEmpty {
                                Text("输入常用语正文…")
                                    .font(.system(size: 13))
                                    .foregroundStyle(p.inkMuted)
                                    .padding(.top, 2)
                                    .padding(.leading, 4)
                                    .allowsHitTesting(false)
                            }
                        }
                    }
                    .padding(12)

                    Rectangle().fill(p.borderDivider).frame(height: 0.8)

                    HStack(spacing: 12) {
                        Text("输入码")
                            .font(.system(size: 13))
                            .foregroundStyle(p.inkSecondary)
                            .frame(width: 48, alignment: .leading)
                        MinimalInputField(text: $code, prompt: "默认取前 3 字拼音首字母", isMonospaced: true)
                            .onChange(of: code) { _, newValue in
                                if newValue != CustomPhrase.suggestedCode(for: content) {
                                    userEditedCode = !newValue.isEmpty
                                }
                            }
                    }
                    .padding(12)
                }
            }

            HStack {
                Spacer()
                Button("取消") { dismiss() }
                    .buttonStyle(MonochromeSecondaryButtonStyle())
                    .keyboardShortcut(.cancelAction)
                Button(phrase == nil ? "添加" : "保存") {
                    onSave(code, content)
                    dismiss()
                }
                .buttonStyle(MonochromePrimaryButtonStyle())
                .keyboardShortcut(.defaultAction)
                .disabled(content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 430)
        .background(p.windowBg)
        .onAppear {
            DispatchQueue.main.async { isContentFocused = true }
        }
    }
}

// MARK: - 5. 快捷键

private struct ShortcutsSectionView: View {
    @ObservedObject var settings = InputSettings.shared
    let searchQuery: String

    private func isMatch(_ text: String) -> Bool {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        return !q.isEmpty && text.localizedCaseInsensitiveContains(q)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 0) {
                TahoeCardHeader("全局效率与语音热键") {
                    Button {
                        settings.shortcutVoiceStart = true
                        settings.shortcutVoiceStartKey = "fn 空格"
                        settings.shortcutVoiceHold = true
                        settings.shortcutVoiceHoldKey = "fn"
                        settings.clipboardHotKey = .defaultClipboard
                        settings.translateShortcutKey = "双击 左 ⌘"
                        settings.rewriteShortcutKey = "双击 右 ⌘"
                        settings.shortcutVMode = true
                        settings.shortcutTraditional = false
                        settings.shortcutFullShape = true
                        settings.shortcutAsciiPunct = false
                        settings.pageMinusEqual = true
                        settings.pageBrackets = true
                        settings.pageCommaPeriod = false
                        settings.pageTab = false
                        settings.selectWithSemicolonQuote = false
                        settings.selectWithLeftRightCommand = false
                    } label: {
                        HStack(spacing: 5) {
                            HugeIconView(icon: .refresh, size: 13)
                            Text("全部恢复默认")
                        }
                    }
                    .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                }

                TahoeCard {
                    TahoeRow(
                        "语音输入按住说话",
                        subtitle: "长按开始收音，松手自动上屏",
                        isSearchHighlighted: isMatch("语音 fn 按住")
                    ) {
                        HStack(spacing: 10) {
                            ClearableShortcutBadge(shortcutText: $settings.shortcutVoiceHoldKey, defaultText: "fn")
                            Toggle("", isOn: $settings.shortcutVoiceHold).labelsHidden().toggleStyle(MonochromeToggleStyle())
                        }
                    }

                    TahoeRow("语音输入点按启动", subtitle: "按下开始收音，再次按下结束") {
                        HStack(spacing: 10) {
                            ClearableShortcutBadge(shortcutText: $settings.shortcutVoiceStartKey, defaultText: "fn 空格")
                            Toggle("", isOn: $settings.shortcutVoiceStart).labelsHidden().toggleStyle(MonochromeToggleStyle())
                        }
                    }

                    TahoeRow("打开剪贴板历史窗口", subtitle: "快速浏览并回贴最近复制的片段") {
                        HStack(spacing: 10) {
                            HotKeyRecorderControl(hotKey: $settings.clipboardHotKey, defaultHotKey: .defaultClipboard)
                            Toggle("", isOn: $settings.clipboardEnabled).labelsHidden().toggleStyle(MonochromeToggleStyle())
                        }
                    }

                    TahoeRow("划词即时翻译", subtitle: "支持双击修饰键或组合键") {
                        HStack(spacing: 10) {
                            TranslateShortcutRecorder(shortcutText: $settings.translateShortcutKey, defaultText: "双击 左 ⌘")
                            Toggle("", isOn: $settings.translateEnabled).labelsHidden().toggleStyle(MonochromeToggleStyle())
                        }
                    }

                    TahoeRow("快速润色改写", subtitle: "选中文本或输入后呼出中性改写卡片") {
                        HStack(spacing: 10) {
                            TranslateShortcutRecorder(shortcutText: $settings.rewriteShortcutKey, defaultText: "双击 右 ⌘")
                            Toggle("", isOn: $settings.rewriteEnabled).labelsHidden().toggleStyle(MonochromeToggleStyle())
                        }
                    }

                    TahoeRow("V 模式快捷栏", subtitle: "按「v」键使用计算器、剪贴板(vj)、常用语(vc)等", showDivider: false) {
                        HStack(spacing: 10) {
                            KeycapBadge(text: "V")
                            Toggle("", isOn: $settings.shortcutVMode).labelsHidden().toggleStyle(MonochromeToggleStyle())
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 0) {
                TahoeCardHeader("输入状态切换")
                TahoeCard {
                    TahoeRow("简繁体输入切换", isSearchHighlighted: isMatch("简繁体")) {
                        HStack(spacing: 10) {
                            KeycapBadge(text: "⌥ ⇧ F", minWidth: 64)
                            Toggle("", isOn: $settings.shortcutTraditional).labelsHidden().toggleStyle(MonochromeToggleStyle())
                        }
                    }
                    TahoeRow("全半角输入切换") {
                        HStack(spacing: 10) {
                            KeycapBadge(text: "⌥ ⇧ H", minWidth: 64)
                            Toggle("", isOn: $settings.shortcutFullShape).labelsHidden().toggleStyle(MonochromeToggleStyle())
                        }
                    }
                    TahoeRow("中文下中英标点切换", showDivider: false) {
                        HStack(spacing: 10) {
                            KeycapBadge(text: "⌥ ⇧ 。", minWidth: 64)
                            Toggle("", isOn: $settings.shortcutAsciiPunct).labelsHidden().toggleStyle(MonochromeToggleStyle())
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 0) {
                TahoeCardHeader("翻页找字与候选词选择")
                TahoeCard {
                    TahoeRow("减号 / 等号翻页") {
                        HStack(spacing: 8) {
                            KeycapBadge(text: "-")
                            KeycapBadge(text: "=")
                            Toggle("", isOn: $settings.pageMinusEqual).labelsHidden().toggleStyle(MonochromeToggleStyle())
                        }
                    }
                    TahoeRow("左右中括号翻页") {
                        HStack(spacing: 8) {
                            KeycapBadge(text: "[")
                            KeycapBadge(text: "]")
                            Toggle("", isOn: $settings.pageBrackets).labelsHidden().toggleStyle(MonochromeToggleStyle())
                        }
                    }
                    TahoeRow("逗号 / 句号翻页") {
                        HStack(spacing: 8) {
                            KeycapBadge(text: "，")
                            KeycapBadge(text: "。")
                            Toggle("", isOn: $settings.pageCommaPeriod).labelsHidden().toggleStyle(MonochromeToggleStyle())
                        }
                    }
                    TahoeRow("Shift+Tab / Tab 翻页") {
                        HStack(spacing: 8) {
                            KeycapBadge(text: "⇧ ⇥", minWidth: 44)
                            KeycapBadge(text: "⇥")
                            Toggle("", isOn: $settings.pageTab).labelsHidden().toggleStyle(MonochromeToggleStyle())
                        }
                    }
                    TahoeRow("使用分号、引号选择第 2 / 第 3 位候选词") {
                        HStack(spacing: 8) {
                            KeycapBadge(text: ";")
                            KeycapBadge(text: "'")
                            Toggle("", isOn: $settings.selectWithSemicolonQuote).labelsHidden().toggleStyle(MonochromeToggleStyle())
                        }
                    }
                    TahoeRow("使用左右 ⌘ 键选择第 2 / 第 3 位候选词", showDivider: false) {
                        HStack(spacing: 8) {
                            KeycapBadge(text: "左 ⌘", minWidth: 44)
                            KeycapBadge(text: "右 ⌘", minWidth: 44)
                            Toggle("", isOn: $settings.selectWithLeftRightCommand).labelsHidden().toggleStyle(MonochromeToggleStyle())
                        }
                    }
                }
            }
        }
    }
}

// MARK: - 6. 高级与关于

private struct AdvancedAndAboutSectionView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject var settings = InputSettings.shared
    @ObservedObject var clipboard = ClipboardManager.shared
    @ObservedObject var grammarManager = GrammarModelManager.shared
    @ObservedObject var neuralReranker = LocalNeuralReranker.shared
    @ObservedObject var appUpdater = AppUpdateManager.shared
    @ObservedObject var dictUpdater = DictionaryUpdateManager.shared
    @ObservedObject var navigator = SettingsNavigator.shared

    let searchQuery: String

    @State private var statusBanner: (message: String, isError: Bool)?
    @State private var isWorking = false
    @State private var showResetUserDBAlert = false
    @State private var showClearClipboardAlert = false
    @State private var showResetSettingsAlert = false

    @State private var accessibilityGranted = ClipboardManager.shared.isAccessibilityTrusted
    @State private var micAuthStatus: AVAuthorizationStatus = Self.currentMicAuthStatus()
    @State private var localSignConfigured: Bool?
    @State private var localSignRefresh: Task<Void, Never>?
    @State private var isConfiguringLocalSign = false
    @State private var metricsSummary: String = LatencyProbe.shared.snapshot().summaryText
    @State private var p50Label: String = "0.0 ms"
    @State private var rankingCount: Int = UserRankingEngine.shared.entryCount

    private var versionSummaryText: String {
        "v\(appUpdater.currentVersion) (Build \(appUpdater.currentBuild)) · librime 1.17.0"
    }

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        VStack(alignment: .leading, spacing: 18) {
            // Top 3 Runtime Metric Cards
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10)
                ],
                spacing: 10
            ) {
                metricBox(title: "引擎核心", value: "librime 1.17.0", p: p)
                metricBox(title: "平均按键延迟 (P50)", value: p50Label, p: p)
                metricBox(title: "个人词频记忆", value: "\(rankingCount) 词条 · \(settings.selectedDictionary.displayName)", p: p)
            }

            HStack {
                MonochromeSegmentedControl(
                    options: AdvancedSubTab.allCases,
                    title: { $0.title },
                    selection: $navigator.advancedTab
                )
                Spacer()
            }

            if let banner = statusBanner {
                HStack(spacing: 8) {
                    HugeIconView(icon: banner.isError ? .alertCircle : .checkmarkCircle02, size: 15)
                        .foregroundStyle(banner.isError ? p.warnInk : p.okInk)
                    Text(banner.message)
                        .font(.system(size: 12.5))
                        .foregroundStyle(p.inkPrimary)
                    Spacer()
                    Button { statusBanner = nil } label: {
                        HugeIconView(icon: .cancel01, size: 13)
                            .foregroundStyle(p.inkSecondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(p.cardBg)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(p.borderHairline, lineWidth: 0.8)
                        )
                )
            }

            switch navigator.advancedTab {
            case .engineData:
                engineDataContent(p: p)
            case .permissionsDiag:
                permissionsDiagContent(p: p)
            case .updates:
                updatesContent(p: p)
            case .about:
                aboutContent(p: p)
            }
        }
        .onAppear {
            refreshAllDiagnostics()
            grammarManager.refreshInstalledModels()
            neuralReranker.refreshInstallState()
            dictUpdater.refreshLocalStates()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refreshAllDiagnostics()
        }
        .onDisappear {
            localSignRefresh?.cancel()
            localSignRefresh = nil
        }
        .alert("确定重置个人词频？", isPresented: $showResetUserDBAlert) {
            Button("取消", role: .cancel) {}
            Button("重置", role: .destructive) { performResetUserDB() }
        } message: {
            Text("将清空个人打字习惯与自造词频记忆（itype_shared.userdb），常用语与设置保持不变。")
        }
        .alert("确定清空剪贴板历史？", isPresented: $showClearClipboardAlert) {
            Button("取消", role: .cancel) {}
            Button("清空", role: .destructive) {
                clipboard.clearAll()
                statusBanner = ("已清空剪贴板历史", false)
            }
        } message: {
            Text("将删除本地保存的全部剪贴板历史记录，且无法撤销。")
        }
        .alert("确定恢复默认设置？", isPresented: $showResetSettingsAlert) {
            Button("取消", role: .cancel) {}
            Button("恢复默认", role: .destructive) {
                settings.resetToDefaults()
                statusBanner = ("已恢复为默认设置", false)
            }
        } message: {
            Text("将所有偏好设置、快捷键与外观选项恢复为初始默认值（不影响个人词频库）。")
        }
    }

    private func metricBox(title: String, value: String, p: TahoePalette) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(p.inkMuted)
            Text(value)
                .font(.system(size: 15, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(p.inkPrimary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(p.cardBg)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(p.borderHairline, lineWidth: 0.9)
                )
        )
        .shadow(color: p.cardShadow, radius: 4, y: 1.5)
    }

    @ViewBuilder
    private func engineDataContent(p: TahoePalette) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 0) {
                TahoeCardHeader("智能引擎与上下文模型")
                TahoeCard {
                    TahoeRow("邮箱与网址智能补全", subtitle: "组词时输入 @ 或 . 自动切换紧凑英文并提供后缀补全") {
                        Toggle("", isOn: $settings.smartEmailURLCompletion).labelsHidden().toggleStyle(MonochromeToggleStyle())
                    }
                    TahoeRow("快打容错", subtitle: "容忍常见韵母换位，万象词库已内置完整规则") {
                        Toggle("", isOn: $settings.typoCorrectionEnabled).labelsHidden().toggleStyle(MonochromeToggleStyle())
                    }
                    TahoeRow("启用语法模型", subtitle: "利用内置 octagram 语法模型提升整句首选率") {
                        Toggle("", isOn: $settings.grammarModelEnabled).labelsHidden().toggleStyle(MonochromeToggleStyle())
                    }
                    TahoeRow("语法模型版本", subtitle: grammarManager.statusMessage.isEmpty ? nil : grammarManager.statusMessage) {
                        HStack(spacing: 8) {
                            NeutralMenuPicker(
                                selectedLabel: settings.selectedGrammarModel.displayName,
                                options: GrammarModelKind.allCases.map { NeutralMenuOption(id: $0.rawValue, label: $0.displayName) },
                                selectedID: settings.selectedGrammarModel.rawValue
                            ) { raw in
                                if let kind = GrammarModelKind(rawValue: raw) {
                                    settings.selectedGrammarModel = kind
                                }
                            }

                            let selected = settings.selectedGrammarModel
                            let installed = grammarManager.installedModels.contains(selected)
                            if grammarManager.isDownloading {
                                Button("取消") { grammarManager.cancelDownload() }
                                    .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                            } else if installed {
                                Button("删除") { grammarManager.deleteModel(selected) }
                                    .buttonStyle(MonochromeDestructiveButtonStyle(compact: true))
                            } else {
                                Button("下载（\(selected.approximateSizeLabel)）") { grammarManager.download(selected) }
                                    .buttonStyle(MonochromePrimaryButtonStyle(compact: true))
                            }
                        }
                    }

                    if grammarManager.isDownloading {
                        NeutralLinearProgressBar(value: grammarManager.progress)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                    }

                    TahoeRow(
                        "端侧模型语境精排（可选）",
                        subtitle: neuralReranker.statusMessage.isEmpty ? "长句与上文语境下二次重排，当前状态：\(neuralReranker.runtimeState.rawValue)" : neuralReranker.statusMessage,
                        showDivider: false
                    ) {
                        HStack(spacing: 8) {
                            if neuralReranker.isDownloading {
                                Button("取消") { neuralReranker.cancelDownload() }
                                    .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                            } else if neuralReranker.isInstalled {
                                if neuralReranker.runtimeState == .running {
                                    Button("卸载") { neuralReranker.unloadNow() }
                                        .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                                }
                                Button("删除") { neuralReranker.deleteModelAndRuntime() }
                                    .buttonStyle(MonochromeDestructiveButtonStyle(compact: true))
                                Toggle("", isOn: $settings.localRerankerEnabled)
                                    .labelsHidden()
                                    .toggleStyle(MonochromeToggleStyle())
                            } else {
                                Button("下载模型") { neuralReranker.downloadRuntimeAndModel() }
                                    .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                            }
                        }
                    }

                    if neuralReranker.isDownloading {
                        NeutralLinearProgressBar(value: neuralReranker.downloadProgress)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 0) {
                TahoeCardHeader("数据备份与 Rime 维护")
                TahoeCard {
                    TahoeRow("配置与词库备份", subtitle: "导出或恢复 settings.json 与共享词频 itype_shared.userdb") {
                        HStack(spacing: 8) {
                            Button { performExportBackup() } label: {
                                HStack(spacing: 4) {
                                    HugeIconView(icon: .upload01, size: 12.5)
                                    Text("导出备份…")
                                }
                            }
                            .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                            .disabled(isWorking)

                            Button { performImportBackup() } label: {
                                HStack(spacing: 4) {
                                    HugeIconView(icon: .download01, size: 12.5)
                                    Text("导入备份…")
                                }
                            }
                            .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                            .disabled(isWorking)
                        }
                    }

                    TahoeRow("Rime 引擎维护与目录", subtitle: "路径：~/Library/iType · 当前方案：\(settings.selectedDictionary.displayName)") {
                        HStack(spacing: 8) {
                            Button("配置目录") { NSWorkspace.shared.open(settings.baseUserDirectoryURL) }
                                .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                            Button("日志目录") {
                                let logURL = URL(fileURLWithPath: RimeEngine.shared.logDir)
                                try? FileManager.default.createDirectory(at: logURL, withIntermediateDirectories: true)
                                NSWorkspace.shared.open(logURL)
                            }
                            .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                            Button("重新部署") { performDeploy() }
                                .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                                .disabled(isWorking)
                            Button("清理重建") { performClearBuildCache() }
                                .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                                .disabled(isWorking)
                        }
                    }

                    TahoeRow("重置个人词频", subtitle: "清空个人打字习惯与自造词记忆，保留常用语与所有设置", showDivider: false) {
                        Button("重置词频") { showResetUserDBAlert = true }
                            .buttonStyle(MonochromeDestructiveButtonStyle(compact: true))
                            .disabled(isWorking)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func permissionsDiagContent(p: TahoePalette) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 0) {
                TahoeCardHeader("系统权限与本地签名")
                TahoeCard {
                    TahoeRow(
                        "辅助功能权限（图片 / 文件自动粘贴）",
                        subtitle: "文本默认直插；图片、文件、划词翻译或自动粘贴需开启辅助功能权限"
                    ) {
                        if accessibilityGranted {
                            MonochromeTagPill(text: "已授权", tone: .ok)
                        } else {
                            HStack(spacing: 8) {
                                Button("定位应用") { ClipboardManager.shared.revealAppInFinder() }
                                    .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                                Button("前往授权") {
                                    ClipboardManager.shared.requestAccessibilityPermission(openSystemSettings: true)
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { refreshAllDiagnostics() }
                                }
                                .buttonStyle(MonochromePrimaryButtonStyle(compact: true))
                            }
                        }
                    }

                    TahoeRow(
                        "麦克风权限（流式语音输入）",
                        subtitle: "授权后即可通过按住热键在任意应用实时流式转写"
                    ) {
                        if micAuthStatus == .authorized {
                            MonochromeTagPill(text: "已授权", tone: .ok)
                        } else {
                            Button(micAuthStatus == .denied ? "打开系统设置" : "前往授权") {
                                if micAuthStatus == .notDetermined {
                                    #if ITYPE_SETTINGS_HELPER
                                    ITypeIPC.post(ITypeIPC.requestMicrophone)
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { refreshAllDiagnostics() }
                                    #else
                                    AVCaptureDevice.requestAccess(for: .audio) { _ in
                                        DispatchQueue.main.async { refreshAllDiagnostics() }
                                    }
                                    #endif
                                } else if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
                                    NSWorkspace.shared.open(url)
                                }
                            }
                            .buttonStyle(MonochromePrimaryButtonStyle(compact: true))
                        }
                    }

                    TahoeRow("权限与安装引导向导", subtitle: "重新打开分步引导卡片") {
                        Button("重新打开引导") {
                            OnboardingWindowController.shared.show(initialStep: .addInputSource, openSettingsOnFinish: false)
                        }
                        .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                    }

                    TahoeRow(
                        "持久化本机签名证书（进阶）",
                        subtitle: "可选生成登录钥匙串自签名证书，减少更新后 TCC 权限失效",
                        showDivider: false
                    ) {
                        if isConfiguringLocalSign || localSignConfigured == nil {
                            ProgressView().controlSize(.small)
                        } else if localSignConfigured == true {
                            HStack(spacing: 8) {
                                MonochromeTagPill(text: "已启用", tone: .ok)
                                Button("移除证书") {
                                    localSignRefresh?.cancel()
                                    localSignRefresh = nil
                                    isConfiguringLocalSign = true
                                    Task { @MainActor in
                                        defer {
                                            localSignConfigured = nil
                                            isConfiguringLocalSign = false
                                            refreshAllDiagnostics()
                                        }
                                        do {
                                            try await LocalCodeSignManager.shared.removeCertificate()
                                            statusBanner = ("已从钥匙串移除本机签名证书", false)
                                        } catch {
                                            statusBanner = ("移除失败：\(error.localizedDescription)", true)
                                        }
                                    }
                                }
                                .buttonStyle(MonochromeDestructiveButtonStyle(compact: true))
                            }
                        } else {
                            Button("配置本机签名") {
                                localSignRefresh?.cancel()
                                localSignRefresh = nil
                                isConfiguringLocalSign = true
                                Task { @MainActor in
                                    defer {
                                        localSignConfigured = nil
                                        isConfiguringLocalSign = false
                                        refreshAllDiagnostics()
                                    }
                                    do {
                                        try await LocalCodeSignManager.shared.setupCertificateAndSignApp()
                                        statusBanner = ("已启用本机签名，正在重启输入法以生效…", false)
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { NSApp.terminate(nil) }
                                    } catch {
                                        statusBanner = ("配置失败：\(error.localizedDescription)", true)
                                    }
                                }
                            }
                            .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 0) {
                TahoeCardHeader("性能诊断与重置")
                TahoeCard {
                    TahoeRow("击键响应延迟（16ms 帧预算监控）", subtitle: metricsSummary) {
                        HStack(spacing: 8) {
                            Button("刷新") { refreshAllDiagnostics() }
                                .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                            Button("清零") {
                                LatencyProbe.shared.reset()
                                refreshAllDiagnostics()
                            }
                            .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                        }
                    }

                    TahoeRow("清空剪贴板历史", subtitle: "当前共保存 \(clipboard.entries.count) 条历史记录") {
                        Button("清空历史") { showClearClipboardAlert = true }
                            .buttonStyle(MonochromeDestructiveButtonStyle(compact: true))
                            .disabled(clipboard.entries.isEmpty || isWorking)
                    }

                    TahoeRow("导出诊断日志", subtitle: "打包系统信息与最近 Rime 运行日志为 .zip") {
                        Button("导出日志…") { performExportDiagnostics() }
                            .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                            .disabled(isWorking)
                    }

                    TahoeRow("恢复默认设置", subtitle: "将全部偏好设置与快捷键恢复为默认值（保留个人词频）", showDivider: false) {
                        Button("恢复默认") { showResetSettingsAlert = true }
                            .buttonStyle(MonochromeDestructiveButtonStyle(compact: true))
                            .disabled(isWorking)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func updatesContent(p: TahoePalette) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 0) {
                TahoeCardHeader("iType 软件更新")
                TahoeCard {
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(p.chipBg)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .strokeBorder(p.borderHairline, lineWidth: 0.9)
                                )
                                .frame(width: 44, height: 44)
                            HugeIconView(icon: .monogramP, size: 22)
                                .foregroundStyle(p.inkPrimary)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 8) {
                                Text("iType")
                                    .font(.system(size: 15, weight: .semibold))
                                MonochromeTagPill(text: versionSummaryText)
                            }
                            Text(appUpdater.statusMessage ?? (appUpdater.releaseURL.isEmpty
                                 ? "当前使用本地开发者签名版本（词库支持在线覆盖更新）"
                                 : "点击右侧检查最新 Release 版本"))
                                .font(.system(size: 12))
                                .foregroundStyle(p.inkSecondary)
                        }
                        Spacer()

                        if appUpdater.isUpdating {
                            ProgressView().controlSize(.small)
                            Button("取消") { appUpdater.cancelUpdateDownload() }
                                .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                        } else if appUpdater.isChecking {
                            ProgressView().controlSize(.small)
                        } else if appUpdater.hasUpdate {
                            Button(appUpdater.assetDownloadURL != nil ? "立即更新" : "前往下载") {
                                appUpdater.downloadAndInstallUpdate()
                            }
                            .buttonStyle(MonochromePrimaryButtonStyle(compact: true))
                        }
                        Button("检查更新") { appUpdater.checkForUpdates() }
                            .buttonStyle(MonochromeSecondaryButtonStyle(compact: true))
                            .disabled(appUpdater.isChecking || appUpdater.isUpdating)
                    }
                    .padding(16)

                    if appUpdater.isUpdating {
                        NeutralLinearProgressBar(value: appUpdater.downloadProgress)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 10)
                    }

                    Rectangle().fill(p.borderDivider).frame(height: 0.8)

                    TahoeRow("自动检查软件更新", subtitle: "启动时静默检查上游新版本", showDivider: false) {
                        Toggle("", isOn: $settings.autoCheckAppUpdates).labelsHidden().toggleStyle(MonochromeToggleStyle())
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func aboutContent(p: TahoePalette) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            TahoeCard {
                VStack(spacing: 12) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFit()
                        .frame(width: 68, height: 68)
                    Text("iType")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(p.inkPrimary)
                    Text("轻量、低延迟的 macOS 中文与语音输入法")
                        .font(.system(size: 12.5))
                        .foregroundStyle(p.inkSecondary)
                    HStack(spacing: 8) {
                        MonochromeTagPill(text: versionSummaryText)
                        MonochromeTagPill(text: "Developer ID 已签名", tone: .ok)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
            }

            VStack(alignment: .leading, spacing: 0) {
                TahoeCardHeader("隐私承诺")
                TahoeCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .top, spacing: 9) {
                            HugeIconView(icon: .shieldCheck, size: 15)
                                .foregroundStyle(p.inkPrimary)
                                .padding(.top, 1)
                            Text("输入内容完全本地化：常规键盘输入与词库学习完全在本地运行，不收集也不上传用户打字记录。")
                                .font(.system(size: 12))
                                .foregroundStyle(p.inkSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        HStack(alignment: .top, spacing: 9) {
                            HugeIconView(icon: .voice, size: 15)
                                .foregroundStyle(p.inkPrimary)
                                .padding(.top, 1)
                            Text("云端功能按需触发：语音识别与 AI 润色/翻译仅在你主动调用时将当前音频流或待处理文本发送至目标接口。")
                                .font(.system(size: 12))
                                .foregroundStyle(p.inkSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(16)
                }
            }
        }
    }

    // MARK: - Diagnostics & Maintenance Helpers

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

    private func refreshAllDiagnostics() {
        #if ITYPE_SETTINGS_HELPER
        ITypeIPC.post(ITypeIPC.requestMetrics)
        applyMetricsSnapshot(ITypeIPC.readMetrics())
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            applyMetricsSnapshot(ITypeIPC.readMetrics())
        }
        #else
        let snap = LatencyProbe.shared.snapshot()
        metricsSummary = snap.summaryText
        p50Label = snap.sampleCount > 0 ? String(format: "%.1f ms", snap.syncP50Ms) : "就绪"
        rankingCount = UserRankingEngine.shared.entryCount
        #endif

        accessibilityGranted = ClipboardManager.shared.isAccessibilityTrusted
        micAuthStatus = Self.currentMicAuthStatus()
        refreshLocalSignStatus()
    }

    private func applyMetricsSnapshot(_ m: ITypeIPC.RuntimeMetrics?) {
        guard let m else { return }
        metricsSummary = m.summaryText
        p50Label = m.sampleCount > 0 ? String(format: "%.1f ms", m.syncP50Ms) : "就绪"
        rankingCount = m.userRankingEntryCount
        if let raw = m.micAuthStatusRaw, let status = AVAuthorizationStatus(rawValue: raw) {
            micAuthStatus = status
        }
    }

    private func refreshLocalSignStatus() {
        guard localSignRefresh == nil, !isConfiguringLocalSign else { return }
        localSignRefresh = Task { @MainActor in
            let configured = await Task.detached(priority: .utility) {
                LocalCodeSignManager.shared.isCertificateConfigured()
            }.value
            guard !Task.isCancelled else { return }
            localSignConfigured = configured
            localSignRefresh = nil
        }
    }

    private func performExportBackup() {
        let panel = NSSavePanel()
        panel.title = "导出 iType 配置与用户词库"
        panel.allowedContentTypes = [.zip]
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmm"
        panel.nameFieldStringValue = "iType-Backup-\(formatter.string(from: Date())).zip"

        guard panel.runModal() == .OK, let url = panel.url else { return }
        isWorking = true
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try settings.exportBackupArchive(to: url)
                DispatchQueue.main.async {
                    isWorking = false
                    statusBanner = ("备份已导出至 \(url.lastPathComponent)", false)
                }
            } catch {
                DispatchQueue.main.async {
                    isWorking = false
                    statusBanner = ("导出失败：\(error.localizedDescription)", true)
                }
            }
        }
    }

    private func performImportBackup() {
        let panel = NSOpenPanel()
        panel.title = "选择 iType 备份文件"
        panel.allowedContentTypes = [.zip]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false

        guard panel.runModal() == .OK, let url = panel.url else { return }
        isWorking = true
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try settings.importBackupArchive(from: url)
                DispatchQueue.main.async {
                    isWorking = false
                    statusBanner = ("已恢复备份并重新部署生效", false)
                }
            } catch {
                DispatchQueue.main.async {
                    isWorking = false
                    statusBanner = ("导入失败：\(error.localizedDescription)", true)
                }
            }
        }
    }

    private func performResetUserDB() {
        isWorking = true
        settings.resetUserFrequencyDB {
            isWorking = false
            statusBanner = ("已重置个人词频库并重新加载引擎", false)
        }
    }

    private func performDeploy() {
        isWorking = true
        let preset = settings.selectedDictionary
        DispatchQueue.global(qos: .userInitiated).async {
            settings.writeRimeCustomYAML(for: preset)
            RimeEngine.shared.deploy(waitForMaintenance: true)
            DispatchQueue.main.async {
                isWorking = false
                statusBanner = ("Rime 引擎已重新部署完成", false)
            }
        }
    }

    private func performClearBuildCache() {
        isWorking = true
        settings.clearRimeBuildCacheAndRebuild {
            isWorking = false
            statusBanner = ("已清理编译缓存并重建词库索引", false)
        }
    }

    private func performExportDiagnostics() {
        let panel = NSSavePanel()
        panel.title = "导出 iType 诊断日志"
        panel.allowedContentTypes = [.zip]
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmm"
        panel.nameFieldStringValue = "iType-Diagnostics-\(formatter.string(from: Date())).zip"

        guard panel.runModal() == .OK, let url = panel.url else { return }
        isWorking = true
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try settings.exportDiagnosticsArchive(to: url)
                DispatchQueue.main.async {
                    isWorking = false
                    statusBanner = ("诊断日志已导出至 \(url.lastPathComponent)", false)
                }
            } catch {
                DispatchQueue.main.async {
                    isWorking = false
                    statusBanner = ("导出日志失败：\(error.localizedDescription)", true)
                }
            }
        }
    }
}

// MARK: - Root Settings View (Scheme A: 6-Section Monochrome Workspace)

private struct SettingsRootView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject var settings = InputSettings.shared
    @ObservedObject var navigator = SettingsNavigator.shared
    @State private var searchQuery: String = ""
    @State private var hoveredSection: SettingsSection?
    @FocusState private var isSearchFocused: Bool

    private var shortDictName: String {
        switch settings.selectedDictionary {
        case .rimeIce: return "雾凇"
        case .wanxiang: return "万象"
        case .ohMyRime: return "薄荷"
        }
    }

    var body: some View {
        let p = TahoePalette(colorScheme: colorScheme)
        let trimmedQuery = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)

        HStack(spacing: 0) {
            // Left Monochrome Sidebar
            VStack(alignment: .leading, spacing: 0) {
                // Leave clean breathing room for macOS traffic lights under fullSizeContentView
                Spacer().frame(height: 36)

                HStack(spacing: 10) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFit()
                        .frame(width: 36, height: 36)

                    VStack(alignment: .leading, spacing: 1) {
                        Text("iType")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(p.inkPrimary)
                            .lineLimit(1)
                        Text("拼音 · 语音输入")
                            .font(.system(size: 11))
                            .foregroundStyle(p.inkMuted)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 12)

                // Sidebar Instant Search Field
                HStack(spacing: 6) {
                    HugeIconView(icon: .search01, size: 13.5)
                        .foregroundStyle(p.inkMuted)
                    TextField("", text: $searchQuery, prompt: Text("搜索设置项（如图标、模糊音）"))
                        .textFieldStyle(.plain)
                        .focusEffectDisabled()
                        .focused($isSearchFocused)
                        .onExitCommand {
                            isSearchFocused = false
                            NSApp.keyWindow?.makeFirstResponder(nil)
                        }
                        .font(.system(size: 12))
                        .onChange(of: searchQuery) { _, newValue in
                            let q = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !q.isEmpty else { return }
                            if navigator.section.matchCount(for: q) == 0,
                               let best = SettingsSection.allCases
                                .map({ ($0, $0.matchCount(for: q)) })
                                .filter({ $0.1 > 0 })
                                .max(by: { $0.1 < $1.1 })?.0 {
                                navigator.section = best
                            }
                        }
                    if !trimmedQuery.isEmpty {
                        Button {
                            searchQuery = ""
                            isSearchFocused = false
                            NSApp.keyWindow?.makeFirstResponder(nil)
                        } label: {
                            HugeIconView(icon: .cancel01, size: 12)
                                .foregroundStyle(p.inkMuted)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 9)
                .frame(height: 30)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(p.cardBg)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(isSearchFocused ? p.borderSelected : p.borderHairline, lineWidth: isSearchFocused ? 1.15 : 0.9)
                        )
                        .shadow(color: p.cardShadow, radius: 2, y: 1)
                )
                .padding(.horizontal, 12)
                .padding(.bottom, 10)

                // 6 Navigation Items
                ScrollView {
                    VStack(spacing: 3) {
                        ForEach(SettingsSection.allCases) { sec in
                            let isSelected = (navigator.section == sec)
                            let isHovered = (hoveredSection == sec && !isSelected)
                            let hits = sec.matchCount(for: trimmedQuery)
                            Button {
                                isSearchFocused = false
                                NSApp.keyWindow?.makeFirstResponder(nil)
                                navigator.section = sec
                            } label: {
                                HStack(spacing: 10) {
                                    HugeIconView(icon: sec.icon, size: 16)
                                        .foregroundStyle(isSelected ? p.inkPrimary : p.inkMuted)
                                    Text(sec.title)
                                        .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                                    Spacer(minLength: 4)
                                    if !trimmedQuery.isEmpty && hits > 0 {
                                        Text("\(hits)")
                                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                            .foregroundStyle(isSelected ? p.inkPrimary : p.inkSecondary)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 1.5)
                                            .background(
                                                Capsule(style: .continuous)
                                                    .fill(isSelected ? p.subtleBg : p.cardBg)
                                                    .overlay(
                                                        Capsule(style: .continuous)
                                                            .strokeBorder(p.borderHairline, lineWidth: 0.7)
                                                    )
                                            )
                                    }
                                }
                                .foregroundStyle(isSelected ? p.inkPrimary : p.inkSecondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                                        .fill(isSelected ? p.elevatedSurface : (isHovered ? p.hoverBg : Color.clear))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                                                .strokeBorder(isSelected ? p.borderHairline : Color.clear, lineWidth: 0.8)
                                        )
                                        .shadow(color: isSelected ? p.pillShadow : .clear, radius: 2.5, y: 1)
                                )
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .onHover { inside in
                                hoveredSection = inside ? sec : (hoveredSection == sec ? nil : hoveredSection)
                            }
                        }
                    }
                    .padding(.horizontal, 10)
                }

                Spacer(minLength: 8)

                // Sidebar Engine Status Footer
                VStack(spacing: 0) {
                    Rectangle().fill(p.borderHairline).frame(height: 0.8)
                    HStack {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(p.okInk)
                                .frame(width: 6, height: 6)
                            Text("Rime 1.17.0 就绪")
                                .font(.system(size: 11))
                                .foregroundStyle(p.inkMuted)
                        }
                        Spacer()
                        Text(shortDictName)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(p.inkSecondary)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                }
            }
            .frame(width: 224)
            .background(p.sidebarBg)

            Rectangle()
                .fill(p.borderHairline)
                .frame(width: 0.8)

            // Right Detail Area
            VStack(spacing: 0) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(navigator.section.title)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(p.inkPrimary)
                        Text(navigator.section.subtitle)
                            .font(.system(size: 12))
                            .foregroundStyle(p.inkMuted)
                    }
                    Spacer()
                    MonochromeTagPill(text: "当前词库：\(settings.selectedDictionary.displayName)")
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)
                .padding(.bottom, 13)

                Rectangle()
                    .fill(p.borderHairline)
                    .frame(height: 0.8)

                ScrollView {
                    Group {
                        switch navigator.section {
                        case .input:
                            InputAndDictionarySectionView(searchQuery: searchQuery)
                        case .voice:
                            VoiceSectionView(searchQuery: searchQuery)
                        case .rewrite:
                            RewriteAndTranslateSectionView(searchQuery: searchQuery)
                        case .phrases:
                            PhrasesAndClipboardSectionView(searchQuery: searchQuery)
                        case .shortcuts:
                            ShortcutsSectionView(searchQuery: searchQuery)
                        case .advanced:
                            AdvancedAndAboutSectionView(searchQuery: searchQuery)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 18)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(p.windowBg)
        }
        .ignoresSafeArea(.container, edges: .top)
        .tint(p.inkPrimary)
        .frame(minWidth: 780, minHeight: 540)
        .onAppear {
            isSearchFocused = false
        }
        .onReceive(NotificationCenter.default.publisher(for: .iTypeSelectAboutSection)) { _ in
            navigator.navigate(to: "about")
        }
        .onReceive(NotificationCenter.default.publisher(for: .iTypeSelectSettingsSection)) { note in
            if let sectionID = note.object as? String {
                navigator.navigate(to: sectionID)
            }
        }
    }
}

// MARK: - Window Controller

private final class SettingsWindow: NSWindow {
    private func isInsideTextInput(_ view: NSView?) -> Bool {
        var cursor = view
        while let v = cursor {
            if v is NSTextField || v is NSTextView {
                return true
            }
            cursor = v.superview
        }
        return false
    }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .leftMouseDown,
           (firstResponder is NSTextView || firstResponder is NSTextField) {
            let hitView = contentView?.hitTest(event.locationInWindow)
            if !isInsideTextInput(hitView) {
                makeFirstResponder(nil)
            }
        }
        super.sendEvent(event)
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard event.type == .keyDown else {
            return super.performKeyEquivalent(with: event)
        }
        let mods = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if mods.isEmpty && event.keyCode == 53,
           (firstResponder is NSTextView || firstResponder is NSTextField) {
            makeFirstResponder(nil)
            return true
        }
        let key = event.charactersIgnoringModifiers?.lowercased() ?? ""

        if mods == .command {
            switch key {
            case "v":
                if NSApp.sendAction(#selector(NSText.paste(_:)), to: nil, from: self) { return true }
            case "c":
                if NSApp.sendAction(#selector(NSText.copy(_:)), to: nil, from: self) { return true }
            case "x":
                if NSApp.sendAction(#selector(NSText.cut(_:)), to: nil, from: self) { return true }
            case "a":
                if NSApp.sendAction(#selector(NSResponder.selectAll(_:)), to: nil, from: self) { return true }
            case "z":
                if NSApp.sendAction(Selector(("undo:")), to: nil, from: self) { return true }
            case "w":
                performClose(nil)
                return true
            default:
                break
            }
        } else if mods == [.command, .shift], key == "z" {
            if NSApp.sendAction(Selector(("redo:")), to: nil, from: self) { return true }
        }
        return super.performKeyEquivalent(with: event)
    }
}

final class SettingsWindowController: NSWindowController, NSWindowDelegate {
    static let shared = SettingsWindowController()

    private(set) var isOpen = false

    private init() {
        super.init(window: nil)
    }

    private func buildWindow() -> NSWindow {
        Self.ensureStandardEditMenu()
        let hostingController = NSHostingController(rootView: SettingsRootView())
        let window = SettingsWindow(contentViewController: hostingController)
        window.initialFirstResponder = hostingController.view
        window.title = "iType 设置"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        window.isMovableByWindowBackground = true
        window.setContentSize(NSSize(width: 880, height: 640))
        window.minSize = NSSize(width: 780, height: 540)
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        window.center()
        window.delegate = self
        self.window = window
        return window
    }

    private static func ensureStandardEditMenu() {
        if NSApp.mainMenu?.item(withTitle: "Edit") != nil { return }
        let mainMenu = NSApp.mainMenu ?? NSMenu()
        if mainMenu.items.isEmpty {
            let appMenuItem = NSMenuItem()
            let appMenu = NSMenu(title: "iType")
            appMenu.addItem(withTitle: "关闭设置", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
            appMenuItem.submenu = appMenu
            mainMenu.addItem(appMenuItem)
        }
        let editMenuItem = NSMenuItem()
        editMenuItem.title = "Edit"
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        let redo = editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(NSMenuItem.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSResponder.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)
        NSApp.mainMenu = mainMenu
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show() {
        show(sectionID: nil)
    }

    func show(sectionID: String?) {
        Task { @MainActor in
            if let sectionID, !sectionID.isEmpty {
                SettingsNavigator.shared.navigate(to: sectionID)
            }
            let targetWindow = window ?? buildWindow()
            Self.ensureStandardEditMenu()
            if !isOpen {
                isOpen = true
                NSApp.setActivationPolicy(.regular)
                targetWindow.center()
            }
            if targetWindow.isMiniaturized {
                targetWindow.deminiaturize(nil)
            }
            targetWindow.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            targetWindow.makeFirstResponder(nil)
            DispatchQueue.main.async { [weak targetWindow] in
                targetWindow?.makeFirstResponder(nil)
            }
        }
    }

    func showAbout() {
        show(sectionID: "about")
    }

    func windowWillClose(_ notification: Notification) {
        let closingWindow = notification.object as? NSWindow
        isOpen = false
        NSApp.setActivationPolicy(.accessory)
        DispatchQueue.main.async { [weak self, weak closingWindow] in
            guard let self, !self.isOpen else { return }
            if let win = closingWindow ?? self.window {
                win.delegate = nil
                win.contentViewController = nil
                if self.window === win {
                    self.window = nil
                }
            }
            malloc_zone_pressure_relief(nil, 0)
        }
    }

    static func runMiniPreviewRenderSelfTest() -> Bool {
        _ = NSApplication.shared
        let testWindow = NSWindow(
            contentRect: NSRect(x: -4000, y: -4000, width: 120, height: 60),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        let tones: [VoiceHubCapsuleTone] = [.dark, .light]
        for (styleIdx, style) in VoiceHubCapsuleStyle.allCases.enumerated() {
            for badge in VoiceHubBadgeStyle.allCases {
                for (animIdx, anim) in VoiceHubIconAnimation.allCases.enumerated() {
                    let preview = VoiceHubMiniLivePreview(
                        capsuleStyle: style,
                        icon: .mic01,
                        badgeStyle: badge,
                        tone: tones[(styleIdx + animIdx) & 1],
                        animation: anim,
                        waveStyle: .bars,
                        monolithLead: .icon,
                        orbRing: .organic
                    )
                    let hosting = NSHostingView(rootView: preview)
                    hosting.frame = NSRect(x: 0, y: 0, width: 96, height: 44)
                    testWindow.contentView = hosting
                    testWindow.layoutIfNeeded()

                    guard let rep = NSBitmapImageRep(
                        bitmapDataPlanes: nil,
                        pixelsWide: 192,
                        pixelsHigh: 88,
                        bitsPerSample: 8,
                        samplesPerPixel: 4,
                        hasAlpha: true,
                        isPlanar: false,
                        colorSpaceName: .deviceRGB,
                        bytesPerRow: 0,
                        bitsPerPixel: 0
                    ) else {
                        return false
                    }
                    rep.size = hosting.bounds.size
                    hosting.cacheDisplay(in: hosting.bounds, to: rep)
                }
            }
        }
        return true
    }
}
