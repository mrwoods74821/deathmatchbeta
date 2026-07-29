ENT.Type = "anim"
ENT.AutomaticFrameAdvance = true

function ENT:Initialize()
	self:AddEffects(EF_BONEMERGE)
	if SERVER then
		self.nextupdatetime = CurTime()
	end
end

function ENT:ScaleParentBone(boneID, vectortoscale)
	if boneID != nil then
		local parent = self:GetParent()
		if IsValid(parent) then
			parent:ManipulateBoneScale(boneID, vectortoscale)
		end
	end
end

function ENT:MakeBodyTransparent(ent)
    for i, matt in ipairs(ent:GetMaterials()) do
        if string.find(matt, "headcrab") == nil then
            ent:SetSubMaterial(i - 1, "!headcrabtransparent")
		end
    end
end

function ENT:TryScaleBone(boneID, vectortoscale)
	if boneID != nil then
		self:ManipulateBoneScale(boneID, vectortoscale)
	end
end

function ENT:TryManipulatePosition(moveboneID, vectortomove)
	if moveboneID != nil then
		self:ManipulateBonePosition(moveboneID, vectortomove)
	end
end

function ENT:Draw()
	local parent = self:GetParent()
	if IsValid(parent) then
		if string.find(self:GetModel(), "models/animations/zomb") == nil then
			if parent.gettingup || parent.iscustomheadcrabzombie || parent.islegsbonemerge then
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Hand"), Vector(0.1, 0.1, 0.1))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Finger4"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Finger41"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Finger42"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Finger3"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Finger31"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Finger32"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Finger2"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Finger21"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Finger22"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Finger1"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Finger11"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Finger12"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Finger0"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Finger01"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Finger02"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Hand"), Vector(0.1, 0.1, 0.1))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Finger4"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Finger41"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Finger42"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Finger3"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Finger31"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Finger32"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Finger2"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Finger21"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Finger22"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Finger1"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Finger11"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Finger12"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Finger0"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Finger01"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Finger02"), Vector(0.01, 0.01, 0.01))
			end
			if self:GetBodygroup(2) > 0 && parent:GetClass() == "class C_ClientRagdoll" && !parent.islegsbonemerge && !parent.istorsobonemerge && !parent.iscustomheadcrabzombie then
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_R_Hand"), Vector(0.1, 0.1, 0.1))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_R_Finger4"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_R_Finger41"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_R_Finger42"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_R_Finger3"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_R_Finger31"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_R_Finger32"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_R_Finger2"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_R_Finger21"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_R_Finger22"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_R_Finger1"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_R_Finger11"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_R_Finger12"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_R_Finger0"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_R_Finger01"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_R_Finger02"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_L_Hand"), Vector(0.1, 0.1, 0.1))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_L_Finger4"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_L_Finger41"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_L_Finger42"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_L_Finger3"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_L_Finger31"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_L_Finger32"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_L_Finger2"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_L_Finger21"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_L_Finger22"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_L_Finger1"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_L_Finger11"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_L_Finger12"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_L_Finger0"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_L_Finger01"), Vector(0.01, 0.01, 0.01))
				self:ScaleParentBone(parent:LookupBone("ValveBiped.Bip01_L_Finger02"), Vector(0.01, 0.01, 0.01))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Hand"), Vector(10, 10, 10))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Hand"), Vector(10, 10, 10))
			end
			if parent.iscustomheadcrabzombie then
				self:MakeBodyTransparent(parent)
				if parent:GetModel() == "models/zombie/poison.mdl" then
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_Pelvis"), Vector(0.5, 0.5, 0.5))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_Spine"), Vector(0.01, 0.01, 0.01))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_Spine1"), Vector(0.01, 0.01, 0.01))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_Spine2"), Vector(0.01, 0.01, 0.01))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_Spine4"), Vector(0.01, 0.01, 0.01))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Clavicle"), Vector(0.01, 0.01, 0.01))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_UpperArm"), Vector(0.01, 0.01, 0.01))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_ForeArm"), Vector(0.01, 0.01, 0.01))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Clavicle"), Vector(0.01, 0.01, 0.01))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_UpperArm"), Vector(0.01, 0.01, 0.01))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_ForeArm"), Vector(0.01, 0.01, 0.01))
				end
				if !parent.dontscalebonemerge then
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_Neck1"), Vector(0.01, 0.01, 0.01))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_Head1"), Vector(0.01, 0.01, 0.01))
					self:TryManipulatePosition(self:LookupBone("ValveBiped.Bip01_Head1"), Vector(-4,-4,0))
				end
			end
			if parent.islegsbonemerge then
				self:MakeBodyTransparent(parent)
				if !parent.dontscalebonemerge then
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_Pelvis"), Vector(0, 0, 0))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_Spine"), Vector(0, 0, 0))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_Spine1"), Vector(0, 0, 0))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_Spine2"), Vector(0, 0, 0))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_Spine4"), Vector(0, 0, 0))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Clavicle"), Vector(0, 0, 0))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_UpperArm"), Vector(0, 0, 0))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_ForeArm"), Vector(0, 0, 0))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Clavicle"), Vector(0, 0, 0))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_UpperArm"), Vector(0, 0, 0))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_ForeArm"), Vector(0, 0, 0))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_Neck1"), Vector(0, 0, 0))
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_Head1"), Vector(0, 0, 0))
					self:TryManipulatePosition(self:LookupBone("ValveBiped.Bip01_Head1"), Vector(-4,-4,0))
					self:TryManipulatePosition(self:LookupBone("ValveBiped.Bip01_Spine2"), Vector(-20, -1, 0))
					self:TryManipulatePosition(self:LookupBone("ValveBiped.Bip01_L_UpperArm"), Vector(-5, 0, 0))
					self:TryManipulatePosition(self:LookupBone("ValveBiped.Bip01_L_ForeArm"), Vector(-10, -3, 0))
					self:TryManipulatePosition(self:LookupBone("ValveBiped.Bip01_R_UpperArm"), Vector(-5, 0, 0))
					self:TryManipulatePosition(self:LookupBone("ValveBiped.Bip01_R_ForeArm"), Vector(-10, -3, 0))
					self:TryManipulatePosition(self:LookupBone("ValveBiped.Bip01_R_Hand"), Vector(-15, 0, 2))
					self:TryManipulatePosition(self:LookupBone("ValveBiped.Bip01_L_Hand"), Vector(-15, 0, -2))
				end
			end
			if parent.istorsobonemerge then
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Thigh"), Vector(0, 0, 0))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Calf"), Vector(0, 0, 0))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Foot"), Vector(0, 0, 0))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_L_Toe0"), Vector(0, 0, 0))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Thigh"), Vector(0, 0, 0))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Calf"), Vector(0, 0, 0))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Foot"), Vector(0, 0, 0))
				self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_R_Toe0"), Vector(0, 0, 0))
				if parent:GetModel() != "models/zombie/fast_torso.mdl" then
					self:TryScaleBone(self:LookupBone("ValveBiped.Bip01_Pelvis"), Vector(0.1, 0.1, 0.1))
					self:TryManipulatePosition(self:LookupBone("ValveBiped.Bip01_Pelvis"), Vector(0, 15, -40))
					self:TryManipulatePosition(self:LookupBone("ValveBiped.Bip01_L_Foot"), Vector(-40, 0, 0))
					self:TryManipulatePosition(self:LookupBone("ValveBiped.Bip01_R_Foot"), Vector(-40, 0, 0))
				else
					self:TryManipulatePosition(self:LookupBone("ValveBiped.Bip01_L_Foot"), Vector(-40, 4, -2))
					self:TryManipulatePosition(self:LookupBone("ValveBiped.Bip01_R_Foot"), Vector(-40, 4, 2))
				end
			end
			if parent.storedbodygroupdata != nil then
				for k, bodygroupdata in pairs(parent.storedbodygroupdata) do
					if IsValid(self) && IsValid(parent) && (self:GetModel() == "models/zombie/classic.mdl" || self:GetModel() == "models/zombie/classic_torso.mdl" || self:GetModel() == "models/zombie/zombie_soldier_torso.mdl" || self:GetModel() == "models/zombie/zombie_soldier.mdl") then
						bodygroupdata.bodygroupvalue = 0
					end
					self:SetBodygroup(bodygroupdata.id, bodygroupdata.bodygroupvalue)
				end
			end
		else
			if (parent:GetModel() == "models/zombie/fast.mdl" || parent:GetModel() == "models/zombie/fast_torso.mdl") then
				if parent.customzombiebonemerge && (parent.customzombiebonemerge:GetModel() == "models/zombie/zombie_soldier.mdl" || parent.customzombiebonemerge:GetModel() == "models/zombie/zombie_soldier_torso.mdl" || parent.customzombiebonemerge:GetModel() == "models/zombie/classic.mdl" || parent.customzombiebonemerge:GetModel() == "models/zombie/classic_torso.mdl") then
					self:SetBodygroup(0,1)
				end
			end
			if GetConVarNumber("headcrabtakeover_allowzombieheadbonemerge") == 0 && parent:GetModel() != "models/zombie/poison.mdl" then
				self:SetBodygroup(0,1)
			end
		end
		self:SetColor(parent:GetColor())
		self:SetNoDraw(parent:GetNoDraw())
		self:DrawModel()
		self:CreateShadow()
	else
		self:SetNoDraw(true)
	end
