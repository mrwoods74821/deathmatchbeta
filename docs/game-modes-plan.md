# Deathmatch Beta — Game Modes Plan

## Current scope

This scaffold adds mode selection, authored objective-point metadata, CTF team-spawn metadata, editor visualization, display-only Control Point entities, and the end-of-round vote flow. Team Deathmatch remains the only implemented gameplay ruleset.

The following systems are intentionally deferred:

- Flag pickup, carrying, dropping, returning, and capture scoring.
- Domination ownership, capture progress, contested states, and score ticks.
- King of the Hill ownership, contesting, hold time, and score ticks.
- Mode-specific HUD elements, announcements, win conditions, and bot behavior.
- Interactive objective entities and capture zones.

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

On initial map load, the server starts directly in Team Deathmatch after the normal round countdown. The first mode vote happens after that opening round ends.

1. `active` — current round gameplay.
2. `results` — existing round-results window.
3. `mode_vote` — separate 30-second Steam 2004 vote window.
4. Vote resolution and mode switch.
5. Round scores, player round stats, result state, teams, spawns, and freeze state are prepared for the next round.
6. `countdown` — existing round-start timer.
7. `active` — the selected mode begins.

The winning team's round-results music continues uninterrupted through `results` and `mode_vote`, then stops when the next countdown begins.

Vote resolution rules:

- The mode with the most votes is selected.
- When nobody votes, one mode is selected randomly.
- When multiple modes tie for first place, one tied mode is selected randomly.
- Players may change their vote while voting remains open.
- Bots do not vote.
- Voice chat is global and full-volume during round results and mode voting.
- Vote buttons use default Garry's Mod hover and click sounds.

## Authored objective points

Objective points use the existing per-map authored-point JSON format. Schema version 2 adds these point kinds:

| Point kind | Mode | Model | Limit |
| --- | --- | --- | --- |
| `ctf_resistance_flag` | Capture the Flag | `models/combine_flags/combine_flags.mdl` | One |
| `ctf_combine_flag` | Capture the Flag | `models/combine_flags/combine_flags.mdl` | One |
| `domination_point` | Domination and King of the Hill | `models/combine_statue/combine_statue.mdl` | Unlimited |

The visual spawn editor renders translucent clientside model previews and authored markers. The server validates placement and count limits, stores valid objective metadata in `DMB.GetAuthoredObjectivePoints(modeID)`, and excludes objective points from the pickup-spawning runtime. Legacy saved `koth_point` entries are normalized to `domination_point` when loaded.

The editor also defines `ctf_resistance_spawn` and `ctf_combine_spawn`. These use player-hull validation, remain separate from general `player_spawn` entries, and are exposed through `DMB.GetAuthoredCTFPlayerSpawns(teamValue)`. Current TDM spawning does not consume them.

Display-only Control Point props are mode-aware:

- Domination displays every valid authored Control Point.
- King of the Hill displays one randomly selected valid Control Point.
- Control Point props are static and solid.
- Each displayed Control Point has a 192-unit capture-area outline.
- The outline is gray while neutral, yellow for Resistance ownership, and red for Combine ownership.
- The outline is fully visible within 450 units and smoothly fades out by 1,400 units.
- Ownership can be updated automatically by the capture scaffold or manually through `DMB.SetControlPointOwner(pointID, ownerValue)`.

Capture the Flag displays both authored flags as non-solid props. Both use `models/debug/debugwhite`; the Resistance flag is yellow and the Combine flag is red by default.

## Control Point capture scaffold

Displayed Domination and KOTH Control Points now track capture state during the active round:

- A lone team fills the point over 10 seconds.
- Enemy presence pauses progress while the current capturing side has at least as many players in the circle.
- An enemy majority drains the current progress to zero.
- At zero, the capture side switches to the enemy team; remaining opposition pauses the new capture until the circle is clear enough to proceed.
- A completed bar assigns ownership and changes the world-space ring color.
- Dead players, spectators, and players using the spawn editor do not contribute.

While the local player is inside an active capture circle, a passive Steam 2004 `DProgress` panel shows the current fraction, team counts, and a status such as capturing, neutralizing, reversing, paused, restoring, or secured.

The panel title reads `CONTROL POINT` in Domination and `THE HILL` in King of the Hill.

Gamemode chat uses the exact `[DMB]` prefix. Resistance is yellow and Combine is red. Ownership events announce point captures in Domination and hill captures in KOTH; future flag runtime code can call `DMB.AnnounceFlagTaken(teamValue)` or run `DMB_FlagTaken`.

All Derma buttons use `ui/buttonrollover.wav` on hover and `ui/buttonclickrelease.wav` on click. Mode-vote completion plays `buttons/blip1.wav`.

## Planned implementation boundaries

### Capture the Flag

Create a dedicated CTF server module that materializes the two authored flag points only while CTF is active. Keep flag state authoritative on the server and expose compact network state for the HUD. Define explicit transitions for home, carried, dropped, returned, and captured.

### Domination

Add Domination score ticks and mode win conditions to the existing ownership and capture state. The host controls point count by authoring the map.

### King of the Hill

Add KOTH hold scoring and mode win conditions to the selected point from the authored `domination_point` pool. Every authored Control Point remains a valid KOTH candidate.

### Shared objective framework

Keep future mode scoring adapters separate so CTF captures, Domination ticks, and KOTH hold scoring do not share accidental rules.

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
- The editor exposes separate Resistance and Combine CTF player-spawn types.
- CTF team spawns remain excluded from the normal TDM spawn pool.
- Domination displays every valid Control Point as a solid prop.
- KOTH displays exactly one valid Control Point as a solid prop.
- Every displayed Control Point renders a neutral/team-colored capture outline.
- CTF displays both team-colored debug-white flag props.
- Control Point capture and ownership transitions work without Domination or KOTH score ticks.
- Existing pickup, player-spawn, zombie-spawn, TDM round, and result behavior remains unchanged.
