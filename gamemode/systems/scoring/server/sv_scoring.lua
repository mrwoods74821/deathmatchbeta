DMB = DMB or {}

local NET_KILLFEED = "DMB_KillFeed"
util.AddNetworkString(NET_KILLFEED)

local validTeams = {
    [TEAM_RESISTANCE] = true,
    [TEAM_COMBINE] = true
}

local function classLabel(className)
    if not isstring(className) or className == "" then return "WORLD" end

    local weapon = weapons.GetStored(className)
    if weapon and isstring(weapon.PrintName) and weapon.PrintName ~= "" then
        return string.upper(weapon.PrintName)
    end

    local scripted = scripted_ents.GetStored(className)
    if scripted and scripted.t and isstring(scripted.t.PrintName) and scripted.t.PrintName ~= "" then
        return string.upper(scripted.t.PrintName)
    end

    return string.upper(string.Replace(className, "weapon_", ""))
end

local function weaponLabel(attacker, inflictor)
    if IsValid(inflictor) then
        if inflictor:IsWeapon() then return classLabel(inflictor:GetClass()) end
        if inflictor:GetClass() ~= "player" then return classLabel(inflictor:GetClass()) end
    end

    if IsValid(attacker) and attacker:IsPlayer() then
        local weapon = attacker:GetActiveWeapon()
        if IsValid(weapon) then return classLabel(weapon:GetClass()) end
    end

    return "WORLD"
end

local function sendFeed(kind, attackerName, victimName, attackerTeam, victimTeam, weapon)
    net.Start(NET_KILLFEED)
    net.WriteString(kind or "environment")
    net.WriteString(attackerName or "WORLD")
    net.WriteString(victimName or "UNKNOWN")
    net.WriteUInt(validTeams[attackerTeam] and attackerTeam or 0, 3)
    net.WriteUInt(validTeams[victimTeam] and victimTeam or 0, 3)
    net.WriteString(weapon or "WORLD")
    net.Broadcast()
end

local function resolvePlayerAttacker(attacker, inflictor)
    if IsValid(attacker) and attacker:IsPlayer() then return attacker end
    if IsValid(inflictor) then
        local owner = inflictor:GetOwner()
        if IsValid(owner) and owner:IsPlayer() then return owner end
    end
end

local function zombieLabel(entity)
    if not IsValid(entity) then return nil end
    local className = string.lower(entity:GetClass() or "")

    if string.find(className, "headcrab", 1, true) then return "HEADCRAB" end
    if string.find(className, "zombine", 1, true) then return "ZOMBINE" end
    if string.find(className, "zombie", 1, true) then return "ZOMBIE" end
    return nil
end

hook.Add("PlayerDeath", "DMB_ScorePlayerDeath", function(victim, inflictor, attacker)
    if not IsValid(victim) then return end

    local playerAttacker = resolvePlayerAttacker(attacker, inflictor)
    local active = GetGlobalString("DMB_RoundPhase", "") == "active"

    if active then
        victim:SetNWInt("DMB_RoundDeaths", victim:GetNWInt("DMB_RoundDeaths", 0) + 1)
    end

    local kind = "environment"
    local attackerName = "WORLD"
    local attackerTeam = 0

    if IsValid(playerAttacker) then
        attackerName = playerAttacker:Nick()
        attackerTeam = playerAttacker:Team()

        if playerAttacker == victim then
            kind = "suicide"
        elseif playerAttacker:Team() == victim:Team() then
            kind = "teamkill"
        else
            kind = "player"
            if active and validTeams[playerAttacker:Team()] and validTeams[victim:Team()] then
                playerAttacker:SetNWInt("DMB_RoundKills", playerAttacker:GetNWInt("DMB_RoundKills", 0) + 1)
                if DMB.AddTeamScore then DMB.AddTeamScore(playerAttacker:Team(), 1) end
            end
        end
    else
        local npcName = zombieLabel(attacker) or zombieLabel(inflictor)
        if npcName then
            kind = "zombie_death"
            attackerName = npcName
        end
    end

    sendFeed(
        kind,
        attackerName,
        victim:Nick(),
        attackerTeam,
        victim:Team(),
        weaponLabel(playerAttacker or attacker, inflictor)
    )
end)

hook.Add("OnNPCKilled", "DMB_CountRoundNPCKills", function(_, attacker, inflictor)
    if GetGlobalString("DMB_RoundPhase", "") ~= "active" then return end

    local playerAttacker = resolvePlayerAttacker(attacker, inflictor)
    if not IsValid(playerAttacker) then return end

    playerAttacker:SetNWInt(
        "DMB_RoundNPCKills",
        playerAttacker:GetNWInt("DMB_RoundNPCKills", 0) + 1
    )
end)
