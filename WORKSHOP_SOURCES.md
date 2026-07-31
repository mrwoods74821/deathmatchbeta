# Deathmatch Beta Workshop Content

The following Steam Workshop items were downloaded and integrated into `content/`:

## Player models

- https://steamcommunity.com/sharedfiles/filedetails/?id=3200036788
- https://steamcommunity.com/sharedfiles/filedetails/?id=3747355883
- https://steamcommunity.com/sharedfiles/filedetails/?id=2953312772
- https://steamcommunity.com/sharedfiles/filedetails/?id=2889583037

Player models, player hands, and their required materials were retained. NPC-only registrations, spawn icons, and model families were excluded, including:

- `gasmask_bad` and `gasmask_cit`
- `models/humans/**` from the conscript pack
- the NPC-only `models/combine_soldier_hydra.*` family
- NPC autorun scripts and NPC spawn-menu materials

Player-model registrations are consolidated in `gamemode/sh_playermodels.lua`.

## 2002 weapons

- https://steamcommunity.com/sharedfiles/filedetails/?id=3382135503
  - Steam title: `Half-Life 2 Beta Mega Build Weapon Pack`
  - Downloaded GMA size: 205,895,290 bytes.
  - Downloaded GMA SHA-256: `2b155338cf2306624b9a3636542b9fa081de907675ced517b389b432ed89fbe5`.
  - The archive contained 68 Lua files and 2,141 total files. It did not include a license or readme file.

Only these four Workshop weapon classes were integrated:

- `weapon_hl2b_pistol_2002`
- `weapon_hl2b_slam_2002`
- `weapon_hl2b_stunstick_2002`
- `weapon_hl2b_frag_2002`

The source classes depended on `weapon_hl2b_base`, which in turn required the absent external `weapon_hl1_base`. The four selected weapons were adapted into standalone `weapon_base` SWEPs. Their requested viewmodels, worldmodels, selection materials, model materials, and used sounds were retained. The final allowlist contains 133 files totaling 3,622,628 bytes. Exact embedded-file sizes and SHA-256 hashes are stored in `.content_audit/workshop_3382135503_files.json`.

`weapon_hl2b_rpg_2002` was explicitly excluded. Only its `hl2b/weapons/rpg` weapon-selection material was copied and assigned to the gamemode's existing `weapon_bp_rlauncher`.

Every other SWEP, the Workshop RPG code and rocket entity, NPC registration, unrelated model family, unused sound, and unused material from item `3382135503` was excluded. The earlier item `254077907` is retained here only as historical provenance and is not a current runtime source.

The weapon pack declares `Half-Life SWEPs` as a required item:

- https://steamcommunity.com/sharedfiles/filedetails/?id=1360233031
  - Downloaded GMA size: 22,614,828 bytes.
  - Downloaded GMA SHA-256: `37e2fa53f3fdcc52112567be3e6a5268ff1dfbd396b9f0bdef940e8af82393e3`.

Only its `hl1/sprites/crosshairs` material pair and the corresponding 24×24 crop at sprite coordinates `(48, 24)` were integrated. The gamemode renders that orange `(255, 180, 0)` beta crosshair globally from `gamemode/ui/cl_hl2b_crosshair.lua`. Exact source-file hashes are stored in `.content_audit/workshop_1360233031_crosshair_files.json`. All other Half-Life SWEPs files were excluded.


## Beta HUD

- https://steamcommunity.com/sharedfiles/filedetails/?id=1077528956

The HUD sprites are installed in `materials/vgui/hud/tfa_betahud/`. The addon Lua was adapted into `gamemode/cl_beta_hud.lua` and loaded directly by the gamemode.

- Resistance HUD color: yellow (`255, 210, 35`)
- Combine HUD color: red (`220, 45, 45`)
## Additional integrated addons

- https://steamcommunity.com/sharedfiles/filedetails/?id=2977798409
  - Steam title: `Leak Beta Dropship Replacement`.
  - Downloaded GMA size: 1,154,862 bytes.
  - Downloaded GMA SHA-256: `7a61d575d87b8c4f730410dd62c5d59d0ceadbfea91193d0c7c41b2904af998a`.
  - All 30 model and material files (1,153,103 bytes) are embedded under `content/`, replacing the retail dropship through the original virtual paths.
- https://steamcommunity.com/sharedfiles/filedetails/?id=3032623820
  - Steam title: `Beta Chopper Replacement (Port)`.
  - Downloaded GMA size: 1,869,144 bytes.
  - Downloaded GMA SHA-256: `cbad64b4a16af9b930b7a11ed3d651189d7003695a590c00edb6b382d7a15bd7`.
  - All 79 model and material files (1,864,009 bytes) are embedded under `content/`, replacing the retail helicopter and its gib models through the original virtual paths.
- https://steamcommunity.com/sharedfiles/filedetails/?id=861054207
  - Steam title: `Half-Life 2 Beta Interface And Sound Replacement`.
  - Steam's legacy compressed payload is 506,930 bytes with SHA-256 `940739620bf41815a55f9455440422dec0c29e7c52352b566f3392ddd2787b9b`.
  - Its decoded GMA is 1,194,504 bytes with SHA-256 `1f12f4c786a19a3e09c8b9530869153539d4b6c38f5c9949540fc62d768f193f`.
  - All 63 material and sound files (1,190,849 bytes) are embedded under `content/`.
- The three archives contain no Lua, license, notice, or readme files. They share no paths with each other and had no pre-existing path collisions in the gamemode at integration time. Exact embedded-file hashes are stored in `.content_audit/workshop_requested_20260730_embedded_files.json`.
- https://steamcommunity.com/sharedfiles/filedetails/?id=3597784225
  - BetterLights was previously integrated and later removed completely, including runtime, localization, changelog data, and dedicated sounds.
- https://steamcommunity.com/sharedfiles/filedetails/?id=131756354
  - Integrated ragdoll blood runtime. Its Sandbox settings panel was removed.
- https://steamcommunity.com/sharedfiles/filedetails/?id=3500370183
  - Integrated blood materials and particles.
- https://steamcommunity.com/sharedfiles/filedetails/?id=2799365459
  - Integrated water-impact particles.

## Gamemode restrictions and classes

