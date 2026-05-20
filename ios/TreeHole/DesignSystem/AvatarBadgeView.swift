import SwiftUI

struct AvatarBadgeView: View {
    let avatarSymbol: String
    let avatarURL: String?
    let size: CGFloat
    let cornerRadius: CGFloat
    let backgroundColor: Color
    let foregroundColor: Color
    let font: Font

    init(
        avatarSymbol: String,
        avatarURL: String?,
        size: CGFloat,
        cornerRadius: CGFloat = TreeHoleTheme.Avatar.cornerRadius,
        backgroundColor: Color = TreeHoleTheme.Surface.elevated,
        foregroundColor: Color = TreeHoleTheme.accent,
        font: Font = .title3
    ) {
        self.avatarSymbol = avatarSymbol
        self.avatarURL = avatarURL
        self.size = size
        self.cornerRadius = cornerRadius
        self.backgroundColor = backgroundColor
        self.foregroundColor = foregroundColor
        self.font = font
    }

    var body: some View {
        Group {
            if let resolvedURL = AppConfig.resolvedMediaURL(from: avatarURL) {
                AsyncImage(url: resolvedURL) { phase in
                    switch phase {
                    case let .success(image):
                        image
                            .resizable()
                            .scaledToFill()
                    default:
                        symbolAvatar
                    }
                }
            } else {
                symbolAvatar
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .background(backgroundColor, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(TreeHoleTheme.Border.default, lineWidth: 0.5)
        )
    }

    private var symbolAvatar: some View {
        Image(systemName: avatarSymbol)
            .font(font)
            .foregroundStyle(foregroundColor)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(backgroundColor)
    }
}
