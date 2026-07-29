SWEP.UseHands = false
SWEP.FlareImpactDamage = 45
SWEP.FlareIgniteDuration = 12
SWEP.FlareImpactSound = "weapons/1flaregun/impact.wav"

if SERVER then
    util.PrecacheSound(SWEP.FlareImpactSound)
	SWEP.Weight				= 5
	SWEP.AutoSwitchTo		= false
	SWEP.AutoSwitchFrom		= false
end

if CLIENT then
language.Add("weapon_bp_flaregun", "Flare Gun")

SWEP.PrintName = "Flare Gun"
SWEP.Slot = 1
SWEP.SlotPos = 5
SWEP.DrawAmmo = true
SWEP.DrawCrosshair = true
SWEP.ViewModelFOV = 45
SWEP.ViewModelFlip = false

SWEP.WepSelectIcon = surface.GetTextureID("HUD/swepicons/weapon_flaregunl") 
SWEP.DrawWeaponInfoBox	= false
SWEP.BounceWeaponIcon = false 
end

SWEP.Base 		= "weapon_base"
SWEP.Category	= "Half-Life 2 Beta Sweps"
SWEP.HoldType	= "revolver"
SWEP.Spawnable = true
SWEP.AdminSpawnable = false

SWEP.ViewModel = "models/weapons/v_flar3gun.mdl"
SWEP.WorldModel = "models/weapons/w_flaregun.mdl"

game.AddAmmoType( { name = "bp_flare" } )
if ( CLIENT ) then language.Add( "bp_flare_ammo", "Flares" ) end

SWEP.Primary.Recoil            = 2
SWEP.Primary.Sound = Sound( "weapons/flaregun/fire.wav" )
SWEP.Primary.ClipSize = 1
SWEP.Primary.DefaultClip = 20
SWEP.Primary.Automatic = false
SWEP.Primary.Delay = 1
SWEP.Primary.Ammo = "bp_flare"

SWEP.Secondary.ClipSize = 1
SWEP.Secondary.DefaultClip = 1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo		= "none"

local function isFlareDamageTarget(entity, owner)
    return IsValid(entity)
        and entity ~= owner
        and (entity:IsPlayer() or entity:IsNPC() or entity:IsNextBot())
        and entity:Health() > 0
end

local function applyFlareImpactDamage(weapon, flare, owner, target, hitPosition)
    if not SERVER or not IsValid(flare) or flare.DMBDamageApplied then return false end
    if not isFlareDamageTarget(target, owner) then return false end

    flare.DMBDamageApplied = true

    local damage = DamageInfo()
    damage:SetAttacker(IsValid(owner) and owner or game.GetWorld())
    damage:SetInflictor(IsValid(weapon) and weapon or flare)
    damage:SetDamage(IsValid(weapon) and weapon.FlareImpactDamage or 45)
    damage:SetDamageType(DMG_BURN)
    damage:SetDamagePosition(hitPosition or target:WorldSpaceCenter())

    local forceDirection = target:WorldSpaceCenter() - flare:GetPos()
    if forceDirection:LengthSqr() > 0 then
        forceDirection:Normalize()
        damage:SetDamageForce(forceDirection * 1200)
    end

    target:TakeDamageInfo(damage)
    target:Ignite(IsValid(weapon) and weapon.FlareIgniteDuration or 12, 1)
    flare:EmitSound(IsValid(weapon) and weapon.FlareImpactSound or "weapons/1flaregun/impact.wav", 78, 100, 1, CHAN_WEAPON)
    flare:Fire("Die", "0.05", 0)
    return true
end

function SWEP:Deploy()
	self.Weapon:SendWeaponAnim(ACT_VM_DRAW);
	self:SetNextPrimaryFire( CurTime() + self:SequenceDuration())
	self:Idle()
	return true
end

function SWEP:Think()
	if IsValid(self.Owner)
        and (self.Owner:KeyReleased(IN_ATTACK) or (not self.Owner:KeyDown(IN_ATTACK) and self.Sound)) then
		self:Idle()
	end

	if SERVER and IsValid(self.Flare) and self.Flare:WaterLevel() > 0 then
        self.Flare:Fire("Die", "0.1", 0)
    end
end

