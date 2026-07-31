if SERVER then
	util.AddNetworkString("createragdollfromanimation")
	util.AddNetworkString("createheadcrablone")
end
ENT.Type = "anim"
ENT.AutomaticFrameAdvance = true 

local COLLISION_CHECK_INTERVAL = 0.05

function ENT:Initialize()
	self:SetModel("models/animations/headcrabtakeoveranimation.mdl")
	self:SetBodygroup(0,0)
	self.started = false
	self.getup = false
	self.gettingup = false
	self.isstillgettingup = false
	self.hascreatedzombie = false
	self.damagetaken = 0
	self.dead = false
	self.hasdissolved = false
	self.nextgenericsoundtime = CurTime()
	self.nextsoundtime = CurTime() + math.random(3,15)
	self:ManipulateBoneScale(self:LookupBone("ValveBiped.Bip01_Head1"), Vector(0.7, 0.7, 0.7))
	if SERVER then
		self.DMBNextCollisionCheckAt = 0
		timer.Simple(0.15, function()
			if !IsValid(self) || self.zombieangles == nil || self.zombiespawnposition == nil then return end
			self.zombieangles.pitch = 0
			self.zombieangles.roll = 0
			if GetConVarNumber("headcrabtakeover_allowtakeoveranimationscreamsound") == 1 && !self.isontheground then
				local playingasound = false
				if string.find(self.bonemergemodel:GetModel(), "humans/group0") || string.find(self.bonemergemodel:GetModel(), "player/group0") then
					if string.find(self.bonemergemodel:GetModel(), "/male") then
						self:EmitSound("malecitizenconvert.wav", math.random(80,100), math.random(98,102))
					else
						self:EmitSound("femalecitizenconvert.wav", math.random(80,100), math.random(98,102))
					end
					playingasound = true
				end
				if string.find(self.bonemergemodel:GetModel(), "police") then
					self:EmitSound("metropoliceconvert.wav", math.random(80,100), math.random(98,102))
					playingasound = true
				end
				if string.find(self.bonemergemodel:GetModel(), "combine") then
					self:EmitSound("combinesoldierconvert.wav", math.random(80,100), math.random(98,102))
					playingasound = true
				end
				if self.isplayer && math.random(1,200) == 1 then
					self:StopSound("malecitizenconvert.wav")
					self:StopSound("femalecitizenconvert.wav")
					self:StopSound("metropoliceconvert.wav")
					self:StopSound("combinesoldierconvert.wav")
					self:EmitSound("playerconvertrare.wav", math.random(90,110), math.random(98,102))
					playingasound = true
				end
				if self.zombietype != "npc_poisonzombie" then
					self:EmitSound("convertgeneric" .. math.random(1,2) .. ".wav", math.random(90,110), math.random(98,102))
				else
					self:EmitSound("convertgenericpoison" .. math.random(1,2) .. ".wav", math.random(90,110), math.random(98,102))
				end
			end
			if !self.isontheground then
				self:EmitSound("convertbackground.wav", 57, math.random(90, 110))
			end
			if GetConVarNumber("headcrabtakeover_allowanimationinteraction") == 1 then
				local hitbox = ents.Create("takeoverhitbox")
				hitbox:SetPos(self.zombiespawnposition)
				hitbox:SetAngles(self.zombieangles)
				hitbox:Spawn()
				hitbox:SetOwner(self)
				self:DeleteOnRemove(hitbox)
			end
		end)
		if !self.isontheground then
			local sequencenumber = math.random(1,4)
			local forwardamount = 20
			self:ResetSequence(self:LookupSequence("takeoverstart" .. sequencenumber))
			if sequencenumber == 2 then
				forwardamount = 30
			end
			timer.Simple(0.05, function()
				if IsValid(self) then
					self:SetPos(self.zombiespawnposition + (self:GetAngles() + Angle(0,-19,0)):Forward() * forwardamount)
					self:SetAngles(self.zombieangles)
				end
			end)
			self.layeredanimation = self:AddGestureSequence(self:LookupSequence("headcrabhump"), false)
			self:RestartHumpSequence()
			self:BloodEffect("ValveBiped.Bip01_Head1")
			if GetConVarNumber("headcrabtakeover_takeoveranimationragdolls") == 1 then
				local timescale = game.GetTimeScale()
				if timescale == nil or timescale <= 0 then
					timescale = 1
				end
				if sequencenumber == 4 then
					self.ragdolltime = CurTime() + (math.Rand(1.75, 2.1) * timescale)
				end
				if sequencenumber == 3 then
					self.ragdolltime = CurTime() + (math.Rand(2.4, 3.5) * timescale)
				end
				if sequencenumber == 2 then
					self.ragdolltime = CurTime() + (math.Rand(1.7, 2) * timescale)
				end
				if sequencenumber == 1 then
					if math.random(1,2) == 1 then
						self.ragdolltime = CurTime() + (math.Rand(1.8, 2.1) * timescale)
					else
						self.ragdolltime = CurTime() + (math.Rand(1.4, 1.6) * timescale)
					end
				end
			end
		else
			self:ResetSequence(self:LookupSequence("getupground" .. self.grounddirection))
			self.layeredanimation = self:AddGestureSequence(self:LookupSequence("headcrabhump"), false)
			self:SetLayerWeight(self.layeredanimation, 0)
		end
	end
	self.started = true
