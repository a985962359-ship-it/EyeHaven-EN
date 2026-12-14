# Word Combat (EN)

Playable mini-game on the Stories shelf. English UI only. Ages ~3–7. Does **not** touch `RestSession`, timer, rest check-in, or lock logic.

## Where to open

Stories tab → **Word Combat** card at the top of the shelf list → pick a mode.

## Modes (shared arena)

Both modes share the same battle layout: foe / pet at top, you (Guangguang) at bottom, HP bars, flying attack, three choices, merge/counter boom on a hit.

### 1. Word Parts

1. A picture-book word is split into **two or three** pieces.
2. The foe fires **one piece** toward you.
3. You tap the matching piece from three options at the bottom.
4. Correct: pieces fuse into the full word and **explode** — foe loses 1 HP.
5. Wrong: the attack piece hits you — you lose 1 HP.
6. First to empty the other’s bar wins (5 HP each).

### 2. Story Quiz

1. A cute **Story Pet** asks a fact from a Why / animals / body / space / safety book.
2. Three answer choices (one correct).
3. Correct: counter hit + boom — pet loses 1 HP.
4. Wrong: the question hit lands on you.
5. Same HP / boom framework as Word Parts.

## Word & question sources

**Not** a separate vocabulary list. Every word and quiz cites an existing catalog story id from `BedtimeContentCatalog.en.json` (and wording that also appears in those books / bubble lines).

Examples:

| Word / topic | Story id | Title |
|---|---|---|
| rainbow | E-W06 | Why Do Rainbows Appear? |
| butterfly | E-A14 | Why Do Butterflies Start as Caterpillars? |
| airplane | E-H07 | What Makes a Plane Fly? |
| heartbeat | E-B04 | Why Does My Heart Beat? |
| playground | E-Z16 | Stay Where a Grown-Up Can See |
| hollow bones (quiz) | E-A01 | Why Can Birds Fly? |
| sky blue (quiz) | E-W01 | Why Is the Sky Blue? |
| bike helmet (quiz) | E-Z15 | Bike Helmet On |

Curated tables live in `EyeHaven/WordPartCombatContent.swift`.

## Code map

| File | Role |
|---|---|
| `EyeHaven/WordPartCombatContent.swift` | Word splits + quiz prompts + story citations |
| `EyeHaven/WordPartCombatGameView.swift` | Hub + shared combat arena |
| `EyeHaven/TipsView.swift` | Stories-shelf entry card only |

## Free forever

This play card is free learning play. It is **not** a membership gate and does not change eye-care timer rules.
