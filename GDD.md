# Mundo Momoi — Game Design Document

**Version:** draft 0.1, written from the repository as it stands at iteration 29.
**Engine:** Godot 4, GDScript. **State:** pre-alpha prototype.
**Owner:** José Milano (design direction). **Art and creative lead:** Carlos.

This document describes what the game is and what is actually built. Where the design is
decided but not written down anywhere in the repository, there is a `<!-- TODO: José -->`
marker with the question to answer. Where a system exists, the file that holds its numbers is
named, because the JSON in `data/` is the authority — this document explains intent, it does
not duplicate values.

---

## 1. Vision

A short, readable defense game about one decision: where does the tree hit, and with what.

The player holds a sacred tree in the centre of a compact arena. Enemies arrive from the edges.
The tree attacks on its own cadence but only where the player points it. Three guardians stand
around the trunk, each answering a different kind of pressure. Between runs the player builds
equipment, gems and permanent upgrades; during a run they choose upgrades that change how the
defense works, not just how much damage it does.

The design target is a session you can finish in one sitting, understand in one attempt, and
want to replay with a different build. The reference point is King Dies Rich — studied for its
loop, never for its content. Names, numbers, art and text are Momoi's own.

What the vision is *not*: a campaign, a story game, a live-service game. There is no narrative
mode, no PvP, no social layer and no monetization in the build.
<!-- TODO: José — one paragraph on the fantasy: what the player is defending and why it matters.
     Nothing in the repository states it beyond "sacred tree in a forest clearing". -->

## 2. Target player

Reconstructed from the design documents, not from player research. The repository contains no
playtest results with people.

- Plays short sessions, on PC and on a phone, and does not want to walk through large maps
  (recorded as an explicit design constraint in `docs/ITERACION_15_DIRECCION.md`).
- Enjoys build decisions between runs — equipment, affinities, permanent upgrades — more than
  execution-heavy action. The combat is aimed, but never demands twitch reflexes: cadence is
  automatic and threats are telegraphed.
- Has played Diablo-like or auto-battler-adjacent games and expects loot with visible
  consequences, not a stat treadmill.
- Tolerates a provisional build and gives feedback on systems rather than polish.

<!-- TODO: José — is the target player a genre veteran or a commuter looking for a 5-minute run?
     These lead to different difficulty curves and to different onboarding depth.
     Also: which market/age/language assumptions are real and which are placeholders? -->

## 3. Core loop

```
Refuge: choose squad, equipment, destination, difficulty
        |
        v
Defense: 3 chapters x 60 s, boss at the end (~3 minutes)
        |  aim the tree's circle, cast guardian abilities, choose level-up cards
        v
Result: what damaged the tree, what was earned, what to change next time
        |
        v
Refuge: spend light, forge, fuse gems, buy from the market, upgrade the tree
```

- **Run length.** 180 seconds of game time, three chapters of 60 seconds
  (`data/scenarios/iteration_20_horde.json`, `duration_s: 180`). The pilot designed in
  iteration 03 used the same length; the pre-alpha 12.x build used 108 seconds.
- **Win condition.** Kill the boss before the tree's core health reaches zero. Core health is a
  single pool, not per-sector segments (600 in the current scenario; the older wall design used
  four sectors of 180 plus a core).
- **Loss.** The run ends when core health reaches zero. The reward is still granted, at a reduced
  rate: victory pays 15 light, defeat pays 2 per chapter actually completed.
- **What carries between runs.** Equipment, gems, permanent tree ranks, market cycle, codex
  history. In-run XP, cards and temporary loot do not.
- **What a run is *about*.** Reading which threat is dangerous now and spending an ability or
  moving the circle to answer it. If the player can win without aiming, the loop is broken; the
  pressure probe exists to catch exactly that, and it did — three idle guardians used to win
  3/3 (`docs/PRESION_20.md`).

## 4. Systems

### 4.1 Combat

