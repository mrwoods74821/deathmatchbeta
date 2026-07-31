SWEP.Base = "weapon_base"
SWEP.PrintName = "SLAM"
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
SWEP.SlotPos = 2
SWEP.HoldType = "slam"

SWEP.ViewModel = "models/beta/weapons/v_slam.mdl"
SWEP.WorldModel = "models/beta/weapons/w_slam.mdl"
SWEP.DMBDeploySpeed = 0.65

SWEP.Primary.Delay = 1.4
SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = 3
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "SLAM"

SWEP.Secondary.Delay = 1
SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

local MOLOTOV_BLAST_DAMAGE = 500
local MOLOTOV_BLAST_RADIUS = 200

local function applyMolotovBlastDamage(entity)
    if not IsValid(entity) then return end

    entity:SetSaveValue("m_flDamage", MOLOTOV_BLAST_DAMAGE)
    entity:SetSaveValue("m_DmgRadius", MOLOTOV_BLAST_RADIUS)
end

if CLIENT then
    SWEP.WepSelectIcon = surface.GetTextureID("hl2b/weapons/slam")
    SWEP.DrawWeaponInfoBox = false
    SWEP.BounceWeaponIcon = false
end

function SWEP:Initialize()
    self:SetHoldType(self.HoldType)
    self:SetDeploySpeed(self.DMBDeploySpeed)
end

local function rememberCharge(owner, entity)
    if not IsValid(owner) or not IsValid(entity) then return end

    owner.DMBHL2BSLAMCharges = owner.DMBHL2BSLAMCharges or {}
    owner.DMBHL2BSLAMCharges[entity] = true
    entity.DMBHL2BSLAMOwner = owner
    entity.Owner = owner
end

local function deployTripmine(weapon, owner, trace)
    local mine = ents.Create("npc_tripmine")
    if not IsValid(mine) then return false end

    mine:SetPos(trace.HitPos + trace.HitNormal * 2)
    mine:SetAngles(trace.HitNormal:Angle() + Angle(90, 0, 0))
    mine:SetOwner(owner)
    mine:SetSaveValue("m_hThrower", owner)
    mine:Spawn()
    mine:SetModel(weapon.WorldModel)
    applyMolotovBlastDamage(mine)
    rememberCharge(owner, mine)
    return true
end

local function throwSatchel(weapon, owner)
    local satchel = ents.Create("npc_satchel")
    if not IsValid(satchel) then return false end

    local forward = owner:GetAimVector()
    local origin = owner:WorldSpaceCenter() + forward * 16
    local velocity = forward * 500 + owner:GetVelocity()

    satchel:SetPos(origin)
    satchel:SetAngles(velocity:Angle())
    satchel:SetOwner(owner)
    satchel:SetSaveValue("m_hThrower", owner)
    satchel:Spawn()
    satchel:Activate()
    satchel:SetModel(weapon.WorldModel)
    applyMolotovBlastDamage(satchel)
    satchel:SetMoveType(MOVETYPE_FLYGRAVITY)
    satchel:SetMoveCollide(MOVECOLLIDE_FLY_BOUNCE)
    satchel:SetVelocity(velocity)
    satchel:SetLocalAngularVelocity(Angle(0, 400, 0))
    satchel:SetFriction(0.8)
    rememberCharge(owner, satchel)
    return true
end

function SWEP:PrimaryAttack()
    local owner = self:GetOwner()
    if not IsValid(owner) or owner:GetAmmoCount(self.Primary.Ammo) <= 0 then return end

    self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
    self:SetNextSecondaryFire(CurTime() + self.Primary.Delay)

    local startPos = owner:GetShootPos()
    local trace = util.TraceLine({
        start = startPos,
        endpos = startPos + owner:GetAimVector() * 128,
        filter = owner,
        mask = MASK_SOLID
    })

    local placed = trace.Hit and not trace.HitSky
    if placed then
        self:SendWeaponAnim(ACT_SLAM_STICKWALL_ND_ATTACH)
    else
        self:SendWeaponAnim(ACT_SLAM_THROW_THROW_ND)
    end
    owner:SetAnimation(PLAYER_ATTACK1)

    if SERVER then
        local created = placed and deployTripmine(self, owner, trace) or throwSatchel(self, owner)
        if created then
            owner:RemoveAmmo(1, self.Primary.Ammo)
        end
    end

    if IsFirstTimePredicted() then
        self:EmitSound(placed and "weapons/beta/slam/mine_deploy.wav" or "weapons/beta/slam/throw.wav", 75, 100, 0.9)
    end

    local weapon = self
    timer.Simple(0.55, function()
        if not IsValid(weapon) then return end
        local currentOwner = weapon:GetOwner()
        if not IsValid(currentOwner) or currentOwner:GetActiveWeapon() ~= weapon then return end
        weapon:SendWeaponAnim(placed and ACT_SLAM_DETONATOR_STICKWALL_DRAW or ACT_SLAM_DETONATOR_THROW_DRAW)
    end)
end

local function isOwnedCharge(owner, entity)
    if not IsValid(entity) then return false end
    return entity.DMBHL2BSLAMOwner == owner or entity.Owner == owner or entity:GetOwner() == owner
end

function SWEP:SecondaryAttack()
    local owner = self:GetOwner()
    if not IsValid(owner) then return end

    self:SetNextPrimaryFire(CurTime() + self.Secondary.Delay)
    self:SetNextSecondaryFire(CurTime() + self.Secondary.Delay)
    self:SendWeaponAnim(ACT_SLAM_THROW_DETONATE)

    if IsFirstTimePredicted() then
        self:EmitSound("weapons/beta/slam/detonator_button.wav", 75, 100, 1)
    end

    if not SERVER then return end

    local charges = owner.DMBHL2BSLAMCharges or {}

    -- Recover charges across Lua refreshes or weapon replacement.
    for _, className in ipairs({ "npc_satchel", "npc_tripmine" }) do
        for _, entity in ipairs(ents.FindByClass(className)) do
            if isOwnedCharge(owner, entity) then
                charges[entity] = true
            end
        end
    end

    owner.DMBHL2BSLAMCharges = charges
    for entity in pairs(charges) do
        if not IsValid(entity) then
            charges[entity] = nil
        elseif isOwnedCharge(owner, entity) then
            local className = entity:GetClass()
            if className == "npc_satchel" then
                entity:Fire("Explode", "", 0.2)
            elseif className == "npc_tripmine" then
                local target = entity
                timer.Simple(0.2, function()
                    if IsValid(target) then
                        target:TakeDamage(1, owner, IsValid(self) and self or owner)
                    end
                end)
            end
        end
    end
end

function SWEP:Deploy()
    self:SetHoldType(self.HoldType)
    self:SetDeploySpeed(self.DMBDeploySpeed)
    self:SendWeaponAnim(ACT_SLAM_THROW_ND_DRAW)
    return true
end
