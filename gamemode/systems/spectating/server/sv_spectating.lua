DMB = DMB or {}

local SPECTATE_DELAY = 1.25
local MODE_CHASE = OBS_MODE_CHASE
local MODE_FIRSTPERSON = OBS_MODE_IN_EYE

local function livingTeammates(ply)
    local candidates = {}
    for _, target in ipairs(team.GetPlayers(ply:Team())) do
        if target ~= ply and IsValid(target) and target:Alive() then
            candidates[#candidates + 1] = target
        end
    end

    table.sort(candidates, function(left, right)
        if left:IsBot() ~= right:IsBot() then return not left:IsBot() end
        return string.lower(left:Nick()) < string.lower(right:Nick())
    end)
    return candidates
end

local function setTarget(ply, target)
    if not IsValid(ply) or ply:Alive() then return end

    if IsValid(target) and target:IsPlayer() and target:Alive() and target:Team() == ply:Team() then
        local mode = ply.DMBSpectatorMode or MODE_CHASE
        ply:Spectate(mode)
        ply:SpectateEntity(target)
        ply:SetNWEntity("DMB_SpectatorTarget", target)
        ply:SetNWInt("DMB_SpectatorMode", mode)
        ply.DMBSpectating = true
        return
    end

    ply:Spectate(OBS_MODE_ROAMING)
    ply:SpectateEntity(NULL)
    ply:SetNWEntity("DMB_SpectatorTarget", NULL)
    ply:SetNWInt("DMB_SpectatorMode", OBS_MODE_ROAMING)
    ply.DMBSpectating = true
end

local function cycleTarget(ply, direction)
    local candidates = livingTeammates(ply)
    if #candidates == 0 then
        setTarget(ply)
        return
    end

    local current = ply:GetNWEntity("DMB_SpectatorTarget")
    local currentIndex = table.KeyFromValue(candidates, current) or 0
    local nextIndex = currentIndex + direction
    if nextIndex > #candidates then nextIndex = 1 end
    if nextIndex < 1 then nextIndex = #candidates end
    setTarget(ply, candidates[nextIndex])
end

function DMB.BeginDeathSpectating(ply)
    if not IsValid(ply) or ply:Alive() or ply:IsBot() then return end
    local candidates = livingTeammates(ply)
    setTarget(ply, candidates[1])
end

local function stopSpectating(ply)
    if not IsValid(ply) then return end
    ply.DMBSpectating = false
    ply.DMBSpectatorMode = nil
    ply:SetNWEntity("DMB_SpectatorTarget", NULL)
    ply:SetNWInt("DMB_SpectatorMode", 0)
    ply:UnSpectate()
end

hook.Add("PlayerDeath", "DMB_BeginTeammateSpectating", function(ply)
    if ply:IsBot() then return end

    timer.Simple(SPECTATE_DELAY, function()
        if not IsValid(ply) or ply:Alive() then return end
        DMB.BeginDeathSpectating(ply)
    end)
end)

hook.Add("PlayerSpawn", "DMB_StopTeammateSpectating", stopSpectating)
hook.Add("PlayerDisconnected", "DMB_ClearSpectatorState", function(ply)
    ply.DMBSpectating = false
end)

hook.Add("KeyPress", "DMB_DeadSpectatorControls", function(ply, key)
    if not ply.DMBSpectating or ply:Alive() then return end

    if key == IN_ATTACK then
        cycleTarget(ply, 1)
    elseif key == IN_ATTACK2 then
        cycleTarget(ply, -1)
    elseif key == IN_RELOAD then
        ply.DMBSpectatorMode = ply.DMBSpectatorMode == MODE_FIRSTPERSON and MODE_CHASE or MODE_FIRSTPERSON
        local target = ply:GetNWEntity("DMB_SpectatorTarget")
        if IsValid(target) then setTarget(ply, target) end
    end
end)

timer.Create("DMB_SpectatorTargetMonitor", 0.5, 0, function()
    for _, ply in ipairs(player.GetHumans()) do
        if ply.DMBSpectating and not ply:Alive() then
            local target = ply:GetNWEntity("DMB_SpectatorTarget")
            if not IsValid(target) or not target:Alive() or target:Team() ~= ply:Team() then
                cycleTarget(ply, 1)
            end
        end
    end
end)
