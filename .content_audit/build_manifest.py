from __future__ import annotations

import json
import re
import sys
from collections import Counter, defaultdict, deque
from pathlib import Path

ROOT = Path.cwd()
CONTENT = ROOT / "content"
AUDIT = ROOT / ".content_audit"
BASE_PATHS = set((AUDIT / "base_vpk_paths.txt").read_text().splitlines())
MODEL_MATERIALS = json.loads((AUDIT / "model_materials.json").read_text())

files: dict[str, Path] = {}
for path in CONTENT.rglob("*"):
    if path.is_file():
        rel = path.relative_to(CONTENT).as_posix().lower()
        if rel in files:
            raise RuntimeError(f"Case-colliding content path: {rel}")
        files[rel] = path

keep: set[str] = set()
reasons: dict[str, set[str]] = defaultdict(set)
allow_collision: set[str] = set()


def mark(rel: str, reason: str, *, collision_ok: bool = False) -> bool:
    rel = rel.replace("\\", "/").lstrip("/").lower()
    if rel not in files:
        return False
    if rel in BASE_PATHS and not collision_ok:
        return False
    added = rel not in keep
    keep.add(rel)
    reasons[rel].add(reason)
    if collision_ok:
        allow_collision.add(rel)
    return added


def mark_prefix(prefix: str, reason: str, *, collision_ok: bool = False) -> None:
    prefix = prefix.lower()
    for rel in files:
        if rel.startswith(prefix):
            mark(rel, reason, collision_ok=collision_ok)



# Preserve every zombie/headcrab replacement sound family, as explicitly requested.
for prefix in (
    "sound/npc/zombie/",
    "sound/npc/zombie_poison/",
    "sound/npc/zombine/",
    "sound/npc/fast_zombie/",
    "sound/npc/headcrab/",
    "sound/npc/headcrab_fast/",
    "sound/npc/headcrab_poison/",
):
    mark_prefix(prefix, "user-protected zombie/headcrab replacement sound", collision_ok=True)

# Preserve the regular-zombie replacement model families. Other stock-path model overrides are excluded.
for prefix in (
    "models/zombie/classic.",
    "models/zombie/classic_legs.",
    "models/zombie/classic_torso.",
    "models/zombie/anims_classic.",
    "models/zombie/anims_classic_torso.",
):
    mark_prefix(prefix, "user-protected regular-zombie replacement", collision_ok=True)

# GMod's mounted pupil materials still use the unsupported legacy "Eyeball"
# shader. Keep these tiny local compatibility overrides for the embedded
# Group04C female player models.
for rel in (
    "materials/models/humans/female/pupil_l.vmt",
    "materials/models/humans/female/pupil_r.vmt",
):
    mark(rel, "compatibility override for unsupported legacy Eyeball shader", collision_ok=True)

# Workshop item 1360233031 supplies the exact crosshair sprite used by the
# imported HL2 Beta weapon pack. Keep this local pair even when mounted content
# exposes the same stock-path names.
for rel in (
    "materials/hl1/sprites/crosshairs.vmt",
    "materials/hl1/sprites/crosshairs.vtf",
):
    mark(rel, "imported Half-Life SWEPs crosshair override", collision_ok=True)

# These exact stock-path replacements were explicitly requested for the
# dropship, attack helicopter, and HL2 Beta interface/sound presentation.
requested_workshop_manifest = AUDIT / "workshop_requested_20260730_embedded_files.json"
if requested_workshop_manifest.is_file():
    requested_workshop_items = json.loads(requested_workshop_manifest.read_text())
    for workshop_id, item in requested_workshop_items.items():
        for entry in item.get("files") or []:
            mark(
                str(entry["path"]),
                f"requested Workshop replacement {workshop_id}",
                collision_ok=True,
            )

# Scan actual runtime Lua, excluding documentation and audit artifacts.
asset_re = re.compile(
    r"(?i)(?:materials/|models/|sound/|particles/)?[A-Za-z0-9_./\\-]+\.(?:mdl|vmt|vtf|wav|mp3|ogg|pcf|png|spr)"
)
material_call_re = re.compile(
    r"(?i)(?:Material|surface\.GetTextureID)\s*\(\s*[\"']([^\"']+)[\"']"
)

runtime_text = ""
for path in sorted((ROOT / "gamemode").rglob("*.lua")):
    # This legacy catalog is intentionally absent from DMB.ModuleFiles. Treating
    # its 80+ PCF names as live references retained unused content and made the
    # exact-system particle audit fail before producing a manifest.
    if path.name == "sh_beta_content_pack_particles.lua":
        continue

    text = path.read_text(errors="ignore")
    runtime_text += "\n" + text

