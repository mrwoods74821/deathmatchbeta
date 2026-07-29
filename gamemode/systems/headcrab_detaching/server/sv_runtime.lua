if CLIENT then return end

CreateConVar("zombie_detach_chance",        "50",  FCVAR_ARCHIVE, "Chance (0-100) for a zombie to release its headcrab when near death", 0, 100)
CreateConVar("zombie_detach_hp_zombie",     "20",  FCVAR_ARCHIVE, "HP threshold for classic zombie (max 50)",        1, 50)
CreateConVar("zombie_detach_hp_zombie_torso", "20", FCVAR_ARCHIVE, "HP threshold for classic zombie torso (max 50)", 1, 50)
CreateConVar("zombie_detach_hp_fastzombie", "20",  FCVAR_ARCHIVE, "HP threshold for fast zombie (max 50)",          1, 50)
CreateConVar("zombie_detach_hp_fastzombie_torso", "20", FCVAR_ARCHIVE, "HP threshold for fast zombie torso (max 50)", 1, 50)
CreateConVar("zombie_detach_hp_poisonzombie", "50", FCVAR_ARCHIVE, "HP threshold for poison zombie (max 175)",      1, 175)
CreateConVar("zombie_detach_hp_zombine",    "30",  FCVAR_ARCHIVE, "HP threshold for zombine (max 100)",             1, 100)

local function GetHPThreshold(class)
    if class == "npc_zombie"             then return GetConVar("zombie_detach_hp_zombie"):GetInt()
    elseif class == "npc_zombie_torso"   then return GetConVar("zombie_detach_hp_zombie_torso"):GetInt()
    elseif class == "npc_fastzombie"     then return GetConVar("zombie_detach_hp_fastzombie"):GetInt()
    elseif class == "npc_fastzombie_torso" then return GetConVar("zombie_detach_hp_fastzombie_torso"):GetInt()
    elseif class == "npc_poisonzombie"   then return GetConVar("zombie_detach_hp_poisonzombie"):GetInt()
    elseif class == "npc_zombine"        then return GetConVar("zombie_detach_hp_zombine"):GetInt()
    end
    return 20
end

local DetachData = {}

local ScriptedHeadcrabs = {}

local function RegisterHeadcrab(hc)
    if not IsValid(hc) then return end
    ScriptedHeadcrabs[hc:EntIndex()] = true
    hc:CallOnRemove("DetachUnregister", function(e)
        ScriptedHeadcrabs[e:EntIndex()] = nil
    end)
end
local ENEMY_RADIUS = 350

local function GetData(ent)
    if not DetachData[ent] then
        DetachData[ent] = { DetachDone = false, DetachRolled = nil, LastHitgroup = nil, CooldownUntil = 0 }
    end
    return DetachData[ent]
end

local function FindNearbyEnemy(ent, radius)
    for _, target in ipairs(ents.FindInSphere(ent:GetPos(), radius)) do
        if IsValid(target) and target ~= ent then
            local isHostile = false
            if target:IsPlayer() and target:Alive() then
                isHostile = true
            elseif target:IsNPC() and target:Alive() and target:Disposition(ent) == D_HT then
                isHostile = true
            end
            if isHostile and ent:Visible(target) then
                return target
            end
        end
    end
    return nil
end

local function SpawnHeadcrab(ent, class, bone)
    if not IsValid(ent) or not ent:Alive() then return end

    local boneIdx = ent:LookupBone(bone)
    local bonePos = IsValid(ent) and boneIdx and ent:GetBonePosition(boneIdx) or ent:WorldSpaceCenter()

    local effectdata = EffectData()
    effectdata:SetOrigin(bonePos)
    effectdata:SetNormal(Vector(0, 0, 1))
    effectdata:SetScale(1.5)
    util.Effect("BloodImpact", effectdata)

    ent:EmitSound("npc/headcrab/headbite_inverted.wav", 75, 100)

    local headcrab = ents.Create(class)
    headcrab:SetPos(bonePos)
    headcrab:SetAngles(ent:GetAngles())
    headcrab:Spawn()
    headcrab:SetNotSolid(true)
    timer.Simple(0.5, function()
        if IsValid(headcrab) then headcrab:SetNotSolid(false) end
    end)

    RegisterHeadcrab(headcrab)
end

local POISON_ZOMBIE_BONES = {
    "ValveBiped.Headcrab_Cube1",
    "ValveBiped.Headcrab_Cube2",
    "ValveBiped.Headcrab_Cube3",
    "ValveBiped.Headcrab_Cube4",
}

