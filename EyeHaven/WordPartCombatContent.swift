import Foundation

/// Words and quiz prompts drawn from existing EN picture-book / safety stories.
/// Not a standalone vocab drill list — every entry cites a catalog story id.

enum CombatGameMode: String, CaseIterable, Identifiable {
    case wordParts
    case quiz

    var id: String { rawValue }

    var title: String {
        switch self {
        case .wordParts: return "Word Parts"
        case .quiz: return "Cat Quiz (Test)"
        }
    }

    var blurb: String {
        switch self {
        case .wordParts:
            return "Catch a word piece. Fire the matching piece back."
        case .quiz:
            return "Curious Cat fires a question shell. Pick once in 10 seconds — bounce it back to win."
        }
    }

    var symbol: String {
        switch self {
        case .wordParts: return "textformat.abc"
        case .quiz: return "cat.fill"
        }
    }
}

struct WordPartEntry: Identifiable, Hashable {
    let id: String
    let word: String
    let parts: [String]
    let storyID: String
    let storyTitle: String

    init(word: String, parts: [String], storyID: String, storyTitle: String) {
        self.id = "\(storyID)-\(word)"
        self.word = word
        self.parts = parts
        self.storyID = storyID
        self.storyTitle = storyTitle
    }
}

struct QuizEntry: Identifiable, Hashable {
    let id: String
    let question: String
    let answer: String
    let distractors: [String]
    let storyID: String
    let storyTitle: String

    init(
        id: String,
        question: String,
        answer: String,
        distractors: [String],
        storyID: String,
        storyTitle: String
    ) {
        self.id = id
        self.question = question
        self.answer = answer
        self.distractors = distractors
        self.storyID = storyID
        self.storyTitle = storyTitle
    }

    /// Always three choices for ages ~3–7.
    func shuffledChoices(seed: UInt64 = UInt64.random(in: .min ... .max)) -> [String] {
        var pool = [answer] + Array(distractors.prefix(2))
        while pool.count < 3 {
            pool.append("?")
        }
        var rng = SeededGenerator(seed: seed)
        pool.shuffle(using: &rng)
        return Array(pool.prefix(3))
    }
}

enum WordPartCombatCatalog {
    /// Compound / syllable splits that appear in EN Why / animals / weather / safety books.
    static let words: [WordPartEntry] = [
        .init(word: "rainbow", parts: ["rain", "bow"], storyID: "E-W06", storyTitle: "Why Do Rainbows Appear?"),
        .init(word: "sunshine", parts: ["sun", "shine"], storyID: "E-S03", storyTitle: "Why Is the Sun So Bright?"),
        .init(word: "sunlight", parts: ["sun", "light"], storyID: "E-Y01", storyTitle: "Why Is Grass Green?"),
        .init(word: "airplane", parts: ["air", "plane"], storyID: "E-H07", storyTitle: "What Makes a Plane Fly?"),
        .init(word: "backpack", parts: ["back", "pack"], storyID: "E-A12", storyTitle: "Why Do Camels Have Humps?"),
        .init(word: "butterfly", parts: ["but", "ter", "fly"], storyID: "E-A14", storyTitle: "Why Do Butterflies Start as Caterpillars?"),
        .init(word: "firefly", parts: ["fire", "fly"], storyID: "E-A27", storyTitle: "Why Do Fireflies Glow?"),
        .init(word: "moonlight", parts: ["moon", "light"], storyID: "E-A13", storyTitle: "Why Do Owls Stay Up at Night?"),
        .init(word: "bedtime", parts: ["bed", "time"], storyID: "E-A23", storyTitle: "Why Do Bats Sleep Upside Down?"),
        .init(word: "spaceship", parts: ["space", "ship"], storyID: "E-S04", storyTitle: "Why Is There No Sound in Space?"),
        .init(word: "heartbeat", parts: ["heart", "beat"], storyID: "E-B04", storyTitle: "Why Does My Heart Beat?"),
        .init(word: "daylight", parts: ["day", "light"], storyID: "E-E12", storyTitle: "Why Do We Have Day and Night?"),
        .init(word: "nighttime", parts: ["night", "time"], storyID: "E-S09", storyTitle: "Why Does Earth Spin?"),
        .init(word: "popcorn", parts: ["pop", "corn"], storyID: "E-Y04", storyTitle: "Why Does Popcorn Pop?"),
        .init(word: "toothbrush", parts: ["tooth", "brush"], storyID: "E-B17", storyTitle: "Why Do We Need Saliva?"),
        .init(word: "playground", parts: ["play", "ground"], storyID: "E-Z16", storyTitle: "Stay Where a Grown-Up Can See"),
        .init(word: "bathroom", parts: ["bath", "room"], storyID: "E-B06", storyTitle: "Why Do We Wash Hands with Soap?"),
        .init(word: "sidewalk", parts: ["side", "walk"], storyID: "E-Y19", storyTitle: "Why Does Salt Melt Ice on Sidewalks?"),
        .init(word: "flashlight", parts: ["flash", "light"], storyID: "E-S19", storyTitle: "Why Do We Have Seasons?"),
        .init(word: "sunglasses", parts: ["sun", "glass", "es"], storyID: "E-H18", storyTitle: "Why Do Sunglasses Help?"),
        .init(word: "dinosaur", parts: ["di", "no", "saur"], storyID: "E-A08", storyTitle: "Why Did Dinosaurs Get So Big?"),
        .init(word: "volcano", parts: ["vol", "ca", "no"], storyID: "E-E02", storyTitle: "Why Do Volcanoes Erupt?"),
        .init(word: "elephant", parts: ["el", "e", "phant"], storyID: "E-A20", storyTitle: "Why Do Elephants Have Trunks?"),
        .init(word: "umbrella", parts: ["um", "brel", "la"], storyID: "E-H21", storyTitle: "Why Do Parachutes Slow Falls?"),
        .init(word: "kangaroo", parts: ["kan", "ga", "roo"], storyID: "E-A25", storyTitle: "Why Do Kangaroos Hop?"),
    ]