**Aiming.** The tree's attack is a circle placed by touch, drag or cursor. It fires on a fixed
cadence at whatever is inside the radius. Camera is static during combat; dragging pans the arena
without spending the tree's emergency charge. Losing window focus, pausing, or opening a card
cancels aim input.

**Cadence over clicks.** The player does not press per shot. The decision is positional and
temporal: where the circle sits, and when to spend an ability.

**Abilities.** Two per guardian, cast from fixed HUD buttons with independent cooldowns. Targets
are chosen by rule (the densest group, the most urgent pressure, the group where the damage is
most useful) rather than by a second aiming step — the aim gesture belongs to the tree.

**Tree emergency.** A 360-degree push and stun with moderate damage. One charge at the start,
one more after clearing the second chapter, maximum two, 45 s cooldown.

**Determinism.** The simulation is fixed-step and seeded. Every run records seed, squad,
equipment, events and metrics to a local log, with no personal data and no network.

*Numbers:* `data/tree_command_20.json` (tree attack, targeting policy, guardian formation),
`data/units.json` (guardians and abilities), `data/enemies.json`, `data/scenarios/*.json`.

### 4.2 Guardians

Exactly two or three guardians deploy; each occupies a fixed post around the trunk and cannot be
moved by the player.

| Guardian | Role | Abilities | Answers |
| --- | --- | --- | --- |
| Vigía | Concentrated damage at range | Descarga (area burst on the densest cluster), Tiro penetrante (heavy hit on the priority threat, interrupts) | Single dangerous targets, interrupt windows |
| Tejedor | Area and control | Raíces (damage plus slow, interrupts wind-ups), Estallido (bonus against controlled enemies) | Groups, delaying a push |
| Paladín | Front-line protection and recovery | Amparo (damage reduction from a direction), Savia (repairs the tree) | Melee pressure at the trunk, buying time |

Each guardian has two alternative talents that change a concrete effect (for example, an
interrupt on the piercing shot, or marking a target so both guardians hit harder). Talents are
chosen before the run, not during it.

**The open design risk, stated by the designer:** if every guardian solves the same problem, the
selector adds nothing. The Paladín in particular is at risk of being useless while everything
arrives from range, so his function must have a clear window near the trunk
(`docs/ITERACION_15_DIRECCION.md`).

*Numbers:* `data/units.json`.

### 4.3 Enemies and threat reading

Four enemy roles, an elite variant and a boss (with a second boss variant for the second
sanctuary). Each role is meant to propose a different decision, and each has a readable tell.

| Enemy | Role | The decision it proposes |
| --- | --- | --- |
| Brote | Basic pressure | How much ordinary pressure can be ignored |
| Corredor | Fast arrival | Which gap to close first |
| Demoledor | Telegraphed, interruptible heavy hit | Interrupt it, kill it, or absorb it |
| Chamán | Visible channelled heal | Go behind the front line, or out-damage the heal |
| Demoledor de corteza (elite) | Tougher interruptible variant, appears from chapter 2 | Whether to spend a cooldown on an optional target |
| Guardián de la Raíz (boss) | Two phases, announced attacks, partial control resistance | Whether to hold abilities for the second phase |

Design rule from iteration 03, still applied: no immunity that makes one class mandatory.
Protecting, interrupting and killing are three valid answers to the same announced attack.

*Numbers:* `data/enemies.json`, `data/balance/chapters.json`.

### 4.4 In-run progression

- Shared XP from kills; party-wide, not per guardian.
- Levels 1 to 12, with a documented cost curve (`data/run_upgrades.json`).
- On level-up, combat pauses and offers three cards; skipping is allowed and the build can be
  inspected while paused.
- 13 upgrade cards across the three guardians: damage, radius, cadence, duration, branch shots.
- 3 evolutions, each requiring a specific pair of card ranks; an evolution changes behaviour
  (extra projectiles, spread on death, a follow-up sweep) rather than adding a percentage.
- Optional crit: +5% per pick, capped at 25%, fixed 1.75 multiplier, deterministic roll.

### 4.5 Equipment and loot

