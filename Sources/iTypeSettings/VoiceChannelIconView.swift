import SwiftUI

struct VoiceChannelIconView: View {
    @Environment(\.colorScheme) private var colorScheme

    let channel: VoiceCloudChannel?
    var isError: Bool = false
    var isActive: Bool = false
    var size: CGFloat = 28
    var cornerRadius: CGFloat = 8

    private var channelIcon: HugeIcon {
        switch channel {
        case .doubao: return .flash
        case .wetype: return .voice
        case .chatterfly: return .radio
        case .qwen: return .cloud
        case .bageshuo: return .mic02
        case .none: return .mic01
        }
    }

    private var activeBg: Color {
        colorScheme == .dark
            ? Color(red: 0.141, green: 0.141, blue: 0.157)
            : Color.white
    }

    private var inactiveBg: Color {
        colorScheme == .dark
            ? Color(red: 0.114, green: 0.114, blue: 0.129)
            : Color(red: 0.965, green: 0.965, blue: 0.973)
    }

    private var activeBorder: Color {
        colorScheme == .dark
            ? Color(red: 0.894, green: 0.894, blue: 0.906)
            : Color(red: 0.094, green: 0.094, blue: 0.106)
    }

    private var inactiveBorder: Color {
        colorScheme == .dark
            ? Color.white.opacity(0.085)
            : Color(red: 0.902, green: 0.902, blue: 0.914)
    }

    private var activeFg: Color {
        colorScheme == .dark
            ? Color(red: 0.957, green: 0.957, blue: 0.961)
            : Color(red: 0.078, green: 0.078, blue: 0.086)
    }

    private var inactiveFg: Color {
        colorScheme == .dark
            ? Color(red: 0.631, green: 0.631, blue: 0.667)
            : Color(red: 0.361, green: 0.361, blue: 0.384)
    }

    var body: some View {
        let iconSize = max(12, round(size * 0.54))
        Group {
            if isError {
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(Color(red: 0.863, green: 0.149, blue: 0.149).opacity(0.10))
                        .overlay(
                            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                .strokeBorder(Color(red: 0.863, green: 0.149, blue: 0.149).opacity(0.32), lineWidth: 0.9)
                        )
                    HugeIconView(icon: .alertCircle, size: iconSize)
                        .foregroundStyle(Color(red: 0.863, green: 0.149, blue: 0.149))
                }
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(isActive ? activeBg : inactiveBg)
                        .overlay(
                            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                .strokeBorder(isActive ? activeBorder : inactiveBorder, lineWidth: isActive ? 1.15 : 0.85)
                        )
                        .shadow(
                            color: isActive ? Color.black.opacity(colorScheme == .dark ? 0.28 : 0.05) : .clear,
                            radius: 2.5,
                            y: 1
                        )
                    HugeIconView(icon: channelIcon, size: iconSize)
                        .foregroundStyle(isActive ? activeFg : inactiveFg)
                }
            }
        }
        .frame(width: size, height: size)
    }
}
