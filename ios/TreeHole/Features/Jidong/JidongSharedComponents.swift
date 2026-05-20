import SwiftUI

struct JidongOverviewTile: View {
    let title: String
    let value: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.mutedInk)

            Text(value)
                .font(.system(size: 20.4, weight: .bold, design: .rounded))
                .foregroundStyle(TreeHoleTheme.ink)

            Text(detail)
                .font(.system(.caption, design: .rounded).weight(.medium))
                .foregroundStyle(TreeHoleTheme.mutedInk)
                .lineLimit(2)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TreeHoleTheme.panelStrong, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(TreeHoleTheme.outline, lineWidth: 1)
        )
    }
}

struct JidongTreeholeQuickEntryCard: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.white.opacity(0.08))
                            .frame(width: 38, height: 38)

                        Image(systemName: icon)
                            .font(.system(size: 12.8, weight: .bold))
                            .foregroundStyle(TreeHoleTheme.secondaryAccent)
                    }

                    Spacer(minLength: 0)
                }

                Text(title)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(detail)
                    .font(.system(.caption, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(TreeHoleTheme.mutedInk.opacity(0.88))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, minHeight: 90, alignment: .leading)
        .background(TreeHoleTheme.panelStrong, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(TreeHoleTheme.outline, lineWidth: 1)
        )
    }
}

struct JidongTreeholeStatusPill: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(.caption, design: .rounded).weight(.semibold))
            .foregroundStyle(TreeHoleTheme.mutedInk)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.06), in: Capsule())
    }
}

struct JidongGuideRow: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 42, height: 42)

                Image(systemName: icon)
                    .font(.system(size: 13.6, weight: .bold))
                    .foregroundStyle(TreeHoleTheme.secondaryAccent)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.system(.body, design: .rounded).weight(.bold))
                    .foregroundStyle(TreeHoleTheme.ink)

                Text(detail)
                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                    .foregroundStyle(TreeHoleTheme.mutedInk)
                    .lineSpacing(3)
            }

            Spacer(minLength: 0)
        }
    }
}

struct JidongTreeholeActionBar<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        HStack(spacing: 12) {
            content()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(TreeHoleTheme.panel.opacity(0.82))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.10), radius: 12, y: 8)
    }
}

struct JidongPrimaryCapsuleButton: View {
    let title: String
    let color: Color
    var compact = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(compact ? .subheadline : .title3, design: .rounded).weight(.bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, compact ? 11 : 18)
                .background(
                    LinearGradient(
                        colors: [color.opacity(0.94), color.opacity(0.78)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: Capsule()
                )
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.10), lineWidth: 1)
                )
                .shadow(color: color.opacity(0.16), radius: 8, y: 5)
                .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
    }
}

struct JidongBackIconButton: View {
    var tint: Color = TreeHoleTheme.ink
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .font(.system(size: 16, weight: .bold))
                .frame(width: 34, height: 34)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(tint)
    }
}

private struct JidongSubpageBackButtonModifier: ViewModifier {
    @Environment(\.dismiss) private var dismiss

    var tint: Color

    func body(content: Content) -> some View {
        content
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    JidongBackIconButton(tint: tint) {
                        dismiss()
                    }
                }
            }
    }
}

extension View {
    func jidongSubpageBackButton(tint: Color = TreeHoleTheme.ink) -> some View {
        modifier(JidongSubpageBackButtonModifier(tint: tint))
    }
}