- Two slots per guardian: weapon and bond.
- 12 item definitions across three affinity families. Four rarity tiers (common, uncommon, rare,
  unique) with their own quality, sale value, affix count and per-source drop weights; item levels
  1–12.
- Deterministic loot tables per source; the same seed produces the same drops.
- "Safe scrap": a bulk-sale flow that previews the exact pieces and proceeds, refuses the whole
  batch if any piece is equipped, favourited, protected, socketed or above common/uncommon
  rarity, and is idempotent by transaction id.
- Market: four rotating offers, priced at least three times the sale value, one refresh credit
  per completed defense, no premium currency.

*Numbers:* `data/items16.json`, `data/balance/loot_tables.json`.

### 4.6 Gems and forge

- Three gem families (Filo, Raíz, Savia) with three ranks each.
- Fusion consumes three gems of a rank to produce the next.
- Item upgrade to +3 with increasing light cost.
- Reforge offers three fixed effects for a light cost.

*Numbers:* `data/gems.json`, `data/forge_recipes.json`.

### 4.7 Affinities

Three families — Senda (precision), Raíz (control), Amparo (protection) — with thresholds at 2,
4 and 6 equipped pieces of the same family. Thresholds change behaviour: pierce, branch shots,
root on hit, root spread, and at six pieces a "dominion" effect that rewrites the basic attack.

The design limit is deliberate: three families, not the seven schools of the reference. Six
pieces must be reachable and legible before a fourth family is worth discussing.

*Numbers:* `data/items16.json`.

### 4.8 Permanent progression (the tree)

Three branches, three ranks each, paid in light:

| Branch | Effect per rank |
| --- | --- |
| Raíces vitales | +5% tree max health |
| Savia despierta | +3% basic damage |
| Ciclo de renuevo | −3% ability cooldown |

*Numbers:* `data/tree_progress16.json`.

### 4.9 Chapters and difficulty

- Three chapters ("aproximación", "cruce", "raíz"), 60 s each, with health, damage and speed
  multipliers, a live-enemy cap and a per-role spawn budget. Chapter 1 has no elites; later
  chapters add them, capped at one alive at a time.
- Difficulties: Calma (enemy health and damage ×0.85), Marcha (×1.0), Asedio (×1.15 plus +0.1
  elite chance). Difficulty is chosen before the run and recorded in the result.
- The boss spawns in the final chapter.

*Numbers:* `data/balance/chapters.json`, `data/balance/stats.json`.

### 4.10 Hub, codex and result screen

- **Refuge** with five sections: defense, guardians, equipment, collection, growth. `Defender` is
  pinned outside the scroll.
- **Codex** records the last ten defenses: result, chapter reached, time, light earned. Stored
  additively in the profile with a migration for older saves.
- **Result screen** leads with the factual summary — total damage to the tree, the largest source,
  the last hit — before the collapsible build. The largest source is never presented as the proven
  cause of the defeat.

### 4.11 Persistence, language, accessibility, platforms

- Local saves only, versioned with additive migration; export/import of progress on desktop.
- Spanish and English for UI and content, switchable, persisted per profile. Spanish is the
  source language; new strings without an English entry fall back to Spanish.
- Reduced motion, high-contrast threat cues, keyboard navigation, layouts from 320×568 to
  1440×900.
- Exports: Windows desktop and web (GL Compatibility renderer). No mobile store build.

### 4.12 Experimental: combat_29

An opt-in profile, off by default, that inverts the damage model: the tree's circle is the only
source of damage, guardians do not fire basics, and they channel into the tree instead. It exists
to test one hypothesis — that making the circle the whole of the damage makes aiming the skill of
the game. Measured with three deterministic oracles; AFK loses, a threat-prioritising oracle wins
6/6. K2 onward is deliberately unstarted.

*Numbers:* `data/combat_29.json`, `docs/ESTADO_29.md`.

## 5. Content scope

Counted from the data files at iteration 29. Everything here is implemented, not planned.

