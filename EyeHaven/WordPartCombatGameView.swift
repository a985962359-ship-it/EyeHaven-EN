import SwiftUI

/// Play hub + shared combat arena for Word Parts and Story Quiz.
/// Free learning play only — does not touch RestSession / timer / lock.

struct WordPartCombatHubView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Palette.mist, Palette.foam, Palette.sage.opacity(0.35)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 18) {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Label("Back", systemImage: "chevron.left")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(Palette.pine)
                    }
                    Spacer()
                }

                Image("Guangguang")
                    .resizable()
                    .scaledToFit()
                    .frame(height: HavenLayout.isPad ? 120 : 96)
                    .accessibilityLabel("Guangguang")

                Text("Word Combat")
                    .font(.largeTitle.weight(.heavy))
                    .foregroundStyle(Palette.dusk)

                Text("Words and facts from our picture books. Ages ~3–7.")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Palette.pine.opacity(0.75))
                    .multilineTextAlignment(.center)

                VStack(spacing: 12) {
                    ForEach(CombatGameMode.allCases) { mode in
                        NavigationLink {
                            WordPartCombatArenaView(mode: mode)
                        } label: {
                            modeCard(mode)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 8)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 24)
            .frame(maxWidth: HavenLayout.isPad ? 560 : .infinity)
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
    }

    private func modeCard(_ mode: CombatGameMode) -> some View {
        HStack(spacing: 14) {
            Image(systemName: mode.symbol)
                .font(.title2.weight(.bold))
                .foregroundStyle(Palette.moss)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Palette.mist))

            VStack(alignment: .leading, spacing: 4) {
                Text(mode.title)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Palette.dusk)
                Text(mode.blurb)
                    .font(.subheadline)
                    .foregroundStyle(Palette.pine.opacity(0.75))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(Palette.sage)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Palette.foam.opacity(0.96))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Palette.sage.opacity(0.3), lineWidth: 1)
                )
                .shadow(color: Palette.pine.opacity(0.08), radius: 8, y: 3)
        )
    }
}

// MARK: - Arena

@MainActor
private final class CombatArenaModel: ObservableObject {
    let mode: CombatGameMode
    let maxHP = 5

    @Published var playerHP: Int
    @Published var foeHP: Int
    @Published var phase: Phase = .idle
    @Published var statusLine: String = "Get ready!"
    @Published var sourceLine: String = ""
    @Published var attackLabel: String = ""
    @Published var choices: [String] = []
    @Published var correctChoice: String = ""
    @Published var mergeWord: String = ""
    @Published var showExplosion = false
    @Published var hitPlayer = false
    @Published var hitFoe = false
    @Published var roundFinished = false
    @Published var didWin: Bool?

    private var usedWordIDs = Set<String>()
    private var usedQuizIDs = Set<String>()
    private var currentWord: WordPartEntry?
    private var currentQuiz: QuizEntry?

    enum Phase {
        case idle
        case awaitingChoice
        case resolving
        case finished
    }

    init(mode: CombatGameMode) {
        self.mode = mode
        playerHP = 5
        foeHP = 5
    }

    func start() {
        playerHP = maxHP
        foeHP = maxHP
        usedWordIDs.removeAll()
        usedQuizIDs.removeAll()
        didWin = nil
        roundFinished = false
        nextRound()
    }

    func nextRound() {
        showExplosion = false
        hitPlayer = false
        hitFoe = false
        mergeWord = ""
        guard playerHP > 0, foeHP > 0 else {
            finishMatch()
            return
        }

        switch mode {
        case .wordParts:
            setupWordRound()
        case .quiz:
            setupQuizRound()
        }
    }

    private func setupWordRound() {
        let entry = WordPartCombatCatalog.randomWord(excluding: usedWordIDs)
        usedWordIDs.insert(entry.id)
        currentWord = entry
        currentQuiz = nil

        let attackIndex = entry.parts.indices.randomElement() ?? 0
        let attack = entry.parts[attackIndex]
        let answerPool = entry.parts.enumerated().compactMap { $0.offset == attackIndex ? nil : $0.element }
        let answer = answerPool.randomElement() ?? entry.parts.first ?? "?"

        var options = Set<String>([answer])
        let distractors = WordPartCombatCatalog.distractorParts.filter {
            $0 != answer && !entry.parts.contains($0)
        }.shuffled()
        for d in distractors where options.count < 3 {
            options.insert(d)
        }
        while options.count < 3 {
            options.insert("xx\(options.count)")
        }

        attackLabel = attack
        correctChoice = answer
        choices = Array(options).shuffled()
        mergeWord = entry.word
        sourceLine = "From: \(entry.storyTitle)"
        statusLine = "Incoming piece! Fire the matching piece."
        phase = .awaitingChoice
    }

