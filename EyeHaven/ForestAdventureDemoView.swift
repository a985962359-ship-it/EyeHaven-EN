import SwiftUI
import UIKit

/// One-map forest adventure demo for EyeHaven EN.
/// Free learning play — does not touch RestSession / timer / lock.

struct ForestAdventureDemoView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var model = ForestAdventureModel()

    var body: some View {
        ZStack {
            Color.black.opacity(0.08).ignoresSafeArea()
            VStack(spacing: 0) {
                topBar
                mapStage
                    .frame(maxHeight: .infinity)
                statusBar
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
            }

            if model.showQuiz {
                quizOverlay
            }
            if model.showMeteorFlash {
                meteorFlash
            }
            if model.phase == .won || model.phase == .lost {
                resultOverlay
            }
        }
        .background(Palette.mist.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { model.reset() }
    }

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Label("Back", systemImage: "chevron.left")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Palette.pine)
            }
            Spacer()
            Text("Forest Adventure")
                .font(.headline.weight(.heavy))
                .foregroundStyle(Palette.dusk)
            Spacer()
            Color.clear.frame(width: 64, height: 1)
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 6)
    }

    private var mapStage: some View {
        GeometryReader { geo in
            let size = geo.size
            ZStack {
                artImage("forest-map")
                    .resizable()
                    .scaledToFill()
                    .frame(width: size.width, height: size.height)
                    .clipped()
                    .onTapGesture { location in
                        model.movePlayer(to: CGPoint(
                            x: location.x / size.width,
                            y: location.y / size.height
                        ))
                    }

                ForEach(model.slimes) { slime in
                    if !slime.defeated {
                        spriteButton(
                            name: "mob-slime",
                            at: slime.pos,
                            size: size,
                            side: HavenLayout.isPad ? 78 : 64
                        ) {
                            model.attackSlime(id: slime.id)
                        }
                    }
                }

                spriteButton(
                    name: "npc-guangguang",
                    at: model.npcPos,
                    size: size,
                    side: HavenLayout.isPad ? 86 : 70
                ) {
                    model.talkToNPC()
                }

                if model.bossUnlocked {
                    spriteButton(
                        name: "boss-dragon",
                        at: model.bossPos,
                        size: size,
                        side: HavenLayout.isPad ? 110 : 92
                    ) {
                        model.fightBoss()
                    }
                } else {
                    // Soft lock marker on cave area
                    Circle()
                        .fill(Color.purple.opacity(0.35))
                        .frame(width: 22, height: 22)
                        .position(
                            x: model.bossPos.x * size.width,
                            y: model.bossPos.y * size.height
                        )
                        .allowsHitTesting(false)
                }

                artImage(model.hasGear ? "boy-geared" : "boy")
                    .resizable()
                    .scaledToFit()
                    .frame(width: HavenLayout.isPad ? 78 : 64, height: HavenLayout.isPad ? 78 : 64)
                    .position(
                        x: model.playerPos.x * size.width,
                        y: model.playerPos.y * size.height
                    )
                    .animation(.easeInOut(duration: 0.35), value: model.playerPos)
                    .allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Palette.sage.opacity(0.35), lineWidth: 1)
            )
            .padding(.horizontal, 12)
        }
    }

    private func spriteButton(
        name: String,
        at pos: CGPoint,
        size: CGSize,
        side: CGFloat,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            artImage(name)
                .resizable()
                .scaledToFit()
                .frame(width: side, height: side)
        }
        .buttonStyle(.plain)
        .position(x: pos.x * size.width, y: pos.y * size.height)
    }

    private var statusBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(model.statusLine)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.pine)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                chip(model.hasGear ? "Gear on" : "No gear", on: model.hasGear)
                chip(model.hasMeteor ? "Meteor ready" : "No skill", on: model.hasMeteor)
                chip("Slimes \(model.slimes.filter(\.defeated).count)/\(model.slimes.count)", on: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Palette.foam.opacity(0.95))
        )
    }

    private func chip(_ text: String, on: Bool) -> some View {
        Text(text)
            .font(.caption2.weight(.bold))
            .foregroundStyle(on ? Palette.foam : Palette.pine.opacity(0.7))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(on ? Palette.moss : Palette.sage.opacity(0.25)))
    }

    private var quizOverlay: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            VStack(spacing: 14) {
                Text("Guangguang asks")
                    .font(.title3.weight(.heavy))
                    .foregroundStyle(Palette.dusk)
                Text(model.quizQuestion)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Palette.pine)
                    .multilineTextAlignment(.center)
                ForEach(model.quizChoices, id: \.self) { choice in
                    Button {
                        model.answerQuiz(choice)
                    } label: {
                        Text(choice)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Palette.dusk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color.white)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .strokeBorder(Palette.moss.opacity(0.45), lineWidth: 2)
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                }
                Button("Not now") {
                    model.showQuiz = false
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Palette.pine.opacity(0.7))
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Palette.foam)
            )
            .padding(24)
        }
    }

    private var meteorFlash: some View {
        artImage("skill-meteor")
            .resizable()
            .scaledToFit()
            .padding(40)
            .background(Color.black.opacity(0.45).ignoresSafeArea())
            .transition(.opacity)
            .allowsHitTesting(false)
    }

    private var resultOverlay: some View {
        ZStack {
            Color.black.opacity(0.3).ignoresSafeArea()
            VStack(spacing: 14) {
                Text(model.phase == .won ? "Victory!" : "Try again")
                    .font(.largeTitle.weight(.heavy))
                    .foregroundStyle(Palette.dusk)
                Text(model.statusLine)
                    .font(.body.weight(.medium))
                    .foregroundStyle(Palette.pine)
                    .multilineTextAlignment(.center)
                HStack(spacing: 12) {
                    Button("Play again") { model.reset() }
                        .buttonStyle(ForestPrimaryButton())
                    Button("Back") { dismiss() }
                        .buttonStyle(ForestSecondaryButton())
                }
            }
            .padding(24)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Palette.foam)
            )
            .padding(28)
        }
    }

    private func artImage(_ name: String) -> Image {
        if let ui = ForestAdventureArt.uiImage(named: name) {
            return Image(uiImage: ui)
        }
        return Image(systemName: "photo")
    }
}

