DMB = DMB or {}

local MINIMUM_HALF_EXTENT = 1
local MAXIMUM_BOUND = 16384
local BOX_FALLBACK_MODELS = {
    ["models/beta/weapons/w_grenade.mdl"] = true,
    ["models/beta/weapons/w_pistol.mdl"] = true,
    ["models/beta/weapons/w_slam.mdl"] = true,
    ["models/beta/weapons/w_stunbaton.mdl"] = true
}

local function finiteNumber(value)
    return isnumber(value)
        and value == value
        and value > -MAXIMUM_BOUND
        and value < MAXIMUM_BOUND
end

local function sanitizePhysicsBounds(entity)
    local mins = entity:OBBMins()
    local maxs = entity:OBBMaxs()

    if not isvector(mins) or not isvector(maxs)
        or not finiteNumber(mins.x) or not finiteNumber(mins.y) or not finiteNumber(mins.z)
        or not finiteNumber(maxs.x) or not finiteNumber(maxs.y) or not finiteNumber(maxs.z) then
        return Vector(-4, -4, -4), Vector(4, 4, 4)
    end

    local center = (mins + maxs) * 0.5
    local halfExtent = (maxs - mins) * 0.5

    halfExtent.x = math.max(math.abs(halfExtent.x), MINIMUM_HALF_EXTENT)
    halfExtent.y = math.max(math.abs(halfExtent.y), MINIMUM_HALF_EXTENT)
    halfExtent.z = math.max(math.abs(halfExtent.z), MINIMUM_HALF_EXTENT)

    return center - halfExtent, center + halfExtent
end

local function initializePhysicsObject(entity, forceReinitialize, surfaceProperty)
    local physics = entity:GetPhysicsObject()
    local modelPhysicsInitialized = IsValid(physics)
    local modelPath = string.lower(entity:GetModel() or "")
    local requiresBoxFallback = BOX_FALLBACK_MODELS[modelPath] == true

    if (forceReinitialize or not IsValid(physics)) and not requiresBoxFallback then
        modelPhysicsInitialized = entity:PhysicsInit(SOLID_VPHYSICS) == true
        physics = entity:GetPhysicsObject()
    end

    local usedBoxFallback = false
    if requiresBoxFallback or not modelPhysicsInitialized or not IsValid(physics) then
        local mins, maxs = sanitizePhysicsBounds(entity)
        entity:PhysicsInitBox(mins, maxs, surfaceProperty)
        physics = entity:GetPhysicsObject()
        usedBoxFallback = IsValid(physics)
    end

    return physics, usedBoxFallback
end

function DMB.EnsurePickupPhysics(entity, options)
    if not IsValid(entity) then return false, false end
    if entity:IsWeapon() and IsValid(entity:GetOwner()) then return false, false end

    options = options or {}

    local surfaceProperty = options.surfaceProperty
        or (entity:IsWeapon() and "weapon" or "default")
    local physics, usedBoxFallback = initializePhysicsObject(
        entity,
        options.forceReinitialize == true,
        surfaceProperty
    )

    if not IsValid(physics) then
        return false, usedBoxFallback
    end

    entity:SetMoveType(MOVETYPE_VPHYSICS)
    entity:SetSolid(SOLID_VPHYSICS)
    entity:SetCollisionGroup(options.collisionGroup
        or (entity:IsWeapon() and COLLISION_GROUP_WEAPON or COLLISION_GROUP_NONE))

    physics:EnableGravity(true)
    physics:EnableMotion(true)
    physics:EnableDrag(true)

    if options.resetVelocity then
        physics:SetVelocity(vector_origin)
        physics:AddAngleVelocity(-physics:GetAngleVelocity())
    end

    if isvector(options.velocity) then
        physics:SetVelocity(options.velocity)
    end

    if isvector(options.angularVelocity) then
        physics:AddAngleVelocity(options.angularVelocity)
    end

    physics:Wake()

    entity.DMBPickupPhysicsReady = true
    entity.DMBPickupPhysicsBoxFallback = entity.DMBPickupPhysicsBoxFallback == true
        or usedBoxFallback

    return true, entity.DMBPickupPhysicsBoxFallback
end

local function repairUnownedWeapon(weapon)
    if not IsValid(weapon) or not weapon:IsWeapon() then return end
    if IsValid(weapon:GetOwner()) then return end

    DMB.EnsurePickupPhysics(weapon)
end

hook.Add("OnEntityCreated", "DMB_RepairWorldWeaponPhysics", function(entity)
    if not IsValid(entity) or not entity:IsWeapon() then return end

    timer.Simple(0, function()
        repairUnownedWeapon(entity)
    end)
end)

hook.Add("PlayerDroppedWeapon", "DMB_RepairManuallyDroppedWeaponPhysics", function(owner, weapon)
    timer.Simple(0, function()
        if not IsValid(weapon) or IsValid(weapon:GetOwner()) then return end

        local repaired, usedBoxFallback = DMB.EnsurePickupPhysics(weapon)
        if not repaired or not usedBoxFallback or weapon.DMBManualDropImpulseApplied then return end

        weapon.DMBManualDropImpulseApplied = true
        local physics = weapon:GetPhysicsObject()
        if not IsValid(physics) then return end

        local ownerVelocity = IsValid(owner) and owner:GetVelocity() or vector_origin
        local forward = IsValid(owner) and owner:GetAimVector() or Vector(1, 0, 0)
        physics:SetVelocity(ownerVelocity + forward * 90 + Vector(0, 0, 55))
        physics:AddAngleVelocity(VectorRand() * 120)
        physics:Wake()
    end)
end)