function SWEP:PrimaryAttack()
    if self:Clip1() <= 0 then
		self:Reload()
	return
	end
	self.Weapon:SetNextPrimaryFire( CurTime() + self.Primary.Delay )
	self.Weapon:EmitSound( self.Primary.Sound )
	self:LaunchFlare()	
	self.Weapon:TakePrimaryAmmo( 1 )
	self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
	self.Owner:SetAnimation( PLAYER_ATTACK1 )
	self.Weapon:SetNetworkedFloat( "LastShootTime", CurTime() )
	-- Dec 1, 2021: don't viewpunch on NPCs
	if ( self.Owner:IsNPC() ) then return end
	self.Owner:ViewPunch( Angle( math.Rand(-0.4,-0.4) * self.Primary.Recoil, math.Rand(-0.2,0.2) *self.Primary.Recoil, 0 ))
end

function SWEP:SecondaryAttack()
end

function SWEP:LaunchFlare()
	if CLIENT then return end

    local owner = self:GetOwner()
    if not IsValid(owner) then return end

	local forward = owner:EyeAngles():Forward()
	local right = owner:EyeAngles():Right()
	local up = owner:EyeAngles():Up()

	local flare = ents.Create("env_flare")
    if not IsValid(flare) then return end

	flare:SetPos(owner:GetShootPos() + forward * 18 + right * 6 - up * 3)
	flare:SetAngles(owner:EyeAngles())
	flare:SetKeyValue("scale", "5")
    flare:SetOwner(owner)
	flare:Spawn()
	flare:Activate()

    self.Flare = flare
    flare.DMBSourceWeapon = self
    flare.DMBSourceOwner = owner

    local previousPosition = flare:GetPos()
    local expiresAt = CurTime() + 20
    local timerName = "DMB_FlareDamage_" .. flare:EntIndex()

    flare:CallOnRemove(timerName, function()
        timer.Remove(timerName)
    end)

    timer.Create(timerName, 0.02, 0, function()
        if not IsValid(flare) then
            timer.Remove(timerName)
            return
        end

        if CurTime() >= expiresAt or flare:WaterLevel() > 0 then
            flare:Fire("Die", "0.05", 0)
            timer.Remove(timerName)
            return
        end

        local currentPosition = flare:GetPos()
        local trace = util.TraceHull({
            start = previousPosition,
            endpos = currentPosition,
            mins = Vector(-7, -7, -7),
            maxs = Vector(7, 7, 7),
            mask = MASK_SHOT,
            filter = { owner, self, flare }
        })

        if IsValid(trace.Entity)
            and applyFlareImpactDamage(self, flare, owner, trace.Entity, trace.HitPos) then
            timer.Remove(timerName)
            return
        end

        for _, entity in ipairs(ents.FindInSphere(currentPosition, 14)) do
            if applyFlareImpactDamage(self, flare, owner, entity, currentPosition) then
                timer.Remove(timerName)
                return
            end
        end

        previousPosition = currentPosition
    end)

	flare:Fire("Launch", "2000", 0)
	flare:Fire("Die", "20", 0)
end

function SWEP:Reload()
	if self:Clip1() < self.Primary.ClipSize and self.Owner:GetAmmoCount(self.Primary.Ammo) > 0 then
	if self:DefaultReload( ACT_VM_RELOAD ) then 
	self:SetNextPrimaryFire( CurTime() + self:SequenceDuration())
	self:SetNextSecondaryFire( CurTime() + self:SequenceDuration())
	self:NextThink( CurTime() + self:SequenceDuration() )
	self:Idle()
		end
	end
end

function SWEP:Initialize()
	self:SetWeaponHoldType(self.HoldType)
end

function SWEP:Holster( weapon )
	if ( CLIENT ) then return end

	self:StopIdle()
	
	return true
end

function SWEP:DoIdleAnimation()
	self:SendWeaponAnim( ACT_VM_IDLE )
end

function SWEP:DoIdle()
	self:DoIdleAnimation()

	timer.Adjust( "weapon_idle" .. self:EntIndex(), self:SequenceDuration(), 0, function()
		if not IsValid(self) then timer.Destroy("weapon_idle" .. self:EntIndex()) return end

		self:DoIdleAnimation()
	end )
end

function SWEP:StopIdle()
	timer.Destroy( "weapon_idle" .. self:EntIndex() )
end

function SWEP:Idle()
	if CLIENT or not IsValid(self.Owner) then return end
	timer.Create( "weapon_idle" .. self:EntIndex(), self:SequenceDuration() - 0.2, 1, function()
		if not IsValid(self) then return end
		self:DoIdle()
	end )
end