The gamemode derives from Sandbox while disabling spawn menus, context menus, voice cards, tool/property/drive/noclip permissions, Sandbox spawn commands, and save/cleanup commands. Flashlight use and the standard `kill` command are enabled. Self-explosion console commands are removed.

Custom movement-speed overrides are absent, so Sandbox/player-manager movement defaults apply. Map initialization removes NPCs, spawners, items, weapons, pickups, physics crates/boxes, breakables, triggers, and map spawning logic while preserving every entity class containing `soundscape` and all managed world pickups.

Resistance classes: Citizen, Refugee, Conscript. Combine classes: Metropolice, Infantry Soldier, Breacher Soldier.

## Zombie, voice, and music integration

- https://steamcommunity.com/sharedfiles/filedetails/?id=1368621228
  - Steam title: `Beta Zombies Reskin Pack`
  - All 97 model and material files were integrated.
- https://steamcommunity.com/sharedfiles/filedetails/?id=3137878429
  - Steam title: `Fanmade HL2 Beta Zombie/Headcrab Sounds`
  - All 111 sound files were integrated.
- https://steamcommunity.com/sharedfiles/filedetails/?id=3379610753
  - This is a hidden/delisted Half-Life 2 Workshop item under App ID `220`.
  - It was subscribed through the authenticated desktop Steam session and downloaded as a version 2 VPK.
  - All 343 WAV files were extracted and integrated into `content/sound/`; the generated `sound.cache` file was excluded.
- https://steamcommunity.com/sharedfiles/filedetails/?id=3601024741
  - Steam title: `E3 2002 Beta Combine Soldier Voice-Over`
  - All 244 sound files were integrated.

The current `content/sound/beta_music/` directory contains 16 MP3 files: 14 active-round playlist tracks plus `combinewin.mp3` and `resistancewin.mp3` reserved for round results.

## Optional Half-Life SWEP dependency audit

- https://steamcommunity.com/sharedfiles/filedetails/?id=1360233031
  - Steam title: `Half-Life SWEPs`
  - The installed Deathmatch Beta SWEPs were scanned for `weapon_hl1_base`, `ent_hl1_*`, `hl1_*`, Half-Life model, and Half-Life sound references.
  - No dependency references were found, so no files from this addon were copied.

The earlier `weapon_hl2b_*` hand-forcing integration was removed. Current registered SWEPs use `SWEP.UseHands = false`, and `gamemode/systems/sh_force_hands.lua` is absent.

## Gamemode module layout

The required bootstrap files remain in the gamemode root:

- `init.lua`
- `shared.lua`
- `cl_init.lua`

Custom modules are organized into:

- `config/sh_playermodels.lua`
- `systems/sh_force_hands.lua`
- `client/cl_restrictions.lua`
- `ui/cl_team_selection.lua`
- `ui/cl_beta_hud.lua`
- `ui/cl_scoreboard.lua`
- `ui/steam2004/`

## Backgrounds and gameplay immersion addons

- https://steamcommunity.com/sharedfiles/filedetails/?id=2439146477
  - Steam title: `Half-life 2 Beta HD Backgrounds`
  - All 26 JPG backgrounds were copied into `backgrounds/` at the gamemode root.
- https://steamcommunity.com/sharedfiles/filedetails/?id=3293939372
  - Steam title: `Enhanced Proximity Voice Chat`
  - Client and server Lua were integrated into `gamemode/systems/proximity_voice/`.
- https://steamcommunity.com/sharedfiles/filedetails/?id=2574767607
  - Steam title: `Accurate Collision Models Pack (Half-Life 2, Episode 1, Episode 2)`
  - All 132 model and PHY files were integrated into `content/models/`.
- https://steamcommunity.com/sharedfiles/filedetails/?id=3689063860
  - Steam title: `Step Dust (Reupload + Updated)`
  - Previously integrated; later removed completely.
- https://steamcommunity.com/sharedfiles/filedetails/?id=3675559919
  - Steam title: `IK Foot System`
  - Previously integrated; later removed completely.
- https://steamcommunity.com/sharedfiles/filedetails/?id=3104967124
  - Steam title: `First-Person Body`
  - Previously integrated; later removed from the gamemode.
- https://steamcommunity.com/sharedfiles/filedetails/?id=3149965033
  - Steam title: `Fanmade HL2 Beta Ambience Sounds`
  - All 100 ambience sound files were integrated into `content/sound/`.

IK Foot and First-Person Body are both absent from the current gamemode. No related runtime or tool-menu hook remains.

## Lua-free content directory

`content/lua/` was removed completely. All 85 previously installed Lua files and all 17 Lua files from the newly integrated addons now live under `gamemode/`.

Runtime loading is controlled by `gamemode/config/sh_module_manifest.lua`:

- Shared addon files load from `shared.lua`.
- Server addon files load from `init.lua`.
- Client addon files load from `cl_init.lua`.
- Client-delivered files are explicitly listed for `AddCSLuaFile`.

The current registered SWEP and scripted-entity set is stored under `gamemode/entities/` and registered explicitly through:

- `sh_register_sweps.lua`
- `sh_register_entities.lua`

The SWEP registry recreates GMod's native `Primary` and `Secondary` defaults, applies `weapon_base` when needed, and force-enables `UseHands` before registration.

## Final Lua organization and Dynamic Player Height

The Half-Life 2 Workshop item `3379610753` is integrated from App ID `220` as 343 replacement voice WAV files under `content/sound/`.

- https://steamcommunity.com/sharedfiles/filedetails/?id=3610361244
  - Integrated as Dynamic Player Height.
  - Previously integrated; later removed from the gamemode.
  - Internal include and client-delivery paths were rewritten for the gamemode tree.
  - Its Sandbox tool-menu entry is removed by `gamemode/client/cl_restrictions.lua`.

There is no `gamemode/addons/` directory. Integrated Lua is organized as:

- Systems: `gamemode/systems/`
- Effects: `gamemode/effects/`
- SWEPs: `gamemode/entities/sweps/`
- Scripted entities: `gamemode/entities/scripted/`
- Entity/SWEP registries: `gamemode/entities/`
- Realm manifest: `gamemode/config/sh_module_manifest.lua`

The beta HUD now renders the label `ARMOR` instead of the HEV label. Resistance uses yellow (`255, 210, 35`) and Combine uses red (`220, 45, 45`).