explicit_models: set[str] = set()
explicit_materials: set[str] = set()
explicit_sounds: set[str] = set()
explicit_pcfs: set[str] = set()

for match in asset_re.finditer(runtime_text):
    value = match.group(0).replace("\\", "/").lower().lstrip("/")
    ext = Path(value).suffix.lower()
    if ext == ".mdl":
        if not value.startswith("models/"):
            value = "models/" + value
        explicit_models.add(value)
    elif ext in {".wav", ".mp3", ".ogg"}:
        if not value.startswith("sound/"):
            value = "sound/" + value
        explicit_sounds.add(value)
    elif ext == ".pcf":
        if not value.startswith("particles/"):
            value = "particles/" + value
        explicit_pcfs.add(value)
    elif ext in {".vmt", ".vtf", ".png"}:
        if not value.startswith("materials/"):
            value = "materials/" + value
        explicit_materials.add(value)

for match in material_call_re.finditer(runtime_text):
    value = match.group(1).replace("\\", "/").lower().lstrip("/")
    if value.startswith("!") or value.startswith("_"):
        continue
    if value.endswith(".png"):
        rel = value if value.startswith("materials/") else "materials/" + value
    else:
        value = re.sub(r"\.(?:vmt|vtf)$", "", value)
        rel = (value if value.startswith("materials/") else "materials/" + value) + ".vmt"
    explicit_materials.add(rel)

# Directly referenced sounds are retained only when they are standalone custom assets.
# A stock-path collision deliberately falls back to the mounted original, except protected NPC sounds above.
for rel in sorted(explicit_sounds):
    mark(rel, "explicit runtime sound")

# Resolve literal-prefix audio families assembled with concatenation, such as
# "weapons/1molotov/mtov_break" .. number .. ".wav".
dynamic_audio_re = re.compile(
    r'[\"\']([A-Za-z0-9_./\\-]+)[\"\']\s*\.\..*[\"\']\.(wav|mp3|ogg)[\"\']',
    re.IGNORECASE,
)
for line in runtime_text.splitlines():
    match = dynamic_audio_re.search(line)
    if not match:
        continue
    prefix = match.group(1).replace("\\", "/").lower().lstrip("/")
    suffix = "." + match.group(2).lower()
    if not prefix.startswith("sound/"):
        prefix = "sound/" + prefix
    for rel in files:
        if rel.startswith(prefix) and rel.endswith(suffix):
            mark(rel, f"constructed runtime sound family {prefix}*{suffix}")

# Headcrab Takeover constructs these names from self.zombietype rather than a literal prefix.
if 'self.zombietype .. "idle.wav"' in runtime_text and 'self.zombietype .. "transform.wav"' in runtime_text:
    for rel in files:
        if re.fullmatch(r"sound/npc_[a-z0-9_]+(?:idle|transform)\.wav", rel):
            mark(rel, "headcrab-takeover zombietype sound family")

# cl_round_music.lua stores filenames separately and prepends this directory at playback time.
mark_prefix("sound/beta_music/", "round/victory music constructed at runtime")

for rel in sorted(explicit_pcfs):
    mark(rel, "explicit runtime particle collection")

# Parse each retained custom PCF and retain materials only for particle systems
# named exactly in active Lua, including their child-system closure.
pcf_material_roots: list[tuple[str, bool, str]] = []
quoted_strings = {
    (match.group(1) if match.group(1) is not None else match.group(2)).casefold()
    for match in re.finditer(r'"([^"\r\n]*)"|\'([^\'\r\n]*)\'', runtime_text)
}

sys.path.insert(0, str(AUDIT / "pydeps"))
from srctools.particles import Particle  # type: ignore[import-not-found]

for rel in sorted(explicit_pcfs):
    if rel not in keep or rel not in files:
        continue

    systems = Particle.parse(files[rel].open("rb"))
    pending = deque(name for name in systems if name.casefold() in quoted_strings)
    visited_systems: set[str] = set()

    if not pending:
        raise RuntimeError(f"Retained custom PCF has no exact runtime system reference: {rel}")

    while pending:
        system_name = pending.popleft().casefold()
        if system_name in visited_systems:
            continue
        visited_systems.add(system_name)

        particle = systems.get(system_name)
        if particle is None:
            raise RuntimeError(f"Missing child particle system {system_name!r} in {rel}")

        for child in particle.children:
            pending.append(child.particle)

        option_groups = [particle.options]
        for group_name in ("renderers", "operators", "initializers", "emitters", "forces", "constraints"):
            option_groups.extend(operator.options for operator in getattr(particle, group_name))

        for options in option_groups:
            for option_name, attribute in options.items():
                if "material" not in option_name.casefold():
                    continue
                try:
                    material = attribute.val_str
                except (AttributeError, TypeError, ValueError):
                    continue
                material = str(material).replace("\\", "/").lower().lstrip("/")
                if not material:
                    continue
                if not material.startswith("materials/"):
                    material = "materials/" + material
                if not material.endswith(".vmt"):
                    material += ".vmt"
                pcf_material_roots.append((material, False, f"particle material for {system_name} in {rel}"))

