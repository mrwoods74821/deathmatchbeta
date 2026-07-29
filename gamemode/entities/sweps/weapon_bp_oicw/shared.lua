SWEP.UseHands = false
if SERVER then
end

if CLIENT then
language.Add("weapon_bp_oicw", "OICW")

SWEP.Category = "Half-Life 2 Beta Sweps"
SWEP.PrintName = "OICW"
SWEP.Slot = 2
SWEP.SlotPos = 4
SWEP.DrawAmmo = true
SWEP.DrawCrosshair = true
SWEP.ViewModelFOV = 55
SWEP.ViewModelFlip = false
SWEP.WepSelectIcon = surface.GetTextureID("HUD/swepicons/weapon_oicw") 
SWEP.DrawWeaponInfoBox	= false
SWEP.BounceWeaponIcon = false 
end


SWEP.m_nShotsFired		= 0;
SWEP.ViewModel		= "models/weapons/v_0icw.mdl"
SWEP.WorldModel		= "models/weapons/w_oicw.mdl"
SWEP.HoldType		= "ar2"

SWEP.Spawnable			= true
SWEP.AdminSpawnable		= true

game.AddAmmoType( { name = "bp_medium" } )
if ( CLIENT ) then language.Add( "bp_medium_ammo", "Medium Rounds" ) end

SWEP.Primary.ClipSize		= 30
SWEP.Primary.DefaultClip	= 90
SWEP.Primary.Automatic		= true
SWEP.Primary.Delay		= 0.2
SWEP.Primary.Ammo		= "bp_medium"
SWEP.Primary.Recoil            = 1

SWEP.Secondary.ClipSize		= -1
SWEP.Secondary.DefaultClip	= -1
SWEP.Secondary.Automatic	= false	
SWEP.Secondary.Ammo		= "none"

SWEP.Zoom = 0

function SWEP:Initialize()
		self:SetWeaponHoldType(self.HoldType)
	end

function SWEP:Deploy()
	self.Weapon:SendWeaponAnim(ACT_VM_DRAW);
	self:SetNextPrimaryFire( CurTime() + self:SequenceDuration())
	self:SetNextSecondaryFire( CurTime() + self:SequenceDuration())
	self:NextThink( CurTime() + self:SequenceDuration() )
	self:Idle()
   return true
end

function SWEP:Holster()
	self.Owner:SetFOV( 0, 0.25 )
	self.Owner:DrawViewModel(true)
	self.Owner:ConCommand("pp_mat_overlay \"\"");
        self.Zoom = 0

	return true
end

function SWEP:Reload()
	if self:DefaultReload( ACT_VM_RELOAD ) then 
		if(SERVER) then
			self.Owner:SetFOV( 0, 0.25 )
			self.Owner:DrawViewModel(true)
			self.Owner:ConCommand("pp_mat_overlay \"\"");
                        self.Zoom = 0
		end
		self:SetNextPrimaryFire( CurTime() + self:SequenceDuration())
		self:SetNextSecondaryFire( CurTime() + self:SequenceDuration())
		self:NextThink( CurTime() + self:SequenceDuration() )
		self:Idle()
		self:EmitSound("weapons/1oicw/ar2_reload2.wav", 75, 100, 1, CHAN_ITEM) 
         end
	self.m_nShotsFired = 0
end

function SWEP:Think()
	if ( self.Owner:KeyReleased( IN_ATTACK ) || ( !self.Owner:KeyDown( IN_ATTACK ) && self.Sound ) ) then		
		self:Idle()
		self.m_nShotsFired = 0
		end
end

function SWEP:PrimaryAttack()

	if ( !self:CanPrimaryAttack() ) then return end
	
	self.m_nShotsFired = self.m_nShotsFired + 1

	if (self.Zoom == 0 || self:Clip1() < 2 ) then
		self:ShootBullet( 10, 1, 0.025 )
		self.Weapon:SetNextPrimaryFire( CurTime() + 0.09 )
		self:EmitSound("weapons/1oicw/ar1_1.wav", 75, 100, 1, CHAN_WEAPON)
		-- Dec 1, 2021: don't viewpunch on NPCs
	    if ( !self.Owner:IsNPC() ) then
		    self.Owner:ViewPunch( Angle( math.Rand(-0.3,-0.3) * self.Primary.Recoil, math.Rand(-0.3,0.3) *self.Primary.Recoil, math.Rand(-0.1,0.1) ) )
		end
		self:TakePrimaryAmmo( 1 )
	else
		self.Weapon:SetNextPrimaryFire( CurTime() + 0.25 )
		self:ShootBullet( 15, 2, 0.005 )
		self:EmitSound("weapons/1oicw/ar1_3.wav", 75, 100, 1, CHAN_WEAPON)
		-- Dec 1, 2021: don't viewpunch on NPCs
	    if ( !self.Owner:IsNPC() ) then
		    self.Owner:ViewPunch( Angle( math.Rand(-0.3,-0.3) * self.Primary.Recoil, math.Rand(-0.3,0.3) *self.Primary.Recoil, math.Rand(-0.1,0.1) ) )
		end
		self:TakePrimaryAmmo( 2 )
	end
	
	if ( self.m_nShotsFired < 2 ) then
	self.Weapon:SendWeaponAnim( ACT_VM_PRIMARYATTACK )
    elseif ( self.m_nShotsFired < 3 ) then
	self.Weapon:SendWeaponAnim( ACT_VM_RECOIL1 )
	elseif ( self.m_nShotsFired < 4 ) then
    self.Weapon:SendWeaponAnim( ACT_VM_RECOIL2 )
	else
    self.Weapon:SendWeaponAnim( ACT_VM_RECOIL3 )
	end
	
end

function SWEP:SecondaryAttack()

	if(self.Zoom == 0) then
		if(SERVER) then
			self.Owner:SetFOV( 35, 0.25 )
			self.Owner:DrawViewModel(false)
                self.Owner:ConCommand("pp_mat_overlay effects/scope04.vmt");
                end
		self:EmitSound("Weapon_AR2.Special1")
                self.Zoom = 1
	else
		if(SERVER) then
			self.Owner:SetFOV( 0, 0.25 )
			self.Owner:DrawViewModel(true)
		self.Owner:ConCommand("pp_mat_overlay \"\"");
                end
		self:EmitSound("Weapon_AR2.Special2")
                self.Zoom = 0
	end
end

function SWEP:Holster( weapon )
	if ( CLIENT ) then return end
	self.Owner:ConCommand("pp_mat_overlay \"\"");
	self.Zoom = 0
	self:StopIdle()
	
	return true
end

function SWEP:DoIdleAnimation()
	self:SendWeaponAnim( ACT_VM_IDLE )
end

function SWEP:DoIdle()
	self:DoIdleAnimation()

	timer.Adjust( "weapon_idle" .. self:EntIndex(), self:SequenceDuration(), 0, function()
		if ( !IsValid( self ) ) then timer.Destroy( "weapon_idle" .. self:EntIndex() ) return end

		self:DoIdleAnimation()
	end )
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
