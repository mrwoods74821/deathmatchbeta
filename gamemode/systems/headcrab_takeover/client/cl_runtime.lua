game.AddParticles("particles/blood_impact.pcf")

CreateMaterial( "headcrabtransparent", "UnlitGeneric", {
  ["$basetexture"] = "models/zombie/blankskull",
  ["$model"] = 1,
  ["$translucent"] = 1,
  ["$vertexalpha"] = 1,
  ["$alphatest"] = 1,
  ["$vertexcolor"] = 1
} )

local function AdjustFastZombieRagdoll(ragdoll)
	ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger1"), Angle(10, 25, -16.7), true)
	ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger11"), Angle(-4, 76, -2), true)
	ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger12"), Angle(0, 73, 0), true)
	ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger2"), Angle(7.6, 35, -12.6), true)
	ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger21"), Angle(-4, 85, -3), true)
	ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger22"), Angle(0, 86, 0), true)
	ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger3"), Angle(1, 47.8, -28), true)
	ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger31"), Angle(-4, 99, -4), true)
	ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.Bip01_L_Finger32"), Angle(0, 81, 0), true)
	ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger1"), Angle(-1.9, 59.3, 1.8), true)
	ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger11"), Angle(0, 76.6, 0), true)
	ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger12"), Angle(0, 73, 0), true)
	ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger2"), Angle(-1.1, 60.6, -0.5), true)
	ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger21"), Angle(0, 77.7, 0), true)
	ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger22"), Angle(0, 74.1, 0), true)
	ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger3"), Angle(2.3, 50.6, -2.5), true)
	ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger31"), Angle(0, 87.8, 0), true)
	ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.Bip01_R_Finger32"), Angle(0, 84.2, 0), true)
	if ragdoll:GetModel() == "models/zombie/fast.mdl" then
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BodyCube"), Angle(22, -1, -28.9), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_HeadCube"), Angle(-7.7, -10, -26.2), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneLF"), Angle(37.4, 90.6, 119.3), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneLF1"), Angle(0, -14.5, 0), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneRF"), Angle(153.2, 74.5, 37.5), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneRF1"), Angle(0, 23, 0), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneLB"), Angle(15.1, -56, 0.8), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneLB1"), Angle(0, 19, 0), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneLB2"), Angle(0, 13, 0), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneRB"), Angle(-42.3, -69.6, -2.5), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneRB1"), Angle(0, 20.8, 0), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneRB2"), Angle(0, 13.5, 0), true)
	else
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BodyCube"), Angle(0, 0, 0), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_HeadCube"), Angle(0, 0, 0), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneLF"), Angle(35.2, 39.8, 35.9), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneLF1"), Angle(0, 2.1, 0), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneRF"), Angle(10.6, -34, -8), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneRF1"), Angle(0, -10, 0), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneLB"), Angle(7.6, -51, -1.8), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneLB1"), Angle(0, -4.2, 0), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneLB2"), Angle(0, -3.3, 0), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneRB"), Angle(-19.3, -49.2, 3.2), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneRB1"), Angle(0, -4.2, 0), true)
		ragdoll:ManipulateBoneAngles(ragdoll:LookupBone("ValveBiped.HC_BoneRB2"), Angle(0, -3.3, 0), true)
	end
end


local function FadeRagdoll(ragdoll)
	local timescale = game.GetTimeScale()
	if timescale == nil or timescale <= 0 then
		timescale = 1
	end
	local ragdollmaxcount = GetConVar("g_ragdoll_maxcount")
	local multiplier = math.Clamp(ragdollmaxcount:GetInt(), 10, 80)
	timer.Simple(timescale*6*multiplier+(math.random(-30,-1)), function()
		if !ragdoll:IsValid() then return end
		ragdoll:SetSaveValue( "m_bFadingOut", true )
	end)
end

