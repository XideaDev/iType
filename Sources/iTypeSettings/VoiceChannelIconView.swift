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
            ? Color(red: 0.957, green: 0.957, blue: 0.961)
            : Color(red: 0.094, green: 0.094, blue: 0.106)
    }

    private var activeFg: Color {
        colorScheme == .dark
            ? Color(red: 0.094, green: 0.094, blue: 0.106)
            : Color(red: 0.980, green: 0.980, blue: 0.980)
    }

    var body: some View {
        let iconSize = max(12, round(size * 0.54))
        Group {
            if isError {
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(Color(red: 0.863, green: 0.149, blue: 0.149))
                    HugeIconView(icon: .alertCircle, size: iconSize)
                        .foregroundStyle(Color.white)
                }
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(isActive ? activeBg : Color.primary.opacity(0.055))
                        .overlay(
                            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                .strokeBorder(isActive ? Color.clear : Color.primary.opacity(0.11), lineWidth: 0.8)
                        )
                    HugeIconView(icon: channelIcon, size: iconSize)
                        .foregroundStyle(isActive ? activeFg : Color.primary)
                }
            }
        }
        .frame(width: size, height: size)
    }
}
