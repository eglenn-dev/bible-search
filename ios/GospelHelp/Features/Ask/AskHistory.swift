import SwiftUI

/// Screens pushed in the Ask tab. All by value: mixed with links that push a
/// view directly, an answer opened from the list lands underneath it.
enum AskRoute: Hashable {
    case history
    case answer(PastAnswer)
}

/// The latest answers, above the examples until a question is asked.
struct RecentAnswers: View {
    @Environment(AskHistoryStore.self) private var history

    var body: some View {
        if !history.answers.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Previous answers") {
                    NavigationLink(value: AskRoute.history) {
                        HStack(spacing: 2) {
                            Text("See all")
                            Image(systemName: "chevron.right").font(.footnote.weight(.semibold))
                        }
                    }
                    .font(.subheadline)
                }
                VStack(spacing: 0) {
                    ForEach(Array(history.answers.prefix(3).enumerated()), id: \.element.id) { index, answer in
                        if index > 0 { Divider().padding(.leading, 16) }
                        NavigationLink(value: AskRoute.answer(answer)) {
                            HStack(spacing: 14) {
                                PastAnswerLabel(answer: answer)
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .card()
            }
            .padding(.top, 4)
        }
    }
}

private struct PastAnswerLabel: View {
    var answer: PastAnswer

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(answer.question)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .foregroundStyle(.primary)
            Text(answer.answeredAt.formatted(date: .abbreviated, time: .shortened))
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Every answer kept on this device. Swipe one to remove it.
struct AskHistoryView: View {
    @Environment(AskHistoryStore.self) private var history
    @Environment(AppRouter.self) private var router

    var body: some View {
        List {
            Section {
                ForEach(history.answers) { answer in
                    NavigationLink(value: AskRoute.answer(answer)) { PastAnswerLabel(answer: answer) }
                        .swipeActions {
                            Button("Remove", systemImage: "trash", role: .destructive) { remove(answer) }
                        }
                        .contextMenu {
                            Button("Remove", systemImage: "trash", role: .destructive) { remove(answer) }
                        }
                }
                .listRowBackground(Color.formRow)
            } footer: {
                if !history.answers.isEmpty {
                    Text("Your last \(AskHistoryStore.limit) answers are kept on this device. Swipe one to remove it, or clear them all in Settings.")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .frame(maxWidth: readingWidth)
        .frame(maxWidth: .infinity)
        .overlay {
            if history.answers.isEmpty {
                ContentUnavailableView(
                    "No previous answers", systemImage: "questionmark.bubble",
                    description: Text("Answers you get in Ask are kept here."))
            }
        }
        .background(Color.pageBackground)
        .navigationTitle("Previous answers")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func remove(_ answer: PastAnswer) {
        withAnimation { history.remove(answer) }
        router.notify("Answer removed") { history.restore([answer]) }
    }
}

/// One earlier answer, as it was given, with its sources.
struct PastAnswerView: View {
    var answer: PastAnswer
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(answer.question)
                        .font(.display(.title2))
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Asked \(answer.answeredAt.formatted(date: .abbreviated, time: .shortened))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 4)
                .padding(.top, 6)
                AnswerText(segments: answer.segments, citations: answer.citations) { _, passage in
                    router.open(passage)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .card()
                AnswerDisclaimer()
                AnswerSources(sources: answer.shareable.sources)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
            .frame(maxWidth: readingWidth)
            .frame(maxWidth: .infinity)
        }
        .background(Color.pageBackground)
        .navigationTitle("Previous answer")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                AnswerShareMenu(answer: answer.shareable)
            }
        }
    }
}