// MARK: - Art loader

enum ForestAdventureArt {
    static func uiImage(named name: String) -> UIImage? {
        if let url = Bundle.main.url(
            forResource: name,
            withExtension: "png",
            subdirectory: "ForestAdventureArt"
        ),
           let data = try? Data(contentsOf: url),
           let img = UIImage(data: data)
        {
            return img
        }
        // Fallback: flat bundle path
        if let url = Bundle.main.url(forResource: name, withExtension: "png"),
           let data = try? Data(contentsOf: url),
           let img = UIImage(data: data)
        {
            return img
        }
        return nil
    }
}

// MARK: - Model

private struct ForestSlime: Identifiable {
    let id: Int
    var pos: CGPoint
    var defeated: Bool
}

@MainActor
private final class ForestAdventureModel: ObservableObject {
    enum Phase {
        case playing
        case won
        case lost
    }

    @Published var playerPos = CGPoint(x: 0.50, y: 0.86)
    @Published var slimes: [ForestSlime] = []
    @Published var hasGear = false
    @Published var hasMeteor = false
    @Published var statusLine = "Tap the map to walk. Tap a slime to fight."
    @Published var showQuiz = false
    @Published var quizQuestion = ""
    @Published var quizChoices: [String] = []
    @Published var quizAnswer = ""
    @Published var showMeteorFlash = false
    @Published var phase: Phase = .playing

    let npcPos = CGPoint(x: 0.22, y: 0.42)
    let bossPos = CGPoint(x: 0.50, y: 0.16)
    private let reach: CGFloat = 0.14

