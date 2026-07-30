DMB = DMB or {}
DMB.Round = DMB.Round or {}

local ROUND_THINK_INTERVAL = 0.1
local MODE_VOTE_TIME = 30
local NET_ROUND_ENDED = "DMB_RoundEnded"
local NET_ROUND_STARTED = "DMB_RoundStarted"
local NET_ROUND_RESULT = "DMB_RoundResult"

util.AddNetworkString(NET_ROUND_ENDED)
util.AddNetworkString(NET_ROUND_STARTED)
util.AddNetworkString(NET_ROUND_RESULT)

local state = DMB.Round
state.scores = state.scores or {
    [TEAM_RESISTANCE] = 0,
    [TEAM_COMBINE] = 0
}

local function duration(name, fallback)
    return math.max(DMB.GetSettingNumber(name, fallback), 0)
end

local function setPlayerRoundFrozen(ply, frozen)
    if not IsValid(ply) or not ply:IsPlayer() then return end

    ply.DMBRoundFrozen = frozen == true

    if DMB.RefreshPlayerFreeze then
        DMB.RefreshPlayerFreeze(ply)
    elseif ply:Alive() then
        ply:Freeze(ply.DMBRoundFrozen)
    end
end

local function publishState(phase, endsAt)
    state.phase = phase
    state.endsAt = endsAt

    SetGlobalString("DMB_RoundPhase", phase)
    SetGlobalFloat("DMB_RoundEndsAt", endsAt)
end

local function publishScores()
    SetGlobalInt("DMB_ResistanceScore", state.scores[TEAM_RESISTANCE] or 0)
    SetGlobalInt("DMB_CombineScore", state.scores[TEAM_COMBINE] or 0)
end

local function resetPlayerRoundStats()
    for _, ply in ipairs(player.GetAll()) do
        ply:SetNWInt("DMB_RoundKills", 0)
        ply:SetNWInt("DMB_RoundDeaths", 0)
        ply:SetNWInt("DMB_RoundNPCKills", 0)
    end
end

local function resetScores()
    state.scores[TEAM_RESISTANCE] = 0
    state.scores[TEAM_COMBINE] = 0
    SetGlobalInt("DMB_RoundWinner", 0)
    publishScores()
end

local function topPlayerForTeam(teamID)
    local candidates = team.GetPlayers(teamID)
    table.sort(candidates, function(left, right)
        local leftKills = left:GetNWInt("DMB_RoundKills", 0)
        local rightKills = right:GetNWInt("DMB_RoundKills", 0)
        if leftKills ~= rightKills then return leftKills > rightKills end

        local leftDeaths = left:GetNWInt("DMB_RoundDeaths", 0)
        local rightDeaths = right:GetNWInt("DMB_RoundDeaths", 0)
        if leftDeaths ~= rightDeaths then return leftDeaths < rightDeaths end

        return string.lower(left:Nick()) < string.lower(right:Nick())
    end)

    local best = candidates[1]
    if not IsValid(best) then
        return { name = "NO PLAYER", kills = 0, deaths = 0, npcKills = 0 }
    end

    return {
        name = best:Nick(),
        kills = best:GetNWInt("DMB_RoundKills", 0),
        deaths = best:GetNWInt("DMB_RoundDeaths", 0),
        npcKills = best:GetNWInt("DMB_RoundNPCKills", 0)
    }
end

local function writeResult(result)
    net.WriteUInt(result.winner or 0, 3)
    net.WriteUInt(math.max(result.resistanceScore or 0, 0), 16)
    net.WriteUInt(math.max(result.combineScore or 0, 0), 16)
    net.WriteString(result.reason or "time")
    net.WriteFloat(result.endsAt or CurTime())

    for _, teamID in ipairs({ TEAM_RESISTANCE, TEAM_COMBINE }) do
        local top = result.top[teamID]
        net.WriteString(top.name or "NO PLAYER")
        net.WriteUInt(math.max(top.kills or 0, 0), 16)
        net.WriteUInt(math.max(top.deaths or 0, 0), 16)
        net.WriteUInt(math.max(top.npcKills or 0, 0), 16)
    end
end

local function sendResult(target)
    if not state.lastResult then return end
    net.Start(NET_ROUND_RESULT)
    writeResult(state.lastResult)
    if IsValid(target) then net.Send(target) else net.Broadcast() end
end

local function setZombieActivity(active)
    if DMB.SetZombieSpawnsActive then
        DMB.SetZombieSpawnsActive(active == true)
    end
end

local function freezeAll(frozen)
    for _, ply in ipairs(player.GetAll()) do
        setPlayerRoundFrozen(ply, frozen)
    end
end

local function respawnAllPlayers()
    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply) and ply:IsPlayer() then
            ply:Spawn()
        end
    end
end

local function beginCountdown()
    if DMB.RandomizeTeams then
        DMB.RandomizeTeams()
    end

    publishState("countdown", CurTime() + duration("dmb_round_countdown_time", 10))
    setZombieActivity(false)
    respawnAllPlayers()
    freezeAll(true)