## Half-Life 2 Workshop authenticated download

Workshop item `3379610753` cannot be resolved by anonymous SteamCMD or Steam's public published-file API. The working route is the authenticated Steam desktop Console:

```text
workshop_download_item 220 3379610753
```

Steam recorded the item in `steamapps/workshop/appworkshop_220.acf` with manifest `2681789614782892458` and installed a two-part VPK totalling 33,430,603 bytes. The archive contains 343 valid RIFF/WAVE files and one generated sound cache. The WAV payload matches the gamemode's integrated voice files exactly.

## Hand model and dynamic ambience systems

- https://steamcommunity.com/sharedfiles/filedetails/?id=2978113503
  - Steam title: `Turn C-Hand model into Playermodel`
  - Client runtime integrated at `gamemode/systems/c_hand_playermodel/client/cl_runtime.lua`.
  - Its invisible-hand VMT/VTF pair is installed under `content/materials/savee/transchand/invisiblemat/`.
  - A nested long-comment block in the source was converted to ordinary comments so the Lua parser can load the file safely.
- https://steamcommunity.com/sharedfiles/filedetails/?id=3149965033
  - Steam title: `Fanmade HL2 Beta Ambience Sounds`
  - All 100 source WAV files were checked against `content/sound/`; every file was already present and byte-identical.
- https://steamcommunity.com/sharedfiles/filedetails/?id=3377516245
  - Steam title: `Dynamic Prop Ambience`
  - All 302 OGG files are installed under `content/sound/dynamic_prop_sounds/`.
  - The original shared autorun was split to prevent duplicate server/client playback:
    - Client playback: `gamemode/systems/dynamic_prop_ambience/client/cl_runtime.lua`
    - Server replicated enable control: `gamemode/systems/dynamic_prop_ambience/server/sv_control.lua`
  - Client mute control: `dpa_cl_mutesounds 0/1`
  - Server enable control: `dpa_sv_enabled 0/1`
  - Local client blacklist command: `dpa_blacklist_addprop <model keyword>`

All Lua remains under `gamemode/`; `content/` contains assets only.

## Half-Life 2 Beta content trilogy

- https://steamcommunity.com/sharedfiles/filedetails/?id=3747105265
  - Steam title: `Half-Life 2 Beta Content: Part 1 (models, sounds, textures)`
  - Source payload: 44,670 files, 3,745,608,014 bytes.
- https://steamcommunity.com/sharedfiles/filedetails/?id=3747108471
  - Steam title: `Half-Life 2 Beta Content: Part 2 (textures)`
  - Source payload: 14,859 files, 3,429,485,277 bytes.
- https://steamcommunity.com/sharedfiles/filedetails/?id=3747120225
  - Steam title: `Half-Life 2 Beta Content: Part 3 (particles, textures)`
  - Source payload: 5,827 files, 1,062,772,431 bytes.

The three packs contribute 64,599 unique content paths. All paths are present under `content/`.

Existing customized gamemode assets were preserved when a pack supplied a different file at the same path. This protected previously integrated voice replacements, weapon materials, UI assets, and particle files. Pack-to-pack duplicate paths were byte-identical.

All 107 PCF files from Part 3 are registered through:

- `gamemode/effects/particles/sh_beta_content_pack_particles.lua`

The registration module is loaded as shared Lua and delivered to clients through `gamemode/config/sh_module_manifest.lua`.

The packs contain no Lua and no maps. `content/` remains Lua-free.

## Removed systems

The following previously integrated client/gameplay systems were removed from the gamemode:

- Dynamic Player Height
- First-Person Body

Their Lua folders, manifest entries, and obsolete tool-menu cleanup hooks were deleted. No files for either system remain under `gamemode/`.

## Historical weapon removal

All custom weapons were removed at this stage of development. A later selective integration restored the approved classes from Workshop item `254077907`.

Removed:

- All 13 `weapon_hl2b_*` SWEP definitions
- RPG and sticky-bomb scripted entities
- Weapon/entity registries and sticky-bomb hooks
- Weapon loadout and ammunition grants
- Weapon-only hand systems
- Weapon-light integration modules that were later removed with BetterLights
- Weapon/ammunition HUD logic
- Weapon models, materials, sounds, icons, scopes, sprites, particles, projectiles, ammunition models, and related content assets

The former unarmed-loadout state was superseded by role-specific spawn loadouts. `PlayerLoadout` still begins with `StripWeapons()` and `RemoveAllAmmo()` before granting the current role loadout.

Two human-character texture files named `ammo_sheet.vmt` and `ammo_sheet.vtf` remain under `materials/models/humans/male/`. They are player-model materials rather than weapon assets and were retained to avoid breaking character textures.

A full deletion manifest is recorded in `REMOVED_WEAPONS.md`.

## Selective Half-Life 2 Beta SWEP integration

- https://steamcommunity.com/sharedfiles/filedetails/?id=254077907
  - Downloaded and integrated from the Garry's Mod Workshop.
  - Lua is stored under `gamemode/entities/`; `content/` remains Lua-free.

### Registered SWEPs

- `weapon_bp_ar1`
- `weapon_bp_cocktail`
- `weapon_bp_flaregun`
- `weapon_bp_hmg1`
- `weapon_bp_hopwire`
- `weapon_bp_iceaxe`
- `weapon_bp_immolator`
- `weapon_bp_oicw`
- `weapon_bp_rlauncher`
- `weapon_bp_shotgun`
- `weapon_bp_smg2`
- `weapon_bp_smg3`
- `weapon_bp_sniper`

All registered SWEPs force `SWEP.UseHands = false`. `GM:PlayerLoadout` grants only the weapons and reserve ammunition assigned to the player's randomized role. All 13 registered weapon classes remain available through rotating or exact authored world-pickup points.

### Fully excluded SWEPs and unique models/materials

- `weapon_bp_alyxgun`
- `weapon_bp_annabelle`
- `weapon_bp_binoculars`
- `weapon_bp_cubemap`
- `weapon_bp_irifle`
- `weapon_bp_manhack`
- `weapon_bp_radio`
- `weapon_bp_launcher`
- `weapon_bp_stickylauncher`
- `weapon_bp_bbcrem`