| Content | Count | Source |
| --- | --- | --- |
| Playable guardians | 3 | `data/units.json` |
| Abilities | 6 (2 per guardian) | `data/units.json` |
| Talents | 6 (2 per guardian) | `data/units.json` |
| Enemy types | 4 roles + 1 elite variant + 1 boss (with a second boss variant) | `data/enemies.json` |
| Chapters per run | 3 | `data/balance/chapters.json` |
| Scenarios / encounter sets | 8 | `data/scenarios/` |
| Upgrade cards | 13 | `data/run_upgrades.json` |
| Evolutions | 3 | `data/run_upgrades.json` |
| Items | 12 definitions, 2 slots, 3 families, 4 rarity tiers | `data/items16.json` |
| Gem families | 3, three ranks each | `data/gems.json` |
| Permanent tree branches | 3, three ranks each | `data/tree_progress16.json` |
| Difficulties | 3 | `data/balance/stats.json` |

**Not in scope for the current build, and not designed yet:** more guardians, a campaign or map
progression, seasonal content, leaderboards, social features, account systems, shops.
<!-- TODO: José — what is the minimum content for a v1 you would call finished?
     Current build is one arena, one boss, three guardians. Nothing states a target. -->

## 6. Art direction notes (Carlos)

Written from what the repository records about Carlos's direction. Where the notes stop, the
comment says so.

- **Scene.** Painted stylised illustration, top-down three-quarter camera, forest and ruins,
  aged stone, amber accents. The sanctuary is a clearing with a ring of stone and four entrances,
  the tree at the centre. The approved concept is
  `docs/images/plan13/concepto-escuadron-v2.png`.
- **Readability first.** Enemies are distinguished by silhouette and speed before detail; the
  heavy hitter must be readable as heavy, the runner as fast. The HUD keeps a vertical and a
  horizontal composition and never covers the field.
- **Own identity, borrowed principles.** Carlos asked for drawn, bespoke UI; Zelda, Sea of Stars
  and Final Fantasy Tactics Advance are direction references, not sources. No assets, characters
  or music from them are used.
- **What is in the build today.** A placeholder package produced in iteration 14 from written
  briefs with an integrated image generator (paths, sizes, alpha and pivots documented in
  `assets/iteration14/manifest.json`), plus Kenney CC0 tiles and Pixelify Sans for older screens.
  It is consistent but temporary. Final art is Carlos's work and is not in this repository.
- **Open art questions:** how a player's tree becomes visually theirs; what the guardians look
  like when channelling into the circle (combat_29); how much of the UI is illustrated versus
  vector glyphs.

<!-- TODO: José — ask Carlos for a short style guide (palette and material rules), so a new asset
     can be checked without asking. The repository has references but no rule sheet.
     TODO: José — decide which single tree trait is customisable before adding cosmetics. -->

## 7. What was cut and why

Only decisions the repository records. No reconstruction.

| Cut or reverted | Why, in the repository's words | Where |
| --- | --- | --- |
| Free movement of the squad (iteration 13 plan) | Movement competed with reading four abilities before the reading was validated; replaced by fixed posts and an aimed circle | `AGENTS.md` (Dirección 15), `docs/ITERACION_15_DIRECCION.md` |
| Wall-and-crystal defense (four sectors plus a core) | Replaced by one tree health pool; the no-walls experiment of iteration 07 had already shown the simpler reading, at the cost of the repair decision | `docs/PLAN_MAESTRO_16_REEMPLAZO.md`, `docs/ITERACION_07_CARLOS.md` |
| Legacy "Anillo" flow, mode switching, duplicated Train/Expedition entries, power buttons per cardinal direction | The product had two of everything; one Defender path replaced them | `AGENTS.md` (Plan 16) |
| Seven schools of the reference | Three families must be balanceable and legible first | `docs/ITERACION_15_DIRECCION.md` |
| Daily rewards, ads, purchase of cooldown acceleration | Retention and fun are different questions; monetization needs a team decision after the combat is validated | `docs/ITERACION_07_CARLOS.md` |
| A boss in the first combat iteration | A boss must test learned mechanics and offer readable windows, not just have more health | `docs/ITERACION_03_COMBATE.md` (delivered later as the Guardián de la Raíz) |
| K2–K5 of the combat plan | Deliberately unstarted: play `combat_29` with the switch on and decide whether the measured gradient is tense enough before adding layers | `docs/ESTADO_29.md` |
| Physical-phone certification | Mobile layouts are emulated in the browser; no device test is recorded | `docs/ITERACION_23_KDR_INDEX.md` |

