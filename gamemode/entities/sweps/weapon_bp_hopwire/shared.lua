SWEP.DrawCrosshair = true
SWEP.UseHands = false
if SERVER then
SWEP.Weight			= 5
SWEP.AutoSwitchTo		= true
SWEP.AutoSwitchFrom		= true
SWEP.HoldType		= "grenade"
end

SWEP.Spawnable			= true
SWEP.AdminSpawnable		= true


SWEP.ViewModel			= "models/weapons/v_hopwir3.mdl"
SWEP.WorldModel			= "models/weapons/w_hopwire.mdl"

game.AddAmmoType( { name = "bp_hopwire" } )
if ( CLIENT ) then language.Add( "bp_hopwire_ammo", "Hopwire Grenades" ) end

SWEP.Primary.ClipSize		= -1
SWEP.Primary.DefaultClip	= 5
SWEP.Primary.Automatic		= false
SWEP.Primary.Ammo		= "bp_hopwire"
SWEP.Primary.Delay			= 2
SWEP.HoldType		= "grenade"

SWEP.Secondary.ClipSize		= -1
SWEP.Secondary.DefaultClip	= -1
SWEP.Secondary.Automatic	= false
SWEP.Secondary.Ammo		= "none"


function SWEP:Initialize()
	self:SetWeaponHoldType(self.HoldType)
end