# Model dependency closure.
model_queue: deque[tuple[str, bool, str]] = deque()
for rel in sorted(explicit_models):
    regular = rel.startswith("models/zombie/classic") or rel.startswith("models/zombie/anims_classic")
    model_queue.append((rel, regular, "explicit runtime model"))


seen_models: set[str] = set()
material_roots: deque[tuple[str, bool, str]] = deque(pcf_material_roots)

model_path_re = re.compile(rb"(?i)(?:models[\\/])?[A-Za-z0-9_./\\-]+\.mdl")
audio_path_re = re.compile(rb"(?i)[A-Za-z0-9_./\\-]+\.(?:wav|mp3|ogg)")

while model_queue:
    rel, collision_ok, reason = model_queue.popleft()
    rel = rel.replace("\\", "/").lower()
    if rel in seen_models:
        continue
    seen_models.add(rel)

    if rel not in files:
        continue
    if rel in BASE_PATHS and not collision_ok:
        # The mounted base model remains available; remove the loose replacement.
        continue

    path = files[rel]
    stem = path.stem.lower()
    for sibling in path.parent.iterdir():
        if not sibling.is_file():
            continue
        if sibling.name.lower().startswith(stem + "."):
            sib_rel = sibling.relative_to(CONTENT).as_posix().lower()
            mark(sib_rel, reason + " family", collision_ok=collision_ok)

    # GMod-resolved model materials are authoritative for compiled model references.
    row = MODEL_MATERIALS.get(rel, {})
    for material in row.get("materials") or []:
        material = str(material).replace("\\", "/").lower().lstrip("!")
        if material and material != "___error":
            material_roots.append(("materials/" + material + ".vmt", collision_ok, f"GMod material for {rel}"))

    # Compiled models can include other model families and animation-event sounds.
    data = path.read_bytes()
    for hit in model_path_re.findall(data):
        target = hit.decode("ascii", errors="ignore").replace("\\", "/").lower()
        if not target.startswith("models/"):
            target = "models/" + target
        target_ok = collision_ok and (
            target.startswith("models/zombie/classic")
            or target.startswith("models/zombie/anims_classic")
        )
        model_queue.append((target, target_ok, f"compiled model dependency of {rel}"))

    for hit in audio_path_re.findall(data):
        target = hit.decode("ascii", errors="ignore").replace("\\", "/").lower()
        if not target.startswith("sound/"):
            target = "sound/" + target
        mark(target, f"compiled model sound dependency of {rel}")

# Direct material roots.
for rel in sorted(explicit_materials):
    material_roots.append((rel, False, "explicit runtime material"))

# Regular-zombie material roots reported by GMod receive the replacement exception.
for model_rel in sorted(seen_models):
    if not (model_rel.startswith("models/zombie/classic") or model_rel.startswith("models/zombie/anims_classic")):
        continue
    for material in MODEL_MATERIALS.get(model_rel, {}).get("materials") or []:
        material = str(material).replace("\\", "/").lower().lstrip("!")
        if material and material != "___error":
            material_roots.append(("materials/" + material + ".vmt", True, "regular-zombie material dependency"))

# Resolve VMT -> VMT/VTF closure using actual local paths.
quoted_re = re.compile(r'[\"\']([^\"\']+)[\"\']')
seen_material_roots: set[tuple[str, bool]] = set()
while material_roots:
    rel, collision_ok, reason = material_roots.popleft()
    rel = rel.replace("\\", "/").lower().lstrip("/")
    key = (rel, collision_ok)
    if key in seen_material_roots:
        continue
    seen_material_roots.add(key)
    if rel not in files:
        continue
    if rel in BASE_PATHS and not collision_ok:
        continue
    mark(rel, reason, collision_ok=collision_ok)
    path = files[rel]
    if path.suffix.lower() != ".vmt":
        continue
    text = path.read_text(errors="ignore")
    text = re.sub(r"//.*?$", "", text, flags=re.MULTILINE)
    for raw in quoted_re.findall(text):
        value = raw.strip().replace("\\", "/").lower()
        if not value or value.startswith("$") or value.startswith("_") or value in {"env_cubemap", "1", "0"}:
            continue
        if value.endswith(".vmt"):
            target = value if value.startswith("materials/") else "materials/" + value
            material_roots.append((target, collision_ok, f"VMT include from {rel}"))
            continue
        value = re.sub(r"\.(?:vmt|vtf)$", "", value)
        target_vtf = (value if value.startswith("materials/") else "materials/" + value) + ".vtf"
        if target_vtf in files:
            if target_vtf not in BASE_PATHS or collision_ok:
                mark(target_vtf, f"texture dependency of {rel}", collision_ok=collision_ok)
        target_vmt = (value if value.startswith("materials/") else "materials/" + value) + ".vmt"
        if target_vmt in files:
            material_roots.append((target_vmt, collision_ok, f"material dependency of {rel}"))

