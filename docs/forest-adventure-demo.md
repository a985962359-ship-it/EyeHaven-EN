# Forest Adventure Demo (EN)

Playable one-map demo on the Stories shelf. English UI. Ages ~3–7. Does **not** touch `RestSession`.

## Open

Stories → **Forest Adventure**

## Loop

1. Tap map to walk.
2. Walk near a slime → tap to defeat → **gear appears on the boy**.
3. Walk near Guangguang → answer a picture-book fact → learn **Meteor Shower**.
4. With gear + skill, walk to the cave dragon → tap → meteor finish → victory.

## Art (owner-approved)

Bundled in `EyeHaven/ForestAdventureArt/` from Project store `media/arpg-demo/` finals:

| File | Role |
|---|---|
| forest-map.png | Map v5 |
| boy.png / boy-geared.png | Hero / equipped |
| npc-guangguang.png | Mentor NPC |
| mob-slime.png | Small mob |
| boss-dragon.png | Flame-blue dragon boss |
| skill-meteor.png | Meteor Shower VFX |

## Code

`EyeHaven/ForestAdventureDemoView.swift` — quiz prompts reuse `WordPartCombatCatalog.quizzes`.
