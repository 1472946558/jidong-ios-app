import SwiftUI
import UIKit

enum TreeHoleTheme {
    enum Brand {
        static let primary = TreeHoleTheme.color(red: 60, green: 105, blue: 82)
    }

    enum Background {
        static let base = TreeHoleTheme.color(red: 42, green: 49, blue: 61)
        static let secondary = TreeHoleTheme.color(red: 56, green: 65, blue: 78)
        static let tertiary = TreeHoleTheme.color(red: 74, green: 85, blue: 99)
    }

    enum Surface {
        static let `default` = Color.white.opacity(0.06)
        static let elevated = Color.white.opacity(0.10)
        static let floating = Background.secondary.opacity(0.74)
        static let selected = Brand.primary.opacity(0.12)
    }

    enum Border {
        static let `default` = Color.white.opacity(0.12)
        static let emphasis = Color.white.opacity(0.18)
        static let selected = Brand.primary.opacity(0.24)
    }

    enum Text {
        static let primary = Color.white.opacity(0.92)
        static let secondary = Color.white.opacity(0.72)
        static let tertiary = Color.white.opacity(0.56)
        static let placeholder = tertiary
        static let inverse = Background.base
    }

    enum Status {
        static let success = TreeHoleTheme.color(red: 80, green: 200, blue: 146)
        static let warning = TreeHoleTheme.color(red: 241, green: 185, blue: 106)
        static let error = TreeHoleTheme.color(red: 227, green: 124, blue: 124)
    }

    enum Radius {
        static let small: CGFloat = 12
        static let medium: CGFloat = 16
        static let large: CGFloat = 20
        static let xLarge: CGFloat = 24
    }

    enum Spacing {
        static let xxxSmall: CGFloat = 4
        static let xxSmall: CGFloat = 8
        static let xSmall: CGFloat = 12
        static let small: CGFloat = 16
        static let medium: CGFloat = 20
        static let large: CGFloat = 24
        static let xLarge: CGFloat = 32
    }

    enum Motion {
        static let quick: Double = 0.2
        static let standard: Double = 0.26
        static let relaxed: Double = 0.3
    }

    enum Shadow {
        static let color = Color.black.opacity(0.18)
        static let radius: CGFloat = 18
        static let y: CGFloat = 10
    }

    enum Icon {
        static let primaryWeight = Font.Weight.regular
        static let accentWeight = Font.Weight.semibold
    }

    enum Avatar {
        static let cornerRadius: CGFloat = Radius.large
    }

    enum TabBar {
        static let background = Background.base.opacity(0.88)
        static let selected = Brand.primary
        static let unselected = Text.tertiary
    }

    enum ImageRatio {
        static let cardPortrait: CGFloat = 4.0 / 5.0
        static let cardSquare: CGFloat = 1
    }

    enum Typography {
        static func display() -> Font {
            .system(.largeTitle, design: .default).weight(.semibold)
        }

        static func title() -> Font {
            .system(.title3, design: .default).weight(.semibold)
        }

        static func section() -> Font {
            .system(.headline, design: .default).weight(.semibold)
        }

        static func body() -> Font {
            .system(.body, design: .default).weight(.regular)
        }

        static func caption() -> Font {
            .system(.caption, design: .default).weight(.regular)
        }
    }

    enum UIKitPalette {
        static let brandPrimary = TreeHoleTheme.uiColor(red: 60, green: 105, blue: 82)
        static let backgroundBase = TreeHoleTheme.uiColor(red: 42, green: 49, blue: 61)
        static let surfaceDefault = UIColor.white.withAlphaComponent(0.06)
        static let surfaceElevated = UIColor.white.withAlphaComponent(0.10)
        static let borderDefault = UIColor.white.withAlphaComponent(0.12)
        static let textPrimary = UIColor.white.withAlphaComponent(0.92)
        static let textSecondary = UIColor.white.withAlphaComponent(0.72)
        static let textTertiary = UIColor.white.withAlphaComponent(0.56)
    }

    // Legacy aliases used across existing screens. Keep these stable while routing
    // new work through the token namespaces above.
    static let accent = Brand.primary
    static let secondaryAccent = Brand.primary
    static let selectionInactiveFill = Surface.default
    static let selectionInactiveStrongFill = Surface.elevated
    static let ink = Text.primary
    static let mutedInk = Text.secondary
    static let sand = Background.base
    static let blush = Background.secondary
    static let mist = Background.tertiary
    static let card = Surface.default
    static let cardStroke = Border.default
    static let panel = Surface.floating
    static let panelStrong = Surface.selected
    static let outline = Border.default
    static let tabMuted = Text.tertiary

    private static func color(red: Double, green: Double, blue: Double, alpha: Double = 1) -> Color {
        Color(red: red / 255, green: green / 255, blue: blue / 255, opacity: alpha)
    }

    private static func uiColor(red: Double, green: Double, blue: Double, alpha: Double = 1) -> UIColor {
        UIColor(red: red / 255, green: green / 255, blue: blue / 255, alpha: alpha)
    }
}

struct TreeHoleBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    TreeHoleTheme.Background.base,
                    TreeHoleTheme.Background.secondary,
                    TreeHoleTheme.Background.tertiary
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [TreeHoleTheme.Brand.primary.opacity(0.22), Color.clear],
                center: .top,
                startRadius: 10,
                endRadius: 320
            )
            .offset(y: -80)

            Circle()
                .fill(TreeHoleTheme.Brand.primary.opacity(0.16))
                .frame(width: 300, height: 300)
                .blur(radius: 54)
                .offset(y: -290)
        }
    }
}

private struct TreeHoleCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(TreeHoleTheme.Spacing.medium)
            .background(
                RoundedRectangle(cornerRadius: TreeHoleTheme.Radius.xLarge, style: .continuous)
                    .fill(TreeHoleTheme.Surface.floating)
            )
            .overlay(
                RoundedRectangle(cornerRadius: TreeHoleTheme.Radius.xLarge, style: .continuous)
                    .stroke(TreeHoleTheme.Border.default, lineWidth: 1)
            )
            .shadow(
                color: TreeHoleTheme.Shadow.color,
                radius: TreeHoleTheme.Shadow.radius,
                y: TreeHoleTheme.Shadow.y
            )
    }
}

extension View {
    func treeHoleCard() -> some View {
        modifier(TreeHoleCardModifier())
    }
}

struct EmotionPill: View {
    let emotion: EmotionTag

    var body: some View {
        Text(emotion.title)
            .font(.system(.caption, design: .default).weight(.semibold))
            .foregroundStyle(emotion.tint)
            .padding(.horizontal, TreeHoleTheme.Spacing.xSmall)
            .padding(.vertical, 7)
            .background(emotion.tint.opacity(0.12), in: Capsule())
    }
}