Shared assets required by allowed weapons were retained. Examples include the hopwire world model and rocket-ammo model.

### SWEP Lua excluded while models/materials remain

- `weapon_bp_flamethrower`
- `weapon_cb_hopwire`
- `weapon_bp_rtboicw`

### Registered support entities

Ten ammo entities and three projectile entities are registered from `gamemode/entities/scripted/`. Sandbox spawnability is disabled; the ammo entities are used by weapons and by the managed world pickup rotation.

## Impact, viewbob, gibbing, and headcrab systems

- https://steamcommunity.com/sharedfiles/filedetails/?id=2511367699
  - Steam title: `GoldSrc Impact Effects`
  - Previously integrated; later removed completely, including runtime, decals, particles, localization, and sounds.
- https://steamcommunity.com/sharedfiles/filedetails/?id=3635754567
  - Steam title: `HL 2 Beta / HL 1 WON / CS: Source Viewbobbing {REUPLOAD}`
  - Previously integrated; later removed completely from the gamemode.
- https://steamcommunity.com/sharedfiles/filedetails/?id=3513887958
  - Steam title: `HL2 Themed Gibbing`
  - Shared, client, and server runtime integrated under `gamemode/effects/gibbing/`.
  - Support entity `sent_spectate` is registered as non-spawnable.
  - The Sandbox options panel was omitted.
- https://steamcommunity.com/sharedfiles/filedetails/?id=2998424650
  - Steam title: `Headcrab Takeover (Zombie Overhaul)`
  - Runtime integrated under `gamemode/systems/headcrab_takeover/`.
  - Zombie/NPC models, transformation models, materials, and sounds are installed under `content/`.
  - Support child entities `headcrabbonemerge`, `takeoveranimation`, and `takeoverhitbox` are registered as non-spawnable.
  - The embedded Sandbox settings panels were removed.
- https://steamcommunity.com/sharedfiles/filedetails/?id=3672014188
  - Steam title: `Headcrab Detaching Improved`
  - Server runtime integrated under `gamemode/systems/headcrab_detaching/`.
  - The forced-detach context property was omitted.
  - This URL appeared twice in the request and was downloaded/integrated once.

### NPC and playermodel handling

The five linked addons contain no `player_manager.AddValidModel`, `PlayerOptionsModel`, or `models/player/` payloads. No playermodel registrations or playermodel assets were added from these addons.

The NPC-related payload comes from Headcrab Takeover: zombie/NPC replacement models plus three scripted child/helper entities. The source addons contain no standalone children-specific NPC pack and no new `list.Set("NPC", ...)` registrations.

All Lua remains under `gamemode/`; `content/` remains Lua-free.

## Runtime repair pass

Original sources re-downloaded for this repair:

- `1077528956` — original beta HUD
- `3597784225` — BetterLights
- `254077907` — Half-Life 2 Beta SWEP pack
- `1360233031` — Half-Life SWEPs; its selectively integrated Gauss model/material payload was later removed with the Tau Cannon

Repairs applied:

- Restored the full original HUD layout, including health, armor, clip ammo, reserve ammo, secondary ammo, bar, blank, and digit elements.
- Preserved `ARMOR` in place of the HEV label.
- Preserved Resistance yellow and Combine red HUD colors.
- Forced the default GMod/HL2 crosshair visible for every registered SWEP.
- BetterLights was restored during an earlier repair pass and was later removed completely at the user's request.
- Rewrote malformed decal VMTs and corrected 3,951 malformed `%keywords` entries from the beta content packs.
- Converted unsupported legacy `Eyeball` and `Predator` shaders to supported shaders.
- Removed the duplicate `$envmap` key from the metrocop material.
- Added NoLOD/NoMip flags to one-mip VTF files that lacked them.
- Restored missing external material dependencies for glueblob, Annabelle, missile launcher, and Brickbat Cremator model references without restoring their excluded SWEP classes or model files.
- Added `concrete/concreteafloor009a.vtf` as a compatible fallback.
- Added the missing SMG3 `magazine_normal.vtf` alias.
- Replaced missing `c_arms_conscriptnew.mdl` registrations with the installed gasmask c-arms model.
- Changed `sent_bp_rpgpiercing` and `sent_bp_hopwire` from `base_gmodentity` to `base_anim`.
- Made flare creation server-only and validated the created entity before use.

The running GMod client at repair time started before these changes and must be restarted to load them.

## Fall damage and movement defaults

- `mp_falldamage` is enforced to `1`, enabling realistic Source fall damage.
- Custom walk, run, slow-walk, and crouched-walk overrides were removed.
- Player movement speeds now come from the Sandbox/player-manager defaults.
- GoldSrc bullet and gun impact particle effects were removed completely.


## Default bullet decals

The custom bullet-decal scaling script is absent. Weapons use Source/Garry's Mod `FireBullets` impact handling.

An extended investigation found loose gamemode copies of the built-in `scorch1`–`scorch3`, `scorchfade`, and `smscorch1`–`smscorch3` decal families. Their paths collide exactly with materials in the mounted HL2/Garry's Mod VPKs, and their texture hashes differ from the mounted defaults. These loose collision files were removed so engine decal lookup resolves to the mounted originals. A single texture-free `scorch3model.vmt` support definition remains because Valve's mounted `scorch3.vmt` references that path while no installed Source VPK supplies it; it uses the mounted default `Decals/scorch3` texture.

Previously removed standard-impact overrides include the material-specific `shot1`–`shot5`, `bproof1`, and `break1`–`break3` families. Decorative/map decals, blood decals, cracks, posters, doors, `decalhole001a`, and the non-colliding environmental `scorchsoot1a` asset remain.

## Guard Gun and Tau Cannon removed

- `weapon_bp_guardgun`, `weapon_bp_taucannon`, and `bp_guard_ammo` are no longer registered or included in the managed pickup rotation.
- Their dedicated Lua effects, icons, view/world models, model materials, sounds, and `cguard_fx.pcf` were removed after a reverse dependency audit found no non-target runtime or compiled-model users.
- Shared assets outside that closed dependency set remain installed, including the player-hand material used by other compiled models.

## Viewbob removed

The custom viewbob system remains removed. The gamemode uses the default Garry's Mod camera and weapon-view movement behavior.

## C-hands remain disabled

