DMB = DMB or {}

local NET_MESSAGE = "DMB_ChatMessage"

util.AddNetworkString(NET_MESSAGE)

local function teamKey(teamValue)
    return DMB.NormalizeTeamKey and DMB.NormalizeTeamKey(teamValue) or nil
end

local function teamName(teamValue)
    local key = teamKey(teamValue)
    if key == "resistance" then return "Resistance" end
    if key == "combine" then return "Combine" end
    return nil
end

function DMB.SendGamemodeChat(target, message)
    message = string.Trim(tostring(message or ""))
    if message == "" then return false end
    if target ~= nil and not IsValid(target) and not istable(target) then return false end

    net.Start(NET_MESSAGE)
    net.WriteString(message)

    if target == nil then
        net.Broadcast()
        return true
    end

    net.Send(target)
    return true
end

function DMB.BroadcastTeamAnnouncement(teamValue, actionText)
    local name = teamName(teamValue)
    if not name then return false end

    actionText = string.Trim(tostring(actionText or ""))
    if actionText == "" then return false end

    return DMB.SendGamemodeChat(nil, name .. " " .. actionText)
end

function DMB.AnnounceFlagTaken(teamValue)
    return DMB.BroadcastTeamAnnouncement(teamValue, "has taken a flag.")
end

hook.Add("DMB_ControlPointOwnerChanged", "DMB_AnnounceControlPointOwner", function(_, ownerKey)
    if not teamKey(ownerKey) then return end

    local modeID = DMB.GetCurrentModeID and DMB.GetCurrentModeID()
        or GetGlobalString("DMB_CurrentMode", "tdm")

    if modeID == "koth" then
        DMB.BroadcastTeamAnnouncement(ownerKey, "has taken the hill.")
    elseif modeID == "domination" then
        DMB.BroadcastTeamAnnouncement(ownerKey, "has captured a point.")
    end
end)

hook.Add("DMB_FlagTaken", "DMB_AnnounceFlagTaken", function(teamValue)
    DMB.AnnounceFlagTaken(teamValue)
end)