end

function ENT:Think()
	if CLIENT then
		local parent = self:GetParent()
		if IsValid(parent) && parent:GetInternalVariable("m_bFadingOut") == true then
			self:Remove()
		end
		timer.Simple(0.1, function()
			if IsValid(parent) && IsValid(self) && string.find(self:GetModel(), "models/animations/zomb") == nil && !self.blooddecalapplied && (self:GetModel() != "models/zombie/classic.mdl" && self:GetModel() != "models/zombie/zombie_soldier.mdl" && self:GetModel() != "models/zombie/zombie_soldier_torso.mdl" && self:GetModel() != "models/zombie/classic_torso.mdl") then
				if parent:GetModel() == "models/zombie/poison.mdl" then
					if IsValid(self) && IsValid(parent) && self:LookupBone("ValveBiped.Bip01_R_Thigh") != nil && self:LookupBone("ValveBiped.Bip01_L_Thigh") != nil then
						for i = 1,3 do
							if IsValid(self) && IsValid(parent) && self:LookupBone("ValveBiped.Bip01_R_Thigh") != nil && self:GetBoneMatrix(self:LookupBone("ValveBiped.Bip01_R_Thigh")) then
								util.DecalEx(Material(util.DecalMaterial("Blood")),self,self:GetBoneMatrix(self:LookupBone("ValveBiped.Bip01_R_Thigh")):GetTranslation() + Vector(math.random(-3,3),math.random(-3,3),math.random(-3,3)),VectorRand(),Color(255,255,255),2,2)
							end
						end
						for i = 1,3 do
							if IsValid(self) && IsValid(parent) && self:LookupBone("ValveBiped.Bip01_L_Thigh") != nil && self:GetBoneMatrix(self:LookupBone("ValveBiped.Bip01_L_Thigh")) then
								util.DecalEx(Material(util.DecalMaterial("Blood")),self,self:GetBoneMatrix(self:LookupBone("ValveBiped.Bip01_L_Thigh")):GetTranslation() + Vector(math.random(-3,3),math.random(-3,3),math.random(-3,3)),VectorRand(),Color(255,255,255),2,2)
							end
						end
						self.blooddecalapplied = true
					end
				else
					if IsValid(self) && IsValid(parent) && self:LookupBone("ValveBiped.Bip01_Spine4") != nil then
						for i = 1,5 do
							if IsValid(self) && IsValid(parent) && self:LookupBone("ValveBiped.Bip01_Spine4") != nil && self:GetBoneMatrix(self:LookupBone("ValveBiped.Bip01_Spine4")) then
								util.DecalEx(Material(util.DecalMaterial("Blood")),self,self:GetBoneMatrix(self:LookupBone("ValveBiped.Bip01_Spine4")):GetTranslation() + Vector(math.random(-5,5),math.random(-5,5),math.random(-5,5)),VectorRand(),Color(255,255,255),1.2,1.2)
							end
						end
						self.blooddecalapplied = true
					end
				end
			end
		end)
		if IsValid(self) && GetConVarNumber("r_performant_enable") == 1 then
			self:SetNoDraw(false)
		end
	end
	if SERVER then
		local parent = self:GetParent()
		if CurTime() >= self.nextupdatetime then
			if IsValid(self) && IsValid(parent) && string.find(self:GetModel(), "models/animations/zomb") == nil then
				if parent.storedbodygroupdata != nil then
					net.Start("customstorebodygroups")
					net.WriteEntity(parent)
					net.WriteTable(parent.storedbodygroupdata)
					net.Broadcast()
				end
				if self.storedcustomplayercolor != nil then
					net.Start("customstoreplayercolor")
					net.WriteEntity(self)
					net.WriteVector(self.storedcustomplayercolor)
					net.Broadcast()
				end
				if parent.storedcustomplayercolor != nil then
					net.Start("customstoreplayercolor")
					net.WriteEntity(parent)
					net.WriteVector(parent.storedcustomplayercolor)
					net.Broadcast()
				end
				if parent.iscustomheadcrabzombie && IsValid(parent) then
					self:MakeBodyTransparent(parent)
					net.Start("setascustombonemerge")
					net.WriteEntity(self)
					net.WriteEntity(parent)
					net.Broadcast()
				end
				self.nextupdatetime = CurTime() + 3
			end
		end
		if IsValid(self) && IsValid(parent) && string.find(self:GetModel(), "models/animations/zomb") == nil && parent.islivingragdoll && !parent.deadheadcrabbed then
			if self.layeredanimation == nil then
				self.layeredanimation = self:AddGestureSequence(self:LookupSequence("headcrabhump"), false)
			end
			self:SetNoDraw(parent:GetNoDraw())
			self:NextThink(CurTime())
			local intensity = 1
			if self.dontupdateintensity == nil then self.dontupdateintensity = false end
			if parent.waketime && parent.wakeduration && !self.dontupdateintensity then
				intensity = ((CurTime() - parent.waketime) / parent.wakeduration) * -1
			end
			if intensity < 0.01 || self.dontupdateintensity then intensity = 0 self.dontupdateintensity = true end
			if math.random(1,7) == 1 then
				local headphys = parent:GetPhysicsObjectNum(parent:TranslateBoneToPhysBone(parent:LookupBone("ValveBiped.Bip01_Head1")))
				if IsValid(headphys) then
					headphys:ApplyForceCenter(VectorRand() * math.Rand(100,350) * intensity)
				end
			end
			if math.random(1,25) == 1 && (self.nextgenericsoundtime == nil || self.nextgenericsoundtime <= CurTime()) then
				self:EmitSound("npc/barnacle/barnacle_digesting" .. math.random(1,2) .. ".wav", 54, math.random(80,90))
				self.nextgenericsoundtime = CurTime() + math.random(6,12)
			end
			if math.random(1,600) == 1 && (self.nextsoundtime == nil || self.nextsoundtime <= CurTime()) && parent.zombietype != nil then
				self:EmitSound(parent.zombietype .. "idle.wav", 54, math.random(80,95))
				self.nextsoundtime = CurTime() + math.random(10,30)
			end
			self:SetLayerWeight(self.layeredanimation, intensity)
			return true
		end
		if IsValid(self) && IsValid(parent) && string.find(self:GetModel(), "models/animations/zomb") == nil && parent.deadheadcrabbed then
			self.layeredanimation = nil
			self:RemoveAllGestures()
		end
	end
end