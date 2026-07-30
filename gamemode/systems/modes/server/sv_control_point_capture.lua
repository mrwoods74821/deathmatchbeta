DMB = DMB or {}

local THINK_INTERVAL = 0.1
local nextThinkAt = 0
local lastThinkAt = CurTime()

local function teamKeyForID(teamID)
    if teamID == TEAM_RESISTANCE then return "resistance" end
    if teamID == TEAM_COMBINE then return "combine" end
    return nil
end

local function opposingTeamKey(teamKey)
    if teamKey == "resistance" then return "combine" end
    if teamKey == "combine" then return "resistance" end
    return nil
end

local function isCaptureModeActive()
    if GetGlobalString("DMB_RoundPhase", "") ~= "active" then return false end

    local modeID = DMB.GetCurrentModeID and DMB.GetCurrentModeID()
        or GetGlobalString("DMB_CurrentMode", "tdm")

    return modeID == "domination" or modeID == "koth"
end

function DMB.IsPlayerInsideControlPoint(ply, controlPoint)
    if not IsValid(ply) or not ply:IsPlayer() or not ply:Alive() then return false end
    if not IsValid(controlPoint) or controlPoint.DMBObjectiveKind ~= "domination_point" then return false end
    if DMB.IsPlayerUsingSpawnEditor and DMB.IsPlayerUsingSpawnEditor(ply) then return false end

    local delta = ply:GetPos() - controlPoint:GetPos()
    local radius = math.max(controlPoint:GetNWFloat("DMB_CaptureRadius", DMB.ControlPointCaptureRadius or 192), 1)
    local height = math.max(DMB.ControlPointCaptureHeight or 128, 1)

    return math.abs(delta.z) <= height
        and (delta.x * delta.x + delta.y * delta.y) <= radius * radius
end

local function countPlayersInside(controlPoint)
    local resistance = 0
    local combine = 0

    for _, ply in ipairs(player.GetAll()) do
        if DMB.IsPlayerInsideControlPoint(ply, controlPoint) then
            local teamKey = teamKeyForID(ply:Team())

            if teamKey == "resistance" then
                resistance = resistance + 1
            elseif teamKey == "combine" then
                combine = combine + 1
            end
        end
    end

    return resistance, combine
end

local function setOwner(controlPoint, ownerKey)
    ownerKey = DMB.NormalizeControlPointOwner and DMB.NormalizeControlPointOwner(ownerKey) or "neutral"

    local previousOwner = controlPoint:GetNWString("DMB_ControlPointOwner", "neutral")
    if previousOwner == ownerKey then return end

    controlPoint:SetNWString("DMB_ControlPointOwner", ownerKey)
    hook.Run("DMB_ControlPointOwnerChanged", controlPoint.DMBObjectivePointID, ownerKey, previousOwner)
end

local function publishState(controlPoint, ownerKey, captureTeam, actorTeam, status, progress, resistance, combine)
    controlPoint:SetNWString("DMB_ControlPointOwner", ownerKey)
    controlPoint:SetNWString("DMB_CaptureTeam", captureTeam)
    controlPoint:SetNWString("DMB_CaptureActor", actorTeam)
    controlPoint:SetNWString("DMB_CaptureStatus", status)
    controlPoint:SetNWFloat("DMB_CaptureProgress", math.Clamp(progress, 0, 1))
    controlPoint:SetNWInt("DMB_ResistanceInside", resistance)
    controlPoint:SetNWInt("DMB_CombineInside", combine)
end