- All `player_manager.AddValidHands` registrations remain removed.
- Every registered SWEP uses `SWEP.UseHands = false`.
- The retained `v_hand_sheet` material family remains available for other compiled model dependencies without restoring any player hand registration or gasmask c-arm model.

## Bullet-impact investigation

- Current gun SWEPs contain no `util.Decal`, `util.DecalEx`, `game.AddDecal`, or `DoImpactEffect` override.
- Their inherited `weapon_base:ShootBullet` path builds a normal bullet table and calls `Entity:FireBullets`.
- The only explicit `Scorch` call remaining in gamemode Lua belongs to the Molotov entity; it now resolves to the mounted default scorch material.
- BetterLights formerly hooked bullet firing for dynamic illumination and did not place decals; the system has since been removed completely.
- Workshop item `254077907` contains no decal material family or decal registry.
- The formerly integrated GoldSrc impact addon is absent from the current Workshop subscription/content set; its archived client convar is stale configuration.
- `_di_decalreplacements.pcf` references `redglowfade` and does not define the default surface-impact particle names.
- The screenshot shows small normal bullet holes alongside the oversized black marks, consistent with an additional scorch layer rather than enlarged normal surface bullet holes.

## Automatic teams, randomized roles, and world pickups

Team and class selection UI/networking were removed.

- New players are assigned to the smaller team; ties alternate between Resistance and Combine.
- Existing players keep their team while the difference is at most one player. A player on an overfilled team is moved to the smaller team at their next respawn.
- A role is randomized on every spawn from the player's current team.
- The immediately previous role is excluded, guaranteeing a different role on the next spawn while the team still has multiple roles.
- Manual team joining and the team-selection key are disabled.

Role spawn configuration:

- Citizen: 0 armor, `weapon_bp_smg2`, `weapon_bp_cocktail`
- Refugee: 0 armor, `weapon_bp_smg3`, `weapon_bp_cocktail`
- Conscript: 50 armor, `weapon_bp_ar1`
- Metropolice: 65 armor, `weapon_bp_smg3`
- Infantry: 75 armor, `weapon_bp_oicw`
- Breacher: 75 armor, `weapon_bp_shotgun`

The server-managed pickup system is implemented in `gamemode/systems/world_pickups/server/sv_world_pickups.lua`.

- Pickup positions are loaded exclusively from authored per-map editor data.
- Authored points are validated for flat support, clear pickup space, non-moving geometry, and absence of water/slime.
- Initial rotating points cover missing weapon classes first. Full simultaneous coverage requires at least 13 suitably configured weapon points.
- Every non-melee weapon is paired with its actual registered ammo pickup.
- The Ice Axe is paired with a randomized ammo pickup selected only from ammunition used by current weapons.
- Taking either member consumes the weapon/ammo pair as one slot.
- The slot respawns after 120 seconds with a different weapon and, whenever possible, a different ammo type.
- Health kits and armor batteries use separate spread-out slots and respawn after 180 seconds.
- Weapon/ammo pair centers remain 36 units apart at each authored point.
- Water and slime are rejected across the complete pair footprint, at multiple heights, and again after each entity is spawned.
- Managed weapons, ammo, health kits, and armor batteries use normal awake VPhysics with gravity enabled, allowing them to settle naturally onto the validated floor.
- The authored set rebuilds after map initialization, editor changes, and `PostCleanupMap`.

## Gameplay defaults and pickup ESP

- BetterLights, Step Dust, and IK Foot were removed from runtime, manifest delivery, and dedicated content.
- `mp_flashlight` is enforced to `1`, and `GM:PlayerSwitchFlashlight` allows normal flashlight use.
- `crosshair 1` is enforced clientside every two seconds and after initialization/reload.
- `GM:CanPlayerSuicide` allows the standard `kill` command.
- The Plasma pickup (`bp_immolator_ammo`) is tinted green at entity initialization.
- Managed weapon, ammo, health, armor, and regular-zombie entities expose testing ESP metadata. Their through-wall halos, labels, slot IDs, and distances are rendered only while the visual spawn editor is open.
- The temporary spawn-only auto-unstuck system was removed completely.

## Authored visual pickup editor

Procedural and randomized map-position generation was removed. The world pickup system now spawns only from per-map points authored through the visual editor.

Editor access:

- Run `dmb_spawn_editor` or press `F6` as an administrator.
- Left mouse places the selected point on the aimed floor.
- Right mouse removes the aimed point.
- `R` cycles Weapon + Ammo, Health, Armor, Regular Zombie, and Custom Player Spawn point types.
- Mouse wheel cycles Rotating mode and every current weapon class.
- `E` applies the current type, weapon selection, and facing direction to the aimed point.
- Run `dmb_spawn_editor_clear yes` to delete every authored point for the current map.

Editor behavior:

- All points are shown as 3D wireframe markers with IDs and labels.
- A live crosshair preview indicates the proposed placement surface.
- Weapon-coverage status shows how many of the 13 current weapon classes can spawn simultaneously.
- Rotating weapon points fill missing weapon classes first during the initial map spawn.
- Exact weapon points always spawn their selected weapon and automatically pair it with matching ammo.
- Ice Axe points receive randomized ammo drawn only from ammo types used by current weapons.
- Health, armor, regular-zombie, and custom player-spawn points are authored through the same editor.
- Points save immediately to `data/deathmatchbeta/spawnpoints/<map>.json`.
- `d4_streetwar_01` now ships with a permanent authored default under `data_static/deathmatchbeta/spawnpoints/d4_streetwar_01.json`; the requested `f4_streetwar_01` alias ships beside it with the same coordinates.
- Both defaults contain 65 authored points: 19 rotating weapon/ammo slots, 14 health slots, 12 armor slots, and 20 custom player spawns.
- An existing runtime file in `garrysmod/data/deathmatchbeta/spawnpoints/` remains authoritative and editable. When that file is missing, the server loads the packaged default and seeds a fresh runtime copy automatically.
- Saved points are revalidated for floor slope, support, clearance, moving geometry, water, and slime before runtime spawning.
- Weapon/ammo pairs retain normal awake physics and respawn after 120 seconds; health/armor resources respawn after 180 seconds.
- Each Zombie point starts a 60-second timer, creates exactly one regular `npc_zombie`, and will not create another while that point's zombie is alive. After the managed zombie dies or is removed, that point waits 60 seconds before spawning its replacement.
- Rotating points choose a different weapon on respawn; exact points respawn their configured weapon.
- No navmesh, player-spawn ring, world-bounds, or random-location search remains.

