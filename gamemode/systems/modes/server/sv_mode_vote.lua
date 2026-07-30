DMB = DMB or {}
DMB.ModeVote = DMB.ModeVote or {}

local NET_STATE = "DMB_ModeVote_State"
local NET_CAST = "DMB_ModeVote_Cast"
local NET_RESULT = "DMB_ModeVote_Result"

util.AddNetworkString(NET_STATE)
util.AddNetworkString(NET_CAST)
util.AddNetworkString(NET_RESULT)

local state = DMB.ModeVote
state.votes = state.votes or {}
state.currentModeID = DMB.NormalizeModeID(state.currentModeID or "tdm")
state.active = state.active == true
state.endsAt = tonumber(state.endsAt) or 0
state.selectedModeID = state.selectedModeID or ""

local function orderedModeIDs()
    return DMB.GetOrderedModeIDs and DMB.GetOrderedModeIDs() or { "tdm" }
end

local function publishCurrentMode()
    local definition = DMB.GetModeDefinition(state.currentModeID) or DMB.GetModeDefinition("tdm")
    SetGlobalString("DMB_CurrentMode", state.currentModeID)
    SetGlobalString("DMB_CurrentModeName", definition and definition.name or "Team Deathmatch")
end

function DMB.GetCurrentModeID()
    return state.currentModeID
end

function DMB.SetCurrentModeID(modeID)
    modeID = DMB.NormalizeModeID(modeID)
    local previousModeID = state.currentModeID

    state.currentModeID = modeID
    publishCurrentMode()

    if previousModeID ~= modeID then
        hook.Run("DMB_ModeChanged", previousModeID, modeID)
    end

    return modeID
end

local function countVotes()
    local counts = {}

    for _, modeID in ipairs(orderedModeIDs()) do
        counts[modeID] = 0
    end

    for ply, modeID in pairs(state.votes or {}) do
        if IsValid(ply) and ply:IsPlayer() and not ply:IsBot() and counts[modeID] ~= nil then
            counts[modeID] = counts[modeID] + 1
        end
    end

    return counts
end

local function writeStateFor(ply)
    local counts = countVotes()
    local modeIDs = orderedModeIDs()

    net.WriteBool(state.active == true)
    net.WriteFloat(state.endsAt or 0)
    net.WriteString(state.currentModeID or "tdm")
    net.WriteString(state.selectedModeID or "")
    net.WriteString(IsValid(ply) and state.votes[ply] or "")
    net.WriteUInt(#modeIDs, 8)

    for _, modeID in ipairs(modeIDs) do
        net.WriteString(modeID)
        net.WriteUInt(math.max(counts[modeID] or 0, 0), 16)
    end
end

local function sendState(target)
    if IsValid(target) then
        net.Start(NET_STATE)
        writeStateFor(target)
        net.Send(target)
        return
    end

    for _, ply in ipairs(player.GetHumans()) do
        net.Start(NET_STATE)
        writeStateFor(ply)
        net.Send(ply)
    end
end

function DMB.StartModeVote(endsAt)
    state.active = true
    state.endsAt = math.max(tonumber(endsAt) or 0, CurTime() + 1)
    state.selectedModeID = ""
    state.votes = {}
    sendState()
    hook.Run("DMB_ModeVoteStarted", state.endsAt)
end

local function chooseWinningMode()
    local counts = countVotes()
    local highestVotes = 0
    local finalists = {}

    for _, modeID in ipairs(orderedModeIDs()) do
        local votes = counts[modeID] or 0
        if votes > highestVotes then
            highestVotes = votes
            finalists = { modeID }
        elseif votes == highestVotes then
            finalists[#finalists + 1] = modeID
        end
    end

    if #finalists == 0 then
        finalists = orderedModeIDs()
    end

    return finalists[math.random(#finalists)] or "tdm", highestVotes, #finalists
end

function DMB.FinalizeModeVote()
    if not state.active then
        return state.selectedModeID ~= "" and state.selectedModeID or state.currentModeID
    end

    local selectedModeID, highestVotes, finalistCount = chooseWinningMode()
    state.active = false
    state.selectedModeID = selectedModeID
    state.endsAt = 0

    DMB.SetCurrentModeID(selectedModeID)
    sendState()

    net.Start(NET_RESULT)
    net.WriteString(selectedModeID)
    net.WriteBool(highestVotes == 0)
    net.WriteBool(highestVotes > 0 and finalistCount > 1)
    net.Broadcast()

    hook.Run("DMB_ModeVoteFinished", selectedModeID, highestVotes, finalistCount)
    state.votes = {}
    return selectedModeID
end

function DMB.CancelModeVote()
    state.active = false
    state.endsAt = 0
    state.selectedModeID = ""
    state.votes = {}
    sendState()
end

net.Receive(NET_CAST, function(_, ply)
    if not IsValid(ply) or not ply:IsPlayer() or ply:IsBot() then return end
    if not state.active or CurTime() >= state.endsAt then return end
    if GetGlobalString("DMB_RoundPhase", "") ~= "mode_vote" then return end
    if (ply.DMBNextModeVoteAt or 0) > CurTime() then return end

    ply.DMBNextModeVoteAt = CurTime() + 0.1

    local modeID = string.lower(net.ReadString() or "")
    if not DMB.GetModeDefinition(modeID) then return end

    state.votes[ply] = modeID
    sendState()
end)

hook.Add("PlayerInitialSpawn", "DMB_SendModeVoteState", function(ply)
    timer.Simple(1, function()
        if IsValid(ply) then
            sendState(ply)
        end
    end)
end)

hook.Add("PlayerDisconnected", "DMB_RemoveDisconnectedModeVote", function(ply)
    if state.votes[ply] == nil then return end
    state.votes[ply] = nil
    if state.active then sendState() end
end)

hook.Add("InitPostEntity", "DMB_PublishInitialMode", function()
    DMB.SetCurrentModeID(state.currentModeID)
end)

hook.Add("OnReloaded", "DMB_ResetModeVoteAfterReload", function()
    state.active = false
    state.endsAt = 0
    state.selectedModeID = ""
    state.votes = {}
    DMB.SetCurrentModeID(state.currentModeID)
end)
