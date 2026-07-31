ENT.Base = "base_entity"
ENT.Type = "ai"
ENT.AutomaticFrameAdvance = true 

local THINK_INTERVAL = 0.05
local RELATIONSHIP_SCAN_INTERVAL = 0.25

function ENT:Initialize()
	if SERVER then
		self:SetCollisionGroup(COLLISION_GROUP_PLAYER)
		self:SetModel("models/animations/hitbox.mdl")
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetMaterial("!headcrabtransparent")
		self:SetNoDraw(true)
		self.dissolveforce = nil
		self.hascheckeddissolve = false
		self.DMBNextRelationshipScan = 0

		local physObj = self:GetPhysicsObject()
		if IsValid(physObj) then
			physObj:EnableMotion(false)
		end
	end
end

function ENT:Think()
	if not SERVER then return end

	local owner = self:GetOwner()
	if not IsValid(owner) then
		self:Remove()
		return
	end

	local boneID = owner:LookupBone("ValveBiped.Bip01_Spine1")
	local boneMatrix = boneID and owner:GetBoneMatrix(boneID)
	if boneMatrix then
		self:SetPos(boneMatrix:GetTranslation() + owner:GetAngles():Up() * -9)
		self:SetAngles(owner:GetAngles())
	end

	if CurTime() >= (self.DMBNextRelationshipScan or 0) then
		self.DMBNextRelationshipScan = CurTime() + RELATIONSHIP_SCAN_INTERVAL

		for _, ent in ipairs(ents.FindInSphere(self:GetPos(), 400)) do
			if IsValid(ent) and (ent:IsNPC() or ent:IsNextBot()) then
				local className = ent:GetClass()
				if string.find(className, "npc", 1, true)
					and not string.find(className, "headcrab", 1, true)
					and not string.find(className, "zomb", 1, true)
					and math.random(1, 36) == 1
					and ent.AddEntityRelationship then
					ent:AddEntityRelationship(self, D_HT, 1)
				end
			end
		end
	end

	if bit.band(self:GetFlags(), FL_DISSOLVING) == FL_DISSOLVING then
		owner.isdissolving = true
		owner.dead = true

		if not self.hascheckeddissolve then
			self.hascheckeddissolve = true

			for _, ent in ipairs(ents.FindInSphere(self:GetPos(), 50)) do
				if IsValid(ent) and ent:GetClass() == "prop_combine_ball" then
					self.dissolveforce = ((self:GetPos() - ent:GetPos()):GetNormalized()) * 5000
					break
				end
			end
		end

		if self.dissolveforce then
			owner.dissolveforce = self.dissolveforce
		end
	end

	self:NextThink(CurTime() + THINK_INTERVAL)
	return true
end

function ENT:OnTakeDamage(dmginfo)
	if (!self.m_bApplyingDamage ) then
		self.m_bApplyingDamage = true
		if IsValid(self:GetOwner()) then
			self:GetOwner():HandleCustomDamage(dmginfo)
		end
		self.m_bApplyingDamage = false
	end
end