## Rocket-ammo model

Both player self-explosion console commands are removed. The Hopwire entity's internal `ent:Fire("explode", ...)` input remains because it is projectile behavior rather than a player command.

- The explosion remains self-only: the command applies one `DamageInfo` directly to the issuing player and does not use `util.BlastDamage`, radius searches, or any radius-damage API.
- `bp_rocket_ammo` uses `models/items/ml_missile.mdl`, the packaged loose-rocket pickup model whose compiled source/model references are `ML_Missle_ref.smd` and `Items/ml_grenade01`.
- The rocket model is declared in the shared entity definition, assigned server-side during initialization, checked client-side before drawing, and defensively reapplied by the managed pickup spawner after entity creation.
- The complete `ml_missile` model family and `materials/models/items/ml_grenade.*` dependencies remain in gamemode content.

## Editor-only pickup ESP and empty-weapon removal

- Spawned-item ESP has no independent always-on toggle. It checks `DMB.SpawnEditor.IsActive()` and renders only while the administrator visual spawn editor is open.
- Closing the editor immediately disables pickup halos and labels.
- Empty guns, launchers, the Immolator, and the Ice Axe remain in inventory.
- Only `weapon_bp_cocktail` and `weapon_bp_hopwire` are removed when their matching reserve ammo reaches zero.
- Newly equipped throwables receive a 0.75-second initialization grace period.
- Empty throwable state must remain true for 0.2 seconds before removal, allowing the final thrown entity to finish spawning.

## Touch pickup and custom player spawns

- Managed weapons and matching ammo are collected immediately when a living player physically overlaps their world bounds; pressing `E` is unnecessary.
- Managed weapon pickup is explicitly allowed through `PlayerCanPickupWeapon`, and the server calls `Player:PickupWeapon` on contact.
- Managed ammo uses its existing pickup logic immediately on contact.
- The visual editor includes five point types: Weapon + Ammo, Health, Armor, Regular Zombie, and Custom Player Spawn.
- Custom player spawns use a 32-by-32-by-72 standing hull, floor-support checks, slope checks, moving-geometry rejection, and water/slime rejection.
- Valid authored player spawns create invisible `info_target` spawn nodes.
- When at least one valid authored player spawn exists, `GM:PlayerSelectSpawn` uses only authored points. Native map spawns remain the fallback when no custom points exist.
- While the editor is open, native map spawn entities are shown as pink player-hull ESP markers labeled with their entity class.
- Authored player spawns are shown as purple editable player-hull markers with facing-direction lines.
- Native map spawn ESP is informational and cannot be selected, changed, or deleted by the editor.
- Zombie and player-spawn points are stored in the same per-map JSON file as weapon, health, and armor points.
- Zombie points use an orange 32-by-32-by-72 standing hull with a facing-direction line; spawned managed zombies receive matching orange editor-only halos and labels.

## Respawn timing, spawn protection, and client sound cues

- Player death sets `DMBRespawnAt` from the replicated `dmb_respawn_delay` convar; the native Start New Game default remains ten seconds and `PlayerDeathThink` cannot respawn the player earlier.
- Every initial spawn and respawn starts protection for `dmb_spawn_protection_time`; the native default remains one second and zero disables the protection window cleanly.
- While protection is active, the server sets `DMBSpawnProtected`, freezes the player, blocks all damage, clears movement/buttons in `StartCommand`, and locks view angles for the configured window.
- The client mirrors the lock in `CreateMove`, preventing local movement, attacks, and mouse-look prediction during protection.
- Protection timers use per-spawn tokens so an older timer cannot unlock a newer spawn.
- Death cancels the active lock without playing the completion cue.
- Initial connection spawns complete their configured protection silently.
- A true death marks the next spawn as a respawn; after that respawn's configured protection ends, `buttons/combine_button7.wav` plays locally for that player.
- When the pre-round countdown reaches zero, the server broadcasts `DMB_RoundStarted` after releasing the round freeze and every connected client plays `buttons/combine_button7.wav`.
- When an empty Molotov or Hopwire weapon is removed from a living player's inventory, the server sends a private notification and that client plays `common/warning.wav`.
- Both sounds are mounted in `sourceengine/hl2_sound_misc_dir.vpk`; no duplicate gamemode sound file is included.

## Round system, scoring, results, and beta-HUD timers

- A server-authoritative state machine cycles through configurable countdown, active, and result phases. Native defaults remain ten seconds, ten minutes, and eight seconds respectively.
- Living players are frozen during countdown and results; movement/attack inputs are cleared on server and client prediction. Spawn protection and round freezes share `DMB.RefreshPlayerFreeze` so one system cannot release the other.
- Enemy player kills award one point to the attacker's faction. Suicides, team kills, environmental deaths, zombie deaths, and zombie kills award no team points.
- Zombie/headcrab kills are tracked separately per player through `DMB_RoundZombieKills` and appear as `Z` on the scoreboard and in round results.
- `dmb_score_limit` can end an active round early; zero keeps time-only endings. Ties remain valid results.
- The result phase publishes the winning faction or draw, final Resistance/Combine scores, end reason, and the top player for each team with round kills, deaths, and zombie kills.
- A Steam 2004 result panel remains visible for the configured result duration, then the next countdown begins automatically.
- The server still broadcasts `DMB_RoundStarted` after releasing the countdown freeze and `DMB_RoundEnded` immediately before results. Existing Combine-button and warning-bell cues remain intact.
- Round state remains unnumbered and is published through `DMB_RoundPhase` and `DMB_RoundEndsAt`; team scores use `DMB_ResistanceScore` and `DMB_CombineScore`.
- The beta HUD keeps only the bare top-center `MM:SS` timer with no score labels, round title, or round number. The dead-player timer retains `RESPAWN IN`.
- The separate top-right faction/class card and its Roboto fonts remain removed.

## Default weapon selector and C-key team menu