local function CreateHeadcrabBonemergeOverlayClient(zombie)
	if !IsValid(zombie) then return end
	local bonemergemodeltype = "models/animations/zombieclassiccut.mdl"
	if zombie:GetModel() == "models/zombie/zombie_soldier.mdl" then
		bonemergemodeltype = "models/animations/zombiesoldiercut.mdl"
	end
	if zombie:GetModel() == "models/zombie/zombie_soldier_torso.mdl" || zombie:GetSkin() >= 8 then
		bonemergemodeltype = "models/animations/zombiesoldiertorsocut.mdl"
	end
	if zombie:GetModel() == "models/zombie/fast.mdl" || zombie:GetModel() == "models/zombie/fast_torso.mdl"  then
		bonemergemodeltype = "models/animations/zombiefastcut.mdl"
	end
	if zombie:GetModel() == "models/zombie/poison.mdl" then
		bonemergemodeltype = "models/animations/zombiepoisoncut.mdl"
	end
	local bonemerge = ents.CreateClientside("headcrabbonemerge")
	bonemerge:SetParent(zombie)
	bonemerge:SetModel(bonemergemodeltype)
	bonemerge:Spawn()
	return bonemerge
end

local function CreateHeadcrabBonemergeClient(zombie, model, skin)
	if !IsValid(zombie) then return end
	local bonemerge = ents.CreateClientside("headcrabbonemerge")
	bonemerge:SetParent(zombie)
	bonemerge:SetModel(model)
	bonemerge:SetSkin(skin)
	bonemerge:Spawn()
	if zombie.iscustomheadcrabzombie then
		CreateHeadcrabBonemergeOverlayClient(zombie)
	end
	return bonemerge
end