end

function ENT:RestartHumpSequence()
	timer.Simple(0.3, function()
		if self:IsValid() && !game.SinglePlayer() then
			self.layeredanimation = nil
			self.layeredanimation = self:AddGestureSequence(self:LookupSequence("headcrabhump"), false)
		end
	end)
end

function ENT:RestartBlackHumpSequence()
	timer.Simple(0.3, function()
		if self:IsValid() && !game.SinglePlayer() then
			self.blackanimation = nil
			self.blackanimation = self:AddGestureSequence(self:LookupSequence("headcrabblackhump"), false)
		end
	end)
end

function ENT:BloodEffect(bonename)
	local boneid = self:LookupBone(bonename)
	local bonepos = self:GetBonePosition(boneid)
	if bonepos == self:GetPos() then
		bonepos = self:GetBoneMatrix(boneid):GetTranslation()
	end
	for i = 4,1,-1 do
		local position = bonepos + self:GetAngles():Forward() * (math.Rand(-2,2)) + self:GetAngles():Right() * (math.Rand(-2,2)) + self:GetAngles():Up() * (math.Rand(2,5))
		local particletype = "blood_impact_red_01"
		if self.gettingup then
			particletype = "blood_impact_yellow_01"
		end
		PrecacheParticleSystem(particletype)
		ParticleEffect(particletype, position, self:GetAngles())
	end
end

function ENT:RemoveDelayed()
	local timescale = game.GetTimeScale()
	if timescale == nil or timescale <= 0 then
		timescale = 1
	end
	timer.Simple(timescale*0.05, function()
		if self:IsValid() then
			self:Remove()
		end
	end)
end

function ENT:HandleDeathSound()
	if SERVER then
		self:StopSound(self.zombietype .. "idle.wav")
		self:StopSound(self.zombietype .. "transform.wav")
		local deathsound = "npc/headcrab/die"
		local number = math.random(1,2)
		if self.zombietype == "npc_poisonzombie" then
			deathsound = "npc/headcrab_poison/ph_rattle"
			number = math.random(1,3)
		end
		if self.gettingup then
			deathsound = "npc/zombie/zombie_die"
			number = math.random(1,3)
			if self.zombietype == "npc_fastzombie" then
				deathsound = "npc/fast_zombie/wake"
				number = 1
			end
			if self.zombietype == "npc_poisonzombie" then
				deathsound = "npc/zombie_poison/pz_die"
				number = math.random(1,2)
			end
			if self.zombietype == "npc_zombine" then
				deathsound = "npc/zombine/zombine_die"
				number = math.random(1,2)
			end
		end
		self:EmitSound(deathsound .. number .. ".wav", 75, math.random(98,102))
	end
end

function ENT:DissolveRagdoll(ragdoll)
	if ragdoll:IsValid() then
		local ragdollname = ragdoll:GetClass() .. ragdoll:EntIndex()
		ragdoll:SetName(ragdollname)
		local dissolver = ents.Create("env_entity_dissolver")
		dissolver:SetPos(ragdoll:GetPos())
		dissolver:Spawn()
		dissolver:Activate()
		dissolver:SetKeyValue("magnitude",100)
		dissolver:SetKeyValue("dissolvetype",0)
		dissolver:Fire("Dissolve", ragdollname)
		dissolver:Fire("Kill", "", 0.1)
	end