- The custom Derma weapon selector was removed completely and the stock Source/Garry's Mod `CHudWeaponSelection` is visible again.
- The stock selector's boxes and text are engine-owned and cannot be recolored per team reliably from gamemode Lua.
- The stock selector does call each SWEP's `DrawWeaponSelection`, so all 15 gamemode weapon icons are tinted dynamically using the current team color: Resistance yellow or Combine red.
- A client reload cleanup removes the old custom selector panel and hooks before restoring the default selector.
- Pressing `C` opens a completely transparent team-selection overlay using `materials/deathmatchbeta/team_resistance.png` and `materials/deathmatchbeta/team_combine.png` as the only visible buttons.
- Pressing `C` again closes the focused overlay through its VGUI key handler or raw key-edge fallback. The global C hook opens only when the menu is closed, and a short debounce prevents the same press from reopening it. `Escape` also closes it.
- The overlay has no frame, title bar, background, cards, borders, title, subtitle, or class list.
- Hovering a faction image smoothly raises its opacity and scales it up by four percent while preserving its source aspect ratio.
- Each team shows a zero-padded two-digit player count rendered from the existing beta-HUD number textures, plus minimal status text in that team's HUD color.
- Team classes remain randomized on spawn; the menu selects only Resistance or Combine.
- During an active round, clicking a different team queues the move and tells the player that it will take effect next round.
- During the pre-round countdown, the same selection is queued for the upcoming round start.
- Queued requests are projected together before acceptance so the resulting teams remain within a one-player imbalance.
- At the countdown-to-active transition, queued players are moved, assigned a fresh randomized role, and respawned if alive.
- Clicking the current team while another team is queued cancels the queued switch.
- The standard `jointeam` path remains blocked by `GM:PlayerCanJoinTeam`; only the validated menu request can queue a switch.

## Steam 2004 Derma skin and scoreboard

- https://steamcommunity.com/sharedfiles/filedetails/?id=3321557660
  - Steam title: `Steam 2004 Derma Skin`
  - The exact `steamgreen.lua` skin source, its `DProperties` compatibility override, UI Skin Manager controls, GWEN atlas, and four skin-exclusive materials were integrated into the gamemode.
  - `GM:ForceDermaSkin()` now returns `Steam 2004` directly, the matching hook remains registered, and existing Derma panels are refreshed and assigned the skin after load/reload.
  - The engine chat UI is suppressed and replaced by the custom Steam 2004-skinned chatbox documented below.
  - The original Linux case mismatch for `bottomRightGripet.png` was corrected to the packaged lowercase filename.
  - The custom scoreboard uses the registered skin's actual `DFrame`, `DListView`, scrollbar, button, border, selection, and olive/green palette behavior. Its title is the live server name from `GetHostName()`.
  - Tab shows two team panes with player name, randomized role, strictly `ALIVE`/`DEAD` status, current-round player kills, deaths, zombie kills, and ping/BOT. Each pane also shows its current team score, and bots otherwise count as normal players.
  - Team colors appear only as narrow Resistance/Combine accents so the scoreboard remains visually faithful to the Steam 2004 skin.

## Hopwire animation timer repair

- `weapon_bp_hopwire` no longer calls `ResetAnim` from a delayed timer after the weapon may have been removed.
- Both throw modes capture the weapon entity and call `SendWeaponAnim(ACT_VM_DRAW)` only while it remains valid.
- Delayed Hopwire collision-group changes also check projectile validity before running.

## Shuffled round and victory music system

- The client starts a shuffled 14-track `beta_music` playlist when the round phase becomes `active` and stops/invalidates that channel when the round ends or leaves the active phase.
- The removed Combine March and Suit Song tracks are absent from both the folder and the active-round rotation.
- Music volume reads replicated `dmb_music_volume`; the native Start New Game default remains `0.20`, and live changes update both gameplay and victory channels.
- Active-round tracks play one after another without repeating until all 14 entries have been used; a reshuffle avoids placing the previous cycle's last track first.
- `sound.PlayFile` uses `noplay noblock`, one gameplay channel plus one isolated result channel, and generation tokens invalidate stale asynchronous callbacks.
- Death pauses only the active-round channel. Respawn resumes that same channel at its previous position.
- Round end stops the active-round channel immediately. During the result phase, Combine victory plays `combinewin.mp3`, Resistance victory plays `resistancewin.mp3`, and a draw uses the existing warning-bell cue.
- Victory music stops when the result phase ends, when a new active round begins, or when the client reloads.
- Joining during an active round starts the shuffled playlist. Joining during an in-progress result phase receives the current result and starts the matching victory track if time remains.

Measured active-round track durations in seconds:

- `hl2_song3.mp3` — `61.946667`
- `hl2_song14.mp3` — `262.306667`
- `hl2_song15.mp3` — `85.681633`
- `hl2_song16.mp3` — `175.496417`
- `hl2_song19.mp3` — `48.134966`
- `hl2_song2.mp3` — `86.219478`
- `hl2_song20_submix0.mp3` — `61.946667`
- `hl2_song20_submix4.mp3` — `63.613333`
- `hl2_song29.mp3` — `110.132245`
- `hl2_song31.mp3` — `87.875918`
- `hl2_song32.mp3` — `60.720181`
- `hl2_song33.mp3` — `103.636871`
- `hl2_song4.mp3` — `50.410522`
- `hl2_song6.mp3` — `129.300000`

Measured victory-track durations in seconds:

- `combinewin.mp3` — `85.297833`
- `resistancewin.mp3` — `58.178027`

## Steam 2004 voice chat cards

- The old empty `GM:PlayerStartVoice` / `GM:PlayerEndVoice` overrides and the voice-panel removal hook were removed.
- The base `CreateVoiceVGUI` hook is disabled and replaced with a custom `DMBVoiceNotify` panel stack.
- Each speaking player receives a Steam 2004-styled beveled card using the registered olive palette, Tahoma typography, team-color accent, Steam avatar, randomized role or dead/muted status, and a smoothed live voice-volume meter.
- Cards appear in the upper-right HUD area, stack vertically, and fade out over 0.35 seconds after speech ends.
- The custom cards preserve the existing proximity-voice filtering and volume scaling; the proximity system's `PlayerEndVoice` hook still resets voice volume normally.
- Team-selection result packets are still consumed, while all `[Team Selection]` chatbox messages were removed.

## Steam 2004 chatbox