## 8. Milestones

Historical milestones are the repository's own iteration cuts; each one has a document with
evidence and limits. Dates are omitted on purpose — the git history has them, and several
documents record only the iteration, not a delivery date.

| Milestone | Delivered |
| --- | --- |
| M1 · Combat lab | Four-sector ring, two guardians, 180 s incursion, seeded runs, JSON content, a written test protocol |
| M2 · Readability and mobile | Timing and telegraph pass, compressed mobile composition, HUD iteration |
| M3 · Refuge and economy | Hub, armory with three weapon profiles, experimental light currency, free training, the no-walls variant |
| M4 · Art and progression | Placeholder art package, XP and card choices, evolutions, temporary loot |
| M5 · Direction change | Active defense adopted: fixed tree, aimed circle, guardian switching mid-fight |
| M6 · Replacement plan | Single Defender path, new HUD, persistent progression, saves migrated |
| M7 · Depth | Armory grid, boss with phases, Paladín evolution, factual result screen |
| M8 · Public alpha | corte22 published on itch.io: refuge, illustrated inventory, market, safe scrap |
| M9 · Research application | Chapter scaling, elites, rarities and loot tables, affinities to 6, difficulties, kits, settings, ES/EN |
| M10 · Pacing and release | Combat pacing, mobile UX and accessibility, clean export with a verification runner |
| M11 · Depth and access | Chooseable crit, levels to 12, three-step onboarding, high-contrast threats |
| M12 · Codex | Visible history of the last ten defenses with save migration |
| M13 · Experimental combat | `combat_29` profile and its settings switch, measured with three oracles |

**Next milestones** (planned, not dated):

| Milestone | Content | Exit criterion |
| --- | --- | --- |
| N1 · K2 | Guardian effects triggered by the circle, two intensity levels, visible origin | Contract tests per effect; measured damage depends on the circle hitting |
| N2 · K3 | 2- and 4-piece affinities reshape each guardian's effect | Two builds of the same squad play visibly differently |
| N3 · K4 | Up to four enemy behaviours that punish a parked circle | The "biggest cluster" oracle loses to ranged/support play; the threat oracle wins |
| N4 · K5 | 5–6 in-run level-ups, all affecting the circle or a guardian's effect | Playtesters can say what changed when they picked |
| N5 · Human playtest | 5–8 people including Carlos, on a hidden web build | Answers to "what were you thinking while moving the circle?" recorded |

<!-- TODO: José — milestone dates and the definition of "alpha" versus "beta" for this project.
     The public build is called an alpha; nothing in the repository defines the gate. -->

## 9. Open questions

Collected so they are not lost. Each one is a real gap in the current documentation, not a
rhetorical question.

1. What is the fantasy and the stake? The tree is defended; nothing says what happens if it falls.
2. How does a run end for a new player in the first three minutes? Onboarding covers three steps,
   not difficulty.
3. Is the Paladín's window near the trunk enough, or does ranged pressure make him optional?
4. How many guardians should a v1 ship with? Three are built; nothing states a target.
5. What is the monetization stance, if any? Currently "none", recorded as a decision to postpone.
6. Which platform is primary — web, desktop, or phone? Windows and web export today; phone layouts
   are emulated in a browser, with no device test. None is declared the target.
7. What does a "finished" run of content look like — one arena, or a sequence of arenas?

<!-- TODO: José — answer these in the order that unblocks the next milestone, not all at once. -->