    /// Facts restated as kid questions; answers match story text (Why / body / space / safety).
    static let quizzes: [QuizEntry] = [
        .init(
            id: "q-E-A01-bones",
            question: "Why can birds fly more easily than us?",
            answer: "Hollow bones",
            distractors: ["Heavy iron bones", "No feathers at all"],
            storyID: "E-A01",
            storyTitle: "Why Can Birds Fly?"
        ),
        .init(
            id: "q-E-W01-blue",
            question: "Why does the daytime sky look blue?",
            answer: "Air scatters blue light",
            distractors: ["The ocean paints it", "Clouds are blue paint"],
            storyID: "E-W01",
            storyTitle: "Why Is the Sky Blue?"
        ),
        .init(
            id: "q-E-B01-sleep",
            question: "What does sleep help your body do?",
            answer: "Recover and grow",
            distractors: ["Skip every meal", "Stay awake longer"],
            storyID: "E-B01",
            storyTitle: "Why Do We Need Sleep?"
        ),
        .init(
            id: "q-E-S02-twinkle",
            question: "Why do stars seem to twinkle?",
            answer: "Moving air bends light",
            distractors: ["Stars flip a switch", "The Moon blinks them"],
            storyID: "E-S02",
            storyTitle: "Why Do Stars Twinkle?"
        ),
        .init(
            id: "q-E-H02-melt",
            question: "What makes ice melt into water?",
            answer: "Heat gives energy",
            distractors: ["Ice vanishes forever", "Cold freezes harder"],
            storyID: "E-H02",
            storyTitle: "Why Does Ice Melt?"
        ),
        .init(
            id: "q-E-Y02-salt",
            question: "How does the ocean get salty?",
            answer: "Rivers carry minerals",
            distractors: ["Fish add table salt", "Clouds rain salt cubes"],
            storyID: "E-Y02",
            storyTitle: "Why Is the Ocean Salty?"
        ),
        .init(
            id: "q-E-W04-thunder",
            question: "What comes first: lightning or thunder?",
            answer: "Lightning flashes first",
            distractors: ["Thunder always first", "They never happen"],
            storyID: "E-W04",
            storyTitle: "Why Does Thunder Follow Lightning?"
        ),
        .init(
            id: "q-E-A14-egg",
            question: "How does a butterfly’s life begin?",
            answer: "As a tiny egg",
            distractors: ["As a tiny bird", "As a finished wing"],
            storyID: "E-A14",
            storyTitle: "Why Do Butterflies Start as Caterpillars?"
        ),
        .init(
            id: "q-E-A02-purr",
            question: "When do cats often purr?",
            answer: "When they feel safe",
            distractors: ["Only when angry", "Only underwater"],
            storyID: "E-A02",
            storyTitle: "Why Do Cats Purr?"
        ),
        .init(
            id: "q-E-B03-blink",
            question: "What do blinks help your eyes do?",
            answer: "Spread tears like a wipe",
            distractors: ["Stop all looking", "Make eyes stay dry"],
            storyID: "E-B03",
            storyTitle: "Why Do We Blink?"
        ),
        .init(
            id: "q-E-H01-shadow",
            question: "Why does a shadow seem to follow you?",
            answer: "You block the light",
            distractors: ["Shadows have feet", "The Sun chases you"],
            storyID: "E-H01",
            storyTitle: "Why Do Shadows Follow Us?"
        ),
        .init(
            id: "q-E-S03-sun",
            question: "Is it safe to stare straight at the Sun?",
            answer: "No — it can hurt eyes",
            distractors: ["Yes, for one minute", "Only at noon"],
            storyID: "E-S03",
            storyTitle: "Why Is the Sun So Bright?"
        ),
        .init(
            id: "q-E-Z01-rest",
            question: "When screen eyes feel sore, what helps?",
            answer: "Look far and soft-blink",
            distractors: ["Stare harder up close", "Never leave the game"],
            storyID: "E-Z01",
            storyTitle: "Eyes Get Tired—Time to Rest"
        ),
        .init(
            id: "q-E-Z15-helmet",
            question: "When should a bike helmet go on?",
            answer: "Before the wheels roll",
            distractors: ["Only after a tip", "Never on short rides"],
            storyID: "E-Z15",
            storyTitle: "Bike Helmet On"
        ),
        .init(
            id: "q-E-Z02-far",
            question: "Why look far after near screen work?",
            answer: "Eye muscles change focus",
            distractors: ["Screens get jealous", "Far things disappear"],
            storyID: "E-Z02",
            storyTitle: "Look Far, Then Near"
        ),
        .init(
            id: "q-E-B06-soap",
            question: "Why wash hands with soap?",
            answer: "Soap lifts dirt away",
            distractors: ["Soap paints hands pink", "Water alone is magic"],
            storyID: "E-B06",
            storyTitle: "Why Do We Wash Hands with Soap?"
        ),
        .init(
            id: "q-E-A10-whale",
            question: "What comes out when a whale spouts?",
            answer: "Warm breath mist",
            distractors: ["Ocean ink clouds", "Tiny paper boats"],
            storyID: "E-A10",
            storyTitle: "Why Do Whales Spout Water?"
        ),
        .init(
            id: "q-E-Y01-green",
            question: "Why does grass look green?",
            answer: "Chlorophyll reflects green",
            distractors: ["Soil is green paint", "Rain dyes each blade"],
            storyID: "E-Y01",
            storyTitle: "Why Is Grass Green?"
        ),
        .init(
            id: "q-E-H03-bubble",
            question: "What is inside a floating soap bubble?",
            answer: "A pocket of air",
            distractors: ["Solid glass beads", "Frozen rain only"],
            storyID: "E-H03",
            storyTitle: "Why Do Soap Bubbles Float?"
        ),
        .init(
            id: "q-E-W06-rainbow",
            question: "When can a rainbow show up?",
            answer: "Sunlight through raindrops",
            distractors: ["Only at midnight", "Only underground"],
            storyID: "E-W06",
            storyTitle: "Why Do Rainbows Appear?"
        ),
    ]

    static func randomWord(excluding usedIDs: Set<String>) -> WordPartEntry {
        let pool = words.filter { !usedIDs.contains($0.id) }
        return (pool.isEmpty ? words : pool).randomElement() ?? words[0]
    }

    static func randomQuiz(excluding usedIDs: Set<String>) -> QuizEntry {
        let pool = quizzes.filter { !usedIDs.contains($0.id) }
        return (pool.isEmpty ? quizzes : pool).randomElement() ?? quizzes[0]
    }

    static var distractorParts: [String] {
        Array(Set(words.flatMap(\.parts))).sorted()
    }
}

/// Tiny deterministic RNG so quiz option order can be replayed if needed.
private struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed == 0 ? 0xA5A5_1234_C0FF_EE00 : seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
