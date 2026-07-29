AddCSLuaFile("shared.lua")
AddCSLuaFile("cl_init.lua")
AddCSLuaFile("config/sh_playermodels.lua")
AddCSLuaFile("config/sh_module_manifest.lua")
AddCSLuaFile("ui/cl_beta_hud.lua")
AddCSLuaFile("client/cl_restrictions.lua")

include("shared.lua")

for _, addonFile in ipairs(DMB.ModuleFiles.send) do
    AddCSLuaFile(addonFile)
end

for _, addonFile in ipairs(DMB.ModuleFiles.server) do
    include(addonFile)
end

local function enforceRealisticFallDamage()
    local fallDamage = GetConVar("mp_falldamage")
    if fallDamage and not fallDamage:GetBool() then
        RunConsoleCommand("mp_falldamage", "1")
    end
end

hook.Add("Initialize", "DMB_EnableRealisticFallDamage", enforceRealisticFallDamage)
hook.Add("OnReloaded", "DMB_EnableRealisticFallDamage", enforceRealisticFallDamage)
timer.Simple(0, enforceRealisticFallDamage)

local teamSpawns = {
    [TEAM_RESISTANCE] = { "info_player_rebel", "info_player_counterterrorist" },
    [TEAM_COMBINE] = { "info_player_combine", "info_player_terrorist" }
}

local fallbackSpawns = {
    "info_player_deathmatch",
    "info_player_start",
    "info_player_teamspawn"
}

local sandboxCommands = {
    "gm_spawn",
    "gmod_spawnnpc",
    "gm_spawnsent",
    "gm_giveswep",
    "gm_spawnswep",
    "gm_spawnvehicle",
    "gm_save",
    "gmod_undo",
    "gmod_cleanup",
    "gmod_admin_cleanup",
    "gmod_admin_cleanup_models",
    "gmod_noclip",
    "open_playermodel_selector"
}

local function removeSandboxCommands()
    for _, commandName in ipairs(sandboxCommands) do
        concommand.Remove(commandName)
    end
end

hook.Add("Initialize", "DMB_RemoveSandboxCommands", function()
    timer.Simple(0, removeSandboxCommands)
end)

timer.Simple(0, removeSandboxCommands)

local function isCombatTeam(teamID)
    return teamID == TEAM_RESISTANCE or teamID == TEAM_COMBINE
end

local function countTeamExcluding(teamID, excludedPlayer)
    local count = 0

    for _, other in ipairs(player.GetAll()) do
        if other ~= excludedPlayer and other:Team() == teamID then
            count = count + 1
        end
    end

    return count
end

local function chooseBalancedTeam(ply)
    local resistance = countTeamExcluding(TEAM_RESISTANCE, ply)
    local combine = countTeamExcluding(TEAM_COMBINE, ply)

    if resistance < combine then return TEAM_RESISTANCE end
    if combine < resistance then return TEAM_COMBINE end

    return math.random(0, 1) == 0 and TEAM_RESISTANCE or TEAM_COMBINE
end

function DMB.AssignBalancedTeam(ply, forceAssignment)
    if not IsValid(ply) then return TEAM_UNASSIGNED end

    local current = ply:Team()
    if not forceAssignment and isCombatTeam(current) then
        local other = current == TEAM_RESISTANCE and TEAM_COMBINE or TEAM_RESISTANCE
        local currentCount = team.NumPlayers(current)
        local otherCount = team.NumPlayers(other)

        if currentCount <= otherCount + 1 then
            return current
        end

        ply:SetTeam(other)
        return other
    end

    local chosen = chooseBalancedTeam(ply)
    ply:SetTeam(chosen)
    return chosen
end

local function clearClassForTeamMove(ply)
    ply.DMBClassID = nil
    ply.DMBPreviousClassID = nil
    ply:SetNWString("DMB_Class", "")
end