net.Receive("customzombiegibbed", function()
	local victim = net.ReadEntity()
	local force = net.ReadVector()
	local cancrabsurvive = net.ReadBool()
	local canzombiesurvive = net.ReadBool()
	local playercolor = net.ReadVector()
	local customzombiemerge = "nothing"
	if victim.iscustomheadcrabzombie then
		customzombiemerge = net.ReadEntity()
	end
	if !victim:IsValid() then return end
	local clientlegmodel = "models/zombie/classic_legs.mdl"
	if victim:GetClass() == "npc_fastzombie" then
		clientlegmodel = "models/Gibs/Fast_Zombie_Legs.mdl"
	end
	if victim:GetClass() == "npc_zombine" then
		clientlegmodel = "models/zombie/zombie_soldier_legs.mdl"
	end
	local clientlegs = ClientsideRagdoll(clientlegmodel)
	if customzombiemerge != "nothing" && customzombiemerge then
		local legbonemergemodel = customzombiemerge:GetModel()
		if customzombiemerge:GetModel() == "models/zombie/zombie_soldier.mdl" then
			legbonemergemodel = "models/zombie/zombie_soldier_legs.mdl"
			clientlegs.dontscalebonemerge = true
		end
		if customzombiemerge:GetModel() == "models/zombie/classic.mdl" then
			legbonemergemodel = "models/zombie/classic_legs.mdl"
			clientlegs.dontscalebonemerge = true
		end
		local legsbonemerge = CreateHeadcrabBonemergeClient(clientlegs, legbonemergemodel, customzombiemerge:GetSkin())
		if playercolor != nil then
			legsbonemerge.GetPlayerColor = function()
				return playercolor
			end
		end
		clientlegs.storedbodygroupdata = victim.storedbodygroupdata
		clientlegs.islegsbonemerge = true
	end
	for i = 0, clientlegs:GetPhysicsObjectCount() - 1 do
		local phys = clientlegs:GetPhysicsObjectNum( i )
		phys:SetPos(victim:GetBonePosition(victim:LookupBone("ValveBiped.Bip01_Spine2")), true)
		phys:SetAngles(victim:GetAngles())
		phys:ApplyForceCenter(force * math.random(0.06, 0.16))
	end
	clientlegs:SetSkin(victim:GetSkin())
	clientlegs:SetNoDraw(false)
	clientlegs:DrawShadow(true)
	clientlegs.tobedeletedmod = true
	FadeRagdoll(clientlegs)
	if canzombiesurvive == false then
		local torsomodeltype = "models/zombie/classic_torso.mdl"
		if victim:GetClass() == "npc_fastzombie" then
			torsomodeltype = "models/zombie/fast_torso.mdl"
			if customzombiemerge == "nothing" then
				torsomodeltype = "models/gibs/fast_zombie_torso.mdl"
			end
		end
		if victim:GetClass() == "npc_zombine" then
			torsomodeltype = "models/zombie/zombie_soldier_torso.mdl"
		end
		local clienttorso = ClientsideRagdoll(torsomodeltype)
		if customzombiemerge != "nothing" && customzombiemerge then
			clienttorso.iscustomheadcrabzombie = true
			clienttorso.istorsobonemerge = true
			local torsobonemergemodel = customzombiemerge:GetModel()
			if customzombiemerge:GetModel() == "models/zombie/zombie_soldier.mdl" then
				torsobonemergemodel = "models/zombie/zombie_soldier_torso.mdl"
			end
			if customzombiemerge:GetModel() == "models/zombie/classic.mdl" then
				torsobonemergemodel = "models/zombie/classic_torso.mdl"
				clienttorso.dontscalebonemerge = true
			end
			local torsobonemerge = CreateHeadcrabBonemergeClient(clienttorso, torsobonemergemodel, customzombiemerge:GetSkin())
			if playercolor != nil then
				torsobonemerge.GetPlayerColor = function()
					return playercolor
				end
			end
			clienttorso.storedbodygroupdata = victim.storedbodygroupdata
			clienttorso.customzombiebonemerge = torsobonemerge
		end
		if torsomodeltype == "models/zombie/fast_torso.mdl" then
			AdjustFastZombieRagdoll(clienttorso)
		end
		if torsomodeltype == "models/gibs/fast_zombie_torso.mdl" then
			if victim:GetSkin() == 1 then
				clienttorso:SetBodygroup(4,1)
			end
		end
		local torsoforce = force * 1.25
		torsoforce.z = torsoforce.z * 1.2
		for i = 0, clienttorso:GetPhysicsObjectCount() - 1 do
			local phys = clienttorso:GetPhysicsObjectNum( i )
			phys:SetPos(victim:GetBonePosition(victim:LookupBone("ValveBiped.Bip01_Spine2")), true)
			phys:SetAngles(victim:GetAngles())
			phys:ApplyForceCenter(torsoforce * math.random(0.08, 0.18))
		end
		clienttorso:SetSkin(victim:GetSkin())
		clienttorso:SetNoDraw(false)
		clienttorso:DrawShadow(true)
		clienttorso.tobedeletedmod = true
		FadeRagdoll(clienttorso)
		local headcrabattached = math.random(1, 2) == 1
		if !cancrabsurvive then
			if headcrabattached then
				if !clienttorso:IsValid() then return end
				local headcrabmodel = "models/headcrabclassic.mdl"
				if victim:GetClass() == "npc_fastzombie" then
					headcrabmodel = "models/headcrab.mdl"
				end
				local headcrab = ClientsideRagdoll(headcrabmodel)
				local headforce = force * 1.25
				headforce.z = headforce.z * 1.3
				for i = 0, headcrab:GetPhysicsObjectCount() - 1 do
					local phys = headcrab:GetPhysicsObjectNum( i )
					phys:SetPos(victim:GetBonePosition(victim:LookupBone("ValveBiped.Bip01_Spine4")), true)
					phys:SetAngles(victim:GetAngles())
					phys:ApplyForceCenter(torsoforce * math.random(0.07, 0.16))
				end
				headcrab:SetNoDraw(false)
				headcrab:DrawShadow(true)
				headcrab.tobedeletedmod = true
				FadeRagdoll(headcrab)
			else
				clienttorso:SetBodygroup(1, 1)
			end
		end
	end
end)

