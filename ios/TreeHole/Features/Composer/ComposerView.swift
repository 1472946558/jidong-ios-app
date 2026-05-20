import SwiftUI

struct ComposerView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var content = ""
    @State private var selectedEmotion: EmotionTag = .confession
    @State private var isSubmitting = false
    @State private var quickPhrasesPresented = false
    @State private var featuredQuickPhrases = ComposerQuickPhrase.featured

    let onPublish: (String, EmotionTag) async -> Bool

    private var publishDisabled: Bool {
        content.trimmingCharacters(in: .whitespacesAndNewlines).count < 12 || isSubmitting
    }

    var body: some View {
        NavigationStack {
            ZStack {
                TreeHoleBackground()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        headerBar

                        VStack(alignment: .leading, spacing: 10) {
                            Text("想发一张什么小纸条？")
                                .font(.system(.title2, design: .serif).weight(.bold))
                                .foregroundStyle(TreeHoleTheme.ink)
                            Text("可以在悸动里认真说话，也可以先从一句开场语开始。")
                                .font(.system(.subheadline, design: .rounded))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                        }
                        .treeHoleCard()

                        VStack(alignment: .leading, spacing: 14) {
                            Text("标签")
                                .font(.system(.headline, design: .rounded).weight(.semibold))
                                .foregroundStyle(TreeHoleTheme.ink)

                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 10)], spacing: 10) {
                                ForEach(EmotionTag.allCases) { tag in
                                    Button {
                                        selectedEmotion = tag
                                    } label: {
                                        Text(tag.title)
                                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                            .foregroundStyle(selectedEmotion == tag ? .white : tag.tint)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 12)
                                            .background(
                                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                    .fill(selectedEmotion == tag ? TreeHoleTheme.accent : TreeHoleTheme.selectionInactiveFill)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .treeHoleCard()

                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Text("开场语")
                                    .font(.system(.headline, design: .rounded).weight(.semibold))
                                    .foregroundStyle(TreeHoleTheme.ink)
                                Spacer()
                                Button("换一句") {
                                    featuredQuickPhrases = ComposerQuickPhrase.randomFeatured()
                                }
                                .font(.system(.caption, design: .rounded).weight(.semibold))
                                .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                Button("全部快捷语") {
                                    quickPhrasesPresented = true
                                }
                                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                .foregroundStyle(TreeHoleTheme.accent)
                            }

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(featuredQuickPhrases) { phrase in
                                        Button {
                                            applyQuickPhrase(phrase)
                                        } label: {
                                            VStack(alignment: .leading, spacing: 6) {
                                                Text(phrase.title)
                                                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                                                    .foregroundStyle(TreeHoleTheme.ink)
                                                Text(phrase.content)
                                                    .font(.system(.caption, design: .rounded))
                                                    .foregroundStyle(TreeHoleTheme.mutedInk)
                                                    .lineLimit(2)
                                            }
                                            .frame(width: 220, alignment: .leading)
                                            .padding(14)
                                            .background(
                                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                    .fill(Color.white.opacity(0.88))
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            Text("不知道怎么开口的时候，点一下就能填进正文。")
                                .font(.system(.caption, design: .rounded))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                        }
                        .treeHoleCard()

                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("正文")
                                    .font(.system(.headline, design: .rounded).weight(.semibold))
                                    .foregroundStyle(TreeHoleTheme.ink)
                                Spacer()
                                Button("填入开场语") {
                                    quickPhrasesPresented = true
                                }
                                .font(.system(.caption, design: .rounded).weight(.semibold))
                                .foregroundStyle(TreeHoleTheme.secondaryAccent)
                                Text("\(content.count)/300")
                                    .font(.system(.caption, design: .rounded))
                                    .foregroundStyle(TreeHoleTheme.mutedInk)
                            }

                            TextEditor(text: $content)
                                .scrollContentBackground(.hidden)
                                .frame(minHeight: 220)
                                .padding(10)
                                .background(TreeHoleTheme.sand.opacity(0.9), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                            Text("建议写出真实感受、你所在的城市节奏，或者想认识什么样的人。")
                                .font(.system(.caption, design: .rounded))
                                .foregroundStyle(TreeHoleTheme.mutedInk)
                        }
                        .treeHoleCard()
                    }
                    .padding(16)
                    .padding(.bottom, 30)
                }
            }
            .navigationBarBackButtonHidden(true)
            .sheet(isPresented: $quickPhrasesPresented) {
                NavigationStack {
                    List(ComposerQuickPhrase.all) { phrase in
                        Button {
                            applyQuickPhrase(phrase)
                            quickPhrasesPresented = false
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(phrase.title)
                                    .font(.system(.headline, design: .rounded).weight(.semibold))
                                    .foregroundStyle(TreeHoleTheme.ink)
                                Text(phrase.content)
                                    .font(.system(.subheadline, design: .rounded))
                                    .foregroundStyle(TreeHoleTheme.mutedInk)
                                    .multilineTextAlignment(.leading)
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(Color.white.opacity(0.92))
                    }
                    .scrollContentBackground(.hidden)
                    .background(TreeHoleBackground())
                    .navigationTitle("开场语")
                    .navigationBarTitleDisplayMode(.inline)
                    .jidongSubpageBackButton(tint: TreeHoleTheme.accent)
                }
                .presentationDetents([.medium, .large])
            }
        }
    }

    private var headerBar: some View {
        HStack {
            JidongBackIconButton(tint: TreeHoleTheme.accent) {
                dismiss()
            }

            Spacer()

            Text("发一条小纸条")
                .font(.system(.headline, design: .rounded).weight(.bold))
                .foregroundStyle(TreeHoleTheme.ink)

            Spacer()

            HStack(spacing: 0) {
                Button(isSubmitting ? "发布中…" : "发布") {
                    Task {
                        isSubmitting = true
                        let success = await onPublish(content.trimmingCharacters(in: .whitespacesAndNewlines), selectedEmotion)
                        isSubmitting = false
                        if success {
                            dismiss()
                        }
                    }
                }
                .font(.system(.headline, design: .rounded).weight(.semibold))
                .foregroundStyle(publishDisabled ? TreeHoleTheme.mutedInk.opacity(0.7) : TreeHoleTheme.accent)
                .disabled(publishDisabled)
            }
            .frame(width: 58, alignment: .trailing)
        }
    }

    private func applyQuickPhrase(_ phrase: ComposerQuickPhrase) {
        let cleanPhrase = phrase.content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanPhrase.isEmpty else { return }

        selectedEmotion = phrase.emotion

        if content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            content = cleanPhrase
        } else if !content.contains(cleanPhrase) {
            content += "\n\n" + cleanPhrase
        }
    }
}