    var bossUnlocked: Bool { hasGear && hasMeteor }

    func reset() {
        playerPos = CGPoint(x: 0.50, y: 0.86)
        slimes = [
            ForestSlime(id: 0, pos: CGPoint(x: 0.28, y: 0.62), defeated: false),
            ForestSlime(id: 1, pos: CGPoint(x: 0.72, y: 0.58), defeated: false),
            ForestSlime(id: 2, pos: CGPoint(x: 0.55, y: 0.38), defeated: false),
        ]
        hasGear = false
        hasMeteor = false
        showQuiz = false
        showMeteorFlash = false
        phase = .playing
        statusLine = "Tap the map to walk. Tap a slime to fight."
    }

    func movePlayer(to point: CGPoint) {
        guard phase == .playing, !showQuiz else { return }
        playerPos = CGPoint(
            x: min(0.92, max(0.08, point.x)),
            y: min(0.92, max(0.10, point.y))
        )
        statusLine = "Walking…"
    }

    func attackSlime(id: Int) {
        guard phase == .playing, !showQuiz else { return }
        guard let idx = slimes.firstIndex(where: { $0.id == id && !$0.defeated }) else { return }
        guard near(slimes[idx].pos) else {
            statusLine = "Walk closer, then tap the slime."
            return
        }
        slimes[idx].defeated = true
        if !hasGear {
            hasGear = true
            statusLine = "Slime down! Gear equipped — look at your cape and sword."
        } else {
            statusLine = "Another slime down."
        }
        if slimes.allSatisfy(\.defeated), !hasMeteor {
            statusLine = "Talk to Guangguang for a skill."
        }
    }

    func talkToNPC() {
        guard phase == .playing else { return }
        guard near(npcPos) else {
            statusLine = "Walk closer to Guangguang."
            return
        }
        if hasMeteor {
            statusLine = hasGear
                ? "You know Meteor Shower. Challenge the dragon in the cave!"
                : "You have the skill — still need gear from a slime."
            return
        }
        let quiz = WordPartCombatCatalog.randomQuiz(excluding: [])
        quizQuestion = quiz.question
        quizAnswer = quiz.answer
        quizChoices = quiz.shuffledChoices()
        showQuiz = true
        statusLine = "Answer to learn Meteor Shower."
    }

    func answerQuiz(_ choice: String) {
        showQuiz = false
        if choice == quizAnswer {
            hasMeteor = true
            statusLine = "Correct! Guangguang teaches Meteor Shower."
            if hasGear {
                statusLine = "Ready! Gear + Meteor — tap the dragon in the cave."
            }
        } else {
            statusLine = "Not quite. Talk to Guangguang again."
        }
    }

    func fightBoss() {
        guard phase == .playing, !showQuiz else { return }
        guard bossUnlocked else {
            statusLine = "Need gear and Meteor Shower first."
            return
        }
        guard near(bossPos) else {
            statusLine = "Walk up to the cave dragon."
            return
        }
        showMeteorFlash = true
        statusLine = "Meteor Shower!"
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_100_000_000)
            showMeteorFlash = false
            phase = .won
            statusLine = "The flame-blue dragon yields. Soft high-five!"
        }
    }

    private func near(_ target: CGPoint) -> Bool {
        let dx = playerPos.x - target.x
        let dy = playerPos.y - target.y
        return sqrt(dx * dx + dy * dy) <= reach
    }
}

private struct ForestPrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Capsule().fill(Palette.moss.opacity(configuration.isPressed ? 0.75 : 1)))
    }
}

private struct ForestSecondaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.bold))
            .foregroundStyle(Palette.pine)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                Capsule()
                    .strokeBorder(Palette.pine.opacity(0.35), lineWidth: 1.5)
                    .background(Capsule().fill(Color.white.opacity(0.95)))
            )
    }
}

#Preview {
    NavigationStack {
        ForestAdventureDemoView()
    }
}
