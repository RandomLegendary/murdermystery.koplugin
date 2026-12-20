# Murder Mystery for KOReader

An endless supply of illustrated murder cases, made on the device. Works fully offline.

Search the scene, read the papers, question the suspects, and name the killer, the
missing fact (weapon or place) and the motive.

| | | |
|---|---|---|
| ![Scene](screenshots/scene.png) | ![Interview](screenshots/interview.png) | ![Notes](screenshots/notes.png) |

## Features
- Every case is generated and has exactly one solution, which can be reached by reasoning.
- Places, people, papers, interviews and pictures are composed on the device. What you have
  seen is remembered, so texts are not reused until a whole rule has run out.
- Four difficulty levels and three-step hints.
- Black & white and color pictures, three text sizes, portrait and landscape.
- Progress is saved automatically.

The cases are in English only.

## Installation
1. Download this repository and make sure the folder is named `murdermystery.koplugin`.
2. Copy it to the `plugins` folder of KOReader (Kobo: `.adds/koreader/plugins/`,
   Kindle and Android: `koreader/plugins/`).
3. Restart KOReader and open Tools > More tools > Murder Mystery.

"Murder Mystery" can also be bound to a gesture.

## How to play
- Each suspect was in a different place with a different weapon.
- Papers are always true. Innocent suspects tell the truth. The killer's statement is false.
- The doctor's report says how to recognize the killer.

| Level | Suspects | Hints | Accusations |
|---|---|---|---|
| Easy | 3 | unlimited | unlimited |
| Medium | 4 | 6 | 3 |
| Hard | 5 | 3 | 2 |
| Expert | 5 | none | 1 |

## Compatibility
- **Required:** a touch screen. On devices without one, the plugin only shows a message.
- **Not required:** network, color screen, physical buttons (page-turn buttons work if present).
- **Layout:** checked with KOReader's own widgets in a simulated framebuffer, at 25 screen
  sizes from 320x480 to 2160x2880.
- **Tested on real devices:** Kobo Libra Colour with KOReader 2026.07.1. If you use
  another device, please report how it works, with your KOReader version, in an issue.

## Files
- `engine.lua` generates and solves the puzzles
- `story.lua`, `grammar.lua`, `data.lua`, `lines.lua` write the case
- `art.lua`, `scene.lua` draw the pictures; there are no image files in the game
- `notes.lua`, `caseview.lua`, `main.lua` are the game itself

Settings are stored in `settings/murdermystery.lua`, and what has been seen in
`settings/murdermystery_used.lua`. Delete the second file to start afresh.

## Credits and license
Written with the help of Claude (Anthropic). Licensed under the AGPL-3.0, like KOReader; see [LICENSE](LICENSE).