- The engine chat UI is suppressed through `GM:StartChat()` returning `true` and replaced with a Steam 2004-skinned `DFrame`.
- The open chatbox uses the registered Steam 2004 frame, inset olive history area, skinned `DTextEntry`, Tahoma text, classic beveled borders, and the skin's highlight/selection palette.
- Global chat and team chat remain available through `say` and `say_team`; the title changes between `CHAT` and `TEAM CHAT`.
- Player messages preserve dead/team labels, team-colored names, Garry's Mod text filtering, console/system messages, and messages emitted through `chat.AddText`.
- Tab completion uses `GM:OnChatTab`, Up/Down navigate sent-message history, Enter sends, and Escape closes.
- When the full chatbox is closed, the six most recent messages appear as text only with no panel, border, inset, or background for six seconds and fade over two seconds.
- The custom history keeps the latest 200 messages and the latest 50 sent inputs.

## Native Start New Game configuration

- `deathmatchbeta.txt` contains a native Garry's Mod `settings` table; no custom settings window, context-menu settings panel, or `dmb_settings` command exists.
- The options appear directly in the Start New Game map-selection screen for local multiplayer and single-player hosting.
- Twenty-four replicated/archive convars cover round timings, score limit, friendly fire, respawn/protection, safe spawns, pickup cooldowns, zombie behavior, smart-bot quota/difficulty, music volume, round results, killfeed, and spectator HUD.
- Server Lua creates missing convars only as a fallback and clamps every runtime read to its declared range.

## Smart safe-spawn selection

- Authored player spawns remain authoritative whenever at least one valid authored point exists; native map spawns remain the fallback.
- `DMB.SelectSafeSpawn` scores every candidate using enemy distance and line of sight, nearby zombies/headcrabs, recent deaths, recent use, teammate proximity, standing clearance, and nearby explosives/projectiles.
- Human players and managed bots use the same selector and safety history. `dmb_safe_spawns` can disable scoring, while `dmb_safe_spawn_enemy_radius` controls enemy-proximity weighting.

## Active-round zombie lifecycle

- Authored points create only regular `npc_zombie` entities and never fast zombies, poison zombies, or zombines.
- Zombie timers run only during active rounds. Countdown/results remove managed zombies and pause their timers; active play resumes them.
- A live zombie removed by a round transition restarts from the full configured delay. A vacant point with a partially elapsed timer preserves its remaining time.
- `dmb_zombie_enabled`, `dmb_zombie_respawn_time`, and `dmb_zombie_max` control the system. The live population self-corrects when the maximum is lowered.
- Every managed zombie explicitly hates both factions, including human players and bots. Zombie kills remain separate from team scoring.

## Dead-player teammate spectating

- After the brief gib camera, dead human players automatically observe a living teammate.
- Primary attack selects the next teammate, secondary attack selects the previous teammate, and reload toggles chase/first-person views.
- Invalid, dead, disconnected, or team-changed targets are replaced automatically; no living teammate falls back to roaming mode.
- The spectator HUD shows observed name, randomized role, camera mode, and controls while preserving the existing beta respawn timer.

## Smart player bots

- Managed bots are actual `Player` entities created through `player.CreateNextBot` and controlled through the supported `StartCommand` hook.
- They count normally in player totals, team balance, score, deaths, scoreboard rows, safe-spawn selection, pickups, randomized roles, and loadouts.
- The quota fills toward `dmb_bots_target_players`, respects `dmb_bots_max`, accounts for humans and externally created bots, and removes the weakest managed bots first when shrinking.
- Difficulty controls reaction time, aim error, and aggression. Bots choose range-appropriate weapons, reload, avoid close explosive shots, ignore spawn-protected enemies, strafe, jump around obstacles, and recover from stuck movement.
- Without a combat target, bots seek needed health, armor, ammo, or weapons and otherwise regroup with a living teammate.
- Bots fight opposing players and neutral zombies/headcrabs. Zombie kills remain tracked separately from faction score.

## Custom killfeed

- The Steam 2004 killfeed replaces `CHudDeathNotice` while enabled and distinguishes enemy player kills, team kills, suicides, environmental deaths, zombie-caused deaths, and zombie/headcrab kills.
- `dmb_show_killfeed` and `dmb_killfeed_time` are native host settings.

## Administrator commands

- `dmb_round_force_start` and `dmb_round_force_end` control round state.
- `dmb_spawns_reload`, `dmb_spawns_validate`, and `dmb_spawns_invalid` reload or inspect authored points without creating test entities.
- `dmb_spawns_export` writes a timestamped backup under `data/deathmatchbeta/exports/`.
- `dmb_spawns_import <filename>` reads a safe basename from `data/deathmatchbeta/imports/` or `exports/`, rejects path traversal and wrong-map files, exports a backup, then reloads.
- `dmb_managed_counts` reports managed weapon, ammo, health, armor, zombie, player-spawn, and bot counts.
- `dmb_zombies_clear` removes managed zombies and resets their timers; `dmb_bots_refresh` reapplies the current managed-bot quota.
- Invalid authored points appear red in the visual editor with their exact validation reason.

## Published gamemode release

- Workshop item: https://steamcommunity.com/sharedfiles/filedetails/?id=3774792809
- Published title: `Deathmatch: Beta`.
- Steam's authenticated publisher reports a 251.8 MB item.
- The current GMA is 264,024,382 bytes with SHA-256 `bb0905eb3e05237b67459910e32666ef45bd1a386a42066f4147b7d9858beb25`.
- The extracted GMA contains 1,738 files and matched the clean staging tree with zero missing paths, zero extra paths, and zero hash differences.
- Permanent authored points for `d4_streetwar_01` are packaged as `gamemode/systems/world_pickups/server/static/d4_streetwar_01.lua` (86 points). A missing or corrupt writable file under `data/deathmatchbeta/spawnpoints/` is restored from that module. The raw `data_static/` JSON remains the source copy for development.
- Native grenade effects are bound through `m_pMainGlow` and `m_pGlowTrail` to the grenade lifecycle with `Entity:DeleteOnRemove`, with an explicit `CallOnRemove` fallback. Live regression tests covered normal detonation and a pickup-reset detonation; both removed the grenade, glow, and trail.
- Steam created the item hidden, which is the default state for a new `gmpublish create` upload.