net.Receive("reapplydecalsrag", function()
	local ogbonemerge = net.ReadEntity()
	local newbonemerge = net.ReadEntity()
	if ogbonemerge && newbonemerge then
		if IsValid(ogbonemerge) && IsValid(newbonemerge) then
			newbonemerge.blooddecalapplied = true
			newbonemerge:SnatchModelInstance(ogbonemerge)
		end
	end
end)

net.Receive("applydecalstobonemerge", function()
	local bonemerge = net.ReadEntity()
	local damagepos = net.ReadVector()
	if bonemerge && IsValid(bonemerge) && damagepos then
		util.DecalEx(Material(util.DecalMaterial("Blood")),bonemerge,damagepos + Vector(math.random(-1,1),math.random(-1,1),math.random(-1,1)),VectorRand(),Color(255,255,255),0.5,0.5)
	end
end)

net.Receive("manualdeathnotice", function()
	local victim = net.ReadString()
	local attacker = net.ReadString()
	local inflictor = net.ReadString()
	local attackerteam = net.ReadString()
	local targetteam = net.ReadString()
	if string.find(attacker, "npc") then
		attacker = "#" .. attacker
	end
	if string.find(victim, "npc") then
		victim = "#" .. victim
	end
	attackerteam = tonumber(attackerteam)
	targetteam = tonumber(targetteam)
	GAMEMODE:AddDeathNotice(attacker, attackerteam, inflictor, victim, targetteam)
end)

net.Receive("createheadcrablone", function()
	local ragdoll = net.ReadEntity()
	local damageforce = net.ReadVector()
	local headcrabmodel = net.ReadString()
	if !IsValid(ragdoll) then return end
	local headcrab = ClientsideRagdoll(headcrabmodel)
	for i = 0, headcrab:GetPhysicsObjectCount() - 1 do
		local phys = headcrab:GetPhysicsObjectNum( i )
		phys:SetPos(ragdoll:GetBonePosition(ragdoll:LookupBone("ValveBiped.Bip01_Spine4")), true)
		local angle = ragdoll:GetAngles()
		angle:RotateAroundAxis(angle:Up(), math.Rand(-30, 30)) 
		angle:RotateAroundAxis(angle:Forward(), math.Rand(-30, 30))
		angle:RotateAroundAxis(angle:Right(), math.Rand(-30, 30))
		phys:SetAngles(angle)
		phys:ApplyForceCenter(damageforce * math.random(0.15, 0.2))
	end
	headcrab:SetNoDraw(false)
	headcrab:DrawShadow(true)
	headcrab.tobedeletedmod = true
	FadeRagdoll(headcrab)
end)