    private func setupQuizRound() {
        let entry = WordPartCombatCatalog.randomQuiz(excluding: usedQuizIDs)
        usedQuizIDs.insert(entry.id)
        currentQuiz = entry
        currentWord = nil

        attackLabel = entry.question
        correctChoice = entry.answer
        choices = entry.shuffledChoices()
        mergeWord = entry.answer
        sourceLine = "From: \(entry.storyTitle)"
        statusLine = "Pet asks a story fact. Pick the answer!"
        phase = .awaitingChoice
    }

    func choose(_ choice: String) {
        guard phase == .awaitingChoice else { return }
        phase = .resolving
        let correct = choice == correctChoice

        if correct {
            statusLine = mode == .wordParts
                ? "Word fused — boom!"
                : "Right! Counter hit!"
            showExplosion = true
            hitFoe = true
            foeHP = max(0, foeHP - 1)
        } else {
            statusLine = mode == .wordParts
                ? "Miss — the piece hits you."
                : "Oops — the question hits you."
            hitPlayer = true
            playerHP = max(0, playerHP - 1)
        }

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 900_000_000)
            showExplosion = false
            hitPlayer = false
            hitFoe = false
            if playerHP == 0 || foeHP == 0 {
                finishMatch()
            } else {
                try? await Task.sleep(nanoseconds: 350_000_000)
                nextRound()
            }
        }
    }

    private func finishMatch() {
        phase = .finished
        roundFinished = true
        let win = foeHP == 0 && playerHP > 0
        didWin = win
        statusLine = win ? "You win! Soft high-five." : "Pet wins this round. Try again!"
    }
}

struct WordPartCombatArenaView: View {
    let mode: CombatGameMode
    @StateObject private var model: CombatArenaModel
    @Environment(\.dismiss) private var dismiss

    init(mode: CombatGameMode) {
        self.mode = mode
        _model = StateObject(wrappedValue: CombatArenaModel(mode: mode))
    }