function DMB.RandomizeTeams()
    local players = player.GetAll()
    if #players == 0 then return 0 end

    for index = #players, 2, -1 do
        local swapIndex = math.random(index)
        players[index], players[swapIndex] = players[swapIndex], players[index]
    end

    local firstTeam = math.random(0, 1) == 0 and TEAM_RESISTANCE or TEAM_COMBINE
    local secondTeam = firstTeam == TEAM_RESISTANCE and TEAM_COMBINE or TEAM_RESISTANCE
    local firstTeamCount = math.ceil(#players * 0.5)
    local moved = 0

    for index, ply in ipairs(players) do
        local assignedTeam = index <= firstTeamCount and firstTeam or secondTeam

        ply.DMBPendingTeam = nil
        ply:SetNWInt("DMB_PendingTeam", 0)

        if ply:Team() ~= assignedTeam then
            ply:SetTeam(assignedTeam)
            clearClassForTeamMove(ply)
            moved = moved + 1
        end
    end

    return moved
end

local function teamMovePriority(left, right)
    if left:IsBot() ~= right:IsBot() then
        return left:IsBot()
    end

    if left:Alive() ~= right:Alive() then
        return not left:Alive()
    end

    return (left.DMBJoinedAt or 0) > (right.DMBJoinedAt or 0)
end

function DMB.RebalanceTeams()
    if DMB.TeamRebalanceRunning then return 0 end
    DMB.TeamRebalanceRunning = true

    local teams = {
        [TEAM_RESISTANCE] = {},
        [TEAM_COMBINE] = {}
    }

    for _, ply in ipairs(player.GetAll()) do
        if isCombatTeam(ply:Team()) then
            teams[ply:Team()][#teams[ply:Team()] + 1] = ply
        end
    end

    local moved = 0
    while math.abs(#teams[TEAM_RESISTANCE] - #teams[TEAM_COMBINE]) > 1 do
        local sourceTeam = #teams[TEAM_RESISTANCE] > #teams[TEAM_COMBINE]
            and TEAM_RESISTANCE
            or TEAM_COMBINE
        local destinationTeam = sourceTeam == TEAM_RESISTANCE and TEAM_COMBINE or TEAM_RESISTANCE
        local source = teams[sourceTeam]

        table.sort(source, teamMovePriority)
        local ply = table.remove(source, 1)
        if not IsValid(ply) then break end

        ply:SetTeam(destinationTeam)
        clearClassForTeamMove(ply)
        teams[destinationTeam][#teams[destinationTeam] + 1] = ply
        moved = moved + 1

        if ply:Alive() then
            local movedPlayer = ply
            local movedTeam = destinationTeam
            timer.Simple(0, function()
                if IsValid(movedPlayer) and movedPlayer:Team() == movedTeam then
                    movedPlayer:Spawn()
                end
            end)
        end
    end

    DMB.TeamRebalanceRunning = false
    return moved
end

function DMB.ScheduleTeamRebalance(delay)
    timer.Remove("DMB_QueuedTeamRebalance")
    timer.Create("DMB_QueuedTeamRebalance", math.max(tonumber(delay) or 0, 0.01), 1, function()
        DMB.RebalanceTeams()
    end)
end

hook.Add("PlayerInitialSpawn", "DMB_RebalanceTeamsAfterJoin", function()
    DMB.ScheduleTeamRebalance(0.25)
end)

hook.Add("PlayerDisconnected", "DMB_RebalanceTeamsAfterDisconnect", function()
    DMB.ScheduleTeamRebalance(0.10)
end)

hook.Add("OnReloaded", "DMB_RebalanceTeamsAfterReload", function()
    DMB.ScheduleTeamRebalance(0.10)
end)

timer.Create("DMB_TeamBalanceIntegrity", 2, 0, function()
    DMB.RebalanceTeams()
end)

function DMB.AssignRandomClass(ply)
    if not IsValid(ply) then return nil end

    local classes = DMB.ClassesByTeam[ply:Team()] or {}
    if #classes == 0 then return nil end

    local previous = ply.DMBClassID or ply:GetNWString("DMB_Class", "")
    local available = {}

    for _, classID in ipairs(classes) do
        if classID ~= previous then
            available[#available + 1] = classID
        end
    end

    if #available == 0 then
        available = classes
    end

    local classID = available[math.random(#available)]
    ply.DMBPreviousClassID = previous ~= "" and previous or nil
    ply.DMBClassID = classID
    ply:SetNWString("DMB_Class", classID)
    return DMB.GetClassData(classID)
end

local function collectSpawns(classes)
    local candidates = {}
    local seen = {}

    for _, className in ipairs(classes) do
        for _, spawn in ipairs(ents.FindByClass(className)) do
            if IsValid(spawn) and not seen[spawn] then
                seen[spawn] = true
                candidates[#candidates + 1] = spawn
            end
        end
    end

    return candidates
end

function GM:PlayerInitialSpawn(ply)
    ply.DMBJoinedAt = CurTime()
    ply.DMBClassID = nil
    ply.DMBPreviousClassID = nil
    ply.DMBHasSpawned = false
    ply:SetNWString("DMB_Class", "")
    DMB.AssignBalancedTeam(ply, true)

    timer.Simple(0, function()
        if IsValid(ply) and not ply.DMBHasSpawned and not ply.DMBPendingManagedSpawn then
            ply:Spawn()
        end
    end)
end

function GM:ShowTeam()
    return false
end

function GM:PlayerCanJoinTeam()
    return false
end

local function choosePlayerSpawn(ply)
    local candidates = {}

    if DMB.GetAuthoredPlayerSpawns then
        candidates = DMB.GetAuthoredPlayerSpawns()
    end

    if #candidates == 0 then
        candidates = collectSpawns(teamSpawns[ply:Team()] or {})
        if #candidates == 0 then
            candidates = collectSpawns(fallbackSpawns)
        end
    end

    if #candidates > 0 then
        if DMB.SelectSafeSpawn then
            local safeSpawn = DMB.SelectSafeSpawn(ply, candidates)
            if IsValid(safeSpawn) then return safeSpawn end
        end

        return candidates[math.random(#candidates)]
    end
end

function DMB.SelectPlayerSpawn(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return nil end

    if not IsValid(ply.DMBReservedSpawn)
        and ply:IsBot()
        and (ply.DMBManagedBot or ply:GetNWBool("DMB_ManagedBot", false))
        and DMB.ReserveManagedBotSpawn then
        DMB.ReserveManagedBotSpawn(ply)
    end

    local spawn = IsValid(ply.DMBReservedSpawn)
        and ply.DMBReservedSpawn
        or choosePlayerSpawn(ply)
    if IsValid(spawn) then
        ply.DMBSelectedSpawn = spawn
        ply.DMBReservedSpawn = nil
    end
    return spawn
end

function DMB.PlacePlayerAtSelectedSpawn(ply, spawn)
    if not IsValid(ply) or not ply:IsPlayer() or not ply:Alive() then return false end

    spawn = IsValid(spawn) and spawn or ply.DMBSelectedSpawn
    if not IsValid(spawn) then return false end

    local position = spawn:GetPos() + Vector(0, 0, 2)
    ply:SetPos(position)
    ply:SetEyeAngles(Angle(0, spawn:GetAngles().y, 0))
    ply:SetLocalVelocity(vector_origin)
    ply.DMBSelectedSpawn = nil
    ply.DMBReservedSpawn = nil
    return true
end

function GM:PlayerSelectSpawn(ply)
    local spawn = DMB.SelectPlayerSpawn(ply)
    if IsValid(spawn) then return spawn end

    return self.BaseClass.PlayerSelectSpawn(self, ply)
end

function GM:PlayerSpawn(ply, transition)
    if not isCombatTeam(ply:Team()) then
        DMB.AssignBalancedTeam(ply, true)
    end

    local classData = DMB.AssignRandomClass(ply)
    if not classData then return end

    self.BaseClass.PlayerSpawn(self, ply, transition)
    ply:UnSpectate()
    ply:SetNoDraw(false)

    local chosenModel = classData.models[math.random(#classData.models)]
    ply:SetModel(chosenModel)
    ply:SetSkin(classData.skin or 0)
    ply:SetMaxHealth(100)
    ply:SetHealth(100)
    ply:SetArmor(0)
    ply.DMBRespawnAt = 0
    ply:SetNWFloat("DMB_RespawnAt", 0)
    ply.DMBHasSpawned = true

    local selectedSpawn = ply.DMBSelectedSpawn
    timer.Simple(0, function()
        if IsValid(ply) and ply:Alive() then
            DMB.PlacePlayerAtSelectedSpawn(ply, selectedSpawn)
        end
    end)
end

function GM:PlayerLoadout(ply)
    local classData = DMB.GetClassData(ply.DMBClassID or ply:GetNWString("DMB_Class", ""))
    if not classData then return false end

    ply:StripWeapons()
    ply:RemoveAllAmmo()

    for _, weaponClass in ipairs(classData.weapons or {}) do
        local weapon = ply:Give(weaponClass)
        if IsValid(weapon) then
            local clipSize = weapon:GetMaxClip1()
            if clipSize and clipSize > 0 then
                weapon:SetClip1(clipSize)
            end
        end
    end

    for ammoType, amount in pairs(classData.ammo or {}) do
        ply:SetAmmo(amount, ammoType)
    end

    local firstWeapon = classData.weapons and classData.weapons[1]
    if firstWeapon then
        ply:SelectWeapon(firstWeapon)
    end

    return true
end

function DMB.SchedulePlayerRespawn(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return 0 end

    local delay = math.max(DMB.GetSettingNumber("dmb_respawn_delay", 10), 1)
    ply.DMBRespawnAt = CurTime() + delay
    ply:SetNWFloat("DMB_RespawnAt", ply.DMBRespawnAt)
    return ply.DMBRespawnAt
end

function GM:PlayerDeath(ply)
    DMB.SchedulePlayerRespawn(ply)
end

function GM:PlayerDeathThink(ply)
    if not isCombatTeam(ply:Team()) then return false end

    local roundPhase = DMB.GetRoundPhase and DMB.GetRoundPhase() or ""
    if roundPhase ~= "" and roundPhase ~= "active" then return false end

    local respawnAt = tonumber(ply.DMBRespawnAt) or 0
    if respawnAt <= 0 then
        DMB.SchedulePlayerRespawn(ply)
        return false
    end

    if respawnAt <= CurTime() then
        DMB.AssignBalancedTeam(ply, false)
        ply:Spawn()
        return true
    end

    return false
end

local removablePrefixes = {
    "npc_",
    "ai_",
    "item_",
    "weapon_",
    "ammo_",
    "trigger_",
    "logic_"
}

local removableClasses = {
    ["point_template"] = true,
    ["env_entity_maker"] = true,
    ["game_player_equip"] = true,
    ["game_weapon_manager"] = true,
    ["prop_physics"] = true,
    ["prop_physics_multiplayer"] = true,
    ["prop_physics_respawnable"] = true,
    ["prop_ragdoll"] = true,
    ["func_physbox"] = true,
    ["func_physbox_multiplayer"] = true,
    ["func_breakable"] = true,
    ["func_breakable_surf"] = true,
    ["func_pushable"] = true,
    ["func_healthcharger"] = true,
    ["func_recharge"] = true,
    ["combine_mine"] = true,
    ["grenade_helicopter"] = true,
    ["crossbow_bolt"] = true,
    ["rpg_missile"] = true
}

local function shouldRemoveMapEntity(ent)
    if not IsValid(ent) or ent:IsWorld() or ent:IsPlayer() then return false end
    if ent.DMBManagedPickup or ent.DMBManagedZombie then return false end

    local className = string.lower(ent:GetClass() or "")
    if className == "" then return false end

    if string.find(className, "soundscape", 1, true) then return false end
    if string.StartWith(className, "info_player_") then return false end

    if ent:IsNPC() or ent:IsNextBot() or ent:IsWeapon() then return true end
    if removableClasses[className] then return true end

    for _, prefix in ipairs(removablePrefixes) do
        if string.StartWith(className, prefix) then
            return true
        end
    end

    return false
end

hook.Add("InitPostEntity", "DMB_SanitizeMap", function()
    timer.Simple(0, function()
        local removed = 0

        for _, ent in ipairs(ents.GetAll()) do
            if shouldRemoveMapEntity(ent) then
                ent:Remove()
                removed = removed + 1
            end
        end

        print("[Deathmatch Beta] Removed " .. removed .. " map gameplay entities; soundscapes preserved.")
    end)
end)
