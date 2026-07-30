DMB = DMB or {}
DMB.WorldPickups = DMB.WorldPickups or {}

local state = DMB.WorldPickups
local PAIR_OFFSET = 18
state.resupplyEntities = state.resupplyEntities or {}
state.deathWeaponDrops = state.deathWeaponDrops or {}

function DMB.RegisterDeathWeaponDrop(weapon)
    if not IsValid(weapon) or not weapon:IsWeapon() then return end
    weapon.DMBDeathDrop = true
    weapon:SetNWBool("DMB_DeathDrop", true)
    state.deathWeaponDrops[#state.deathWeaponDrops + 1] = weapon
end

local function weaponRespawnDelay()
    return math.max(DMB.GetSettingNumber("dmb_weapon_respawn_time", 120), 1)
end

local function resourceRespawnDelay()
    return math.max(DMB.GetSettingNumber("dmb_resource_respawn_time", 180), 1)
end

local function zombieRespawnDelay()
    return math.max(DMB.GetSettingNumber("dmb_zombie_respawn_time", 60), 1)
end

local function zombieRuntimeEnabled()
    return state.zombieSpawnsActive == true
        and DMB.GetSettingBool("dmb_zombie_enabled", true)
        and math.floor(DMB.GetSettingNumber("dmb_zombie_max", 24)) > 0
end

state.zombieSpawnsActive = GetGlobalString("DMB_RoundPhase", "") == "active"
local DATA_DIRECTORY = "deathmatchbeta/spawnpoints"
local MAP_NAME = string.lower(game.GetMap())
local DATA_FILE = DATA_DIRECTORY .. "/" .. MAP_NAME .. ".json"
local DEFAULT_DIRECTORY = "gamemodes/deathmatchbeta/data_static/deathmatchbeta/spawnpoints"
local DEFAULT_FILE = DEFAULT_DIRECTORY .. "/" .. MAP_NAME .. ".json"
local WATER_CONTENTS = bit.bor(CONTENTS_WATER, CONTENTS_SLIME)

local NET_REQUEST = "DMB_SpawnEditor_Request"
local NET_SYNC = "DMB_SpawnEditor_Sync"
local NET_ADD = "DMB_SpawnEditor_Add"
local NET_REMOVE = "DMB_SpawnEditor_Remove"
local NET_UPDATE = "DMB_SpawnEditor_Update"
local NET_NOTIFY = "DMB_SpawnEditor_Notify"
local NET_ACTIVE = "DMB_SpawnEditor_Active"

for _, messageName in ipairs({ NET_REQUEST, NET_SYNC, NET_ADD, NET_REMOVE, NET_UPDATE, NET_NOTIFY, NET_ACTIVE }) do
    util.AddNetworkString(messageName)
end

local weaponPool = {
    { class = "weapon_bp_ar1", label = "AR1", ammoClass = "bp_medium_ammo", ammoType = "bp_medium" },
    { class = "weapon_bp_cocktail", label = "Molotov Cocktail", ammoClass = "bp_molotov_ammo", ammoType = "bp_molotov" },
    { class = "weapon_bp_flaregun", label = "Flare Gun", ammoClass = "bp_flare_ammo", ammoType = "bp_flare" },
    { class = "weapon_bp_hmg1", label = "HMG1", ammoClass = "bp_large_ammo", ammoType = "bp_large" },
    { class = "weapon_bp_hopwire", label = "Hopwire", ammoClass = "bp_hopwire_ammo", ammoType = "bp_hopwire" },
    { class = "weapon_bp_iceaxe", label = "Ice Axe", melee = true },
    { class = "weapon_bp_immolator", label = "Immolator", ammoClass = "bp_immolator_ammo", ammoType = "bp_immolator" },
    { class = "weapon_bp_oicw", label = "OICW", ammoClass = "bp_medium_ammo", ammoType = "bp_medium" },
    { class = "weapon_bp_rlauncher", label = "Rocket Launcher", ammoClass = "bp_rocket_ammo", ammoType = "bp_rocket" },
    { class = "weapon_bp_shotgun", label = "Shotgun", ammoClass = "bp_shotgun_ammo", ammoType = "bp_shotgun" },
    { class = "weapon_bp_smg2", label = "SMG2", ammoClass = "bp_medium_ammo", ammoType = "bp_medium" },
    { class = "weapon_bp_smg3", label = "SMG3", ammoClass = "bp_small_ammo", ammoType = "bp_small" },
    { class = "weapon_bp_sniper", label = "Sniper Rifle", ammoClass = "bp_sniper_ammo", ammoType = "bp_sniper" }
}

local ammoPool = {
    { class = "bp_flare_ammo", ammoType = "bp_flare" },
    { class = "bp_hopwire_ammo", ammoType = "bp_hopwire" },
    { class = "bp_immolator_ammo", ammoType = "bp_immolator" },
    { class = "bp_large_ammo", ammoType = "bp_large" },
    { class = "bp_medium_ammo", ammoType = "bp_medium" },
    { class = "bp_molotov_ammo", ammoType = "bp_molotov" },
    { class = "bp_rocket_ammo", ammoType = "bp_rocket" },
    { class = "bp_shotgun_ammo", ammoType = "bp_shotgun" },
    { class = "bp_small_ammo", ammoType = "bp_small" },
    { class = "bp_sniper_ammo", ammoType = "bp_sniper" }
}

local weaponByClass = {}
for _, entry in ipairs(weaponPool) do
    weaponByClass[entry.class] = entry
end

local allowedKinds = {
    weapon = true,
    health = true,
    armor = true,
    zombie = true,
    player_spawn = true
}

for kindID in pairs(DMB.TeamSpawnPointKinds or {}) do
    allowedKinds[kindID] = true
end

for kindID in pairs(DMB.ObjectivePointKinds or {}) do
    allowedKinds[kindID] = true
end

local function teamSpawnDefinition(kindID)
    return DMB.GetTeamSpawnPointDefinition and DMB.GetTeamSpawnPointDefinition(kindID) or nil
end

local function isTeamSpawnKind(kindID)
    return teamSpawnDefinition(kindID) ~= nil
end

local function isPlayerSpawnKind(kindID)
    return kindID == "player_spawn" or isTeamSpawnKind(kindID)
end

local function objectiveDefinition(kindID)
    return DMB.GetObjectivePointDefinition and DMB.GetObjectivePointDefinition(kindID) or nil
end

local function isObjectiveKind(kindID)
    return objectiveDefinition(kindID) ~= nil
end

local function registerResupplyEntity(entity)
    if not IsValid(entity) then return end
    state.resupplyEntities[#state.resupplyEntities + 1] = entity
end

function DMB.GetManagedResupplyPickups()
    if CurTime() < (state.nextResupplyPrune or 0) then
        return state.resupplyEntities or {}
    end

    local live = {}
    for _, entity in ipairs(state.resupplyEntities or {}) do
        if IsValid(entity) and entity:GetNWBool("DMB_ManagedPickup", false) then
            local kind = entity:GetNWString("DMB_PickupKind", "")
            if kind == "weapon" or kind == "ammo" then
                live[#live + 1] = entity
            end
        end
    end

    state.resupplyEntities = live
    state.nextResupplyPrune = CurTime() + 1
    return live
end

local managedModelOverrides = {
    bp_rocket_ammo = "models/items/ml_missile.mdl"
}

local function copyArray(values)
    local copied = {}
    for index, value in ipairs(values) do
        copied[index] = value
    end
    return copied
end

local function shuffle(values)
    for index = #values, 2, -1 do
        local swapIndex = math.random(index)
        values[index], values[swapIndex] = values[swapIndex], values[index]
    end
    return values
end

local function vectorToTable(position)
    return {
        x = math.Round(position.x, 3),
        y = math.Round(position.y, 3),
        z = math.Round(position.z, 3)
    }
end

local function tableToVector(value)
    if not istable(value) then return nil end

    local x = tonumber(value.x or value[1])
    local y = tonumber(value.y or value[2])
    local z = tonumber(value.z or value[3])
    if not x or not y or not z then return nil end
    return Vector(x, y, z)
end

local function sanitizeYaw(value)
    return math.NormalizeAngle(tonumber(value) or 0)
end

local function sanitizeWeaponClass(value)
    if value == "random" then return "random" end
    if weaponByClass[value] then return value end
    return "random"
end

local function sanitizeKind(value)
    if DMB.NormalizeObjectivePointKind then
        value = DMB.NormalizeObjectivePointKind(value)
    end

    return allowedKinds[value] and value or "weapon"
end

local function sanitizePoint(raw, fallbackID)
    if not istable(raw) then return nil end

    local position = tableToVector(raw.pos or raw.position)
    if not position then return nil end

    return {
        id = math.max(1, math.floor(tonumber(raw.id) or fallbackID or 1)),
        kind = sanitizeKind(raw.kind),
        weapon = sanitizeWeaponClass(raw.weapon),
        pos = position,
        yaw = sanitizeYaw(raw.yaw)
    }
end

local function serializePoints()
    local points = {}

    for _, point in ipairs(state.points or {}) do
        points[#points + 1] = {
            id = point.id,
            kind = point.kind,
            weapon = point.weapon,
            pos = vectorToTable(point.pos),
            yaw = math.Round(point.yaw or 0, 3)
        }
    end

    table.sort(points, function(left, right)
        return left.id < right.id
    end)

    return points
end

local function savePoints()
    file.CreateDir("deathmatchbeta")
    file.CreateDir(DATA_DIRECTORY)

    local payload = {
        version = 2,
        map = game.GetMap(),
        points = serializePoints()
    }

    file.Write(DATA_FILE, util.TableToJSON(payload, true))
end

local function loadPoints()
    state.points = {}
    state.nextPointID = 1

    local rawJSON
    local sourcePath

    if file.Exists(DATA_FILE, "DATA") then
        rawJSON = file.Read(DATA_FILE, "DATA") or ""
        sourcePath = "data/" .. DATA_FILE
    elseif file.Exists(DEFAULT_FILE, "GAME") then
        rawJSON = file.Read(DEFAULT_FILE, "GAME") or ""
        sourcePath = DEFAULT_FILE

        if rawJSON ~= "" then
            file.CreateDir("deathmatchbeta")
            file.CreateDir(DATA_DIRECTORY)
            file.Write(DATA_FILE, rawJSON)
            print("[Deathmatch Beta] Installed packaged map configuration: data/" .. DATA_FILE)
        end
    else
        return
    end

    local decoded = util.JSONToTable(rawJSON)
    if not istable(decoded) or not istable(decoded.points) then
        print("[Deathmatch Beta] Could not parse authored map points: " .. tostring(sourcePath))
        return
    end

    local usedIDs = {}

    for index, raw in ipairs(decoded.points) do
        local point = sanitizePoint(raw, index)
        if point then
            while usedIDs[point.id] do
                point.id = point.id + 1
            end

            usedIDs[point.id] = true
            state.nextPointID = math.max(state.nextPointID, point.id + 1)
            state.points[#state.points + 1] = point
        end
    end

    table.sort(state.points, function(left, right)
        return left.id < right.id
    end)
end

local function canEdit(ply)
    return IsValid(ply) and ply:IsPlayer() and ply:IsAdmin()
end

local function setEditorActive(ply, active)
    if not IsValid(ply) or not ply:IsPlayer() then return end

    active = active == true and canEdit(ply)
    ply.DMBSpawnEditorActive = active
    ply:SetNWBool("DMB_SpawnEditorActive", active)
end

function DMB.IsPlayerUsingSpawnEditor(ply)
    return canEdit(ply) and ply.DMBSpawnEditorActive == true
end

hook.Add("EntityTakeDamage", "DMB_BlockSpawnEditorDamage", function(target)
    if DMB.IsPlayerUsingSpawnEditor(target) then
        return true
    end
end)

local function notify(ply, message, isError)
    if not IsValid(ply) then return end

    net.Start(NET_NOTIFY)
    net.WriteBool(isError == true)
    net.WriteString(tostring(message or ""))
    net.Send(ply)
end

local function collectMapSpawns()
    local mapSpawns = {}

    for _, entity in ipairs(ents.GetAll()) do
        if IsValid(entity) and not entity.DMBAuthoredPlayerSpawn then
            local className = string.lower(entity:GetClass() or "")
            if string.StartWith(className, "info_player_") then
                mapSpawns[#mapSpawns + 1] = {
                    class = className,
                    pos = vectorToTable(entity:GetPos()),
                    yaw = math.Round(entity:GetAngles().y, 3)
                }
            end
        end
    end

    table.sort(mapSpawns, function(left, right)
        if left.class == right.class then
            if left.pos.x == right.pos.x then
                return left.pos.y < right.pos.y
            end
            return left.pos.x < right.pos.x
        end
        return left.class < right.class
    end)

    return mapSpawns
end

local function makeSyncPayload()
    local weapons = {
        { class = "random", label = "Rotating / automatic coverage" }
    }

    for _, entry in ipairs(weaponPool) do
        weapons[#weapons + 1] = {
            class = entry.class,
            label = entry.label
        }
    end

    return {
        map = game.GetMap(),
        dataFile = "data/" .. DATA_FILE,
        points = serializePoints(),
        mapSpawns = collectMapSpawns(),
        weapons = weapons,
        weaponCount = #weaponPool,
        weaponRespawnDelay = weaponRespawnDelay(),
        resourceRespawnDelay = resourceRespawnDelay(),
        zombieRespawnDelay = zombieRespawnDelay(),
        invalidPoints = state.invalidPointReasons or {}
    }
end

local function syncPoints(ply)
    if IsValid(ply) and not canEdit(ply) then return end

    local json = util.TableToJSON(makeSyncPayload(), false)
    local compressed = util.Compress(json or "{}") or ""

    net.Start(NET_SYNC)
    net.WriteUInt(#compressed, 32)
    if #compressed > 0 then
        net.WriteData(compressed, #compressed)
    end

    if IsValid(ply) then
        net.Send(ply)
    else
        net.Broadcast()
    end
end

local function pointIsInWater(position)
    return bit.band(util.PointContents(position), WATER_CONTENTS) ~= 0
end

local function footprintTouchesWater(position, yaw)
    local angle = Angle(0, yaw or 0, 0)
    local right = angle:Right()
    local forward = angle:Forward()

    for _, offset in ipairs({
        Vector(0, 0, 4),
        Vector(0, 0, 24),
        Vector(0, 0, 48),
        right * PAIR_OFFSET + Vector(0, 0, 12),
        -right * PAIR_OFFSET + Vector(0, 0, 12),
        forward * 28 + Vector(0, 0, 12),
        -forward * 28 + Vector(0, 0, 12),
        Vector(28, 28, 12),
        Vector(-28, 28, 12),
        Vector(28, -28, 12),
        Vector(-28, -28, 12)
    }) do
        if pointIsInWater(position + offset) then
            return true
        end
    end

    return false
end

local function isUnsafeFloorEntity(entity)
    if not IsValid(entity) or entity:IsWorld() then return false end

    local className = string.lower(entity:GetClass() or "")
    if string.StartWith(className, "prop_") then return true end
    if string.StartWith(className, "vehicle_") then return true end
    if string.StartWith(className, "func_door") then return true end
    if string.StartWith(className, "func_physbox") then return true end
    if string.StartWith(className, "func_breakable") then return true end
    return entity:GetMoveType() ~= MOVETYPE_NONE
end

local function validateFloorPosition(position, yaw)
    if not isvector(position) then return nil, "No world position was supplied." end

    local floorTrace = util.TraceHull({
        start = position + Vector(0, 0, 56),
        endpos = position - Vector(0, 0, 96),
        mins = Vector(-6, -6, 0),
        maxs = Vector(6, 6, 18),
        mask = MASK_PLAYERSOLID
    })

    if not floorTrace.Hit or floorTrace.HitSky or floorTrace.StartSolid or floorTrace.AllSolid then
        return nil, "The point does not have a valid floor."
    end

    if floorTrace.HitNormal.z < 0.9 then
        return nil, "The floor is too steep."
    end

    if isUnsafeFloorEntity(floorTrace.Entity) then
        return nil, "Spawn points cannot be placed on props, doors, breakables, or moving geometry."
    end

    local floorPosition = floorTrace.HitPos + Vector(0, 0, 3)
    if footprintTouchesWater(floorPosition, yaw) then
        return nil, "The spawn footprint touches water or slime."
    end

    local clearance = util.TraceHull({
        start = floorPosition,
        endpos = floorPosition + Vector(0, 0, 1),
        mins = Vector(-40, -40, 0),
        maxs = Vector(40, 40, 68),
        mask = MASK_PLAYERSOLID
    })

    if clearance.StartSolid or clearance.AllSolid or clearance.Hit then
        return nil, "The point does not have enough open space for a pickup pair."
    end

    for _, offset in ipairs({
        Vector(0, 0, 0),
        Vector(30, 0, 0),
        Vector(-30, 0, 0),
        Vector(0, 30, 0),
        Vector(0, -30, 0)
    }) do
        local support = util.TraceLine({
            start = floorPosition + offset + Vector(0, 0, 10),
            endpos = floorPosition + offset - Vector(0, 0, 22),
            mask = MASK_PLAYERSOLID
        })

        if not support.Hit or support.HitSky or support.HitNormal.z < 0.85 then
            return nil, "The point is too close to a ledge or unsupported floor."
        end

        if isUnsafeFloorEntity(support.Entity) then
            return nil, "The point is supported by a prop or moving entity."
        end
    end

    return floorPosition
end

local function validatePlayerSpawnPosition(position, yaw)
    if not isvector(position) then return nil, "No world position was supplied." end

    local floorTrace = util.TraceHull({
        start = position + Vector(0, 0, 72),
        endpos = position - Vector(0, 0, 96),
        mins = Vector(-6, -6, 0),
        maxs = Vector(6, 6, 18),
        mask = MASK_PLAYERSOLID
    })

    if not floorTrace.Hit or floorTrace.HitSky or floorTrace.StartSolid or floorTrace.AllSolid then
        return nil, "The player spawn does not have a valid floor."
    end

    if floorTrace.HitNormal.z < 0.85 then
        return nil, "The player-spawn floor is too steep."
    end

    if isUnsafeFloorEntity(floorTrace.Entity) then
        return nil, "Player spawns cannot use props, doors, breakables, or moving geometry as support."
    end

    local floorPosition = floorTrace.HitPos + Vector(0, 0, 2)
    if footprintTouchesWater(floorPosition, yaw) then
        return nil, "The player spawn touches water or slime."
    end

    local clearance = util.TraceHull({
        start = floorPosition,
        endpos = floorPosition,
        mins = Vector(-16, -16, 0),
        maxs = Vector(16, 16, 72),
        mask = MASK_PLAYERSOLID
    })

    if clearance.StartSolid or clearance.AllSolid or clearance.Hit then
        return nil, "The player spawn does not have a clear standing hull."
    end

    for _, offset in ipairs({
        Vector(0, 0, 0),
        Vector(12, 0, 0),
        Vector(-12, 0, 0),
        Vector(0, 12, 0),
        Vector(0, -12, 0)
    }) do
        local support = util.TraceLine({
            start = floorPosition + offset + Vector(0, 0, 8),
            endpos = floorPosition + offset - Vector(0, 0, 18),
            mask = MASK_PLAYERSOLID
        })

        if not support.Hit or support.HitSky or support.HitNormal.z < 0.8 then
            return nil, "The player spawn is too close to a ledge or unsupported floor."
        end

        if isUnsafeFloorEntity(support.Entity) then
            return nil, "The player spawn is supported by a prop or moving entity."
        end
    end

    return floorPosition
end

local function validateZombieSpawnPosition(position, yaw)
    if not isvector(position) then return nil, "No world position was supplied." end

    local floorTrace = util.TraceHull({
        start = position + Vector(0, 0, 72),
        endpos = position - Vector(0, 0, 96),
        mins = Vector(-6, -6, 0),
        maxs = Vector(6, 6, 18),
        mask = MASK_PLAYERSOLID
    })

    if not floorTrace.Hit or floorTrace.HitSky or floorTrace.StartSolid or floorTrace.AllSolid then
        return nil, "The zombie spawn does not have a valid floor."
    end

    if floorTrace.HitNormal.z < 0.85 then
        return nil, "The zombie-spawn floor is too steep."
    end

    if isUnsafeFloorEntity(floorTrace.Entity) then
        return nil, "Zombie spawns cannot use props, doors, breakables, or moving geometry as support."
    end

    local floorPosition = floorTrace.HitPos + Vector(0, 0, 2)
    if footprintTouchesWater(floorPosition, yaw) then
        return nil, "The zombie spawn touches water or slime."
    end

    local clearance = util.TraceHull({
        start = floorPosition,
        endpos = floorPosition,
        mins = Vector(-16, -16, 0),
        maxs = Vector(16, 16, 72),
        mask = MASK_PLAYERSOLID
    })

    if clearance.StartSolid or clearance.AllSolid or clearance.Hit then
        return nil, "The zombie spawn does not have a clear standing hull."
    end

    for _, offset in ipairs({
        Vector(0, 0, 0),
        Vector(12, 0, 0),
        Vector(-12, 0, 0),
        Vector(0, 12, 0),
        Vector(0, -12, 0)
    }) do
        local support = util.TraceLine({
            start = floorPosition + offset + Vector(0, 0, 8),
            endpos = floorPosition + offset - Vector(0, 0, 18),
            mask = MASK_PLAYERSOLID
        })

        if not support.Hit or support.HitSky or support.HitNormal.z < 0.8 then
            return nil, "The zombie spawn is too close to a ledge or unsupported floor."
        end

        if isUnsafeFloorEntity(support.Entity) then
            return nil, "The zombie spawn is supported by a prop or moving entity."
        end
    end

    return floorPosition
end

local function traceEditorPlacement(ply, kind)
    local trace = util.TraceLine({
        start = ply:EyePos(),
        endpos = ply:EyePos() + ply:EyeAngles():Forward() * 8192,
        mask = MASK_PLAYERSOLID,
        filter = ply
    })

    if not trace.Hit or trace.HitSky then
        return nil, "Aim at a floor surface."
    end

    if isPlayerSpawnKind(kind) then
        return validatePlayerSpawnPosition(trace.HitPos, ply:EyeAngles().y)
    end

    if kind == "zombie" then
        return validateZombieSpawnPosition(trace.HitPos, ply:EyeAngles().y)
    end

    return validateFloorPosition(trace.HitPos, ply:EyeAngles().y)
end

local function removeWorldEntity(entity)
    if not IsValid(entity) then return end
    if entity:IsWeapon() and IsValid(entity:GetOwner()) then return end
    entity:Remove()
end

local function clearSlotEntities(slot, preservedEntity)
    for _, entity in pairs(slot.entities or {}) do
        if entity ~= preservedEntity then
            removeWorldEntity(entity)
        end
    end
    slot.entities = {}
end

local function enableEntityPhysics(entity)
    local physics = entity:GetPhysicsObject()
    if not IsValid(physics) then return end

    physics:EnableGravity(true)
    physics:EnableMotion(true)
    physics:SetVelocity(vector_origin)
    physics:AddAngleVelocity(-physics:GetAngleVelocity())
    physics:Wake()
end

local function spawnManagedEntity(className, floorPosition, angles)
    local entity = ents.Create(className)
    if not IsValid(entity) then return nil end

    entity.DMBManagedPickup = true
    entity:SetNWBool("DMB_ManagedPickup", true)
    entity:SetPos(floorPosition + Vector(0, 0, 12))
    entity:SetAngles(angles)
    entity:Spawn()
    entity:Activate()

    local forcedModel = managedModelOverrides[className]
    if forcedModel then
        entity:SetModel(forcedModel)
        entity:PhysicsInit(SOLID_VPHYSICS)
        entity:SetMoveType(MOVETYPE_VPHYSICS)
        entity:SetSolid(SOLID_VPHYSICS)
        entity:SetCollisionGroup(COLLISION_GROUP_NONE)
    end

    local mins = entity:OBBMins()
    entity:SetPos(floorPosition + Vector(0, 0, 3 - mins.z))

    if footprintTouchesWater(floorPosition, angles.y)
        or entity:WaterLevel() > 0
        or pointIsInWater(entity:WorldSpaceCenter()) then
        entity:Remove()
        return nil
    end

    enableEntityPhysics(entity)
    return entity
end

local function chooseRandomAmmo(previousAmmoClass)
    local choices = {}

    for _, ammo in ipairs(ammoPool) do
        if ammo.class ~= previousAmmoClass then
            choices[#choices + 1] = ammo
        end
    end

    if #choices == 0 then choices = ammoPool end
    return choices[math.random(#choices)]
end

local function resolveAmmoForWeapon(entry, previousAmmoClass)
    if entry.melee or entry.noAmmo then
        return chooseRandomAmmo(previousAmmoClass)
    end

    return {
        class = entry.ammoClass,
        ammoType = entry.ammoType
    }
end

local function chooseRotatingWeapon(slot)
    local choices = {}

    for _, entry in ipairs(weaponPool) do
        if entry.class ~= slot.lastWeaponClass then
            choices[#choices + 1] = entry
        end
    end

    if #choices == 0 then choices = weaponPool end
    return choices[math.random(#choices)]
end

local function getPickupLabel(entity, className)
    if IsValid(entity) and entity:IsWeapon() and entity.GetPrintName then
        local printName = entity:GetPrintName()
        if isstring(printName) and printName ~= "" then return printName end
    end

    local stored = scripted_ents.GetStored(className)
    local definition = stored and (stored.t or stored)
    if definition and isstring(definition.PrintName) and definition.PrintName ~= "" then
        return definition.PrintName
    end

    return className
end

local function setPickupESPData(entity, slot, kind, label)
    if not IsValid(entity) then return end

    entity:SetNWBool("DMB_ManagedPickup", true)
    entity:SetNWInt("DMB_PickupSlot", slot.id)
    entity:SetNWString("DMB_PickupKind", kind)
    entity:SetNWString("DMB_PickupLabel", label)
end

local function scheduleRespawn(slot, preservedEntity)
    if slot.respawnAt then return end

    clearSlotEntities(slot, preservedEntity)

    local delay = resourceRespawnDelay()
    if slot.kind == "weapon" then
        delay = weaponRespawnDelay()
    elseif slot.kind == "zombie" then
        delay = zombieRespawnDelay()
    end

    slot.respawnAt = CurTime() + delay
end

local function weaponSlotPositions(slot)
    local angles = Angle(0, slot.yaw or 0, 0)
    local right = angles:Right()
    return angles, slot.position - right * PAIR_OFFSET, slot.position + right * PAIR_OFFSET
end

local function scheduleWeaponComponentRespawn(slot, preservedWeapon)
    if slot.weaponRespawnAt then return end

    slot.entities = slot.entities or {}
    local weapon = slot.entities.weapon
    if IsValid(weapon) and weapon ~= preservedWeapon then
        removeWorldEntity(weapon)
    end

    slot.entities.weapon = nil
    slot.weaponRespawnAt = CurTime() + weaponRespawnDelay()
end

local function scheduleAmmoComponentRespawn(slot)
    if slot.ammoRespawnAt then return end

    slot.entities = slot.entities or {}
    removeWorldEntity(slot.entities.ammo)
    slot.entities.ammo = nil
    slot.ammoRespawnAt = CurTime() + weaponRespawnDelay()
end

local function spawnWeaponComponent(slot)
    local entry = weaponByClass[slot.lastWeaponClass or ""]
    if not entry then
        slot.weaponRespawnAt = CurTime() + 10
        return false
    end

    local angles, weaponPosition = weaponSlotPositions(slot)
    local weapon = spawnManagedEntity(entry.class, weaponPosition, angles)
    if not IsValid(weapon) then
        slot.weaponRespawnAt = CurTime() + 10
        return false
    end

    weapon.DMBPickupSlotID = slot.id
    weapon.DMBWeaponClass = entry.class
    weapon:SetNWString("DMB_WeaponClass", entry.class)
    setPickupESPData(weapon, slot, "weapon", getPickupLabel(weapon, entry.class))
    registerResupplyEntity(weapon)

    slot.entities = slot.entities or {}
    slot.entities.weapon = weapon
    slot.weaponRespawnAt = nil
    return true
end

local function spawnAmmoComponent(slot)
    local className = slot.lastAmmoClass
    local ammoType = slot.lastAmmoType
    if not isstring(className) or className == "" or not isstring(ammoType) or ammoType == "" then
        slot.ammoRespawnAt = CurTime() + 10
        return false
    end

    local angles, _, ammoPosition = weaponSlotPositions(slot)
    local ammoEntity = spawnManagedEntity(className, ammoPosition, Angle(0, angles.y + 180, 0))
    if not IsValid(ammoEntity) then
        slot.ammoRespawnAt = CurTime() + 10
        return false
    end

    ammoEntity.DMBPickupSlotID = slot.id
    ammoEntity.DMBAmmoType = ammoType
    ammoEntity:SetNWString("DMB_AmmoType", ammoType)
    setPickupESPData(ammoEntity, slot, "ammo", getPickupLabel(ammoEntity, className))
    registerResupplyEntity(ammoEntity)

    slot.entities = slot.entities or {}
    slot.entities.ammo = ammoEntity
    slot.ammoRespawnAt = nil
    return true
end

local function spawnWeaponSlot(slot, forcedEntry)
    local entry = forcedEntry

    if not entry then
        if slot.weaponClass ~= "random" then
            entry = weaponByClass[slot.weaponClass]
        end
        entry = entry or chooseRotatingWeapon(slot)
    end

    local ammo = resolveAmmoForWeapon(entry, slot.lastAmmoClass)
    local angles = Angle(0, slot.yaw or 0, 0)
    local right = angles:Right()
    local weaponPosition = slot.position - right * PAIR_OFFSET
    local ammoPosition = slot.position + right * PAIR_OFFSET

    local weapon = spawnManagedEntity(entry.class, weaponPosition, angles)
    local ammoEntity = spawnManagedEntity(ammo.class, ammoPosition, Angle(0, angles.y + 180, 0))

    if not IsValid(weapon) or not IsValid(ammoEntity) then
        removeWorldEntity(weapon)
        removeWorldEntity(ammoEntity)
        slot.entities = {}
        slot.weaponRespawnAt = nil
        slot.ammoRespawnAt = nil
        slot.respawnAt = CurTime() + 10
        print("[Deathmatch Beta] Authored pickup point #" .. slot.id .. " failed to spawn; retrying in 10 seconds.")
        return
    end

    weapon.DMBPickupSlotID = slot.id
    ammoEntity.DMBPickupSlotID = slot.id
    weapon.DMBWeaponClass = entry.class
    ammoEntity.DMBAmmoType = ammo.ammoType
    weapon:SetNWString("DMB_WeaponClass", entry.class or "")
    ammoEntity:SetNWString("DMB_AmmoType", ammo.ammoType or "")
    setPickupESPData(weapon, slot, "weapon", getPickupLabel(weapon, entry.class))
    setPickupESPData(ammoEntity, slot, "ammo", getPickupLabel(ammoEntity, ammo.class))
    registerResupplyEntity(weapon)
    registerResupplyEntity(ammoEntity)

    slot.entities = {
        weapon = weapon,
        ammo = ammoEntity
    }
    slot.lastWeaponClass = entry.class
    slot.lastAmmoClass = ammo.class
    slot.lastAmmoType = ammo.ammoType
    slot.weaponRespawnAt = nil
    slot.ammoRespawnAt = nil
    slot.respawnAt = nil
end

local function spawnResourceSlot(slot)
    local entityClass = slot.kind == "health" and "item_healthkit" or "item_battery"
    local entity = spawnManagedEntity(entityClass, slot.position, Angle(0, slot.yaw or 0, 0))

    if not IsValid(entity) then
        slot.entities = {}
        slot.respawnAt = CurTime() + 10
        return
    end

    entity.DMBPickupSlotID = slot.id
    local label = slot.kind == "health" and "Health Kit" or "Armor Battery"
    setPickupESPData(entity, slot, slot.kind, label)
    slot.entities = { resource = entity }
    slot.respawnAt = nil
end

function DMB.CountManagedZombies()
    local count = 0
    for _, zombie in ipairs(ents.FindByClass("npc_zombie")) do
        if IsValid(zombie) and zombie.DMBManagedZombie and zombie:Health() > 0 then
            count = count + 1
        end
    end
    return count
end

local function makeZombieHostileToPlayer(zombie, ply)
    if not IsValid(zombie) or not IsValid(ply) or not ply:IsPlayer() then return end
    zombie:AddEntityRelationship(ply, D_HT, 99)
end

local function makeZombieHostileToPlayers(zombie)
    if not IsValid(zombie) then return end
    for _, ply in ipairs(player.GetAll()) do
        makeZombieHostileToPlayer(zombie, ply)
    end
end

local function acquireZombieEnemy(zombie)
    if not IsValid(zombie) or zombie:Health() <= 0 then return nil end

    local currentEnemy = zombie:GetEnemy()
    if IsValid(currentEnemy)
        and currentEnemy:IsPlayer()
        and currentEnemy:Alive()
        and not (DMB.IsPlayerSpawnProtected and DMB.IsPlayerSpawnProtected(currentEnemy)) then
        return currentEnemy
    end

    local nearest
    local nearestDistance = math.huge
    local zombiePosition = zombie:GetPos()

    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply)
            and ply:Alive()
            and not (DMB.IsPlayerSpawnProtected and DMB.IsPlayerSpawnProtected(ply)) then
            makeZombieHostileToPlayer(zombie, ply)

            local distance = zombiePosition:DistToSqr(ply:GetPos())
            if distance < nearestDistance then
                nearest = ply
                nearestDistance = distance
            end
        end
    end

    if IsValid(nearest) then
        zombie:SetEnemy(nearest)
        zombie:UpdateEnemyMemory(nearest, nearest:GetPos())
        zombie:SetSchedule(SCHED_CHASE_ENEMY)
        return nearest
    end
end

local function startZombieWandering(zombie)
    if not IsValid(zombie) or zombie:Health() <= 0 then return end
    if IsValid(zombie:GetEnemy()) then return end

    zombie:Fire("StartPatrolling", "", 0)
    zombie:SetSchedule(SCHED_PATROL_WALK)
    zombie.DMBIdleSince = CurTime()
    zombie.DMBNextWanderAt = CurTime() + math.Rand(3, 6)
end

local function keepZombieWandering(zombie)
    if not IsValid(zombie) or zombie:Health() <= 0 then return end

    if IsValid(acquireZombieEnemy(zombie)) then
        zombie.DMBIdleSince = nil
        return
    end

    if IsValid(zombie:GetEnemy()) then
        zombie.DMBIdleSince = nil
        return
    end

    if zombie:GetVelocity():Length2D() > 8 then
        zombie.DMBIdleSince = nil
        return
    end

    local now = CurTime()
    zombie.DMBIdleSince = zombie.DMBIdleSince or now
    if now - zombie.DMBIdleSince < 1 then return end
    if now < (zombie.DMBNextWanderAt or 0) then return end

    startZombieWandering(zombie)
end

local function spawnZombieSlot(slot)
    if not zombieRuntimeEnabled() then
        slot.entities = {}
        slot.respawnAt = nil
        slot.zombieRemaining = slot.zombieRemaining or zombieRespawnDelay()
        return
    end

    local zombieLimit = math.max(math.floor(DMB.GetSettingNumber("dmb_zombie_max", 24)), 0)
    if zombieLimit <= 0 or DMB.CountManagedZombies() >= zombieLimit then
        slot.entities = {}
        slot.respawnAt = CurTime() + 1
        return
    end

    local zombie = ents.Create("npc_zombie")
    if not IsValid(zombie) then
        slot.entities = {}
        slot.respawnAt = CurTime() + 10
        print("[Deathmatch Beta] Authored zombie point #" .. slot.id .. " failed to create npc_zombie; retrying in 10 seconds.")
        return
    end

    zombie.DMBManagedZombie = true
    zombie.DMBZombieSlotID = slot.id
    zombie:SetNWBool("DMB_ManagedZombie", true)
    zombie:SetNWInt("DMB_ZombieSpawnPoint", slot.id)
    zombie:SetNWInt("DMB_PickupSlot", slot.id)
    zombie:SetNWString("DMB_PickupKind", "zombie")
    zombie:SetNWString("DMB_PickupLabel", "Regular Zombie")
    zombie:SetPos(slot.position)
    zombie:SetAngles(Angle(0, slot.yaw or 0, 0))
    zombie:Spawn()
    zombie:Activate()
    zombie:DropToFloor()
    makeZombieHostileToPlayers(zombie)
    startZombieWandering(zombie)

    if zombie:WaterLevel() > 0 or pointIsInWater(zombie:WorldSpaceCenter()) then
        zombie:Remove()
        slot.entities = {}
        slot.respawnAt = CurTime() + 10
        print("[Deathmatch Beta] Authored zombie point #" .. slot.id .. " spawned in water; retrying in 10 seconds.")
        return
    end

    slot.entities = { zombie = zombie }
    slot.respawnAt = nil
    slot.zombieRemaining = nil
end

local function spawnSlot(slot, forcedEntry)
    if slot.kind == "weapon" then
        spawnWeaponSlot(slot, forcedEntry)
    elseif slot.kind == "zombie" then
        spawnZombieSlot(slot)
    else
        spawnResourceSlot(slot)
    end
end

local function pauseZombieSlot(slot)
    local zombie = slot.entities and slot.entities.zombie
    local remaining = slot.respawnAt and math.max(slot.respawnAt - CurTime(), 0) or zombieRespawnDelay()

    if IsValid(zombie) then
        remaining = zombieRespawnDelay()
    end

    clearSlotEntities(slot)
    slot.respawnAt = nil
    slot.zombieRemaining = remaining
end

local function resumeZombieSlot(slot)
    if not zombieRuntimeEnabled() then return end

    local zombie = slot.entities and slot.entities.zombie
    if IsValid(zombie) and zombie:Health() > 0 then return end

    clearSlotEntities(slot)
    local remaining = math.max(tonumber(slot.zombieRemaining) or zombieRespawnDelay(), 0.1)
    slot.zombieRemaining = nil
    slot.respawnAt = CurTime() + remaining
end

function DMB.SetZombieSpawnsActive(active)
    local wasActive = state.zombieSpawnsActive == true
    state.zombieSpawnsActive = active == true

    for _, slot in ipairs(state.slots or {}) do
        if slot.kind == "zombie" then
            if zombieRuntimeEnabled() then
                if not wasActive then
                    clearSlotEntities(slot)
                    slot.respawnAt = nil
                    slot.zombieRemaining = nil
                    spawnZombieSlot(slot)
                else
                    resumeZombieSlot(slot)
                end
            else
                pauseZombieSlot(slot)
            end
        end
    end
end

local function findZombieSlotByID(slotID)
    for _, slot in ipairs(state.slots or {}) do
        if slot.kind == "zombie" and slot.id == slotID then
            return slot
        end
    end
    return nil
end

hook.Add("OnNPCKilled", "DMB_ScheduleManagedZombieRespawn", function(npc)
    if not IsValid(npc) or not npc.DMBManagedZombie then return end

    local slot = findZombieSlotByID(npc.DMBZombieSlotID)
    if not slot or slot.entities.zombie ~= npc then return end

    scheduleRespawn(slot, npc)
end)

function DMB.RemoveManagedZombies(resetTimers)
    local delay = zombieRespawnDelay()

    for _, slot in ipairs(state.slots or {}) do
        if slot.kind == "zombie" then
            clearSlotEntities(slot)
            slot.zombieRemaining = resetTimers and delay or (slot.zombieRemaining or delay)
            slot.respawnAt = nil

            if zombieRuntimeEnabled() then
                resumeZombieSlot(slot)
            end
        end
    end

    for _, zombie in ipairs(ents.FindByClass("npc_zombie")) do
        if IsValid(zombie) and zombie.DMBManagedZombie then
            zombie:Remove()
        end
    end
end

local function refreshZombieHostilityForPlayer(ply)
    timer.Simple(0.1, function()
        if not IsValid(ply) then return end
        for _, zombie in ipairs(ents.FindByClass("npc_zombie")) do
            if IsValid(zombie) and zombie.DMBManagedZombie then
                makeZombieHostileToPlayer(zombie, ply)
                if ply:IsBot() and ply:Alive() and not IsValid(zombie:GetEnemy()) then
                    zombie:SetEnemy(ply)
                    zombie:UpdateEnemyMemory(ply, ply:GetPos())
                    zombie:SetSchedule(SCHED_CHASE_ENEMY)
                end
            end
        end
    end)
end

hook.Add("PlayerInitialSpawn", "DMB_ZombieHostilityForJoiningPlayer", refreshZombieHostilityForPlayer)
hook.Add("PlayerSpawn", "DMB_ZombieHostilityForRespawningPlayer", refreshZombieHostilityForPlayer)

cvars.AddChangeCallback("dmb_zombie_enabled", function()
    timer.Simple(0, function()
        if state.zombieSpawnsActive then
            for _, slot in ipairs(state.slots or {}) do
                if slot.kind == "zombie" then
                    if zombieRuntimeEnabled() then resumeZombieSlot(slot) else pauseZombieSlot(slot) end
                end
            end
        end
    end)
end, "DMB_ZombieRuntimeToggle")

local function getSlotByID(slotID)
    for _, slot in ipairs(state.slots or {}) do
        if slot.id == slotID then return slot end
    end
    return nil
end

local function buildInitialAssignments(weaponSlots)
    local assigned = {}
    local exactClasses = {}
    local rotatingSlots = {}

    for _, slot in ipairs(weaponSlots) do
        if slot.weaponClass ~= "random" and weaponByClass[slot.weaponClass] then
            exactClasses[slot.weaponClass] = true
            assigned[slot.id] = weaponByClass[slot.weaponClass]
        else
            rotatingSlots[#rotatingSlots + 1] = slot
        end
    end

    shuffle(rotatingSlots)

    local missing = {}
    for _, entry in ipairs(weaponPool) do
        if not exactClasses[entry.class] then
            missing[#missing + 1] = entry
        end
    end
    shuffle(missing)

    for index, slot in ipairs(rotatingSlots) do
        assigned[slot.id] = missing[index] or weaponPool[((index - 1) % #weaponPool) + 1]
    end

    return assigned
end

function DMB.ResetManagedPickups()
    if state.rebuilding then return false end

    state.rebuilding = true
    state.resupplyEntities = {}
    state.nextResupplyPrune = nil

    for _, weapon in ipairs(state.deathWeaponDrops or {}) do
        removeWorldEntity(weapon)
    end
    state.deathWeaponDrops = {}

    local weaponSlots = {}
    for _, slot in ipairs(state.slots or {}) do
        if slot.kind ~= "zombie" then
            clearSlotEntities(slot)
            slot.respawnAt = nil
            slot.weaponRespawnAt = nil
            slot.ammoRespawnAt = nil

            if slot.kind == "weapon" then
                weaponSlots[#weaponSlots + 1] = slot
            end
        end
    end

    local assignments = buildInitialAssignments(weaponSlots)
    for _, slot in ipairs(state.slots or {}) do
        if slot.kind ~= "zombie" then
            spawnSlot(slot, assignments[slot.id])
        end
    end

    state.rebuilding = false
    return true
end

local function clearAuthoredPlayerSpawns()
    for _, entity in ipairs(state.playerSpawnEntities or {}) do
        if IsValid(entity) then
            entity:Remove()
        end
    end

    for _, entities in pairs(state.ctfTeamSpawnEntities or {}) do
        for _, entity in ipairs(entities) do
            if IsValid(entity) then
                entity:Remove()
            end
        end
    end

    state.playerSpawnEntities = {}
    state.ctfTeamSpawnEntities = {
        resistance = {},
        combine = {}
    }
end

local function createAuthoredPlayerSpawn(point, position, teamKey)
    local entity = ents.Create("info_target")
    if not IsValid(entity) then return nil end

    entity.DMBAuthoredPlayerSpawn = true
    entity.DMBAuthoredTeamSpawn = teamKey
    entity:SetName(string.format(
        "dmb_authored_%s_spawn_%d",
        teamKey or "player",
        point.id
    ))
    entity:SetPos(position)
    entity:SetAngles(Angle(0, point.yaw or 0, 0))
    entity:SetNWString("DMB_AuthoredSpawnTeam", teamKey or "")
    entity:SetNWInt("DMB_AuthoredSpawnPointID", point.id)
    entity:Spawn()
    entity:Activate()
    return entity
end

function DMB.GetAuthoredPlayerSpawns()
    local valid = {}

    for _, entity in ipairs(state.playerSpawnEntities or {}) do
        if IsValid(entity) then
            valid[#valid + 1] = entity
        end
    end

    return valid
end

function DMB.GetAuthoredCTFPlayerSpawns(teamValue)
    local teamKey = DMB.NormalizeTeamKey and DMB.NormalizeTeamKey(teamValue) or nil
    if not teamKey then return {} end

    local valid = {}
    local entities = state.ctfTeamSpawnEntities and state.ctfTeamSpawnEntities[teamKey] or {}

    for _, entity in ipairs(entities or {}) do
        if IsValid(entity) then
            valid[#valid + 1] = entity
        end
    end

    return valid
end

function DMB.GetAuthoredObjectivePoints(modeID)
    local points = {}
    modeID = modeID and string.lower(tostring(modeID)) or nil

    for _, point in ipairs(state.objectivePoints or {}) do
        local supportsMode = not modeID

        if modeID then
            if DMB.ObjectivePointSupportsMode then
                supportsMode = DMB.ObjectivePointSupportsMode(point.kind, modeID)
            else
                supportsMode = point.mode == modeID
            end
        end

        if supportsMode then
            points[#points + 1] = {
                id = point.id,
                kind = point.kind,
                mode = point.mode,
                modes = table.Copy(point.modes or {}),
                model = point.model,
                position = Vector(point.position.x, point.position.y, point.position.z),
                yaw = point.yaw
            }
        end
    end

    return points
end

function DMB.GetKOTHSpawnCandidates()
    return DMB.GetAuthoredObjectivePoints("koth")
end

local function rebuildPickupSlots()
    state.rebuilding = true
    state.resupplyEntities = {}

    for _, slot in ipairs(state.slots or {}) do
        clearSlotEntities(slot)
    end

    clearAuthoredPlayerSpawns()
    state.slots = {}
    state.objectivePoints = {}
    state.invalidPointReasons = {}
    local weaponSlots = {}
    local objectiveCounts = {}
    local invalidPoints = 0
    local playerSpawnCount = 0
    local resistanceSpawnCount = 0
    local combineSpawnCount = 0

    for _, point in ipairs(state.points or {}) do
        if isObjectiveKind(point.kind) then
            local definition = objectiveDefinition(point.kind)
            local currentCount = objectiveCounts[point.kind] or 0
            local maximum = tonumber(definition and definition.maxCount)

            if maximum and currentCount >= maximum then
                invalidPoints = invalidPoints + 1
                state.invalidPointReasons[tostring(point.id)] = string.format("Only %d %s point(s) are allowed.", maximum, definition.label)
            else
                local validPosition, reason = validateFloorPosition(point.pos, point.yaw)

                if validPosition then
                    objectiveCounts[point.kind] = currentCount + 1
                    state.objectivePoints[#state.objectivePoints + 1] = {
                        id = point.id,
                        kind = point.kind,
                        mode = definition.mode,
                        modes = table.Copy(definition.modes or {}),
                        model = definition.model,
                        position = validPosition,
                        yaw = point.yaw
                    }
                else
                    invalidPoints = invalidPoints + 1
                    state.invalidPointReasons[tostring(point.id)] = reason or "unknown reason"
                end
            end
        elseif isPlayerSpawnKind(point.kind) then
            local validPosition, reason = validatePlayerSpawnPosition(point.pos, point.yaw)

            if validPosition then
                local definition = teamSpawnDefinition(point.kind)
                local teamKey = definition and definition.teamKey or nil
                local spawnEntity = createAuthoredPlayerSpawn(point, validPosition, teamKey)

                if IsValid(spawnEntity) then
                    if teamKey then
                        state.ctfTeamSpawnEntities[teamKey][#state.ctfTeamSpawnEntities[teamKey] + 1] = spawnEntity

                        if teamKey == "resistance" then
                            resistanceSpawnCount = resistanceSpawnCount + 1
                        elseif teamKey == "combine" then
                            combineSpawnCount = combineSpawnCount + 1
                        end
                    else
                        state.playerSpawnEntities[#state.playerSpawnEntities + 1] = spawnEntity
                        playerSpawnCount = playerSpawnCount + 1
                    end
                else
                    invalidPoints = invalidPoints + 1
                    state.invalidPointReasons[tostring(point.id)] = "Could not create an info_target."
                    print(string.format("[Deathmatch Beta] Authored player spawn #%d could not create an info_target.", point.id))
                end
            else
                invalidPoints = invalidPoints + 1
                state.invalidPointReasons[tostring(point.id)] = reason or "unknown reason"
                print(string.format("[Deathmatch Beta] Authored player spawn #%d is invalid: %s", point.id, reason or "unknown reason"))
            end
        else
            local validPosition, reason
            if point.kind == "zombie" then
                validPosition, reason = validateZombieSpawnPosition(point.pos, point.yaw)
            else
                validPosition, reason = validateFloorPosition(point.pos, point.yaw)
            end

            if validPosition then
                local slot = {
                    id = point.id,
                    kind = point.kind,
                    weaponClass = point.weapon,
                    position = validPosition,
                    yaw = point.yaw,
                    entities = {}
                }

                state.slots[#state.slots + 1] = slot
                if slot.kind == "weapon" then
                    weaponSlots[#weaponSlots + 1] = slot
                end
            else
                invalidPoints = invalidPoints + 1
                state.invalidPointReasons[tostring(point.id)] = reason or "unknown reason"
                print(string.format("[Deathmatch Beta] Authored pickup point #%d is invalid: %s", point.id, reason or "unknown reason"))
            end
        end
    end

    local assignments = buildInitialAssignments(weaponSlots)
    for _, slot in ipairs(state.slots) do
        if slot.kind == "zombie" then
            if zombieRuntimeEnabled() then
                spawnZombieSlot(slot)
            else
                slot.zombieRemaining = 0.1
            end
        else
            spawnSlot(slot, assignments[slot.id])
        end
    end

    state.rebuilding = false
    hook.Run("DMB_AuthoredPointsRebuilt")

    local healthCount = 0
    local armorCount = 0
    local zombieCount = 0
    for _, slot in ipairs(state.slots) do
        if slot.kind == "health" then healthCount = healthCount + 1 end
        if slot.kind == "armor" then armorCount = armorCount + 1 end
        if slot.kind == "zombie" then zombieCount = zombieCount + 1 end
    end

    print(string.format(
        "[Deathmatch Beta] Loaded %d weapon points, %d health points, %d armor points, %d zombie points, %d general player spawns, %d Resistance CTF spawns, and %d Combine CTF spawns from %s (%d invalid).",
        #weaponSlots,
        healthCount,
        armorCount,
        zombieCount,
        playerSpawnCount,
        resistanceSpawnCount,
        combineSpawnCount,
        "data/" .. DATA_FILE,
        invalidPoints
    ))

    if #weaponSlots < #weaponPool then
        print(string.format(
            "[Deathmatch Beta] Add %d more weapon points in the visual editor for simultaneous coverage of all %d weapons.",
            #weaponPool - #weaponSlots,
            #weaponPool
        ))
    end
end

local function scheduleRebuild()
    timer.Remove("DMB_WorldPickupRebuild")
    timer.Create("DMB_WorldPickupRebuild", 0.25, 1, function()
        rebuildPickupSlots()
        syncPoints()
    end)
end

local function validateAuthoredPoint(point)
    if isPlayerSpawnKind(point.kind) then
        return validatePlayerSpawnPosition(point.pos, point.yaw)
    elseif point.kind == "zombie" then
        return validateZombieSpawnPosition(point.pos, point.yaw)
    end

    return validateFloorPosition(point.pos, point.yaw)
end

local function collectInvalidAuthoredPoints()
    local invalid = {}
    local objectiveCounts = {}

    for _, point in ipairs(state.points or {}) do
        local _, reason = validateAuthoredPoint(point)

        if not reason and isObjectiveKind(point.kind) then
            local definition = objectiveDefinition(point.kind)
            local currentCount = objectiveCounts[point.kind] or 0
            local maximum = tonumber(definition and definition.maxCount)

            if maximum and currentCount >= maximum then
                reason = string.format("Only %d %s point(s) are allowed.", maximum, definition.label)
            else
                objectiveCounts[point.kind] = currentCount + 1
            end
        end

        if reason then
            invalid[#invalid + 1] = {
                id = point.id,
                kind = point.kind,
                reason = reason
            }
        end
    end

    return invalid
end

function DMB.ReloadAuthoredWorld()
    loadPoints()
    scheduleRebuild()
    syncPoints()
end

function DMB.ValidateAuthoredWorld(ply)
    local invalid = collectInvalidAuthoredPoints()
    local total = #(state.points or {})
    local message = string.format(
        "Validated %d authored points without spawning entities: %d valid, %d invalid.",
        total,
        total - #invalid,
        #invalid
    )

    if IsValid(ply) then notify(ply, message, #invalid > 0) else print("[Deathmatch Beta] " .. message) end
    return invalid
end

function DMB.ReportInvalidAuthoredPoints(ply)
    local invalid = collectInvalidAuthoredPoints()
    if #invalid == 0 then
        if IsValid(ply) then notify(ply, "Every authored point is valid.") end
        return invalid
    end

    if IsValid(ply) then
        notify(ply, string.format("%d authored point(s) are invalid; details were printed to the server console.", #invalid), true)
    end

    for _, entry in ipairs(invalid) do
        print(string.format(
            "[Deathmatch Beta] Invalid authored point #%d (%s): %s",
            entry.id,
            entry.kind,
            entry.reason
        ))
    end
    return invalid
end

function DMB.ExportAuthoredWorld()
    file.CreateDir("deathmatchbeta")
    file.CreateDir("deathmatchbeta/exports")

    local filename = string.format("%s_%s.json", MAP_NAME, os.date("%Y%m%d_%H%M%S"))
    local path = "deathmatchbeta/exports/" .. filename
    local payload = {
        version = 2,
        map = game.GetMap(),
        points = serializePoints()
    }

    local json = util.TableToJSON(payload, true)
    if not json then return nil, "Could not serialize the current map configuration." end
    file.Write(path, json)
    return path
end

function DMB.ImportAuthoredWorld(name)
    name = string.Trim(tostring(name or ""))
    if string.find(name, "/", 1, true) or string.find(name, "\\", 1, true) then
        return false, "Use dmb_spawns_import <safe filename without path>."
    end

    name = string.gsub(name, "%.json$", "")
    if name == "" or not string.match(name, "^[%w_%-]+$") then
        return false, "Use dmb_spawns_import <safe filename without path>."
    end

    local candidates = {
        "deathmatchbeta/imports/" .. name .. ".json",
        "deathmatchbeta/exports/" .. name .. ".json"
    }
    local sourcePath
    for _, candidate in ipairs(candidates) do
        if file.Exists(candidate, "DATA") then
            sourcePath = candidate
            break
        end
    end
    if not sourcePath then
        return false, "No matching JSON exists in data/deathmatchbeta/imports or exports."
    end

    local raw = file.Read(sourcePath, "DATA") or ""
    local decoded = util.JSONToTable(raw)
    if not istable(decoded) or not istable(decoded.points) then
        return false, "The selected JSON does not contain a valid points table."
    end

    local sourceMap = string.lower(tostring(decoded.map or ""))
    if sourceMap ~= "" and sourceMap ~= MAP_NAME then
        return false, "The selected configuration belongs to map " .. sourceMap .. "."
    end

    DMB.ExportAuthoredWorld()
    file.CreateDir("deathmatchbeta")
    file.CreateDir(DATA_DIRECTORY)
    file.Write(DATA_FILE, raw)
    DMB.ReloadAuthoredWorld()
    return true
end

function DMB.ReportManagedCounts(ply)
    local counts = {
        weapon = 0,
        ammo = 0,
        health = 0,
        armor = 0,
        zombie = DMB.CountManagedZombies(),
        playerSpawn = 0,
        bots = 0
    }

    for _, entity in ipairs(ents.GetAll()) do
        if IsValid(entity) and entity:GetNWBool("DMB_ManagedPickup", false) then
            local kind = entity:GetNWString("DMB_PickupKind", "")
            if counts[kind] ~= nil then counts[kind] = counts[kind] + 1 end
        end
        if IsValid(entity) and entity.DMBAuthoredPlayerSpawn then
            counts.playerSpawn = counts.playerSpawn + 1
        end
    end

    for _, playerEntity in ipairs(player.GetBots()) do
        if playerEntity.DMBManagedBot or playerEntity:GetNWBool("DMB_ManagedBot", false) then
            counts.bots = counts.bots + 1
        end
    end

    local message = string.format(
        "Managed entities: %d weapons, %d ammo, %d health, %d armor, %d zombies, %d player spawns, %d bots.",
        counts.weapon,
        counts.ammo,
        counts.health,
        counts.armor,
        counts.zombie,
        counts.playerSpawn,
        counts.bots
    )

    if IsValid(ply) then notify(ply, message) else print("[Deathmatch Beta] " .. message) end
    return counts
end

hook.Add("WeaponEquip", "DMB_WorldPickupWeaponEquip", function(weapon)
    local slotID = IsValid(weapon) and weapon.DMBPickupSlotID
    if not slotID then return end

    local slot = getSlotByID(slotID)
    if slot and slot.kind == "weapon" then
        scheduleWeaponComponentRespawn(slot, weapon)
    end
end)

local function enforceManagedZombieLimit()
    if not zombieRuntimeEnabled() then return end

    local limit = math.max(math.floor(DMB.GetSettingNumber("dmb_zombie_max", 24)), 0)
    local liveSlots = {}

    for _, slot in ipairs(state.slots or {}) do
        local zombie = slot.kind == "zombie" and slot.entities and slot.entities.zombie
        if IsValid(zombie) and zombie:Health() > 0 then
            liveSlots[#liveSlots + 1] = slot
        end
    end

    if #liveSlots <= limit then return end
    table.sort(liveSlots, function(left, right) return left.id < right.id end)

    for index = limit + 1, #liveSlots do
        local slot = liveSlots[index]
        pauseZombieSlot(slot)
        resumeZombieSlot(slot)
    end
end

local function monitorSlots()
    if state.rebuilding then return end
    enforceManagedZombieLimit()

    for _, slot in ipairs(state.slots or {}) do
        if slot.kind == "zombie" then
            if not zombieRuntimeEnabled() then
                local zombie = slot.entities and slot.entities.zombie
                if IsValid(zombie) or slot.respawnAt then
                    pauseZombieSlot(slot)
                end
            elseif slot.zombieRemaining then
                resumeZombieSlot(slot)
            elseif slot.respawnAt then
                if CurTime() >= slot.respawnAt then
                    spawnZombieSlot(slot)
                end
            else
                local zombie = slot.entities and slot.entities.zombie
                if not IsValid(zombie) then
                    scheduleRespawn(slot)
                elseif zombie:Health() <= 0 then
                    scheduleRespawn(slot, zombie)
                else
                    keepZombieWandering(zombie)
                end
            end
        elseif slot.respawnAt then
            if CurTime() >= slot.respawnAt then
                spawnSlot(slot)
            end
        elseif slot.kind == "weapon" then
            slot.entities = slot.entities or {}

            local weapon = slot.entities.weapon
            if slot.weaponRespawnAt then
                if CurTime() >= slot.weaponRespawnAt then
                    spawnWeaponComponent(slot)
                end
            elseif not IsValid(weapon) then
                scheduleWeaponComponentRespawn(slot)
            elseif IsValid(weapon:GetOwner()) then
                scheduleWeaponComponentRespawn(slot, weapon)
            end

            local ammo = slot.entities.ammo
            if slot.ammoRespawnAt then
                if CurTime() >= slot.ammoRespawnAt then
                    spawnAmmoComponent(slot)
                end
            elseif not IsValid(ammo) then
                scheduleAmmoComponentRespawn(slot)
            end
        else
            local resource = slot.entities and slot.entities.resource
            if not IsValid(resource) then
                scheduleRespawn(slot)
            end
        end
    end
end

local function monitorWorldPickups()
    monitorSlots()

    for index = #state.deathWeaponDrops, 1, -1 do
        local weapon = state.deathWeaponDrops[index]
        if not IsValid(weapon) or IsValid(weapon:GetOwner()) then
            table.remove(state.deathWeaponDrops, index)
        end
    end
end

timer.Remove("DMB_ManagedPickupTouch")
timer.Create("DMB_WorldPickupMonitor", 0.5, 0, monitorWorldPickups)

local function findPointByID(pointID)
    for index, point in ipairs(state.points or {}) do
        if point.id == pointID then
            return point, index
        end
    end
    return nil
end

local function countPointKind(kindID, ignoredPointID)
    local count = 0

    for _, point in ipairs(state.points or {}) do
        if point.kind == kindID and point.id ~= ignoredPointID then
            count = count + 1
        end
    end

    return count
end

local function objectiveLimitAvailable(kindID, ignoredPointID)
    local definition = objectiveDefinition(kindID)
    local maximum = tonumber(definition and definition.maxCount)
    if not maximum then return true end

    return countPointKind(kindID, ignoredPointID) < maximum, definition, maximum
end

local function actionAllowed(ply)
    if not canEdit(ply) then return false end
    if (ply.DMBSpawnEditorNextAction or 0) > CurTime() then return false end
    ply.DMBSpawnEditorNextAction = CurTime() + 0.08
    return true
end

net.Receive(NET_ACTIVE, function(_, ply)
    setEditorActive(ply, net.ReadBool())
end)

net.Receive(NET_REQUEST, function(_, ply)
    if not canEdit(ply) then return end
    syncPoints(ply)
end)

net.Receive(NET_ADD, function(_, ply)
    if not actionAllowed(ply) then return end

    local kind = sanitizeKind(net.ReadString())
    local weaponClass = sanitizeWeaponClass(net.ReadString())
    local yaw = sanitizeYaw(net.ReadFloat())
    local limitAvailable, definition, maximum = objectiveLimitAvailable(kind)

    if not limitAvailable then
        notify(ply, string.format("%s allows a maximum of %d point(s) on this map.", definition.label, maximum), true)
        return
    end

    local position, reason = traceEditorPlacement(ply, kind)

    if not position then
        notify(ply, reason or "The point could not be placed.", true)
        return
    end

    local point = {
        id = state.nextPointID or 1,
        kind = kind,
        weapon = weaponClass,
        pos = position,
        yaw = yaw
    }

    state.nextPointID = point.id + 1
    state.points[#state.points + 1] = point
    savePoints()
    scheduleRebuild()
    syncPoints()
    notify(ply, "Created " .. kind .. " authored point #" .. point.id .. ".")
end)

net.Receive(NET_REMOVE, function(_, ply)
    if not actionAllowed(ply) then return end

    local pointID = net.ReadUInt(32)
    local point, index = findPointByID(pointID)
    if not point then
        notify(ply, "That authored point no longer exists.", true)
        return
    end

    table.remove(state.points, index)
    savePoints()
    scheduleRebuild()
    syncPoints()
    notify(ply, "Removed authored point #" .. pointID .. ".")
end)

net.Receive(NET_UPDATE, function(_, ply)
    if not actionAllowed(ply) then return end

    local pointID = net.ReadUInt(32)
    local point = findPointByID(pointID)
    if not point then
        notify(ply, "That authored point no longer exists.", true)
        return
    end

    local newKind = sanitizeKind(net.ReadString())
    local newWeapon = sanitizeWeaponClass(net.ReadString())
    local newYaw = sanitizeYaw(net.ReadFloat())
    local limitAvailable, definition, maximum = objectiveLimitAvailable(newKind, pointID)

    if not limitAvailable then
        notify(ply, string.format("%s allows a maximum of %d point(s) on this map.", definition.label, maximum), true)
        return
    end

    local validPosition, reason

    if isPlayerSpawnKind(newKind) then
        validPosition, reason = validatePlayerSpawnPosition(point.pos, newYaw)
    elseif newKind == "zombie" then
        validPosition, reason = validateZombieSpawnPosition(point.pos, newYaw)
    else
        validPosition, reason = validateFloorPosition(point.pos, newYaw)
    end

    if not validPosition then
        notify(ply, reason or "The point is not valid for that type.", true)
        return
    end

    point.kind = newKind
    point.weapon = newWeapon
    point.yaw = newYaw
    point.pos = validPosition

    savePoints()
    scheduleRebuild()
    syncPoints()
    notify(ply, "Updated authored point #" .. pointID .. ".")
end)

concommand.Add("dmb_spawn_editor_clear", function(ply, _, args)
    if IsValid(ply) and not canEdit(ply) then return end

    if string.lower(args[1] or "") ~= "yes" then
        if IsValid(ply) then
            notify(ply, "Run dmb_spawn_editor_clear yes to remove every authored point on this map.", true)
        else
            print("Run dmb_spawn_editor_clear yes to remove every authored point on this map.")
        end
        return
    end

    state.points = {}
    state.nextPointID = 1
    savePoints()
    scheduleRebuild()
    syncPoints()

    if IsValid(ply) then
        notify(ply, "Removed every authored point on " .. game.GetMap() .. ".")
    end
end)

hook.Add("PlayerInitialSpawn", "DMB_ResetSpawnEditorActiveState", function(ply)
    setEditorActive(ply, false)
end)

hook.Add("InitPostEntity", "DMB_LoadAuthoredWorldPickupSlots", function()
    loadPoints()
    scheduleRebuild()
end)

hook.Add("PostCleanupMap", "DMB_RebuildAuthoredWorldPickupSlots", scheduleRebuild)

hook.Add("OnReloaded", "DMB_ReloadAuthoredWorldPickupSlots", function()
    for _, ply in ipairs(player.GetAll()) do
        setEditorActive(ply, false)
    end

    loadPoints()
    scheduleRebuild()
end)
