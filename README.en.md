# Mundo Momoi

An in-progress action defense game for Godot 4, written in GDScript. You defend a fixed
sacred tree in the middle of a small arena: you aim the tree's attack with the cursor or a
finger, the guardians around it fight on their own, and you switch between them to answer
whatever the wave is doing.

**Status: pre-alpha prototype.** The game is playable end to end (hub, defense, result and
progression) but balance, art and content are provisional. An earlier cut is published as an
alpha on [itch.io](https://jjmilano.itch.io/mundo-momoi); this repository is ahead of it.

This is a personal project, not a commercial release. It is also where I test how I work:
written specs, measurable acceptance criteria, and AI coding agents held to a test suite.

<!-- TODO: José, export a current screenshot to docs/media/screenshot-combat.png (1440x900), then
     uncomment the line below.
![Combat: aiming the tree's focus circle while guardians hold their posts](docs/media/screenshot-combat.png)
-->

## Who works on it

| Who | Does |
| --- | --- |
| **José Milano** | Design direction, systems design, enemy and encounter rules, written specs, coordination, review of every change |
| **Carlos** | Creative lead: art, identity and lore; co-designer of combat |
| Implementation | Produced with AI coding agents that I direct and review. The gate is the repository's test suite, not the agent's opinion |

Design decisions, open questions and the evidence behind them live in [`docs/`](docs), in
Spanish. The Game Design Document in this folder is the English summary.

## Current systems

Everything below exists in the repository and is covered by tests or documented evidence.

- **Active defense combat.** The tree's attack is aimed manually (touch, drag or cursor) with
  automatic cadence. Damage, range and radius are data, not constants.
- **Three guardians**, each with two abilities, two alternative talents and a distinct role:
  Vigía (concentrated damage, long range), Tejedor (area and control), Paladín (front-line
  protection and recovery). Guardians attack automatically; selecting one changes which
  abilities you can cast.
- **Tree emergency.** A radial push and stun with a charge limit and cooldown, usable with a
  button or `R`.
- **Four enemy roles, an elite variant and a boss**: swarm pressure, fast runner, telegraphed and
  interruptible heavy hitter, visible healer; an elite version of the heavy hitter; and a final boss
  with two phases and announced attacks. Attack wind-ups are readable and interruptible on purpose.
- **In-run progression.** Shared XP, level-ups to level 12 that pause combat and offer three
  choices, 13 upgrade cards, 3 evolutions unlocked by specific combinations, and an optional
  crit chance.
- **Chapters and difficulty.** Three 60-second chapters with per-chapter scaling, role budgets
  and elite chance; difficulties Calma, Marcha and Asedio.
- **Equipment and loot.** Weapons and bonds with rarities, item levels 1-12, deterministic loot
  tables, and a "safe scrap" sale flow that previews the exact pieces and refuses the batch if any
  piece is equipped, favourited, protected or above uncommon rarity.
- **Gems and forge.** Three gem families with three ranks, fusion, upgrades to level +3, and
  reforge options.
- **Affinities.** Three families (Senda, Raíz, Amparo) with thresholds at 2, 4 and 6 pieces; the
  6-piece threshold changes how the attack behaves, not just its numbers.
- **Refuge hub.** Prepare squad, equipment, forge, permanent tree upgrades (three branches),
  market with rotating offers, codex, and settings.
- **Local persistence** with versioned saves, migration and export/import on desktop. No accounts,
  no server, no telemetry.
- **Spanish and English UI and content**, switchable in settings and persisted per profile.
- **Accessibility and layout work**: reduced motion, high-contrast threat cues, 320 px portrait
  through 1440 px desktop layouts, keyboard navigation.
- **An experimental combat profile** (`combat_29`) behind a settings switch, where the tree's
  circle is the only source of damage. It is an experiment, not the default game.

## Screenshots

<!-- TODO: José, take these four from a current build, save them under docs/media/ with these
     names, then uncomment the table. The files in docs/media/ today are iteration captures from
     earlier builds, so using them would show a UI the README no longer describes.

| | |
| --- | --- |
| ![Refuge hub](docs/media/screenshot-refuge.png) | ![Equipment and affinities](docs/media/screenshot-equipment.png) |
| Refuge: squad, destination and Defender | Equipment, affinities and item comparison |
| ![Result screen](docs/media/screenshot-result.png) | ![Mobile layout](docs/media/screenshot-mobile.png) |
| Result: what hit the tree and what changed | 393x844 portrait layout |
-->

## Run it

Requires [Godot 4.5 or newer](https://godotengine.org/download); the project is developed
against 4.7.2 with the GL Compatibility renderer.

Clone the repository, then open `project.godot` with Godot and press F5:

```bash
git clone <your-fork-url>
cd mundo-momoi
godot --path . --editor
```

On Windows you can also double-click `Jugar.cmd`, which looks for a portable Godot build and
opens the project.

Tests run headless. A single contract suite:

```bash
godot --headless --path . --script res://tests/iteration_29_combat.gd
```

The full battery, including the pressure probe and the release checks, is a PowerShell script:

```powershell
pwsh -NoProfile -File tools/verify_all.ps1
```

Last recorded run: 46 suites, 2,222 checks, all passing, plus 3 native windowed suites
(see [`docs/ESTADO_29.md`](docs/ESTADO_29.md)).

## Repository layout

```
scripts/     battle simulation, view, HUD, refuge, persistence, localization
data/        content as JSON: units, enemies, waves, items, gems, forge, upgrades, chapters
scenes/      main scene
tests/       headless contract suites, one per iteration
tools/       verification, release and packaging scripts
docs/        design documents, iteration logs, research, evidence
assets/      art, shaders, fonts, vendor licenses
```

The simulation (`scripts/battle.gd`) is fixed-step and owns all rules; the view
(`scripts/battle_view.gd`) only draws. Content lives in `data/*.json`, and new behaviour needs
code: the JSON is not a scripting language.

## What is next

Ordered by the plan in [`docs/PLAN_29_GAMEPLAY.md`](docs/PLAN_29_GAMEPLAY.md):

1. **K2: guardians as schools of the circle.** Each guardian's effect triggers on the tree's
   hits instead of firing on its own. Designed, not started.
2. **K3: affinities as mastery.** The 2- and 4-piece thresholds change the shape of each
   guardian's effect.
3. **K4: enemies that force the circle to move.** Ranged attackers, chargers and support that
   make a single parked circle wrong.
4. **K5: in-run upgrades on the circle** instead of isolated per-guardian stats.
5. **A playtest with people**, including Carlos, before adding layers.

Anything here can change. The point of the order is to test one hypothesis at a time.

## Honest limits

- Balance is a laboratory hypothesis. Simulations and passing tests do not show that the game is
  fun, fair, or finished.
- Portrait and landscape layouts are tested in a browser and in a window; no physical phone test
  is recorded.
- Art in the build is a placeholder pack generated from written briefs. Final art is Carlos's and
  is not in the repository.
- The public alpha is an older cut. Changes merged here are not published automatically.
- No monetization, no accounts, no daily rewards. Progress is a local file.
- No license file yet, so the code is not open for reuse. <!-- TODO: José, decide license -->

## Credits

- Design and coordination: José Milano.
- Art direction, identity, lore and gameplay co-design: Carlos.
- Placeholder art package: generated from written briefs, documented with sources and prompts in
  `assets/iteration14/manifest.json`.
- Temporary art: Kenney Tiny Town / Tiny Dungeon (CC0) and Pixelify Sans (OFL); licenses in
  `assets/vendor/README.md`.
- References (King Dies Rich, Defender's Quest, Diablo IV and others) are studied for principles
  only. No assets, names, text or numbers are copied from them.