# Registered PCFs can reference custom material names in their DMX string tables.
material_stems = {
    rel[len("materials/") :].rsplit(".", 1)[0]: rel
    for rel in files
    if rel.startswith("materials/") and rel.endswith(".vmt")
}
for rel in sorted(keep):
    if not (rel.startswith("particles/") and rel.endswith(".pcf")):
        continue
    data = files[rel].read_bytes().lower()
    for stem, material_rel in material_stems.items():
        if len(stem) >= 4 and stem.encode("ascii", errors="ignore") in data:
            material_roots.append((material_rel, False, f"particle material dependency of {rel}"))

# Resolve any PCF-discovered materials.
while material_roots:
    rel, collision_ok, reason = material_roots.popleft()
    rel = rel.replace("\\", "/").lower().lstrip("/")
    key = (rel, collision_ok)
    if key in seen_material_roots:
        continue
    seen_material_roots.add(key)
    if rel not in files or (rel in BASE_PATHS and not collision_ok):
        continue
    mark(rel, reason, collision_ok=collision_ok)
    path = files[rel]
    if path.suffix.lower() != ".vmt":
        continue
    text = re.sub(r"//.*?$", "", path.read_text(errors="ignore"), flags=re.MULTILINE)
    for raw in quoted_re.findall(text):
        value = raw.strip().replace("\\", "/").lower()
        if not value or value.startswith("$") or value.startswith("_") or value in {"env_cubemap", "1", "0"}:
            continue
        value = re.sub(r"\.(?:vmt|vtf)$", "", value)
        vtf = (value if value.startswith("materials/") else "materials/" + value) + ".vtf"
        if vtf in files and (vtf not in BASE_PATHS or collision_ok):
            mark(vtf, f"texture dependency of {rel}", collision_ok=collision_ok)

# Anything outside the verified closure is a deletion candidate.
all_paths = set(files)
delete = all_paths - keep


for prefix in (
    "sound/npc/zombie/",
    "sound/npc/zombie_poison/",
    "sound/npc/zombine/",
    "sound/npc/fast_zombie/",
    "sound/npc/headcrab/",
    "sound/npc/headcrab_fast/",
    "sound/npc/headcrab_poison/",
):
    missing = sorted(rel for rel in all_paths if rel.startswith(prefix) and rel not in keep)
    if missing:
        raise RuntimeError(f"Protected NPC sounds missing from keep set: {missing}")

# Every retained stock-path collision must be an explicit exception.
unapproved_collisions = sorted((keep & BASE_PATHS) - allow_collision)
if unapproved_collisions:
    raise RuntimeError(f"Unapproved replacement files retained: {unapproved_collisions}")

(AUDIT / "keep_manifest.txt").write_text("\n".join(sorted(keep)) + "\n")
(AUDIT / "delete_manifest.txt").write_text("\n".join(sorted(delete)) + "\n")
(AUDIT / "keep_reasons.json").write_text(json.dumps({k: sorted(v) for k, v in sorted(reasons.items())}, indent=2))

summary = {
    "total_files": len(all_paths),
    "total_bytes": sum(files[r].stat().st_size for r in all_paths),
    "keep_files": len(keep),
    "keep_bytes": sum(files[r].stat().st_size for r in keep),
    "delete_files": len(delete),
    "delete_bytes": sum(files[r].stat().st_size for r in delete),
    "replacement_files_total": len(all_paths & BASE_PATHS),
    "replacement_files_retained_by_exception": len(keep & BASE_PATHS),
    "replacement_files_removed": len((all_paths & BASE_PATHS) - keep),
}
(AUDIT / "manifest_summary.json").write_text(json.dumps(summary, indent=2))
print(json.dumps(summary, indent=2))

for label, paths in (("KEEP", keep), ("DELETE", delete)):
    groups: dict[str, list[int]] = defaultdict(lambda: [0, 0])
    for rel in paths:
        key = "/".join(rel.split("/")[:3])
        groups[key][0] += 1
        groups[key][1] += files[rel].stat().st_size
    print(f"\n--- {label} groups >= 5 files or >= 1 MiB ---")
    for key, (count, size) in sorted(groups.items()):
        if count >= 5 or size >= 1024 * 1024:
            print(f"{count:5d} {size / 1048576:9.2f} MiB {key}")