end


function ENT:TryScaleRagdollBone(boneID, vectortoscale, ragdoll)
	if boneID != nil then
		ragdoll:ManipulateBoneScale(boneID, vectortoscale)
	end
end

function ENT:CreateCustomHeadcrabBonemerge(target, model)
	if !IsValid(target) then return end
	local bonemerge = ents.Create("headcrabbonemerge")
	bonemerge:SetParent(target)
	bonemerge:SetModel("models/animations/headcrabtakeoveranimation.mdl")
	bonemerge:Spawn()
	bonemerge:SetLightingOriginEntity(target)
	target:DeleteOnRemove(bonemerge)
	bonemerge.istypecustomzombiebonemerge = true
	target.customzombiebonemerge = bonemerge
	return bonemerge
end

function ENT:CreateServerRagdoll(force, isalive)
	if !force && self.dissolveforce then
		force = self.dissolveforce
	end
	local bonemergemodel = self.bonemergemodel

	local ragdoll = ents.Create("prop_ragdoll")
	ragdoll:SetModel(bonemergemodel:GetModel())
	ragdoll:SetPos(self:GetPos())
	ragdoll:SetAngles(self:GetAngles())

	ragdoll:SetSkin(bonemergemodel:GetSkin())
	for i = 0, bonemergemodel:GetBoneCount() do
		ragdoll:ManipulateBoneScale(i, bonemergemodel:GetManipulateBoneScale(i))
		ragdoll:ManipulateBoneAngles(i, bonemergemodel:GetManipulateBoneAngles(i))
		ragdoll:ManipulateBonePosition(i, bonemergemodel:GetManipulateBonePosition(i))
		ragdoll:ManipulateBoneJiggle(i, bonemergemodel:GetManipulateBoneJiggle(i))
	end

	ragdoll:Spawn()
	ragdoll:Activate()

	ragdoll.takedamagemintime = CurTime() + 0.2

	ragdoll.GetPlayerColor = function()
		return bonemergemodel.storedcustomplayercolor
	end

	ragdoll.storedcustomplayercolor = bonemergemodel.storedcustomplayercolor

	for k, bodygroupdata in pairs(self.storedbodygroupdata) do
		ragdoll:SetBodygroup(bodygroupdata.id, bodygroupdata.bodygroupvalue)
	end
	ragdoll.ragstoredbodygroupdata = self.storedbodygroupdata

	net.Start("customstoreplayercolor")
	net.WriteEntity(ragdoll)
	net.WriteVector(bonemergemodel.storedcustomplayercolor)
	net.Broadcast()

	timer.Simple(0, function()
		net.Start("reapplydecalsrag")
		net.WriteEntity(bonemergemodel)
		net.WriteEntity(ragdoll)
		net.Broadcast()
	end)

	for i = 0, ragdoll:GetPhysicsObjectCount() - 1 do
		local bone = ragdoll:GetPhysicsObjectNum(i)
		if (IsValid(bone)) then
			local pos, ang = bonemergemodel:GetBonePosition(bonemergemodel:TranslatePhysBoneToBone(i))

			if string.find(bonemergemodel:GetBoneName(bonemergemodel:TranslatePhysBoneToBone(i)), "Valve") != nil then
				if (pos) then bone:SetPos(pos) end
				if (ang) then bone:SetAngles(ang) end

				if (force) then
					bone:ApplyForceCenter(force * math.random(0.15, 0.2))
				end
			end
		end
	end

	self:SetNoDraw(true)

	if engine.ActiveGamemode() == "terrortown" && self.headcrabtakeovertttplayerdata then
		ragdoll:SetCollisionGroup(GetConVarNumber("ttt_ragdoll_collide") == 1 and COLLISION_GROUP_WEAPON or COLLISION_GROUP_DEBRIS_TRIGGER)


		ragdoll.headcrabtakeovertttplayerdata = self.headcrabtakeovertttplayerdata
		if self.headcrabtakeovertttplayerdata.playerent == nil || !IsValid(self.headcrabtakeovertttplayerdata.playerent) then
			ragdoll.player_ragdoll = false
			ragdoll.headcrabtakeovertttplayerdata = nil
		end

		ragdoll.player_ragdoll = true
		ragdoll.sid64 = self.headcrabtakeovertttplayerdata.playerent:SteamID64()

		ragdoll.sid = self.headcrabtakeovertttplayerdata.playerent:SteamID()
		ragdoll.uqid = self.headcrabtakeovertttplayerdata.playerent:UniqueID()

		CORPSE.SetPlayerNick(ragdoll, self.headcrabtakeovertttplayerdata.playerent)
		CORPSE.SetFound(ragdoll, false)
		CORPSE.SetCredits(ragdoll, self.headcrabtakeovertttplayerdata.playercredits)

		ragdoll.equipment = self.headcrabtakeovertttplayerdata.playerequipment
		ragdoll.was_role = self.headcrabtakeovertttplayerdata.playerrole
		ragdoll.bomb_wire = self.headcrabtakeovertttplayerdata.playerbombwire
		ragdoll.kills = self.headcrabtakeovertttplayerdata.playerkills
	end

	local showheadcrab = false
	local showhands = false

	if self.gettingup then
		showhands = true
	end
	local bonemerge = self:CreateCustomHeadcrabBonemerge(ragdoll, "models/animations/headcrabtakeoveranimation.mdl")
	ragdoll.headcrabbonemergeent = bonemerge
	ragdoll.zombietype = self.zombietype
	ragdoll.skintype = self.skintype
	if showhands && !isalive then
		bonemerge:SetBodygroup(2,1)
		if self.zombietype == "npc_poisonzombie" then
			bonemerge:SetBodygroup(2,2)
		end
		if self.zombietype == "npc_fastzombie" then
			bonemerge:SetBodygroup(2,3)
		end
		if self.zombietype == "npc_zombine" then
			bonemerge:SetBodygroup(2,4)
		end
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_R_Hand"), Vector(0.1, 0.1, 0.1), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger4"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger41"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger42"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger3"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger31"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger32"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger2"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger21"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger22"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger1"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger11"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger12"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger0"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger01"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger02"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_L_Hand"), Vector(0.1, 0.1, 0.1), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger4"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger41"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger42"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger3"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger31"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger32"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger2"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger21"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger22"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger1"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger11"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger12"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger0"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger01"), Vector(0.01, 0.01, 0.01), ragdoll)
		self:TryScaleRagdollBone(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger02"), Vector(0.01, 0.01, 0.01), ragdoll)
		bonemerge:ManipulateBoneScale(bonemerge:LookupBone("ValveBiped.Bip01_R_Hand"), Vector(10, 10, 10))
		bonemerge:ManipulateBoneScale(bonemerge:LookupBone("ValveBiped.Bip01_L_Hand"), Vector(10, 10, 10))
		if math.random(1,3) == 1 then
			local headcrabtype = 1
			if self.zombietype == "npc_fastzombie" then
				headcrabtype = 2
			end
			if self.zombietype == "npc_poisonzombie" then
				headcrabtype = 3
			end
			bonemerge:SetBodygroup(1,headcrabtype)
			showheadcrab = true
			ragdoll:ManipulateBoneScale(ragdoll:LookupBone("ValveBiped.Bip01_Head1"), Vector(0.7, 0.7, 0.7))
			timer.Simple(0, function()
				net.Start("reapplydecalsrag")
				net.WriteEntity(self)
				net.WriteEntity(bonemerge)
				net.Broadcast()
			end)
		end
	end

	if isalive then
		showheadcrab = true
		local headcrabtype = 1
		if self.zombietype == "npc_fastzombie" then
			headcrabtype = 2
		end
		if self.zombietype == "npc_poisonzombie" then
			headcrabtype = 3
		end
		bonemerge:SetBodygroup(1,headcrabtype)
		ragdoll:ManipulateBoneScale(ragdoll:LookupBone("ValveBiped.Bip01_Head1"), Vector(0.7, 0.7, 0.7))
		ragdoll.islivingragdoll = true
		timer.Simple(0, function()
			net.Start("reapplydecalsrag")
			net.WriteEntity(self)
			net.WriteEntity(bonemerge)
			net.Broadcast()
		end)
	else
		ragdoll.deadheadcrabbed = true
	end

	if !showheadcrab then
		local headcrabmodel = "models/headcrabclassic.mdl"
		if self.zombietype == "npc_poisonzombie" then
			headcrabmodel = "models/headcrabblack.mdl"
		end
		if self.zombietype == "npc_fastzombie" then
			headcrabmodel = "models/headcrab.mdl"
		end
		if self.isdissolving then
			local headcrab = ents.Create("prop_ragdoll")
			headcrab:SetModel(headcrabmodel)
			headcrab:SetPos(self:GetBonePosition(self:LookupBone("ValveBiped.Bip01_Head1")))
			headcrab:SetAngles(self:GetAngles())

			headcrab:Spawn()
			headcrab:Activate()

			for i = 0, headcrab:GetPhysicsObjectCount() - 1 do
				local bone = headcrab:GetPhysicsObjectNum(i)
				if (IsValid(bone)) then
					if (force) then
						bone:ApplyForceCenter(force * math.random(0.15, 0.2))
					end
				end
			end

			self:DissolveRagdoll(headcrab)
		end
		if !self.isdissolving then
			net.Start("createheadcrablone")
			net.WriteEntity(self)
			net.WriteVector(force)
			net.WriteString(headcrabmodel)
			net.Broadcast()
		end
	end

	if self.isdissolving then
		self:DissolveRagdoll(ragdoll)
	end

	undo.ReplaceEntity(self, ragdoll)
	cleanup.ReplaceEntity(self, ragdoll)
	self:RemoveDelayed()
end

function ENT:Collide()
	local multiplier = 1
	if !self.gettingup then multiplier = 0.4 end

	local spineBoneID = self:LookupBone("ValveBiped.Bip01_Spine1")
	if spineBoneID == nil then return end

	local bonepos = self:GetBonePosition(spineBoneID)
	if bonepos == self:GetPos() then
		local spineMatrix = self:GetBoneMatrix(spineBoneID)
		if not spineMatrix then return end
		bonepos = spineMatrix:GetTranslation()
	end

	bonepos = bonepos + Vector(0, 0, -10)

	local trforward = util.TraceLine({
		start = bonepos,
		endpos = bonepos + (self:GetAngles() + Angle(0,-19,0)):Forward() * 30 * multiplier,
		mask = MASK_SOLID_BRUSHONLY
	})

	if trforward.Hit then
		self:SetPos(self:GetPos() + (self:GetAngles() + Angle(0,-19,0)):Forward() * -10)
	end

	local trback = util.TraceLine({
		start = bonepos,
		endpos = bonepos + (self:GetAngles() + Angle(0,-19,0)):Forward() * -15 * multiplier,
		mask = MASK_SOLID_BRUSHONLY
	})

	if trback.Hit then
		self:SetPos(self:GetPos() + (self:GetAngles() + Angle(0,-19,0)):Forward() * 5)
	end

	local tright = util.TraceLine({
		start = bonepos,
		endpos = bonepos + (self:GetAngles() + Angle(0,-19,0)):Right() * 10,
		mask = MASK_SOLID_BRUSHONLY
	})

	if tright.Hit then
		self:SetPos(self:GetPos() + (self:GetAngles() + Angle(0,-19,0)):Right() * -6.5)
	end

	local trleft = util.TraceLine({
		start = bonepos,
		endpos = bonepos + (self:GetAngles() + Angle(0,-19,0)):Right() * -10,
		mask = MASK_SOLID_BRUSHONLY
	})

	if trleft.Hit then
		self:SetPos(self:GetPos() + (self:GetAngles() + Angle(0,-19,0)):Right() * 6.5)
	end

	local footBoneID = self:LookupBone("ValveBiped.Bip01_L_Foot")
	if footBoneID == nil then return end

	local footpos = self:GetBonePosition(footBoneID)
	if footpos == self:GetPos() then
		local footMatrix = self:GetBoneMatrix(footBoneID)
		if not footMatrix then return end
		footpos = footMatrix:GetTranslation()
	end
	local trfromground = util.TraceLine({
		start = footpos - Vector(0, 0, 4),
		endpos = footpos + Vector(0, 0, 10),
		mask = MASK_SOLID_BRUSHONLY
	})

	if trfromground.FractionLeftSolid >= 0.5 then
		self:SetPos(self:GetPos() + Vector(0, 0, 4))
		self.isstuck = true
	end

	if !self.isstuck then
		local trground = util.TraceLine({
			start = self:GetPos(),
			endpos = self:GetPos() - Vector(0, 0, 1),
			mask = MASK_SOLID_BRUSHONLY
		})

		if !trground.Hit then
			if self.acceleration == nil then
				self.acceleration = 1
			end

			self.acceleration = self.acceleration + 0.01
			self:SetPos(self:GetPos() - Vector(0, 0, 0.5 * self.acceleration))
			if self.acceleration >= 2.2 && !self.dead && !self.gettingup then
				self.dead = true
				self:CreateServerRagdoll(Vector(0, 0, -10), true)
			end
		end
	end
end

function ENT:Think()
	if SERVER then
		if CurTime() >= (self.DMBNextCollisionCheckAt or 0) then
			self.DMBNextCollisionCheckAt = CurTime() + COLLISION_CHECK_INTERVAL
			self:Collide()
		end
		if self.ragdolltime && self.ragdolltime < CurTime() && !self.gettingup && !self.dead then
			self.dead = true
			self:CreateServerRagdoll(Vector(0, 0, 0), true)
		end
		if self:IsSequenceFinished() then
			if self.started == true then
				self.started = false
				self.looping = true
				self:ResetSequence(self:LookupSequence("takeoverloop"))
				self:ResetSequence(self:LookupSequence("takeoverloop"))
			end
			if (self.getup == true && !self.gettingup) || (self.looping == true && self.isontheground == true && !self.gettingup) then
				local animationtype = "takeovergetupzombie"
				local soundpitch = math.random(93,102)
				local handstype = 1
				if self.zombietype == "npc_fastzombie" then
					handstype = 3
					animationtype = "takeovergetupfast"
				end
				if self.zombietype == "npc_poisonzombie" then
					handstype = 2
					animationtype = "takeovergetuppoison"
				end
				if self.zombietype == "npc_zombine" then
					handstype = 4
					animationtype = "takeovergetupzombine"
					soundpitch = math.random(101,105)
				end
				self:ResetSequence(self:LookupSequence(animationtype))
				self:ResetSequence(self:LookupSequence(animationtype))
				self:SetBodygroup(2,handstype)
				self.skipcreatezombie = true
				self.gettingup = true
				self:BloodEffect("ValveBiped.Bip01_R_Hand")
				self:BloodEffect("ValveBiped.Bip01_L_Hand")
				self:BloodEffect("ValveBiped.Bip01_R_Forearm")
				self:BloodEffect("ValveBiped.Bip01_L_Forearm")
				self:EmitSound("physics/flesh/flesh_squishy_impact_hard" .. math.random(1,4) .. ".wav", 62, math.random(90,102))
				self:EmitSound(self.zombietype .. "transform.wav", 65, soundpitch)
				self:EmitSound("transformbackground" .. math.random(1,2) .. ".wav", math.random(57,60), math.random(92, 105))
				if self.zombietype == "npc_poisonzombie" then
					self.blackanimation = self:AddGestureSequence(self:LookupSequence("headcrabblackhump"), false)
					self:RestartBlackHumpSequence()
				end
				self:SetLayerWeight(self.layeredanimation, 0)
			end
			if self.gettingup && !self.skipcreatezombie && !self.hascreatedzombie && !self.dead then
				local bonepos = self:GetBoneMatrix(self:LookupBone("ValveBiped.Bip01_Spine1")):GetTranslation()
				self:BloodEffect("ValveBiped.Bip01_Spine1")
				self:BloodEffect("ValveBiped.Bip01_R_Foot")
				self:BloodEffect("ValveBiped.Bip01_L_Foot")
				self:BloodEffect("ValveBiped.Bip01_Head1")
				self:BloodEffect("ValveBiped.Bip01_R_Hand")
				self:BloodEffect("ValveBiped.Bip01_L_Hand")
				self.hascreatedzombie = true
				local zombie = ents.Create(self.zombietype)
				zombie:SetKeyValue("Spawnflags", 1280)
				zombie:SetPos(bonepos + Vector(0, 0, -25))
				zombie:SetAngles(self.zombieangles)
				if self.zombietype == "npc_zombie" then
					zombie:SetAngles(self.zombieangles + Angle(0, -20, 0))
				end
				if self.zombietype == "npc_fastzombie" then
					zombie:SetAngles(self.zombieangles + Angle(0, -30, 0))
				end
				if self.zombietype == "npc_poisonzombie" then
					zombie:SetAngles(self.zombieangles + Angle(0, -34, 0))
				end
				if self.zombietype == "npc_zombine" then
					zombie:SetAngles(self.zombieangles + Angle(0, -3, 0))
				end
				zombie:Spawn()
				zombie:SetSkin(self.skintype)
				zombie:Activate()
				undo.ReplaceEntity(self, zombie)
				cleanup.ReplaceEntity(self, zombie)
				AfterZombie(zombie, self.skintype, self.bonemergemodel:GetModel(), self.bonemergemodel:GetSkin(), self)
				self:EmitSound("physics/flesh/flesh_bloody_break.wav", 65, math.random(90,102))
				net.Start("customstorebodygroups")
				net.WriteEntity(zombie)
				net.WriteTable(self.storedbodygroupdata)
				net.Broadcast()
				zombie.storedbodygroupdata = self.storedbodygroupdata
			end
			self.skipcreatezombie = false
		end
		if self.looping == true then
			if math.random(1,25) == 1 && (self.nextgenericsoundtime == nil || self.nextgenericsoundtime <= CurTime()) then
				self:EmitSound("npc/barnacle/barnacle_digesting" .. math.random(1,2) .. ".wav", 54, math.random(80,90))
				self.nextgenericsoundtime = CurTime() + math.random(6,12)
			end
			if math.random(1,350) == 1 && (self.nextsoundtime == nil || self.nextsoundtime <= CurTime()) then
				self:EmitSound(self.zombietype .. "idle.wav", 54, math.random(80,95))
				self.nextsoundtime = CurTime() + math.random(10,30)
			end
		end
		if self.isdissolving && !self.hasdissolved then
			self:HandleDeathSound()
			self:CreateServerRagdoll()
			self.hasdissolved = true
		end
	end
	if CLIENT then
		if self:GetBodygroup(2) != 0 then
			self.gettingup = true
		end
	end
	self:SetBodygroup(0,0)
	self:NextThink(CurTime())
	return true
end

function ENT:HandleCustomDamage(dmginfo)
	if self.isdissolving then return end
	if GetConVarNumber("headcrabtakeover_allowanimationinteraction") == 0 then return end
	self:TakeDamageInfo(dmginfo)
	self.damagetaken = self.damagetaken + dmginfo:GetDamage()
	self:BloodEffect("ValveBiped.Bip01_Spine2")
	net.Start("applydecalstobonemerge")
	net.WriteEntity(self.bonemergemodel)
	net.WriteVector(dmginfo:GetDamagePosition())
	net.Broadcast()
	net.Start("applydecalstobonemerge")
	net.WriteEntity(self)
	net.WriteVector(dmginfo:GetDamagePosition())
	net.Broadcast()
	if self.damagetaken > 50 && !self.dead then
		if GetConVarNumber("ai_serverragdolls") == 1 || (engine.ActiveGamemode() == "terrortown" && self.isplayer) then
			local force = dmginfo:GetDamageForce()
			if dmginfo:GetDamageType() == DMG_BLAST then
				force = force * 1.4
			end
			self.dead = true
			self:HandleDeathSound()
			self:BloodEffect("ValveBiped.Bip01_Head1")
			self:BloodEffect("ValveBiped.Bip01_Spine1")
			self:CreateServerRagdoll(force)
			return
		end
		if GetConVarNumber("ai_serverragdolls") == 0 then
			local force = dmginfo:GetDamageForce()
			if dmginfo:GetDamageType() == DMG_BLAST then
				force = force * 1.4
			end
			self.dead = true
			self:HandleDeathSound()
			self:BloodEffect("ValveBiped.Bip01_Head1")
			self:BloodEffect("ValveBiped.Bip01_Spine1")
			net.Start("createragdollfromanimation")
			net.WriteEntity(self.bonemergemodel)
			net.WriteVector(force)
			net.WriteString(util.TypeToString(self.zombietype))
			net.WriteBool(self.gettingup)
			net.WriteVector(self.bonemergemodel.storedcustomplayercolor)
			net.Broadcast()
			self:RemoveDelayed()
		end
	end
end