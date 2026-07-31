SWEP.Base = "weapon_base"
SWEP.PrintName = "9mm Handgun"
SWEP.Author = "Valve, Siobhan"
SWEP.Category = "Half-Life 2: 2002"
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.UseHands = false
SWEP.DrawCrosshair = true
SWEP.DrawAmmo = true
SWEP.ViewModelFOV = 55
SWEP.ViewModelFlip = false
SWEP.Slot = 1
SWEP.SlotPos = 1
SWEP.HoldType = "pistol"

SWEP.ViewModel = "models/beta_2002/weapons/v_pistol.mdl"
SWEP.WorldModel = "models/beta/weapons/w_pistol.mdl"
SWEP.DMBDeploySpeed = 0.65

SWEP.Primary.Sound = Sound("2002/weapons/pistol/pistol_fire2.wav")
SWEP.Primary.Damage = 8
SWEP.Primary.NumShots = 1
SWEP.Primary.Cone = 0.05
SWEP.Primary.Delay = 0.12
SWEP.Primary.ClipSize = 18
SWEP.Primary.DefaultClip = 36
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "Pistol"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

if CLIENT then
    SWEP.WepSelectIcon = surface.GetTextureID("hl2b/weapons/pistol")
    SWEP.DrawWeaponInfoBox = false
    SWEP.BounceWeaponIcon = false
end

function SWEP:Initialize()
    self:SetHoldType(self.HoldType)
    self:SetDeploySpeed(self.DMBDeploySpeed)
end

function SWEP:PrimaryAttack()
    local owner = self:GetOwner()
    if not IsValid(owner) then return end

    if self:Clip1() <= 0 then
        self:EmitSound("Weapon_Pistol.Empty")
        self:SetNextPrimaryFire(CurTime() + 0.2)
        return
    end

    self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
    self:SetNextSecondaryFire(CurTime() + self.Primary.Delay)
    self:TakePrimaryAmmo(1)

    self:EmitSound(self.Primary.Sound)
    self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
    owner:SetAnimation(PLAYER_ATTACK1)
    owner:MuzzleFlash()

    if owner:IsPlayer() then
        owner:ViewPunch(Angle(-0.5, math.Rand(-0.15, 0.15), 0))
    end

    local bullet = {
        Num = self.Primary.NumShots,
        Src = owner:GetShootPos(),
        Dir = owner:GetAimVector(),
        Spread = Vector(self.Primary.Cone, self.Primary.Cone, 0),
        Tracer = 1,
        Force = 2,
        Damage = self.Primary.Damage,
        AmmoType = self.Primary.Ammo
    }

    owner:FireBullets(bullet)
end

function SWEP:SecondaryAttack()
end

function SWEP:Reload()
    if self:Clip1() >= self.Primary.ClipSize then return end

    local owner = self:GetOwner()
    if not IsValid(owner) or owner:GetAmmoCount(self.Primary.Ammo) <= 0 then return end

    if self:DefaultReload(ACT_VM_RELOAD) then
        self:EmitSound("weapons/beta/pistol/pistol_reload1.wav", 70, 100, 0.8)
    end
end
