SWEP.Base = "weapon_base"
SWEP.PrintName = "Hand Grenade"
SWEP.Author = "Valve, Siobhan"
SWEP.Category = "Half-Life 2: 2002"
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = false
SWEP.DrawCrosshair = true
SWEP.DrawAmmo = true
SWEP.ViewModelFOV = 55
SWEP.ViewModelFlip = false
SWEP.Slot = 4
SWEP.SlotPos = 1
SWEP.HoldType = "grenade"

SWEP.ViewModel = "models/beta_2002/weapons/v_grenade.mdl"
SWEP.WorldModel = "models/beta/weapons/w_grenade.mdl"
SWEP.DMBDeploySpeed = 0.65

SWEP.Primary.Delay = 0.5
SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = 3
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "Grenade"

SWEP.Secondary.Delay = 0.5
SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

local MOLOTOV_BLAST_DAMAGE = 500
local MOLOTOV_BLAST_RADIUS = 200
local GRENADE_WARN_TIME = 1.5
local managedGrenades = SERVER and setmetatable({}, { __mode = "k" }) or nil

local function removeNativeGrenadeEffects(grenade)
    if not grenade then return end

    local glow = grenade.DMBFragGlow
    local trail = grenade.DMBFragTrail

    grenade.DMBFragGlow = nil
    grenade.DMBFragTrail = nil

    if IsValid(glow) then glow:Remove() end
    if IsValid(trail) then trail:Remove() end
end

local function bindNativeGrenadeEffects(grenade)
    if not IsValid(grenade) then return end

    local glow = grenade:GetInternalVariable("m_pMainGlow")
    if IsValid(glow) and grenade.DMBFragGlow ~= glow then
        grenade.DMBFragGlow = glow
        grenade:DeleteOnRemove(glow)
    end

    local trail = grenade:GetInternalVariable("m_pGlowTrail")
    if IsValid(trail) and grenade.DMBFragTrail ~= trail then
        grenade.DMBFragTrail = trail
        grenade:DeleteOnRemove(trail)
    end
end

local function applyMolotovBlastDamage(entity)
    if not IsValid(entity) then return end

    entity:SetSaveValue("m_flDamage", MOLOTOV_BLAST_DAMAGE)
    entity:SetSaveValue("m_DmgRadius", MOLOTOV_BLAST_RADIUS)
end

local function activateNativeGrenade(grenade, fuse)
    if not IsValid(grenade) then return false end

    grenade.DMBFragFuseEndsAt = CurTime() + fuse
    grenade.DMBFragNextBlipDelay = 0
    managedGrenades[grenade] = true

    grenade:CallOnRemove("DMB_ClearManagedFrag", function(removedGrenade)
        managedGrenades[removedGrenade] = nil
        removeNativeGrenadeEffects(removedGrenade)
    end)

    -- The native input installs DelayThink, creates the red glow/trail,
    -- starts Grenade.Blip immediately, and detonates after this duration.
    grenade:Fire("SetTimer", tostring(fuse), 0)

    timer.Simple(0, function()
        bindNativeGrenadeEffects(grenade)
    end)

    return true
end

if SERVER then
    local function isManagedGrenade(grenade)
        return IsValid(grenade)
            and grenade:GetClass() == "npc_grenade_frag"
            and isnumber(grenade.DMBFragFuseEndsAt)
    end

    local function captureManagedGrenadeFuse(grenade)
        if not isManagedGrenade(grenade) then return end

        local nextBlipDelay = tonumber(grenade:GetInternalVariable("m_flNextBlipTime"))
        if nextBlipDelay then
            grenade.DMBFragNextBlipDelay = math.max(nextBlipDelay, 0)
        end
    end

    local function restoreManagedGrenadeFuse(grenade)
        if not isManagedGrenade(grenade) then return end

        local now = CurTime()
        local remaining = grenade.DMBFragFuseEndsAt - now
        if remaining <= 0 then
            grenade:Fire("SetTimer", "0.01", 0)
            return
        end

        local nextBlipDelay = tonumber(grenade.DMBFragNextBlipDelay) or 0

        grenade:SetSaveValue("m_flDetonateTime", remaining)
        grenade:SetSaveValue("m_flWarnAITime", math.max(remaining - GRENADE_WARN_TIME, 0))
        grenade:SetSaveValue("m_flNextBlipTime", math.max(nextBlipDelay, 0))
        grenade:SetSaveValue("m_bHasWarnedAI", remaining <= GRENADE_WARN_TIME)
    end

    for _, hookName in ipairs({ "AllowPlayerPickup", "PhysgunPickup", "GravGunPickupAllowed" }) do
        hook.Add(hookName, "DMB_CaptureThrownGrenadeFuse_" .. hookName, function(_, entity)
            captureManagedGrenadeFuse(entity)
        end)
    end

    for _, hookName in ipairs({ "OnPlayerPhysicsPickup", "OnPhysgunPickup", "GravGunOnPickedUp" }) do
        hook.Add(hookName, "DMB_RestoreThrownGrenadeFuse_" .. hookName, function(_, entity)
            restoreManagedGrenadeFuse(entity)
        end)
    end

    hook.Add("Think", "DMB_EnforceThrownGrenadeFuse", function()
        for grenade in pairs(managedGrenades) do
            if not isManagedGrenade(grenade) then
                managedGrenades[grenade] = nil
            else
                bindNativeGrenadeEffects(grenade)

                local nativeRemaining = tonumber(grenade:GetInternalVariable("m_flDetonateTime"))
                local expectedRemaining = math.max(grenade.DMBFragFuseEndsAt - CurTime(), 0)

                if nativeRemaining
                    and math.abs(nativeRemaining - expectedRemaining) > 0.1 then
                    restoreManagedGrenadeFuse(grenade)
                else
                    captureManagedGrenadeFuse(grenade)
                end
            end
        end
    end)