end

local function beginModeVote()
    local voteEndsAt = CurTime() + MODE_VOTE_TIME
    publishState("mode_vote", voteEndsAt)
    freezeAll(true)
    setZombieActivity(false)

    if DMB.StartModeVote then
        DMB.StartModeVote(voteEndsAt)
    end
end

local function prepareNextRound()
    resetScores()
    resetPlayerRoundStats()
    state.lastResult = nil
end

function DMB.BeginActiveRound()
    resetScores()
    resetPlayerRoundStats()
    state.lastResult = nil
    publishState("active", CurTime() + duration("dmb_round_active_time", 600))

    if DMB.ResetManagedPickups then
        DMB.ResetManagedPickups()
    end

    setZombieActivity(true)
    freezeAll(false)

    net.Start(NET_ROUND_STARTED)
    net.Broadcast()
end

function DMB.EndRound(reason)
    if state.phase ~= "active" then return false end

    local resistanceScore = state.scores[TEAM_RESISTANCE] or 0
    local combineScore = state.scores[TEAM_COMBINE] or 0
    local winner = 0
    if resistanceScore > combineScore then winner = TEAM_RESISTANCE end
    if combineScore > resistanceScore then winner = TEAM_COMBINE end

    local resultEndsAt = CurTime() + math.max(duration("dmb_round_result_time", 15), 15)
    state.lastResult = {
        winner = winner,
        resistanceScore = resistanceScore,
        combineScore = combineScore,
        reason = tostring(reason or "time"),
        endsAt = resultEndsAt,
        top = {
            [TEAM_RESISTANCE] = topPlayerForTeam(TEAM_RESISTANCE),
            [TEAM_COMBINE] = topPlayerForTeam(TEAM_COMBINE)
        }
    }

    SetGlobalInt("DMB_RoundWinner", winner)
    publishState("results", resultEndsAt)
    freezeAll(true)
    setZombieActivity(false)

    net.Start(NET_ROUND_ENDED)
    net.Broadcast()
    sendResult()
    return true
end

function DMB.AddTeamScore(teamID, amount)
    if state.phase ~= "active" then return end
    if teamID ~= TEAM_RESISTANCE and teamID ~= TEAM_COMBINE then return end

    state.scores[teamID] = math.max((state.scores[teamID] or 0) + (tonumber(amount) or 0), 0)
    publishScores()

    local limit = math.max(math.floor(DMB.GetSettingNumber("dmb_score_limit", 0)), 0)
    if limit > 0 and state.scores[teamID] >= limit then
        DMB.EndRound("score_limit")
    end
end

function DMB.GetTeamScore(teamID)
    return state.scores[teamID] or 0
end

function DMB.GetRoundPhase()
    return state.phase or ""
end

local function resetRoundSystem()
    if DMB.CancelModeVote then
        DMB.CancelModeVote()
    end

    prepareNextRound()
    beginCountdown()
end

local function startRoundSystemWithTDM()
    if DMB.CancelModeVote then
        DMB.CancelModeVote()
    end

    if DMB.SetCurrentModeID then
        DMB.SetCurrentModeID("tdm")
    end

    prepareNextRound()
    beginCountdown()
end

hook.Add("InitPostEntity", "DMB_StartRoundSystem", function()
    timer.Simple(0, startRoundSystemWithTDM)
end)

hook.Add("OnReloaded", "DMB_RestartRoundSystem", function()
    timer.Simple(0, resetRoundSystem)
end)

hook.Add("PlayerSpawn", "DMB_ApplyRoundFreezeOnSpawn", function(ply)
    timer.Simple(0, function()
        if not IsValid(ply) or not ply:Alive() then return end
        setPlayerRoundFrozen(ply, state.phase ~= "active")
    end)
end)

hook.Add("PlayerInitialSpawn", "DMB_SendCurrentRoundResult", function(ply)
    timer.Simple(1, function()
        if IsValid(ply) and state.phase == "results" and state.lastResult then
            sendResult(ply)
        end
    end)
end)

hook.Add("PlayerDisconnected", "DMB_ClearRoundFreezeOnDisconnect", function(ply)
    ply.DMBRoundFrozen = false
end)

timer.Create("DMB_RoundThink", ROUND_THINK_INTERVAL, 0, function()
    if not state.phase or not state.endsAt then return end
    if CurTime() < state.endsAt then return end

    if state.phase == "countdown" then
        DMB.BeginActiveRound()
    elseif state.phase == "active" then
        DMB.EndRound("time")
    elseif state.phase == "results" then
        beginModeVote()
    elseif state.phase == "mode_vote" then
        prepareNextRound()

        if DMB.FinalizeModeVote then
            DMB.FinalizeModeVote()
        end

        beginCountdown()
    else
        resetRoundSystem()
    end
end)
