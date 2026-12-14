import SwiftUI
import Observation

/// Silent distance check while a child is on comic panels during a working timer session.
/// Does not change RestSession / rest / lock. No full-screen gate; camera preview is unused.
@Observable
@MainActor
final class ComicDistanceWatch {
    /// Fired when a silent sample finds the face clearly closer than the threshold.
    var tooCloseEvent: Int = 0

    private let checker = DistanceChecker()
    private var intervalTimer: Timer?
    private var sampleDeadline: Task<Void, Never>?
    private var statusTask: Task<Void, Never>?
    private var thresholdCm = 40
    private var closeStreak = 0
    private var isSampling = false
    private var isWatching = false

    /// Production interval between silent samples.
    static let intervalSeconds: TimeInterval = 600
    /// How long each silent sample may run before giving up quietly.
    private static let sampleWindowSeconds: TimeInterval = 2.8
    /// Consecutive too-close readings required before reminding (avoids one-frame noise).
    private static let closeStreakNeeded = 4

    func startWatching(thresholdCm: Int) {
        self.thresholdCm = max(30, min(80, thresholdCm))
        guard !isWatching else {
            // Keep watching; refresh threshold only.
            return
        }
        isWatching = true
        scheduleNextSample(after: Self.intervalSeconds)
    }

    func stopWatching() {
        isWatching = false
        intervalTimer?.invalidate()
        intervalTimer = nil
        endSample(quietly: true)
    }

    private func scheduleNextSample(after seconds: TimeInterval) {
        intervalTimer?.invalidate()
        guard isWatching else { return }
        let timer = Timer(timeInterval: seconds, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.beginSample()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        intervalTimer = timer
    }

    private func beginSample() {
        guard isWatching, !isSampling else { return }
        isSampling = true
        closeStreak = 0
        checker.start(thresholdCm: thresholdCm)

        statusTask?.cancel()
        statusTask = Task { @MainActor [weak self] in
            guard let self else { return }
            while !Task.isCancelled, self.isSampling {
                self.evaluate(status: self.checker.status)
                try? await Task.sleep(nanoseconds: 80_000_000)
            }
        }

        sampleDeadline?.cancel()
        sampleDeadline = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(Self.sampleWindowSeconds * 1_000_000_000))
            self?.endSample(quietly: true)
        }
    }

    private func evaluate(status: DistanceStatus) {
        guard isSampling else { return }
        switch status {
        case .reading(let cm) where cm < thresholdCm:
            closeStreak += 1
            if closeStreak >= Self.closeStreakNeeded {
                tooCloseEvent += 1
                endSample(quietly: false)
            }
        case .ready:
            // Far enough — finish quietly.
            endSample(quietly: true)
        case .unavailable:
            // Camera denied / failed — stay quiet.
            endSample(quietly: true)
        case .reading, .noFace, .starting:
            closeStreak = 0
        }
    }

    private func endSample(quietly: Bool) {
        _ = quietly
        sampleDeadline?.cancel()
        sampleDeadline = nil
        statusTask?.cancel()
        statusTask = nil
        checker.stop()
        isSampling = false
        closeStreak = 0
        if isWatching {
            scheduleNextSample(after: Self.intervalSeconds)
        }
    }
}

/// Binds silent comic-page distance watching to a view. English UI only for the reminder.
struct ComicDistanceWatchModifier: ViewModifier {
    var enabled: Bool
    var thresholdCm: Int

    @State private var watch = ComicDistanceWatch()
    @State private var showBanner = false

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if showBanner {
                    tooCloseBanner
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .zIndex(50)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: showBanner)
            .onAppear { syncWatch() }
            .onChange(of: enabled) { _, _ in syncWatch() }
            .onChange(of: thresholdCm) { _, _ in syncWatch() }
            .onChange(of: watch.tooCloseEvent) { _, _ in
                showBanner = true
            }
            .onDisappear {
                watch.stopWatching()
            }
    }

    private func syncWatch() {
        if enabled {
            watch.startWatching(thresholdCm: thresholdCm)
        } else {
            watch.stopWatching()
            showBanner = false
        }
    }

    private var tooCloseBanner: some View {
        HStack(alignment: .center, spacing: 12) {
            Text("Sit a little farther from the screen.")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.pine)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button("OK") {
                showBanner = false
            }
            .font(.subheadline.weight(.bold))
            .foregroundStyle(Palette.moss)
            .buttonStyle(.plain)
            .accessibilityLabel("OK")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Palette.foam)
                .shadow(color: Palette.pine.opacity(0.12), radius: 8, y: 3)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Palette.gold.opacity(0.55), lineWidth: 1.5)
        )
    }
}

extension View {
    /// Silent 10-minute distance samples while comics are on screen during a working session.
    func comicDistanceWatch(enabled: Bool, thresholdCm: Int) -> some View {
        modifier(ComicDistanceWatchModifier(enabled: enabled, thresholdCm: thresholdCm))
    }
}