local function updateControlPoint(controlPoint, deltaTime)
    local resistance, combine = countPlayersInside(controlPoint)
    local ownerKey = DMB.NormalizeControlPointOwner and DMB.NormalizeControlPointOwner(
        controlPoint:GetNWString("DMB_ControlPointOwner", "neutral")
    ) or "neutral"
    local captureTeam = DMB.NormalizeControlPointOwner and DMB.NormalizeControlPointOwner(
        controlPoint:GetNWString("DMB_CaptureTeam", ownerKey)
    ) or ownerKey
    local progress = math.Clamp(controlPoint:GetNWFloat("DMB_CaptureProgress", ownerKey == "neutral" and 0 or 1), 0, 1)
    local actorTeam = "neutral"
    local status = "idle"
    local captureTime = math.max(DMB.ControlPointCaptureTime or 10, 0.1)
    local step = math.max(deltaTime, 0) / captureTime

    if resistance == 0 and combine == 0 then
        publishState(controlPoint, ownerKey, captureTeam, actorTeam, status, progress, resistance, combine)
        return
    end

    if captureTeam == "neutral" then
        if resistance > 0 and combine == 0 then
            captureTeam = "resistance"
        elseif combine > 0 and resistance == 0 then
            captureTeam = "combine"
        else
            if resistance > combine then
                captureTeam = "resistance"
            elseif combine > resistance then
                captureTeam = "combine"
            end

            status = "contested"
            publishState(controlPoint, ownerKey, captureTeam, actorTeam, status, progress, resistance, combine)
            return
        end
    end

    local opposingTeam = opposingTeamKey(captureTeam)
    local supportCount = captureTeam == "resistance" and resistance or combine
    local oppositionCount = opposingTeam == "resistance" and resistance or combine

    if oppositionCount > supportCount then
        actorTeam = opposingTeam or "neutral"
        status = ownerKey == captureTeam and ownerKey ~= "neutral" and "neutralizing" or "reversing"
        progress = math.max(progress - step, 0)

        if progress <= 0 then
            if ownerKey ~= "neutral" then
                setOwner(controlPoint, "neutral")
                ownerKey = "neutral"
            end

            captureTeam = opposingTeam or "neutral"
            actorTeam = captureTeam
            status = supportCount > 0 and "contested" or "capturing"
        end
    elseif oppositionCount > 0 then
        status = "contested"
    elseif supportCount > 0 then
        actorTeam = captureTeam

        if ownerKey == captureTeam and progress >= 1 then
            progress = 1
            actorTeam = "neutral"
            status = "secured"
        else
            status = ownerKey == captureTeam and "reinforcing" or "capturing"
            progress = math.min(progress + step, 1)

            if progress >= 1 then
                setOwner(controlPoint, captureTeam)
                ownerKey = captureTeam
                actorTeam = "neutral"
                status = "secured"
            end
        end
    end

    publishState(controlPoint, ownerKey, captureTeam, actorTeam, status, progress, resistance, combine)
end

local function resetPresenceState()
    for _, controlPoint in ipairs(DMB.GetModeObjectiveDisplayEntities and DMB.GetModeObjectiveDisplayEntities() or {}) do
        if IsValid(controlPoint) and controlPoint.DMBObjectiveKind == "domination_point" then
            controlPoint:SetNWString("DMB_CaptureActor", "neutral")
            controlPoint:SetNWString("DMB_CaptureStatus", "idle")
            controlPoint:SetNWInt("DMB_ResistanceInside", 0)
            controlPoint:SetNWInt("DMB_CombineInside", 0)
        end
    end
end

hook.Add("Think", "DMB_UpdateControlPointCapture", function()
    local now = CurTime()
    if now < nextThinkAt then return end

    local deltaTime = math.Clamp(now - lastThinkAt, 0, 0.25)
    lastThinkAt = now
    nextThinkAt = now + THINK_INTERVAL

    if not isCaptureModeActive() then
        resetPresenceState()
        return
    end

    for _, controlPoint in ipairs(DMB.GetModeObjectiveDisplayEntities and DMB.GetModeObjectiveDisplayEntities() or {}) do
        if IsValid(controlPoint) and controlPoint.DMBObjectiveKind == "domination_point" then
            updateControlPoint(controlPoint, deltaTime)
        end
    end
end)

hook.Add("DMB_ObjectiveDisplaysRebuilt", "DMB_ResetControlPointCaptureClock", function()
    lastThinkAt = CurTime()
    nextThinkAt = 0
end)

hook.Add("OnReloaded", "DMB_ResetControlPointCaptureAfterReload", function()
    lastThinkAt = CurTime()
    nextThinkAt = 0
end)
