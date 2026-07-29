ENT.Base = "base_entity"
ENT.Type = "ai"
ENT.AutomaticFrameAdvance = true 

function ENT:Initialize()
	if SERVER then
		self:SetCollisionGroup(COLLISION_GROUP_PLAYER)
		self:SetModel("models/animations/hitbox.mdl")
		self:PhysicsInit(SOLID_VPHYSICS)
		self.dissolveforce = nil
		self.hascheckeddissolve = false
	end
end

function ENT:Think()
	if SERVER then
		if IsValid(self:GetOwner()) then
			local owner = self:GetOwner()
			local boneid = owner:LookupBone("ValveBiped.Bip01_Spine1")
			local bonepos = owner:GetBoneMatrix(boneid):GetTranslation() + owner:GetAngles():Up() * -9
			self:SetPos(bonepos)
			self:SetAngles(owner:GetAngles())
			local physObj = self:GetPhysicsObject()
			if IsValid(physObj) then
				physObj:EnableMotion(false)
			end
			for k, ent in pairs(ents.FindInSphere(self:GetPos(), 400)) do
				if ent && IsValid(ent) && string.find(ent:GetClass(), "npc") && (ent:IsNPC() || ent:IsNextBot()) then
					if !string.find(ent:GetClass(), "headcrab") && !string.find(ent:GetClass(), "zomb") && IsValid(self) && math.random(1,600) == 1 then
						if ent.AddEntityRelationship != nil then
							ent:AddEntityRelationship(self, D_HT, 1)
						end
					end
				end
			end
			if bit.band(self:GetFlags(), FL_DISSOLVING) == FL_DISSOLVING then
				owner.isdissolving = true
				owner.dead = true
				if !self.hascheckeddissolve then
					for k, ent in pairs(ents.FindInSphere(self:GetPos(), 50)) do
						if ent && IsValid(ent) then
							if ent:GetClass() == "prop_combine_ball" then
								self.dissolveforce = ((self:GetPos() - ent:GetPos()):GetNormalized()) * 5000
								self.hascheckeddissolve = true
								break
							end
						end
					end
					if self.dissolveforce then
						owner.dissolveforce = self.dissolveforce
					end
				end
			end
		end
	end
	self:SetMaterial("!headcrabtransparent")
	self:SetNoDraw(true)
	self:NextThink(CurTime())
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