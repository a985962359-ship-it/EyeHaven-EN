# Word Combat (EN)

Playable mini-game on the Stories shelf. English UI only. Ages ~3–7. Does **not** touch `RestSession`, timer, rest check-in, or lock logic.

## Where to open

Stories tab → **Word Combat** card at the top of the shelf list → pick a mode.

## Modes

### 1. Word Parts

Shared multi-round arena (5 HP each):

1. A picture-book word is split into **two or three** pieces.
2. The foe fires **one piece** toward you.
3. You tap the matching piece from three options at the bottom.
4. Correct: pieces fuse into the full word and **explode** — foe loses 1 HP.
5. Wrong: the attack piece hits you — you lose 1 HP.
6. First to empty the other’s bar wins.

### 2. Cat Quiz (Test)

One-shot quiz fight with a timed shell:

1. **Curious Cat** fires a **question shell** that slowly flies toward you (**about 10 seconds** to impact).
2. Three answer choices appear; you may tap **once**.
3. **Correct** before impact: the shell **bounces back** to the cat → **BOOM** → you win.
4. **Wrong** or **timeout**: the shell hits you → you lose.
5. Play again / Modes from the result card.

Countdown chip shows seconds left until impact.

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
| `EyeHaven/WordPartCombatGameView.swift` | Hub + Word Parts / Cat Quiz arena |
| `EyeHaven/TipsView.swift` | Stories-shelf entry card only |

## Free forever

This play card is free learning play. It is **not** a membership gate and does not change eye-care timer rules.