#Preview {
    ComposerView { _, _ in true }
}

private struct ComposerQuickPhrase: Identifiable {
    let id = UUID()
    let title: String
    let content: String
    let emotion: EmotionTag

    static let featured: [ComposerQuickPhrase] = Array(all.prefix(3))

    static func randomFeatured() -> [ComposerQuickPhrase] {
        Array(all.shuffled().prefix(3))
    }

    static let all: [ComposerQuickPhrase] = [
        ComposerQuickPhrase(
            title: "轻一点开场",
            content: "今天有点想找个人说说话，如果你也刚好在线，愿不愿意交换一句近况？",
            emotion: .heartbeat
        ),
        ComposerQuickPhrase(
            title: "认真表达",
            content: "不知道为什么，今天特别想找人聊聊心里的事，不需要给答案，只想被认真听见。",
            emotion: .confession
        ),
        ComposerQuickPhrase(
            title: "同城认识",
            content: "我在这座城市待了很久，却还是会在某些晚上想认识一个可以慢慢聊的人。",
            emotion: .weekend
        ),
        ComposerQuickPhrase(
            title: "想被接住",
            content: "最近有点累，想在这里留一张小纸条，如果你愿意听，我会慢慢说。",
            emotion: .healing
        ),
        ComposerQuickPhrase(
            title: "周末搭子",
            content: "周末想找个节奏舒服的人一起散散步、喝点东西，聊聊天也可以。",
            emotion: .weekend
        ),
        ComposerQuickPhrase(
            title: "不想冒犯",
            content: "先打个招呼呀，如果你也喜欢边界感清楚、回复真诚的聊天方式，也许我们可以认识一下。",
            emotion: .missing
        )
    ]
}