net.Receive("createragdollfromanimation", function()
	local animation = net.ReadEntity()
	local damageforce = net.ReadVector()
	local zombietype = net.ReadString()
	local showhands = net.ReadBool()
	local customplayercolor = net.ReadVector()
	if !IsValid(animation) then return end
	local ragdoll = animation:BecomeRagdollOnClient()
	ragdoll.GetPlayerColor = function()
		return customplayercolor
	end
	for i = 0, ragdoll:GetPhysicsObjectCount() - 1 do
		local phys = ragdoll:GetPhysicsObjectNum( i )
		phys:ApplyForceCenter(damageforce * math.random(0.15, 0.3))
	end
	local headcrabmodel = "models/headcrabclassic.mdl"
	if zombietype == "npc_poisonzombie" then
		headcrabmodel = "models/headcrabblack.mdl"
	end
	if zombietype == "npc_fastzombie" then
		headcrabmodel = "models/headcrab.mdl"
	end
	local showheadcrab = true
	if showhands then
		local bonemerge = CreateHeadcrabBonemergeClient(ragdoll, "models/animations/headcrabtakeoveranimation.mdl", 1)
		bonemerge:SetBodygroup(2,1)
		if zombietype == "npc_poisonzombie" then
			bonemerge:SetBodygroup(2,2)
		end
		if zombietype == "npc_fastzombie" then
			bonemerge:SetBodygroup(2,3)
		end
		if zombietype == "npc_zombine" then
			bonemerge:SetBodygroup(2,4)
		end
		ragdoll:ManipulateBoneScale(ragdoll:LookupBone("ValveBiped.Bip01_R_Hand"), Vector(0.1, 0.1, 0.1))
		ragdoll:ManipulateBoneScale(ragdoll:LookupBone("ValveBiped.Bip01_L_Hand"), Vector(0.1, 0.1, 0.1))
		if math.random(1,3) == 1 then
			local headcrabtype = 1
			if zombietype == "npc_fastzombie" then
				headcrabtype = 2
			end
			if zombietype == "npc_poisonzombie" then
				headcrabtype = 3
			end
			bonemerge:SetBodygroup(1,headcrabtype)
			showheadcrab = false
			ragdoll:ManipulateBoneScale(ragdoll:LookupBone("ValveBiped.Bip01_Head1"), Vector(0.7, 0.7, 0.7))
		end
	end
	if showheadcrab then
		local headcrab = ClientsideRagdoll(headcrabmodel)
		for i = 0, headcrab:GetPhysicsObjectCount() - 1 do
			local phys = headcrab:GetPhysicsObjectNum( i )
			phys:SetPos(animation:GetBonePosition(animation:LookupBone("ValveBiped.Bip01_Head1")), true)
			phys:SetAngles(animation:GetAngles())
			phys:ApplyForceCenter(damageforce * math.random(0.15, 0.2))
		end
		headcrab:SetNoDraw(false)
		headcrab:DrawShadow(true)
		headcrab.tobedeletedmod = true
		FadeRagdoll(headcrab)
	end
end)

net.Receive("customstorebodygroups", function()
    local entitytosetbodygroupdata = net.ReadEntity()
	local bodygroupdata = net.ReadTable()
    if IsValid(entitytosetbodygroupdata) then
		entitytosetbodygroupdata.storedbodygroupdata = bodygroupdata
    end
end)

net.Receive("customstoreplayercolor", function()
    local entitytosetcolor = net.ReadEntity()
	local playercolor = net.ReadVector()
    if IsValid(entitytosetcolor) then
		entitytosetcolor.GetPlayerColor = function()
			return playercolor
		end
    end
end)

net.Receive("setascustombonemerge", function()
    local bonemerge = net.ReadEntity()
	local zombie = net.ReadEntity()
    if IsValid(bonemerge) then
        bonemerge.istypecustomzombiebonemerge = true
    end
    if IsValid(zombie) then
        zombie.iscustomheadcrabzombie = true
		zombie.customzombiebonemerge = bonemerge
		if string.find(zombie:GetModel(), "torso") then
			zombie.istorsobonemerge = true
		end
		if IsValid(bonemerge) && bonemerge:GetModel() == "models/zombie/classic_torso.mdl" then
			zombie.dontscalebonemerge = true
		end
    end
end)

net.Receive("resetfastzombie", function()
	local target = net.ReadEntity()
	if IsValid(target) then
		target.customzombiebonemerge = nil
		target.iscustomheadcrabzombie = false
		target:SetMaterial("")
		for i, matt in ipairs(target:GetMaterials()) do
			target:SetSubMaterial(i - 1, "")
		end
	end
end)


hook.Add("OnCleanup","cleanupmodgibs", function(name)
	if name != "all" then return end
	for _, ent in ipairs(ents.GetAll()) do
		if ent.tobedeletedmod then
			ent:SetSaveValue( "m_bFadingOut", true )
		end
	end
end)

hook.Add("TTTBeginRound","cleanupmodgibsTTT", function(name)
	for _, ent in ipairs(ents.GetAll()) do
		if ent.tobedeletedmod then
			ent:SetSaveValue( "m_bFadingOut", true )
		end
	end
end)