end

if CLIENT then
    SWEP.WepSelectIcon = surface.GetTextureID("hl2b/weapons/grenade")
    SWEP.DrawWeaponInfoBox = false
    SWEP.BounceWeaponIcon = false
end

function SWEP:SetupDataTables()
    self:NetworkVar("Bool", 0, "HL2BPinPulled")
    self:NetworkVar("Float", 0, "HL2BPinTime")
    self:NetworkVar("Int", 0, "HL2BThrowMode")
end

function SWEP:Initialize()
    self:SetHoldType(self.HoldType)
    self:SetDeploySpeed(self.DMBDeploySpeed)
end

function SWEP:CanStartThrow()
    local owner = self:GetOwner()
    return IsValid(owner) and not self:GetHL2BPinPulled() and owner:GetAmmoCount(self.Primary.Ammo) > 0
end

function SWEP:StartThrow(mode)
    if not self:CanStartThrow() then return end

    self:SetHL2BPinPulled(true)
    self:SetHL2BPinTime(CurTime())
    self:SetHL2BThrowMode(mode)
    self:SetNextPrimaryFire(CurTime() + 0.15)
    self:SetNextSecondaryFire(CurTime() + 0.15)
    self:SendWeaponAnim(mode == 2 and ACT_VM_PULLBACK_LOW or ACT_VM_PULLBACK_HIGH)

    if IsFirstTimePredicted() then
        self:EmitSound("WeaponFrag.Pin", 70, 100, 0.8)
    end
end

function SWEP:PrimaryAttack()
    self:StartThrow(1)
end

function SWEP:SecondaryAttack()
    self:StartThrow(2)
end

function SWEP:ThrowGrenade()
    if not self:GetHL2BPinPulled() then return end

    local owner = self:GetOwner()
    if not IsValid(owner) then
        self:SetHL2BPinPulled(false)
        return
    end

    local mode = self:GetHL2BThrowMode()
    local eyeAngles = owner:EyeAngles()
    local forward = eyeAngles:Forward()
    local speed = mode == 2 and 400 or 800
    local origin = owner:GetShootPos() + forward * 16
    if mode == 2 then
        origin = origin - eyeAngles:Up() * 12
    end

    local velocity = forward * speed + owner:GetVelocity()
    local heldTime = math.max(CurTime() - self:GetHL2BPinTime(), 0)
    local fuse = math.max(3 - heldTime, 0.05)

    -- Clear the primed state before spawning the live grenade.
    self:SetHL2BPinPulled(false)
    self:SetHL2BPinTime(0)
    self:SetHL2BThrowMode(0)

    if SERVER then
        local grenade = ents.Create("npc_grenade_frag")
        if IsValid(grenade) then
            grenade:SetPos(origin)
            grenade:SetAngles(velocity:Angle())
            grenade:SetSaveValue("m_hThrower", owner)
            grenade:Spawn()
            grenade:Activate()
            grenade:SetModel(self.WorldModel)
            applyMolotovBlastDamage(grenade)
            activateNativeGrenade(grenade, fuse)

            local physics = grenade:GetPhysicsObject()
            if IsValid(physics) then
                physics:SetVelocity(velocity)
                physics:AddAngleVelocity(Vector(math.random(-200, 200), math.random(400, 500), math.random(-100, 100)))
            else
                grenade:SetVelocity(velocity)
            end
        end

        owner:RemoveAmmo(1, self.Primary.Ammo)
    end

    self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
    self:SetNextSecondaryFire(CurTime() + self.Secondary.Delay)
    self:SendWeaponAnim(ACT_VM_THROW)
    owner:SetAnimation(PLAYER_ATTACK1)

    if IsFirstTimePredicted() then
        self:EmitSound("WeaponFrag.Throw", 75, 100, 0.8)
    end

    local weapon = self
    timer.Simple(0.45, function()
        if not IsValid(weapon) then return end
        local currentOwner = weapon:GetOwner()
        if not IsValid(currentOwner) or currentOwner:GetActiveWeapon() ~= weapon then return end
        weapon:SendWeaponAnim(ACT_VM_DRAW)
    end)
end

function SWEP:Think()
    if not self:GetHL2BPinPulled() then return end

    local owner = self:GetOwner()
    if not IsValid(owner) then return end

    local mode = self:GetHL2BThrowMode()
    local key = mode == 2 and IN_ATTACK2 or IN_ATTACK
    if not owner:KeyDown(key) or CurTime() - self:GetHL2BPinTime() >= 3 then
        self:ThrowGrenade()
    end
end

function SWEP:Holster()
    return not self:GetHL2BPinPulled()
end
