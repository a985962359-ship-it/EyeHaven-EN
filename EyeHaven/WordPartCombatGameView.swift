import SwiftUI

/// Play hub + shared combat arena for Word Parts and Cat Quiz (test).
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
    let maxHP: Int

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
    /// 0 = at cat/foe, 1 = at player. Quiz shell travels 0→1 over 10s; correct answer bounces 1→0.
    @Published var shellProgress: CGFloat = 0
    @Published var secondsLeft: Int = 10

    private var usedWordIDs = Set<String>()
    private var usedQuizIDs = Set<String>()
    private var currentWord: WordPartEntry?
    private var currentQuiz: QuizEntry?
    private var shellTask: Task<Void, Never>?
    private var resolveTask: Task<Void, Never>?

    static let quizTravelSeconds: TimeInterval = 10
    static let quizBounceSeconds: TimeInterval = 0.85

    enum Phase {
        case idle
        case awaitingChoice
        case resolving
        case finished
    }

    init(mode: CombatGameMode) {
        self.mode = mode
        let hp = mode == .quiz ? 1 : 5
        maxHP = hp
        playerHP = hp
        foeHP = hp
    }

    func start() {
        cancelTimers()
        playerHP = maxHP
        foeHP = maxHP
        usedWordIDs.removeAll()
        usedQuizIDs.removeAll()
        didWin = nil
        roundFinished = false
        showExplosion = false
        hitPlayer = false
        hitFoe = false
        shellProgress = 0
        secondsLeft = Int(Self.quizTravelSeconds)
        nextRound()
    }

    func stop() {
        cancelTimers()
        phase = .idle
    }

    func nextRound() {
        cancelTimers()
        showExplosion = false
        hitPlayer = false
        hitFoe = false
        mergeWord = ""
        shellProgress = 0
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
        statusLine = "Curious Cat asks — pick once before the shell lands!"
        secondsLeft = Int(Self.quizTravelSeconds)
        shellProgress = 0
        phase = .awaitingChoice
        startShellTravel()
    }

    private func startShellTravel() {
        shellTask?.cancel()
        let total = Self.quizTravelSeconds
        shellTask = Task { @MainActor [weak self] in
            guard let self else { return }
            let started = Date()
            while !Task.isCancelled {
                let elapsed = Date().timeIntervalSince(started)
                let t = min(1, elapsed / total)
                self.shellProgress = CGFloat(t)
                self.secondsLeft = max(0, Int(ceil(total - elapsed)))
                if t >= 1 {
                    if self.phase == .awaitingChoice {
                        self.resolveTimeoutHit()
                    }
                    return
                }
                try? await Task.sleep(nanoseconds: 50_000_000)
            }
        }
    }

    func choose(_ choice: String) {
        guard phase == .awaitingChoice else { return }
        phase = .resolving
        shellTask?.cancel()
        shellTask = nil

        let correct = choice == correctChoice

        if mode == .quiz {
            if correct {
                statusLine = "Right! The answer bounces the shell back!"
                bounceShellThenBoom()
            } else {
                statusLine = "The question hit you."
                hitPlayer = true
                playerHP = 0
                resolveTask?.cancel()
                resolveTask = Task { @MainActor [weak self] in
                    try? await Task.sleep(nanoseconds: 700_000_000)
                    self?.finishMatch()
                }
            }
            return
        }

        // Word Parts — multi-round HP
        if correct {
            statusLine = "Word fused — boom!"
            showExplosion = true
            hitFoe = true
            foeHP = max(0, foeHP - 1)
        } else {
            statusLine = "Miss — the piece hits you."
            hitPlayer = true
            playerHP = max(0, playerHP - 1)
        }

        resolveTask?.cancel()
        resolveTask = Task { @MainActor [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: 900_000_000)
            self.showExplosion = false
            self.hitPlayer = false
            self.hitFoe = false
            if self.playerHP == 0 || self.foeHP == 0 {
                self.finishMatch()
            } else {
                try? await Task.sleep(nanoseconds: 350_000_000)
                self.nextRound()
            }
        }
    }

    private func bounceShellThenBoom() {
        resolveTask?.cancel()
        let from = shellProgress
        resolveTask = Task { @MainActor [weak self] in
            guard let self else { return }
            let bounce = Self.quizBounceSeconds
            let started = Date()
            while !Task.isCancelled {
                let elapsed = Date().timeIntervalSince(started)
                let t = min(1, elapsed / bounce)
                // Ease back toward the cat (progress → 0).
                self.shellProgress = from * CGFloat(1 - t)
                if t >= 1 { break }
                try? await Task.sleep(nanoseconds: 30_000_000)
            }
            self.shellProgress = 0
            self.showExplosion = true
            self.hitFoe = true
            self.foeHP = 0
            self.statusLine = "Boom! You win!"
            try? await Task.sleep(nanoseconds: 900_000_000)
            self.finishMatch()
        }
    }

    private func resolveTimeoutHit() {
        phase = .resolving
        shellProgress = 1
        secondsLeft = 0
        statusLine = "Too slow — the question hit you."
        hitPlayer = true
        playerHP = 0
        resolveTask?.cancel()
        resolveTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 700_000_000)
            self?.finishMatch()
        }
    }

    private func finishMatch() {
        cancelTimers()
        phase = .finished
        roundFinished = true
        let win = foeHP == 0 && playerHP > 0
        didWin = win
        if mode == .quiz {
            statusLine = win ? "You win! Soft high-five." : "Curious Cat wins this round. Try again!"
        } else {
            statusLine = win ? "You win! Soft high-five." : "Foe wins this round. Try again!"
        }
    }

    private func cancelTimers() {
        shellTask?.cancel()
        shellTask = nil
        resolveTask?.cancel()
        resolveTask = nil
    }

    deinit {
        shellTask?.cancel()
        resolveTask?.cancel()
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
                if mode == .wordParts {
                    hpBars
                } else {
                    quizTimerChip
                }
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
        .onDisappear { model.stop() }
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
            hpRow(title: "Foe", value: model.foeHP, tint: Color.orange.opacity(0.85))
            hpRow(title: "You", value: model.playerHP, tint: Palette.moss)
        }
        .padding(.bottom, 6)
    }

    private var quizTimerChip: some View {
        HStack(spacing: 8) {
            Image(systemName: "timer")
                .font(.caption.weight(.bold))
            Text(model.phase == .awaitingChoice ? "\(model.secondsLeft)s" : "—")
                .font(.subheadline.weight(.heavy))
                .monospacedDigit()
            Text("until impact")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Palette.pine.opacity(0.7))
        }
        .foregroundStyle(Palette.pine)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Capsule().fill(Color.white.opacity(0.88)))
        .padding(.bottom, 8)
        .accessibilityLabel("\(model.secondsLeft) seconds until impact")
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

                if mode == .quiz {
                    quizBattleLayout(size: geo.size)
                } else {
                    wordBattleLayout(width: geo.size.width)
                }

                if model.showExplosion {
                    explosionBurst
                        .position(x: geo.size.width / 2, y: mode == .quiz ? 78 : geo.size.height * 0.42)
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .padding(.vertical, 8)
    }

    private func wordBattleLayout(width: CGFloat) -> some View {
        VStack(spacing: 18) {
            foeAvatar
                .scaleEffect(model.hitFoe ? 0.86 : 1)
                .animation(.spring(response: 0.28, dampingFraction: 0.55), value: model.hitFoe)

            wordPartProjectile(width: width)

            playerAvatar
                .scaleEffect(model.hitPlayer ? 0.86 : 1)
                .animation(.spring(response: 0.28, dampingFraction: 0.55), value: model.hitPlayer)
        }
        .padding(18)
    }

    private func quizBattleLayout(size: CGSize) -> some View {
        let topY: CGFloat = 78
        let bottomY = size.height - 78
        let shellY = topY + (bottomY - topY) * model.shellProgress

        return ZStack {
            foeAvatar
                .scaleEffect(model.hitFoe ? 0.86 : 1)
                .animation(.spring(response: 0.28, dampingFraction: 0.55), value: model.hitFoe)
                .position(x: size.width / 2, y: topY)

            playerAvatar
                .scaleEffect(model.hitPlayer ? 0.86 : 1)
                .animation(.spring(response: 0.28, dampingFraction: 0.55), value: model.hitPlayer)
                .position(x: size.width / 2, y: bottomY)

            if model.phase == .awaitingChoice || model.phase == .resolving {
                quizShell(width: size.width)
                    .position(x: size.width / 2, y: shellY)
                    .animation(nil, value: model.shellProgress)
            }
        }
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
                Image(systemName: mode == .quiz ? "cat.fill" : "burst.fill")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(mode == .quiz ? Color.orange : Palette.moss)
                    .accessibilityHidden(true)
            }
            .accessibilityLabel(mode == .quiz ? "Curious Cat" : "Word Foe")
            Text(mode == .quiz ? "Curious Cat" : "Word Foe")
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
    private func wordPartProjectile(width: CGFloat) -> some View {
        if model.phase == .awaitingChoice || model.phase == .resolving {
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
                .offset(y: model.hitPlayer ? 24 : (model.showExplosion ? -10 : 0))
                .animation(.easeInOut(duration: 0.35), value: model.hitPlayer)
                .animation(.easeInOut(duration: 0.35), value: model.showExplosion)
        }
    }

    private func quizShell(width: CGFloat) -> some View {
        Text(model.attackLabel)
            .font(.headline.weight(.semibold))
            .foregroundStyle(Palette.dusk)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: min(width - 48, 420))
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white.opacity(0.96))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(Color.orange.opacity(0.45), lineWidth: 2)
                    )
                    .shadow(color: Palette.pine.opacity(0.14), radius: 8, y: 3)
            )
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
