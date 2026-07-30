# Deathmatch Beta — Game Modes Plan

## Current scope

This change adds mode selection, authored objective-point metadata, editor visualization, and the end-of-round vote flow. Team Deathmatch remains the only implemented gameplay ruleset.

The following systems are intentionally deferred:

- Flag pickup, carrying, dropping, returning, and capture scoring.
- Domination ownership, capture progress, contested states, and score ticks.
- King of the Hill ownership, contesting, hold time, and score ticks.
- Mode-specific HUD elements, announcements, win conditions, and bot behavior.
- Live objective entities outside the spawn editor.

## Mode registry

The shared mode registry defines these IDs:

| ID | Name | Gameplay status |
| --- | --- | --- |
| `tdm` | Team Deathmatch | Implemented |
| `ctf` | Capture the Flag | Planned |
| `domination` | Domination | Planned |
| `koth` | King of the Hill | Planned |

The selected mode is published through `DMB_CurrentMode` and `DMB_CurrentModeName`. Future rulesets should read the selected mode and register their behavior through mode-specific modules rather than adding mode branches throughout the existing TDM files.

## Round lifecycle

The server lifecycle is:

1. `active` — current round gameplay.
2. `results` — existing round-results window.
3. `mode_vote` — separate 30-second Steam 2004 vote window.
4. Vote resolution and mode switch.
5. Round scores, player round stats, result state, teams, spawns, and freeze state are prepared for the next round.
6. `countdown` — existing round-start timer.
7. `active` — the selected mode begins.

Vote resolution rules:

- The mode with the most votes is selected.
- When nobody votes, one mode is selected randomly.
- When multiple modes tie for first place, one tied mode is selected randomly.
- Players may change their vote while voting remains open.
- Bots do not vote.

## Authored objective points

Objective points use the existing per-map authored-point JSON format. Schema version 2 adds these point kinds:

| Point kind | Mode | Model | Limit |
| --- | --- | --- | --- |
| `ctf_resistance_flag` | Capture the Flag | `models/combine_flags/combine_flags.mdl` | One |
| `ctf_combine_flag` | Capture the Flag | `models/combine_flags/combine_flags.mdl` | One |
| `domination_point` | Domination and King of the Hill | `models/combine_statue/combine_statue.mdl` | Unlimited |

The visual spawn editor renders translucent clientside model previews and authored markers. The server validates placement and count limits, stores valid objective metadata in `DMB.GetAuthoredObjectivePoints(modeID)`, and excludes objective points from the pickup-spawning runtime. Legacy saved `koth_point` entries are normalized to `domination_point` when loaded.

## Planned implementation boundaries

### Capture the Flag

Create a dedicated CTF server module that materializes the two authored flag points only while CTF is active. Keep flag state authoritative on the server and expose compact network state for the HUD. Define explicit transitions for home, carried, dropped, returned, and captured.

### Domination

Create one runtime control point for every authored domination point. Each point should own its capture progress, controlling team, contested state, and score-tick schedule. The host controls point count by authoring the map.

### King of the Hill

Select one runtime hill from the authored `domination_point` pool when KOTH begins. Every authored control point is a valid KOTH spawn candidate. Reuse capture-zone primitives from Domination where practical, while keeping KOTH scoring and ownership rules in its own mode module.

### Shared objective framework

Introduce shared server helpers for objective entity lifecycle, team presence checks, capture progress, contested state, reset behavior, and compact networking. Keep mode scoring adapters separate so CTF captures, Domination ticks, and KOTH hold scoring do not share accidental rules.

## Validation checklist for this scaffold

- Round results close before the vote window opens.
- Voting lasts 30 seconds server-side.
- Zero-vote and tied-vote outcomes select randomly from the correct candidate set.
- The selected mode is published before the countdown begins.
- The vote window closes when voting ends.
- The editor exposes no separate KOTH point type.
- Domination points have no authored count limit.
- `DMB.GetKOTHSpawnCandidates()` returns every valid authored Domination point.
- Each CTF team rejects a second authored flag point.
- Domination accepts any number of authored points.
- Objective models appear in the editor and never spawn as live gameplay entities.
- Existing pickup, player-spawn, zombie-spawn, TDM round, and result behavior remains unchanged.