local function SpawnPoisonZombieHeadcrabs(ent)
    if not IsValid(ent) or not ent:Alive() then return end

    local activeBGs = {}
    for i = 0, ent:GetNumBodyGroups() - 1 do
        local name = ent:GetBodygroupName(i)
        if string.find(string.lower(name), "headcrab") and ent:GetBodygroup(i) == 1 then
            table.insert(activeBGs, i)
        end
    end

    if #activeBGs == 0 then
        activeBGs = { 1, 2, 3, 4 }
    end

    local count = math.min(#activeBGs, #POISON_ZOMBIE_BONES)

    for i = 1, count do
        local delay = 0.9 + (i - 1) * 0.15
        local bgIdx = activeBGs[i]
        local bone  = POISON_ZOMBIE_BONES[i]

        timer.Simple(delay, function()
            if not IsValid(ent) then return end

            ent:SetBodygroup(bgIdx, 0)

            local boneIdx  = ent:LookupBone(bone)
            local spawnPos = (boneIdx and ent:GetBonePosition(boneIdx)) or ent:WorldSpaceCenter()

            local effectdata = EffectData()
            effectdata:SetOrigin(spawnPos)
            effectdata:SetNormal(Vector(0, 0, 1))
            effectdata:SetScale(1.5)
            util.Effect("BloodImpact", effectdata)

            ent:EmitSound("npc/headcrab/headbite_inverted.wav", 75, 100)

            local headcrab = ents.Create("npc_headcrab_poison")
            if not IsValid(headcrab) then return end
            headcrab:SetPos(spawnPos)
            headcrab:SetAngles(ent:GetAngles())
            headcrab:Spawn()

            headcrab:SetNWBool("DetachScripted", true)
            RegisterHeadcrab(headcrab)
            headcrab:SetNotSolid(true)
            timer.Simple(0.5, function()
                if IsValid(headcrab) then headcrab:SetNotSolid(false) end
            end)

        end)
    end

    local killDelay = 0.9 + (count - 1) * 0.15 + 0.1
    timer.Simple(killDelay, function()
        if not IsValid(ent) or not ent:Alive() then return end
        local dmginfo = DamageInfo()
        dmginfo:SetDamage(ent:Health() + 1)
        dmginfo:SetAttacker(game.GetWorld())
        dmginfo:SetDamageForce(Vector(1,1,1))
        dmginfo:SetDamagePosition(ent:WorldSpaceCenter())
        ent:TakeDamageInfo(dmginfo)
    end)
end

local function KillZombie(ent)
    if not IsValid(ent) or not ent:Alive() then return end
    ent:SetBodygroup(1, 0)
    local dmginfo = DamageInfo()
    dmginfo:SetDamage(ent:Health() + 1)
    dmginfo:SetAttacker(game.GetWorld())
    dmginfo:SetDamageForce(Vector(1,1,1))
    dmginfo:SetDamagePosition(ent:WorldSpaceCenter())
    ent:TakeDamageInfo(dmginfo)
end

local function CancelDetach(ent)
    if not IsValid(ent) then return end
    local d = GetData(ent)
    d.DetachDone = false
    d.CooldownUntil = CurTime() + 4
    ent:SetNWBool("HCDetach_Busy", false)

    local spawnTimer = "DetachSpawn_" .. ent:EntIndex()
    if timer.Exists(spawnTimer) then timer.Remove(spawnTimer) end

    ent:SetNPCState(NPC_STATE_ALERT)
    ent:ClearSchedule()
    ent:ResetIdealActivity(ACT_IDLE)
end

local function RunDetach(ent)
    local d = GetData(ent)
    if not IsValid(ent) or d.DetachDone then return end
    d.DetachDone = true
    ent:SetNWBool("HCDetach_Busy", true)

    local class = ent:GetClass()

    if class == "npc_zombie" or class == "npc_zombie_torso" then
        ent:EmitSound("npc/headcrab/alert1.wav")
        ent:EmitSound("npc/zombie/zombie_pain"..math.random(1,6)..".wav")
        ent:SetSchedule(SCHED_SCENE_GENERIC)
        ent:SetNPCState(NPC_STATE_SCRIPT)
        ent:ResetIdealActivity(ACT_IDLE)
        ent:SetActivity(ACT_IDLE)
        ent:ResetSequenceInfo()
        ent:SetCycle(0)
        ent:ResetSequence("releasecrab")
        timer.Simple(ent:SequenceDuration(), function()
            if IsValid(ent) then ent:ClearSchedule() end
        end)
        timer.Create("DetachSpawn_" .. ent:EntIndex(), 0.9, 1, function()
            SpawnHeadcrab(ent, "npc_headcrab", "ValveBiped.HC_Body_Bone")
            KillZombie(ent)
        end)

    elseif class == "npc_poisonzombie" then
        ent:EmitSound("npc/headcrab/alert1.wav")
        ent:EmitSound("npc/zombie_poison/pz_pain"..math.random(1,3)..".wav")
        ent:SetSchedule(SCHED_SCENE_GENERIC)
        ent:SetNPCState(NPC_STATE_SCRIPT)
        ent:ResetIdealActivity(ACT_IDLE)
        ent:SetActivity(ACT_IDLE)
        ent:ResetSequenceInfo()
        ent:SetCycle(0)
        ent:ResetSequence("Releasecrab")
        timer.Simple(ent:SequenceDuration(), function()
            if IsValid(ent) then ent:ClearSchedule() end
        end)

        SpawnPoisonZombieHeadcrabs(ent)

    elseif class == "npc_fastzombie" then
        ent:EmitSound("npc/headcrab/alert1.wav")
        ent:SetSchedule(SCHED_SCENE_GENERIC)
        ent:SetNPCState(NPC_STATE_SCRIPT)
        ent:ResetIdealActivity(ACT_IDLE)
        ent:SetActivity(ACT_IDLE)
        ent:ResetSequenceInfo()
        ent:SetCycle(0)
        if math.random(2) == 1 then
            ent:EmitSound("npc/fast_zombie/fz_scream1.wav")
            ent:ResetSequence("idle_angry")
        else
            ent:EmitSound("npc/fast_zombie/fz_frenzy1.wav")
            ent:ResetSequence("BR2_Roar")
        end
        timer.Simple(ent:SequenceDuration(), function()
            if IsValid(ent) then ent:ClearSchedule() end
        end)
        timer.Create("DetachSpawn_" .. ent:EntIndex(), 0.9, 1, function()
            SpawnHeadcrab(ent, "npc_headcrab_fast", "ValveBiped.HC_BodyCube")
            KillZombie(ent)
        end)

    elseif class == "npc_fastzombie_torso" then
        ent:EmitSound("npc/headcrab/alert1.wav")
        ent:EmitSound("npc/fast_zombie/fz_scream1.wav")
        ent:SetSchedule(SCHED_SCENE_GENERIC)
        ent:SetNPCState(NPC_STATE_SCRIPT)
        ent:ResetIdealActivity(ACT_IDLE)
        ent:SetActivity(ACT_IDLE)
        ent:ResetSequenceInfo()
        ent:SetCycle(0)
        ent:ResetSequence("Releasecrab")
        timer.Simple(ent:SequenceDuration(), function()
            if IsValid(ent) then ent:ClearSchedule() end
        end)
        timer.Create("DetachSpawn_" .. ent:EntIndex(), 0.9, 1, function()
            SpawnHeadcrab(ent, "npc_headcrab_fast", "ValveBiped.HC_BodyCube")
            KillZombie(ent)
        end)

    elseif class == "npc_zombine" then
        ent:EmitSound("npc/headcrab/alert1.wav")
        ent:EmitSound("npc/zombine/zombine_die"..math.random(1,2)..".wav")
        ent:SetSchedule(SCHED_SCENE_GENERIC)
        ent:SetNPCState(NPC_STATE_SCRIPT)
        ent:ResetIdealActivity(ACT_IDLE)
        ent:SetActivity(ACT_IDLE)
        ent:ResetSequenceInfo()
        ent:SetCycle(0)
        ent:ResetSequence("Releasecrab")
        timer.Simple(ent:SequenceDuration(), function()
            if IsValid(ent) then ent:ClearSchedule() end
        end)
        timer.Create("DetachSpawn_" .. ent:EntIndex(), 0.9, 1, function()
            SpawnHeadcrab(ent, "npc_headcrab", "ValveBiped.HC_Body_Bone")
            KillZombie(ent)
        end)
    end
end

local function StartProximityWatcher(ent)
    local watchTimer = "DetachWatch_" .. ent:EntIndex()
    if timer.Exists(watchTimer) then return end

    timer.Create(watchTimer, 0.2, 0, function()
        if not IsValid(ent) or not ent:Alive() then
            timer.Remove(watchTimer)
            return
        end

        local d = GetData(ent)
        local spawnTimer = "DetachSpawn_" .. ent:EntIndex()
        local enemyNear = FindNearbyEnemy(ent, ENEMY_RADIUS)

        if enemyNear then
            if CurTime() < d.CooldownUntil then return end
            if not d.DetachDone then
                RunDetach(ent)
            end
            if d.DetachDone and not timer.Exists(spawnTimer) then
                timer.Remove(watchTimer)
            end
        else
            if d.DetachDone then
                CancelDetach(ent)
            end
        end
    end)
end

hook.Add("OnEntityCreated", "DetachingKillEngineHeadcrabs", function(ent)
    if not IsValid(ent) then return end
    local class = ent:GetClass()
    if class ~= "npc_headcrab" and class ~= "npc_headcrab_fast" and class ~= "npc_headcrab_poison" then return end

    timer.Simple(0, function()
        if not IsValid(ent) then return end

        if ScriptedHeadcrabs[ent:EntIndex()] then return end

        for zombie, d in pairs(DetachData) do
            if IsValid(zombie) and d.DetachDone then
                if zombie:GetPos():Distance(ent:GetPos()) < 150 then
                    ent:Remove()
                    return
                end
            end
        end
    end)
end)

hook.Add("EntityRemoved", "DetachingCleanup", function(ent)
    local spawnTimer = "DetachSpawn_" .. ent:EntIndex()
    local watchTimer = "DetachWatch_" .. ent:EntIndex()
    if timer.Exists(spawnTimer) then timer.Remove(spawnTimer) end
    if timer.Exists(watchTimer) then timer.Remove(watchTimer) end
    timer.Simple(1, function()
        DetachData[ent] = nil
    end)
end)

HCDetach = HCDetach or {}

local ForceCooldown = {}
local FORCE_COOLDOWN_TIME = 0.75 -- seconds between forced detaches per player

function HCDetach.IsBusy(ent)
    if not IsValid(ent) then return false end
    return ent:GetNWBool("HCDetach_Busy", false)
end

function HCDetach.Force(ply, ent)
    if IsValid(ply) then
        local now = CurTime()
        if ForceCooldown[ply] and now < ForceCooldown[ply] then
            ply:ChatPrint("[Headcrab Detaching] Please wait before forcing another detach.")
            return
        end
    end

    if not IsValid(ent) or not ent:IsNPC() then
        if IsValid(ply) then ply:ChatPrint("[Headcrab Detaching] That's not a valid zombie NPC.") end
        return
    end

    local class = ent:GetClass()
    local validClass = (
        class == "npc_zombie" or
        class == "npc_zombie_torso" or
        class == "npc_poisonzombie" or
        class == "npc_fastzombie" or
        class == "npc_fastzombie_torso" or
        class == "npc_zombine"
    )

    if not validClass then
        if IsValid(ply) then ply:ChatPrint("[Headcrab Detaching] That NPC doesn't support headcrab detaching.") end
        return
    end

    local d = GetData(ent)
    if d.DetachDone then
        if IsValid(ply) then ply:ChatPrint("[Headcrab Detaching] Detach event already in progress on this zombie.") end
        return
    end

    if IsValid(ply) then
        ForceCooldown[ply] = CurTime() + FORCE_COOLDOWN_TIME
    end

    d.DetachRolled  = true
    d.CooldownUntil = 0
    if IsValid(ply) then ply:ChatPrint("[Headcrab Detaching] Forcing detach on " .. class .. ".") end
    RunDetach(ent)
end

hook.Add("PlayerDisconnected", "HCDetach_CooldownCleanup", function(ply)
    ForceCooldown[ply] = nil
end)

hook.Add("ScaleNPCDamage", "DetachingTrackHitgroup", function(ent, hitgroup, dmginfo)
    if not IsValid(ent) or not ent:IsNPC() then return end
    local d = GetData(ent)
    d.LastHitgroup = hitgroup
end)

hook.Add("EntityTakeDamage", "DetachingActually", function(ent, dmginfo)
    if not IsValid(ent) or not ent:IsNPC() then return end

    local d = GetData(ent)
    if d.DetachRolled ~= nil then return end

    local class = ent:GetClass()
    local validClass = (
        class == "npc_zombie" or
        class == "npc_zombie_torso" or
        class == "npc_poisonzombie" or
        class == "npc_fastzombie" or
        class == "npc_fastzombie_torso" or
        class == "npc_zombine"
    )
    if not validClass then return end

    local healthAfter = ent:Health() - dmginfo:GetDamage()
    if healthAfter <= 0 then return end
    if d.LastHitgroup == HITGROUP_HEAD and healthAfter <= GetHPThreshold(class) then return end

    if healthAfter <= GetHPThreshold(class) then
        local chance = GetConVar("zombie_detach_chance"):GetInt()
        d.DetachRolled = math.random(100) <= chance
        if d.DetachRolled then
            StartProximityWatcher(ent)
        end
    end
end)