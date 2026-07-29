
function ENT:Initialize()
	self:SetModel("models/Items/battery.mdl")
	self:SetRenderMode(RENDERMODE_TRANSCOLOR)
	self:SetColor(Color(45, 255, 70, 255))
	self:PhysicsInit(SOLID_VPHYSICS)
	self:SetMoveType(MOVETYPE_VPHYSICS)
	self:SetSolid(SOLID_VPHYSICS)
	self:SetCollisionGroup(COLLISION_GROUP_NONE)
	self:SetTrigger(true)
	local phys = self:GetPhysicsObject()

	if phys and phys:IsValid() then
		phys:Wake()
	end
end

function ENT:OnTakeDamage(dmginfo)
	self:GetPhysicsObject():AddVelocity(dmginfo:GetDamageForce() * 0.1)
end

local function giveAmmoPickup(entity, ply)
	if entity.DMBPickedUp or not IsValid(ply) or not ply:IsPlayer() or not ply:Alive() then return false end

	local ammoID = game.GetAmmoID(entity.AmmoType)
	if ammoID < 0 then return false end

	local before = ply:GetAmmoCount(ammoID)
	local granted = tonumber(ply:GiveAmmo(entity.Amount, ammoID, true)) or 0
	if granted <= 0 and ply:GetAmmoCount(ammoID) <= before then return false end

	entity.DMBPickedUp = true
	entity:Remove()
	return true
end

function ENT:StartTouch(entity)
	giveAmmoPickup(self, entity)
end

function ENT:Use(activator)
	giveAmmoPickup(self, activator)
end

function ENT:OnRemove()
	return false
end
