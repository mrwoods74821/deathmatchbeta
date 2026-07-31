DMB = DMB or {}

local NET_SPAWN_PROTECTION = "DMB_SpawnProtectionState"
local NET_WEAPON_LOST = "DMB_WeaponLostWarning"
local METROPOLICE_STUNSTICK = "weapon_hl2b_stunstick_2002"

util.AddNetworkString(NET_SPAWN_PROTECTION)
util.AddNetworkString(NET_WEAPON_LOST)

local function isMetropoliceClass(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return false end

    local classID = ply.DMBClassID or ply:GetNWString("DMB_Class", "")
    return classID == "metropolice"
end

hook.Add("PlayerCanPickupWeapon", "DMB_RestrictStunstickToMetropolice", function(ply, weapon)
    if not IsValid(weapon) or weapon:GetClass() ~= METROPOLICE_STUNSTICK then return end
    return isMetropoliceClass(ply)
end)

hook.Add("WeaponEquip", "DMB_RemoveUnauthorizedStunstick", function(weapon, owner)
    if not IsValid(weapon) or weapon:GetClass() ~= METROPOLICE_STUNSTICK then return end

    timer.Simple(0, function()
        if not IsValid(weapon) or not IsValid(owner) then return end
        if isMetropoliceClass(owner) then return end
        weapon:Remove()
    end)
end)

local function enforceFlashlight()
    local flashlight = GetConVar("mp_flashlight")
    if flashlight and not flashlight:GetBool() then
        RunConsoleCommand("mp_flashlight", "1")
    end
end

hook.Add("Initialize", "DMB_EnableFlashlight", enforceFlashlight)
hook.Add("OnReloaded", "DMB_EnableFlashlight", enforceFlashlight)
timer.Simple(0, enforceFlashlight)

local function sendSpawnProtectionState(ply, active, lockAngles, playEndSound)
    if not IsValid(ply) then return end

    net.Start(NET_SPAWN_PROTECTION)
    net.WriteBool(active == true)

    if active then
        net.WriteAngle(lockAngles or ply:EyeAngles())
    else
        net.WriteBool(playEndSound == true)
    end

    net.Send(ply)
end

function DMB.RefreshPlayerFreeze(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return end

    local shouldFreeze = ply:Alive() and (ply.DMBSpawnProtected or ply.DMBRoundFrozen)
    local wasFrozen = ply.DMBMovementFrozen == true

    -- FL_FROZEN blocks mouse-look as well as movement. Use MOVETYPE_NONE for
    -- the positional lock and keep input filtering in StartCommand instead.
    ply:Freeze(false)

    if shouldFreeze then
        if not wasFrozen then
            local previousMoveType = ply:GetMoveType()
            if previousMoveType == MOVETYPE_NONE then
                previousMoveType = MOVETYPE_WALK
            end

            ply.DMBMoveTypeBeforeFreeze = previousMoveType
        end

        ply.DMBMovementFrozen = true
        ply:SetLocalVelocity(vector_origin)
        if ply:GetMoveType() ~= MOVETYPE_NONE then
            ply:SetMoveType(MOVETYPE_NONE)
        end
        return
    end

    if wasFrozen and ply:GetMoveType() == MOVETYPE_NONE then
        ply:SetMoveType(ply.DMBMoveTypeBeforeFreeze or MOVETYPE_WALK)
    end

    ply.DMBMovementFrozen = false
    ply.DMBMoveTypeBeforeFreeze = nil
end

local function cancelSpawnProtection(ply, playEndSound)
    if not IsValid(ply) then return end

    ply.DMBSpawnProtected = false
    ply.DMBSpawnProtectionEndsAt = nil
    ply.DMBSpawnProtectionAngles = nil
    DMB.RefreshPlayerFreeze(ply)
    sendSpawnProtectionState(ply, false, nil, playEndSound)
end

DMB.CancelSpawnProtection = cancelSpawnProtection

local function beginSpawnProtection(ply)
    if not IsValid(ply) or not ply:Alive() then return end

    ply.DMBSpawnProtectionToken = (ply.DMBSpawnProtectionToken or 0) + 1
    local token = ply.DMBSpawnProtectionToken
    local lockAngles = ply:EyeAngles()
    local playRespawnCue = ply.DMBPlayRespawnProtectionCue == true
    ply.DMBPlayRespawnProtectionCue = false

    local protectionTime = math.max(DMB.GetSettingNumber("dmb_spawn_protection_time", 1), 0)
    if protectionTime <= 0 then
        cancelSpawnProtection(ply, playRespawnCue)
        return
    end

    ply.DMBSpawnProtected = true
    ply.DMBSpawnProtectionEndsAt = CurTime() + protectionTime
    ply.DMBSpawnProtectionAngles = lockAngles
    DMB.RefreshPlayerFreeze(ply)
    sendSpawnProtectionState(ply, true, lockAngles, false)

    timer.Simple(protectionTime, function()
        if not IsValid(ply) or not ply:Alive() then return end
        if ply.DMBSpawnProtectionToken ~= token then return end

        cancelSpawnProtection(ply, playRespawnCue)
    end)
end

hook.Add("PlayerSpawn", "DMB_BeginSpawnProtection", function(ply)
    ply.DMBWeaponsDroppedForDeath = nil

    timer.Simple(0, function()
        beginSpawnProtection(ply)
    end)
end)

local throwableAmmoByClass = {
    weapon_bp_cocktail = "bp_molotov",
    weapon_bp_hopwire = "bp_hopwire",
    weapon_hl2b_frag_2002 = "Grenade",
    weapon_hl2b_slam_2002 = "SLAM"
}

local function spawnDeathWeaponDrop(ply, weapon, index, total)
    if not IsValid(ply) or not IsValid(weapon) or not weapon:IsWeapon() then return nil end

    local className = weapon:GetClass()
    if not isstring(className) or className == "" then return nil end

    local throwableAmmoType = throwableAmmoByClass[className]
    local throwableAmmoAmount
    if throwableAmmoType then
        throwableAmmoAmount = math.max(ply:GetAmmoCount(throwableAmmoType), 0)
        if throwableAmmoAmount <= 0 then return nil end
    end

    local dropped = ents.Create(className)
    if not IsValid(dropped) then return nil end

    local angle = total > 1 and ((index - 1) / total) * math.pi * 2 or 0
    local outward = Vector(math.cos(angle), math.sin(angle), 0)
    dropped.DMBDeathDrop = true
    dropped.DMBStoredThrowableAmmoType = throwableAmmoType
    dropped.DMBStoredThrowableAmmoAmount = throwableAmmoAmount
    dropped:SetNWBool("DMB_DeathDrop", true)
    dropped:SetPos(ply:GetPos() + Vector(0, 0, 28) + outward * 18)
    dropped:SetAngles(Angle(math.Rand(-12, 12), math.deg(angle), math.Rand(-12, 12)))
    dropped:Spawn()
    dropped:Activate()

    if not IsValid(dropped) then return nil end

    if dropped.SetClip1 and weapon.Clip1 then
        dropped:SetClip1(weapon:Clip1())
    end
    if dropped.SetClip2 and weapon.Clip2 then
        dropped:SetClip2(weapon:Clip2())
    end

    local physics = dropped:GetPhysicsObject()
    if IsValid(physics) then
        physics:SetVelocity(ply:GetVelocity() + outward * 110 + Vector(0, 0, 85))
        physics:AddAngleVelocity(VectorRand() * 140)
        physics:Wake()
    end

    if DMB.RegisterDeathWeaponDrop then
        DMB.RegisterDeathWeaponDrop(dropped)
    end

    return dropped
end

local function dropPlayerWeaponsOnDeath(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return end
    if ply.DMBWeaponsDroppedForDeath then return end

    ply.DMBWeaponsDroppedForDeath = true
    local weapons = ply:GetWeapons()
    local validWeapons = {}

    for _, weapon in ipairs(weapons) do
        if IsValid(weapon) and weapon:IsWeapon() then
            validWeapons[#validWeapons + 1] = weapon
        end
    end

    for index, weapon in ipairs(validWeapons) do
        spawnDeathWeaponDrop(ply, weapon, index, #validWeapons)
    end
end

-- The gibbing system uses the engine-created server ragdoll so its
-- CreateEntityRagdoll hook can replace heavy/explosive deaths with gibs.
-- Skip the base gamemode's manual ragdoll when that automatic path is active;
-- otherwise both systems create a corpse for the same player.
function GM:DoPlayerDeath(ply, attacker, damageInfo)
    if not damageInfo:IsDamageType(DMG_REMOVENORAGDOLL) and not ply:GetShouldServerRagdoll() then
        ply:CreateRagdoll()
    end

    ply:AddDeaths(1)

    if IsValid(attacker) and attacker:IsPlayer() then
        if attacker == ply then
            attacker:AddFrags(-1)
        else
            attacker:AddFrags(1)
        end
    end
end

hook.Add("PlayerDeathSound", "DMB_DisableDefaultDeathSound", function()
    return true
end)

hook.Add("DoPlayerDeath", "DMB_DropWeaponsBeforeDeath", function(ply)
    dropPlayerWeaponsOnDeath(ply)
end)

hook.Add("PlayerDeath", "DMB_DropWeaponsOnDeathFallback", function(ply)
    dropPlayerWeaponsOnDeath(ply)
end)

hook.Add("PlayerDeath", "DMB_CancelSpawnProtectionOnDeath", function(ply)
    ply.DMBPlayRespawnProtectionCue = true
    ply.DMBSpawnProtectionToken = (ply.DMBSpawnProtectionToken or 0) + 1
    cancelSpawnProtection(ply, false)
end)

hook.Add("PlayerDisconnected", "DMB_ClearSpawnProtectionOnDisconnect", function(ply)
    ply.DMBSpawnProtectionToken = (ply.DMBSpawnProtectionToken or 0) + 1
    ply.DMBSpawnProtected = false
    ply.DMBSpawnProtectionEndsAt = nil
    ply.DMBSpawnProtectionAngles = nil
    ply.DMBPlayRespawnProtectionCue = false
end)

hook.Add("StartCommand", "DMB_LockProtectedInput", function(ply, command)
    if not ply.DMBSpawnProtected and not ply.DMBRoundFrozen then return end

    command:ClearMovement()
    command:ClearButtons()
end)

hook.Add("SetupMove", "DMB_StopFrozenMovement", function(ply, movement)
    if not ply.DMBSpawnProtected and not ply.DMBRoundFrozen then return end

    movement:SetForwardSpeed(0)
    movement:SetSideSpeed(0)
    movement:SetUpSpeed(0)
    movement:SetVelocity(vector_origin)
    ply:SetLocalVelocity(vector_origin)
end)

hook.Add("EntityTakeDamage", "DMB_BlockSpawnProtectionDamage", function(target)
    if DMB.IsPlayerSpawnProtected and DMB.IsPlayerSpawnProtected(target) then
        return true
    end
end)

hook.Add("OnReloaded", "DMB_ClearExpiredSpawnProtection", function()
    timer.Simple(0, function()
        for _, ply in ipairs(player.GetAll()) do
            local endsAt = tonumber(ply.DMBSpawnProtectionEndsAt) or 0
            if ply.DMBSpawnProtected and endsAt <= CurTime() then
                cancelSpawnProtection(ply, false)
            end
        end
    end)
end)

local RAGDOLL_CLEANUP_TIMER = "DMB_RagdollCleanup"
local RAGDOLL_LIFETIME = 30

local function isRagdoll(entity)
    if not IsValid(entity) then return false end
    local className = entity:GetClass()
    return className == "prop_ragdoll" or className == "prop_ragdoll_attached"
end

local function disableRagdollPlayerCollision(ragdoll)
    if not isRagdoll(ragdoll) then return end
    ragdoll.DMBCreatedAt = ragdoll.DMBCreatedAt or CurTime()
    ragdoll:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
end

local function updateExistingRagdollCollision()
    for _, className in ipairs({ "prop_ragdoll", "prop_ragdoll_attached" }) do
        for _, ragdoll in ipairs(ents.FindByClass(className)) do
            disableRagdollPlayerCollision(ragdoll)
        end
    end
end

hook.Add("OnEntityCreated", "DMB_DisableRagdollPlayerCollision", function(entity)
    timer.Simple(0, function()
        disableRagdollPlayerCollision(entity)
    end)
end)

hook.Add("CreateEntityRagdoll", "DMB_DisableCreatedRagdollPlayerCollision", function(_, ragdoll)
    disableRagdollPlayerCollision(ragdoll)
end)

hook.Add("InitPostEntity", "DMB_UpdateExistingRagdollCollision", updateExistingRagdollCollision)
hook.Add("OnReloaded", "DMB_UpdateReloadedRagdollCollision", updateExistingRagdollCollision)

local function cleanupRagdolls()
    for _, className in ipairs({ "prop_ragdoll", "prop_ragdoll_attached" }) do
        for _, ragdoll in ipairs(ents.FindByClass(className)) do
            if IsValid(ragdoll) then
                ragdoll.DMBCreatedAt = ragdoll.DMBCreatedAt or CurTime()
                if CurTime() - ragdoll.DMBCreatedAt >= RAGDOLL_LIFETIME then
                    SafeRemoveEntity(ragdoll)
                end
            end
        end
    end
end

timer.Create(RAGDOLL_CLEANUP_TIMER, 1, 0, cleanupRagdolls)

function DMB.NotifyWeaponLost(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return end

    net.Start(NET_WEAPON_LOST)
    net.Send(ply)
end
local function removeSelfExplosionCommands()
    concommand.Remove("explode")
    concommand.Remove("gibbing_explode")
end

removeSelfExplosionCommands()
hook.Add("Initialize", "DMB_RemoveSelfExplosionCommands", removeSelfExplosionCommands)
hook.Add("OnReloaded", "DMB_RemoveSelfExplosionCommands", removeSelfExplosionCommands)

