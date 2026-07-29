SWEP.DrawCrosshair = true
SWEP.UseHands = false
if SERVER then
	SWEP.Weight				= 5
	SWEP.AutoSwitchTo		= true
	SWEP.AutoSwitchFrom		= true
	SWEP.HoldType			= "shotgun"
end

if CLIENT then
language.Add("weapon_bp_shotgun", "Beta Shotgun")

SWEP.Category		= "Half-Life 2 Beta Sweps"
SWEP.PrintName		= "Beta Shotgun"
SWEP.Slot		= 3
SWEP.SlotPos		= 4
SWEP.DrawAmmo		= true
SWEP.DrawCrosshair	= true
SWEP.ViewModelFOV	= 60
SWEP.ViewModelFlip	= false
SWEP.WepSelectIcon	= surface.GetTextureID("HUD/swepicons/leak_shotgun") 
SWEP.DrawWeaponInfoBox	= false
SWEP.BounceWeaponIcon	= false 
SWEP.HoldType		= "shotgun"
end

SWEP.ViewModel		= "models/weapons/v_shotgun_old.mdl"
SWEP.WorldModel		= "models/weapons/w_shotgun.mdl"
SWEP.HoldType		= "shotgun"
				
SWEP.Spawnable      	= true
SWEP.AdminSpawnable  	= true

game.AddAmmoType( { name = "bp_shotgun" } )
if ( CLIENT ) then language.Add( "bp_shotgun_ammo", "12 Gauge Ammo" ) end

SWEP.Primary.ClipSize		= 6					
SWEP.Primary.DefaultClip	= 18					
SWEP.Primary.Automatic		= false				
SWEP.Primary.Ammo		= "bp_shotgun"
SWEP.Primary.Delay		= 1 	
SWEP.Primary.Recoil		= 3		
SWEP.Primary.Damage		= 12		
SWEP.Primary.NumShots		= 5		
SWEP.Primary.Cone		= 0.07

SWEP.Secondary.ClipSize		= -1					
SWEP.Secondary.DefaultClip	= -1					
SWEP.Secondary.Automatic	= false				
SWEP.Secondary.Ammo		= "none"
SWEP.Secondary.Delay		= 1.2
SWEP.Secondary.Recoil		= 5
SWEP.Secondary.Damage		= 12
SWEP.Secondary.NumShots		= 10
SWEP.Secondary.Cone		= 0.09

SWEP.ShellDelay			= 0.53

SWEP.ShotgunReloading		= true
SWEP.ShotgunFinish		= 0.5
SWEP.ShotgunBeginReload		= 0.5



-----------------------Main functions----------------------------
local function schedulePump(weapon)
    if not IsValid(weapon) then return end

    local owner = weapon:GetOwner()
    timer.Simple(0.3, function()
        if not IsValid(weapon) or not IsValid(owner) then return end
        if weapon:GetOwner() ~= owner then return end
        if owner:IsPlayer() and not owner:Alive() then return end
        if owner.GetActiveWeapon and owner:GetActiveWeapon() ~= weapon then return end

        weapon:SendWeaponAnim(ACT_SHOTGUN_PUMP)
        weapon:EmitSound("weapons/1shotgun1/Shotgun_Cock.wav", 75, 100, 1, CHAN_ITEM)
    end)
end

function SWEP:Deploy()
	self.Weapon:SendWeaponAnim(ACT_VM_DRAW);
		self:SetNextPrimaryFire( CurTime() + self:SequenceDuration())
		self:SetNextSecondaryFire( CurTime() + self:SequenceDuration())
		self:NextThink( CurTime() + self:SequenceDuration() )
		self:Idle()
	return true
end

function SWEP:Initialize()
util.PrecacheSound("weapons/1shotgun1/Shotgun_secondaryfire_DoubleBlast.wav")
util.PrecacheSound("weapons/1shotgun1/Shotgun_Fire1.wav")
util.PrecacheSound("weapons/1shotgun1/Shotgun_Reload1.wav")
util.PrecacheSound("weapons/1shotgun1/Shotgun_Reload2.wav")
util.PrecacheSound("weapons/1shotgun1/Shotgun_Reload3.wav")
util.PrecacheSound("weapons/1shotgun1/Shotgun_Cock.wav")
self.Weapon:SetNetworkedBool( "reloading", false )
end

 
function SWEP:PrimaryAttack()
if self.Weapon:Clip1() == 0 then return end
bullet = {}
	bullet.Num    = 5
	bullet.Src    = self.Owner:GetShootPos()
	bullet.Dir    = self.Owner:GetAimVector()
	bullet.Spread = Vector(.07,.07,.07)
	bullet.Tracer = 1
	bullet.Force  = 10
	bullet.Damage = 12
self.Owner:FireBullets( bullet )

-- Dec 1, 2021: don't viewpunch on NPCs
if ( !self.Owner:IsNPC() ) then
    self.Owner:ViewPunch( Angle( -1,math.random(-1,1),0 ) )
end
self.Weapon:SetNextPrimaryFire(CurTime() + 1)
self.Weapon:SetNextSecondaryFire(CurTime() + 1)
self.Weapon:EmitSound("weapons/1shotgun1/Shotgun_Fire1.wav", 75, 100, 1, CHAN_WEAPON)
self.Weapon:SendWeaponAnim( ACT_VM_PRIMARYATTACK )
self:TakePrimaryAmmo( 1 )
self.Owner:SetAnimation( PLAYER_ATTACK1 )
schedulePump(self)
end
 
