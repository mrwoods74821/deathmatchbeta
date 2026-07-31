SWEP.Base = "weapon_base"
SWEP.PrintName = "Stunbaton"
SWEP.Author = "Valve, Siobhan"
SWEP.Category = "Half-Life 2: 2002"
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = false
SWEP.DrawCrosshair = true
SWEP.DrawAmmo = false
SWEP.ViewModelFOV = 55
SWEP.ViewModelFlip = false
SWEP.Slot = 0
SWEP.SlotPos = 0
SWEP.HoldType = "melee"

SWEP.ViewModel = "models/beta/weapons/v_stunbaton.mdl"
SWEP.WorldModel = "models/beta/weapons/w_stunbaton.mdl"
SWEP.DMBDeploySpeed = 0.65

SWEP.Primary.Damage = 10
SWEP.Primary.Delay = 0.6
SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

if CLIENT then
    SWEP.WepSelectIcon = surface.GetTextureID("hl2b/weapons/stunbaton")
    SWEP.DrawWeaponInfoBox = false
    SWEP.BounceWeaponIcon = false
end

local swingSounds = {
    "weapons/beta/stunstick/stunstick_swing1.wav",
    "weapons/beta/stunstick/stunstick_swing2.wav"
}

local fleshHitSounds = {
    "weapons/beta/stunstick/stunstick_fleshhit1.wav",
    "weapons/beta/stunstick/stunstick_fleshhit2.wav"
}

local worldHitSounds = {
    "weapons/beta/stunstick/stunstick_impact1.wav",
    "weapons/beta/stunstick/stunstick_impact2.wav"
}

function SWEP:Initialize()
    self:SetHoldType(self.HoldType)
    self:SetDeploySpeed(self.DMBDeploySpeed)
end

local function isFleshTarget(entity)
    return IsValid(entity) and (entity:IsPlayer() or entity:IsNPC() or entity:IsNextBot())
end

function SWEP:PrimaryAttack()
    local owner = self:GetOwner()
    if not IsValid(owner) then return end

    self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
    self:SetNextSecondaryFire(CurTime() + self.Primary.Delay)
    owner:SetAnimation(PLAYER_ATTACK1)
    self:EmitSound(swingSounds[math.random(#swingSounds)], 75, 100, 0.9)

    if SERVER and owner:IsPlayer() then
        owner:LagCompensation(true)
    end

    local startPos = owner:GetShootPos()
    local trace = util.TraceHull({
        start = startPos,
        endpos = startPos + owner:GetAimVector() * 48,
        filter = owner,
        mins = Vector(-10, -10, -8),
        maxs = Vector(10, 10, 8),
        mask = MASK_SHOT_HULL
    })

    if SERVER and owner:IsPlayer() then
        owner:LagCompensation(false)
    end

    if not trace.Hit then
        self:SendWeaponAnim(ACT_VM_MISSCENTER)
        return
    end

    self:SendWeaponAnim(ACT_VM_HITCENTER)

    if IsFirstTimePredicted() then
        local sounds = isFleshTarget(trace.Entity) and fleshHitSounds or worldHitSounds
        self:EmitSound(sounds[math.random(#sounds)], 80, 100, 1)
    end

    if SERVER then
        local hitEntity = trace.Entity
        if IsValid(hitEntity) then
            local damage = DamageInfo()
            damage:SetAttacker(owner)
            damage:SetInflictor(self)
            damage:SetDamage(self.Primary.Damage)
            damage:SetDamageType(DMG_CLUB + DMG_SHOCK)
            damage:SetDamagePosition(trace.HitPos)
            damage:SetDamageForce(owner:GetAimVector() * 1800)
            hitEntity:DispatchTraceAttack(damage, trace, owner:GetAimVector())

            local physics = hitEntity:GetPhysicsObject()
            if IsValid(physics) then
                physics:ApplyForceOffset(owner:GetAimVector() * 800, trace.HitPos)
            end
        end

        local effect = EffectData()
        effect:SetOrigin(trace.HitPos)
        effect:SetStart(startPos)
        effect:SetSurfaceProp(trace.SurfaceProps)
        effect:SetDamageType(DMG_CLUB)
        effect:SetHitBox(trace.HitBox)
        effect:SetEntity(trace.Entity)
        util.Effect("Impact", effect, true, true)
    end
end

function SWEP:SecondaryAttack()
end