hook.Add("CreateClientsideRagdoll","handlecustombonemerge", function(entity, ragdoll)
	if string.find(entity:GetClass(), "zomb") then
		local model = nil
		local skin = nil
		local bonemerge = nil
		local customplayercolor = Vector()
		for _, children in ipairs(entity:GetChildren()) do
			if children:GetClass() == "headcrabbonemerge" && children.istypecustomzombiebonemerge then
				model = children:GetModel()
				skin = children:GetSkin()
				customplayercolor = children:GetPlayerColor()
				bonemerge = children
			end
		end
		if model && skin then
			ragdoll.iscustomheadcrabzombie = true
			local customdeathbonemergeclientside = CreateHeadcrabBonemergeClient(ragdoll, model, skin)
			customdeathbonemergeclientside.blooddecalapplied = true
			bonemerge:SetNoDraw(true)
			customdeathbonemergeclientside.GetPlayerColor = function()
				return customplayercolor
			end
			ragdoll.storedbodygroupdata = entity.storedbodygroupdata
			ragdoll.customzombiebonemerge = customdeathbonemergeclientside
			if string.find(ragdoll:GetModel(), "torso") then
				ragdoll.istorsobonemerge = true
			end
			if customdeathbonemergeclientside:GetModel() == "models/zombie/classic_torso.mdl" then
				ragdoll.dontscalebonemerge = true
			end
			customdeathbonemergeclientside:SnatchModelInstance(bonemerge)
		end
	end
end)

hook.Add( "CreateClientsideRagdoll", "handlefastzombinetorsogib", function(ent, ragdoll)
	if ent:GetModel() == "models/gibs/fast_zombie_torso.mdl" && IsValid(ent:GetOwner()) == true then
		ragdoll:SetSkin(ent:GetOwner():GetSkin())
		if ent:GetOwner():GetSkin() == 1 then
			ragdoll:SetBodygroup(4,1)
		end
	end
end)

hook.Add( "CreateClientsideRagdoll", "fixclientfastzombieragdoll", function(ent, ragdoll)
	if ragdoll:GetModel() == "models/zombie/fast_torso.mdl" || ragdoll:GetModel() == "models/zombie/fast.mdl" then
		AdjustFastZombieRagdoll(ragdoll)
	end
end)

hook.Add( "CreateClientsideRagdoll", "fixclientpoisonzombieragdoll", function(ent, ragdoll)
	if ragdoll:GetModel() == "models/zombie/poison.mdl" then
		ragdoll:SetBodygroup(5, 0)
	end
end)


hook.Add( "DrawPhysgunBeam", "AddPhysgunHalosToZombBoneMerge", function(player, physgun, enabled, target, physbone, hitpos)
	if !enabled then return end
	if !IsValid(target) then return end
	if !IsEntity(target) then return end
	local PhysgunHalosBonemerge = {}
	for _, children in ipairs(target:GetChildren()) do
		if children:GetClass() == "headcrabbonemerge" then
			table.insert(PhysgunHalosBonemerge, children)
		end
	end
	local size = math.random( 1, 2 )
	local colr = player:GetWeaponColor() + VectorRand() * 0.3
	halo.Add(PhysgunHalosBonemerge, Color( colr.x * 255, colr.y * 255, colr.z * 255 ), size, size, 1, true, false )
end)

hook.Add( "PreDrawHalos", "AddPropertiesHaloToZombBoneMerge", function()
	if (!IsValid(vgui.GetHoveredPanel()) || !vgui.GetHoveredPanel():IsWorldClicker()) then return end

	lastEyePos = EyePos()

	local ent = properties.GetHovered(lastEyePos, LocalPlayer():GetAimVector())
	if (!IsValid(ent)) then return end

	local color = Color(255, 255, 255, 255)
	color.r = 200 + math.sin(RealTime() * 50) * 55
	color.g = 200 + math.sin(RealTime() * 20) * 55
	color.b = 200 + math.cos(RealTime() * 60) * 55

	local HaloTable = {}

	for _, children in ipairs(ent:GetChildren()) do
		if children:GetClass() == "headcrabbonemerge" then
			table.insert(HaloTable, children)
		end
	end

	halo.Add(HaloTable, color, 2, 2, 2, true, false)
	if ent.iscustomheadcrabzombie then return false end
end)