function SWEP:SecondaryAttack()
if self:Clip1() <= 1 then 
	if self.Weapon:Clip1() == 0 then return end
		bullet = {}
		bullet.Num    = 5
		bullet.Src    = self.Owner:GetShootPos()
		bullet.Dir    = self.Owner:GetAimVector()
		bullet.Spread = Vector(.07,.07,.07)
		bullet.Tracer = 1
		bullet.Force  = 10
		bullet.Damage = 12
		self.Owner:FireBullets( bullet )
		-- Dec 1, 2021: don't viewpunch on NPCs
	    if ( !self.Owner:IsNPC() ) then
		    self.Owner:ViewPunch( Angle( -1,math.random(-1,1),0 ) )
		end
		self.Weapon:SetNextPrimaryFire(CurTime() + 1.2)
		self.Weapon:SetNextSecondaryFire(CurTime() + 1.2)
		self.Weapon:EmitSound("weapons/1shotgun1/Shotgun_secondaryfire_DoubleBlast.wav", 75, 100, 1, CHAN_WEAPON)
		self.Weapon:SendWeaponAnim( ACT_VM_PRIMARYATTACK )
		self:TakePrimaryAmmo( 1 )
		self.Owner:SetAnimation( PLAYER_ATTACK1 )
		schedulePump(self)
	return end
	bullet = {}
	bullet.Num    = 10
	bullet.Src    = self.Owner:GetShootPos()
	bullet.Dir    = self.Owner:GetAimVector()
	bullet.Spread = Vector(.09,.09,.09)
	bullet.Tracer = 1
	bullet.Force  = 10
	bullet.Damage = 12
	self.Owner:FireBullets( bullet )
	-- Dec 1, 2021: don't viewpunch on NPCs
	if ( !self.Owner:IsNPC() ) then
	    self.Owner:ViewPunch( Angle( -3,math.random(-1,1),0 ) )
	end
	self.Weapon:SetNextPrimaryFire(CurTime() + 1.2)
	self.Weapon:SetNextSecondaryFire(CurTime() + 1.2)
	self.Weapon:EmitSound("weapons/1shotgun1/Shotgun_secondaryfire_DoubleBlast.wav", 75, 100, 1, CHAN_WEAPON)
	self.Weapon:SendWeaponAnim( ACT_VM_PRIMARYATTACK )
	self:TakePrimaryAmmo( 2 )
	self.Owner:SetAnimation( PLAYER_ATTACK1 )
	schedulePump(self)
end

function SWEP:Initialize()
	self:SetWeaponHoldType( self.HoldType )
end

function SWEP:Reload()
	
	if ( CLIENT ) then return end
	
	-- Already reloading
	if ( self.Weapon:GetNetworkedBool( "reloading", false ) ) then return end
	
	-- Start reloading if we can
	if ( self.Weapon:Clip1() < self.Primary.ClipSize && self.Owner:GetAmmoCount( self.Primary.Ammo ) > 0 ) then
		
		self.Weapon:SetNetworkedBool( "reloading", true )
		self.Weapon:SetVar( "reloadtimer", CurTime() + 0.4 )
		self.Weapon:SendWeaponAnim( ACT_VM_RELOAD )
		self.Owner:DoReloadEvent()
		end
	end

function SWEP:Think()

	if ( self.Weapon:GetNetworkedBool( "reloading", false ) ) then
	
		if ( self.Weapon:GetVar( "reloadtimer", 0 ) < CurTime() ) then
			
			-- Finsished reload -
			if ( self.Weapon:Clip1() >= self.Primary.ClipSize || self.Owner:GetAmmoCount( self.Primary.Ammo ) <= 0 ) then
				self.Weapon:SetNetworkedBool( "reloading", false )
				return
			end
			
			-- Next cycle
			self.Weapon:SetVar( "reloadtimer", CurTime() + 0.4 ) 
			self.Weapon:SendWeaponAnim( ACT_VM_RELOAD )
			self.Weapon:EmitSound("weapons/1shotgun1/Shotgun_Reload" .. math.random( 1,2,3 ) .. ".wav")
            local AnimationTime = self.Owner:GetViewModel():SequenceDuration()
            self.ReloadingTime = CurTime() + AnimationTime
            self:SetNextPrimaryFire(CurTime() + AnimationTime)
            self:SetNextSecondaryFire(CurTime() + AnimationTime)

			
			-- Add ammo
			self.Weapon:SetClip1(  self.Weapon:Clip1() + 1 )
			self.Owner:RemoveAmmo( 1, self.Primary.Ammo, false )
			
			-- Finish filling, final pump
			if ( self.Weapon:Clip1() >= self.Primary.ClipSize || self.Owner:GetAmmoCount( self.Primary.Ammo ) <= 0 ) then
				self.Weapon:SendWeaponAnim( ACT_SHOTGUN_RELOAD_FINISH )
				self:SetNextPrimaryFire( CurTime() + self:SequenceDuration())
				self:SetNextSecondaryFire( CurTime() + self:SequenceDuration())
				self:NextThink( CurTime() + self:SequenceDuration() )
				self:Idle()			
			end
		end
	end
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
	if not IsValid(self) then return end
	self:DoIdleAnimation()

	local weapon = self
	local timerName = "weapon_idle" .. weapon:EntIndex()
	timer.Adjust(timerName, weapon:SequenceDuration(), 0, function()
		if not IsValid(weapon) then
			timer.Destroy(timerName)
			return
		end

		weapon:DoIdleAnimation()
	end)
end

function SWEP:StopIdle()
	timer.Destroy( "weapon_idle" .. self:EntIndex() )
end

function SWEP:Idle()
	if ( CLIENT || !IsValid( self.Owner ) ) then return end
	timer.Create( "weapon_idle" .. self:EntIndex(), self:SequenceDuration() - 0.2, 1, function()
		if ( !IsValid( self ) ) then return end
		self:DoIdle()
	end )
end