    var body: some View {
        ZStack {
            arenaBackground
            VStack(spacing: 0) {
                topBar
                hpBars
                battleStage
                    .frame(maxHeight: .infinity)
                statusBlock
                choiceRow
                    .padding(.bottom, 16)
            }
            .padding(.horizontal, 16)

            if model.roundFinished {
                resultOverlay
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { model.start() }
    }

    private var arenaBackground: some View {
        LinearGradient(
            colors: [
                Color(red: 0.78, green: 0.90, blue: 0.86),
                Palette.foam,
                Color(red: 0.95, green: 0.88, blue: 0.72).opacity(0.55),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Label("Modes", systemImage: "chevron.left")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Palette.pine)
            }
            Spacer()
            Text(mode.title)
                .font(.headline.weight(.heavy))
                .foregroundStyle(Palette.dusk)
            Spacer()
            Color.clear.frame(width: 64, height: 1)
        }
        .padding(.top, 10)
        .padding(.bottom, 8)
    }

    private var hpBars: some View {
        VStack(spacing: 10) {
            hpRow(title: mode == .quiz ? "Pet" : "Foe", value: model.foeHP, tint: Color.orange.opacity(0.85))
            hpRow(title: "You", value: model.playerHP, tint: Palette.moss)
        }
        .padding(.bottom, 6)
    }

    private func hpRow(title: String, value: Int, tint: Color) -> some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(Palette.pine)
                .frame(width: 36, alignment: .leading)
            HStack(spacing: 5) {
                ForEach(0..<model.maxHP, id: \.self) { i in
                    Capsule()
                        .fill(i < value ? tint : Palette.sage.opacity(0.25))
                        .frame(height: 12)
                }
            }
        }
    }

    private var battleStage: some View {
        GeometryReader { geo in
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Palette.foam.opacity(0.55))
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .strokeBorder(Palette.sage.opacity(0.28), lineWidth: 1)
                    )

                VStack(spacing: 18) {
                    foeAvatar
                        .scaleEffect(model.hitFoe ? 0.86 : 1)
                        .animation(.spring(response: 0.28, dampingFraction: 0.55), value: model.hitFoe)

                    attackProjectile(width: geo.size.width)

                    playerAvatar
                        .scaleEffect(model.hitPlayer ? 0.86 : 1)
                        .animation(.spring(response: 0.28, dampingFraction: 0.55), value: model.hitPlayer)
                }
                .padding(18)

                if model.showExplosion {
                    explosionBurst
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .padding(.vertical, 8)
    }

    private var foeAvatar: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.orange.opacity(0.35), Palette.gold.opacity(0.2)],
                            center: .center,
                            startRadius: 4,
                            endRadius: 54
                        )
                    )
                    .frame(width: 92, height: 92)
                Image(systemName: mode == .quiz ? "hare.fill" : "burst.fill")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(mode == .quiz ? Color.orange : Palette.moss)
                    .accessibilityHidden(true)
            }
            .accessibilityLabel(mode == .quiz ? "Story Pet" : "Word Foe")
            Text(mode == .quiz ? "Story Pet" : "Word Foe")
                .font(.caption.weight(.bold))
                .foregroundStyle(Palette.pine.opacity(0.8))
        }
    }

    private var playerAvatar: some View {
        VStack(spacing: 6) {
            Image("Guangguang")
                .resizable()
                .scaledToFit()
                .frame(height: 78)
                .accessibilityLabel("You as Guangguang")
            Text("You")
                .font(.caption.weight(.bold))
                .foregroundStyle(Palette.pine.opacity(0.8))
        }
    }

    @ViewBuilder
    private func attackProjectile(width: CGFloat) -> some View {
        if model.phase == .awaitingChoice || model.phase == .resolving {
            Group {
                if mode == .wordParts {
                    Text(model.attackLabel)
                        .font(.title.weight(.heavy))
                        .foregroundStyle(Palette.dusk)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color.white.opacity(0.92))
                                .shadow(color: Palette.pine.opacity(0.15), radius: 8, y: 3)
                        )
                } else {
                    Text(model.attackLabel)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(Palette.dusk)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .frame(maxWidth: min(width - 40, 420))
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Color.white.opacity(0.94))
                                .shadow(color: Palette.pine.opacity(0.12), radius: 8, y: 3)
                        )
                }
            }
            .offset(y: model.hitPlayer ? 24 : (model.showExplosion ? -10 : 0))
            .animation(.easeInOut(duration: 0.35), value: model.hitPlayer)
            .animation(.easeInOut(duration: 0.35), value: model.showExplosion)
        }
    }

    private var explosionBurst: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                Capsule()
                    .fill(Palette.gold.opacity(0.85))
                    .frame(width: 10, height: 36)
                    .offset(y: -48)
                    .rotationEffect(.degrees(Double(i) * 45))
            }
            Circle()
                .fill(Color.white.opacity(0.9))
                .frame(width: 54, height: 54)
            if mode == .wordParts {
                Text(model.mergeWord)
                    .font(.title2.weight(.black))
                    .foregroundStyle(Palette.dusk)
            } else {
                Text("BOOM!")
                    .font(.title2.weight(.black))
                    .foregroundStyle(Palette.dusk)
            }
        }
        .allowsHitTesting(false)
    }

    private var statusBlock: some View {
        VStack(spacing: 4) {
            Text(model.statusLine)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.pine)
                .multilineTextAlignment(.center)
            Text(model.sourceLine)
                .font(.caption2.weight(.medium))
                .foregroundStyle(Palette.pine.opacity(0.55))
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
    }

    private var choiceRow: some View {
        HStack(spacing: 10) {
            ForEach(model.choices, id: \.self) { choice in
                Button {
                    model.choose(choice)
                } label: {
                    Text(choice)
                        .font(mode == .wordParts ? .title3.weight(.heavy) : .subheadline.weight(.bold))
                        .foregroundStyle(Palette.dusk)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, minHeight: mode == .wordParts ? 56 : 72)
                        .padding(.horizontal, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Color.white.opacity(0.95))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(Palette.moss.opacity(0.45), lineWidth: 2)
                                )
                        )
                }
                .buttonStyle(.plain)
                .disabled(model.phase != .awaitingChoice)
                .opacity(model.phase == .awaitingChoice ? 1 : 0.55)
            }
        }
    }

    private var resultOverlay: some View {
        ZStack {
            Color.black.opacity(0.28).ignoresSafeArea()
            VStack(spacing: 14) {
                Text(model.didWin == true ? "Victory!" : "Nice try!")
                    .font(.largeTitle.weight(.heavy))
                    .foregroundStyle(Palette.dusk)
                Text(model.statusLine)
                    .font(.body.weight(.medium))
                    .foregroundStyle(Palette.pine)
                    .multilineTextAlignment(.center)
                HStack(spacing: 12) {
                    Button("Play again") {
                        model.start()
                    }
                    .buttonStyle(CombatPrimaryButton())

                    Button("Modes") {
                        dismiss()
                    }
                    .buttonStyle(CombatSecondaryButton())
                }
            }
            .padding(24)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Palette.foam)
                    .shadow(color: .black.opacity(0.15), radius: 16, y: 6)
            )
            .padding(28)
        }
    }
}

private struct CombatPrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Capsule().fill(Palette.moss.opacity(configuration.isPressed ? 0.75 : 1)))
    }
}

private struct CombatSecondaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.bold))
            .foregroundStyle(Palette.pine)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                Capsule()
                    .strokeBorder(Palette.pine.opacity(0.35), lineWidth: 1.5)
                    .background(Capsule().fill(Color.white.opacity(configuration.isPressed ? 0.6 : 0.95)))
            )
    }
}

#Preview("Hub") {
    NavigationStack {
        WordPartCombatHubView()
    }
}
