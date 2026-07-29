DMB = DMB or {}
DMB.RoundMusic = DMB.RoundMusic or {}

local function musicVolume()
    return math.Clamp(DMB.GetSettingNumber("dmb_music_volume", 0.20), 0, 1)
end

local function victoryMusicVolume()
    return math.Clamp(musicVolume() * 2, 0, 1)
end
local PHASE_CHECK_INTERVAL = 0.10
local TRACK_END_TOLERANCE = 0.08
local LOAD_RETRY_DELAY = 1

local tracks = {
    { file = "HL2_song3.mp3", duration = 61.946667 },
    { file = "hl2_song14.mp3", duration = 262.306667 },
    { file = "hl2_song15.mp3", duration = 85.681633 },
    { file = "hl2_song16.mp3", duration = 175.496417 },
    { file = "hl2_song19.mp3", duration = 48.134966 },
    { file = "hl2_song2.mp3", duration = 86.219478 },
    { file = "hl2_song20_submix0.mp3", duration = 61.946667 },
    { file = "hl2_song20_submix4.mp3", duration = 63.613333 },
    { file = "hl2_song29.mp3", duration = 110.132245 },
    { file = "hl2_song31.mp3", duration = 87.875918 },
    { file = "hl2_song32.mp3", duration = 60.720181 },
    { file = "hl2_song33.mp3", duration = 103.636871 },
    { file = "hl2_song4.mp3", duration = 50.410522 },
    { file = "hl2_song6.mp3", duration = 129.300000 }
}

local victoryTracks = {
    [TEAM_COMBINE] = "CombineWin.mp3",
    [TEAM_RESISTANCE] = "ResistanceWin.mp3"
}

DMB.RoundMusic.Tracks = tracks
DMB.RoundMusic.VictoryTracks = victoryTracks
DMB.RoundMusic.Volume = musicVolume()
DMB.RoundMusic.VictoryVolume = victoryMusicVolume()

local state = {
    phase = "",
    channel = nil,
    currentTrack = nil,
    queue = {},
    queueIndex = 0,
    lastTrackFile = nil,
    generation = 0,
    loading = false,
    nextLoadAt = 0,
    alive = false,
    pausedForDeath = false,
    nextThinkAt = 0
}

local victoryState = {
    channel = nil,
    loading = false,
    generation = 0,
    winner = 0,
    endsAt = 0
}

local function channelIsValid(channel)
    return channel ~= nil
        and isfunction(channel.IsValid)
        and channel:IsValid()
end

local function stopChannel()
    if channelIsValid(state.channel) then
        state.channel:Stop()
    end

    state.channel = nil
    state.currentTrack = nil
    state.loading = false
    state.pausedForDeath = false
end

local function stopVictoryMusic()
    victoryState.generation = victoryState.generation + 1

    if channelIsValid(victoryState.channel) then
        victoryState.channel:Stop()
    end

    victoryState.channel = nil
    victoryState.loading = false
    victoryState.winner = 0
    victoryState.endsAt = 0
end

local function startVictoryMusic(winner, endsAt)
    stopVictoryMusic()

    local fileName = victoryTracks[winner]
    if not fileName then return end

    endsAt = tonumber(endsAt) or 0
    if endsAt <= CurTime() then return end

    victoryState.generation = victoryState.generation + 1
    victoryState.loading = true
    victoryState.winner = winner
    victoryState.endsAt = endsAt
    local generation = victoryState.generation
    local path = "sound/beta_music/" .. fileName

    sound.PlayFile(path, "noplay noblock", function(channel, errorID, errorName)
        if generation ~= victoryState.generation
            or CurTime() >= victoryState.endsAt then
            if channelIsValid(channel) then channel:Stop() end
            return
        end

        victoryState.loading = false

        if not channelIsValid(channel) then
            ErrorNoHalt(string.format(
                "[Deathmatch Beta] Could not load victory music %s (%s: %s).\n",
                path,
                tostring(errorID),
                tostring(errorName)
            ))
            return
        end

        victoryState.channel = channel
        channel:SetVolume(victoryMusicVolume())
        channel:Play()
    end)
end

local function updateVictoryMusic()
    if victoryState.winner == 0 and not victoryState.loading and not channelIsValid(victoryState.channel) then return end

    if CurTime() >= victoryState.endsAt then
        stopVictoryMusic()
    end
end

DMB.RoundMusic.PlayVictory = startVictoryMusic
DMB.RoundMusic.StopVictory = stopVictoryMusic

local function shuffleQueue()
    local queue = {}

    for index, track in ipairs(tracks) do
        queue[index] = track
    end

    for index = #queue, 2, -1 do
        local swapIndex = math.random(index)
        queue[index], queue[swapIndex] = queue[swapIndex], queue[index]
    end

    if #queue > 1 and state.lastTrackFile and queue[1].file == state.lastTrackFile then
        queue[1], queue[2] = queue[2], queue[1]
    end

    state.queue = queue
    state.queueIndex = 0
end

local function nextQueuedTrack()
    if state.queueIndex >= #state.queue then
        shuffleQueue()
    end

    state.queueIndex = state.queueIndex + 1
    return state.queue[state.queueIndex]
end

local function shouldMusicPlay()
    local ply = LocalPlayer()
    return GetGlobalString("DMB_RoundPhase", "") == "active"
        and IsValid(ply)
        and ply:Alive()
end

local function startNextTrack()
    if state.loading or CurTime() < state.nextLoadAt then return end
    if GetGlobalString("DMB_RoundPhase", "") ~= "active" then return end

    stopChannel()

    local track = nextQueuedTrack()
    if not track then return end

    state.loading = true
    state.currentTrack = track
    local generation = state.generation
    local path = "sound/beta_music/" .. track.file

    sound.PlayFile(path, "noplay noblock", function(channel, errorID, errorName)
        if generation ~= state.generation or GetGlobalString("DMB_RoundPhase", "") ~= "active" then
            if channelIsValid(channel) then
                channel:Stop()
            end
            return
        end

        state.loading = false

        if not channelIsValid(channel) then
            ErrorNoHalt(string.format(
                "[Deathmatch Beta] Could not load round music %s (%s: %s).\n",
                path,
                tostring(errorID),
                tostring(errorName)
            ))
            state.currentTrack = nil
            state.nextLoadAt = CurTime() + LOAD_RETRY_DELAY
            return
        end

        state.channel = channel
        state.lastTrackFile = track.file
        channel:SetVolume(musicVolume())

        if shouldMusicPlay() then
            state.pausedForDeath = false
            channel:Play()
        else
            state.pausedForDeath = true
        end
    end)
end

local function startRoundMusic()
    state.generation = state.generation + 1
    stopChannel()
    shuffleQueue()
    state.nextLoadAt = 0

    local ply = LocalPlayer()
    state.alive = IsValid(ply) and ply:Alive()
    startNextTrack()
end

local function stopRoundMusic()
    state.generation = state.generation + 1
    stopChannel()
    state.queue = {}
    state.queueIndex = 0
    state.nextLoadAt = 0
end

local function pauseForDeath()
    if not channelIsValid(state.channel) or state.pausedForDeath then return end

    state.channel:Pause()
    state.pausedForDeath = true
end

local function resumeAfterSpawn()
    if not channelIsValid(state.channel) or not state.pausedForDeath then return end
    if GetGlobalString("DMB_RoundPhase", "") ~= "active" then return end

    state.channel:SetVolume(musicVolume())
    state.channel:Play()
    state.pausedForDeath = false
end

local function updateRoundPhase()
    local phase = GetGlobalString("DMB_RoundPhase", "")
    if phase == state.phase then return end

    state.phase = phase

    if phase == "active" then
        if victoryState.endsAt > CurTime() then
            stopRoundMusic()
        else
            stopVictoryMusic()
            startRoundMusic()
        end
    elseif phase == "results" then
        stopRoundMusic()
    else
        stopRoundMusic()
        if victoryState.endsAt <= CurTime() then
            stopVictoryMusic()
        end
    end
end

local function updateLifeState()
    local ply = LocalPlayer()
    local alive = IsValid(ply) and ply:Alive()
    if alive == state.alive then return end

    state.alive = alive

    if alive then
        if channelIsValid(state.channel) then
            resumeAfterSpawn()
        elseif not state.loading and state.phase == "active" then
            startNextTrack()
        end
    else
        pauseForDeath()
    end
end

local function updateTrackProgress()
    if state.phase ~= "active" or not state.alive or state.loading then return end

    if not channelIsValid(state.channel) then
        startNextTrack()
        return
    end

    local track = state.currentTrack
    if not track then
        startNextTrack()
        return
    end

    if state.channel:GetState() == GMOD_CHANNEL_STOPPED then
        startNextTrack()
        return
    end

    local measuredLength = tonumber(track.duration) or 0
    local channelLength = tonumber(state.channel:GetLength()) or 0
    local targetLength = measuredLength > 0 and measuredLength or channelLength

    if targetLength > 0 and state.channel:GetTime() >= targetLength - TRACK_END_TOLERANCE then
        startNextTrack()
    end
end

hook.Add("Think", "DMB_RoundMusicThink", function()
    if state.nextThinkAt > CurTime() then return end
    state.nextThinkAt = CurTime() + PHASE_CHECK_INTERVAL

    updateRoundPhase()
    updateLifeState()
    updateTrackProgress()
    updateVictoryMusic()
end)

hook.Add("DMB_RoundEndedClient", "DMB_StopRoundMusicImmediately", function()
    stopRoundMusic()
    stopVictoryMusic()
end)

hook.Add("DMB_RoundResultClient", "DMB_PlayTeamVictoryMusic", function(result)
    if not istable(result) then return end

    if result.winner ~= TEAM_COMBINE and result.winner ~= TEAM_RESISTANCE then
        stopVictoryMusic()
        return
    end

    startVictoryMusic(result.winner, result.endsAt)
end)

hook.Add("DMB_RoundResultClosedClient", "DMB_StopVictoryMusicWithResults", stopVictoryMusic)

hook.Add("DMB_RoundStartedClient", "DMB_ResetMusicForNewRound", function()
    stopVictoryMusic()
    state.phase = ""
    state.nextThinkAt = 0
end)

hook.Add("InitPostEntity", "DMB_InitializeRoundMusic", function()
    state.phase = ""
    state.nextThinkAt = 0
end)


cvars.AddChangeCallback("dmb_music_volume", function()
    timer.Simple(0, function()
        DMB.RoundMusic.Volume = musicVolume()
        DMB.RoundMusic.VictoryVolume = victoryMusicVolume()
        if channelIsValid(state.channel) then
            state.channel:SetVolume(musicVolume())
        end
        if channelIsValid(victoryState.channel) then
            victoryState.channel:SetVolume(victoryMusicVolume())
        end
    end)
end, "DMB_RoundMusicVolume")

hook.Add("OnReloaded", "DMB_ResetRoundMusic", function()
    stopRoundMusic()
    stopVictoryMusic()
    state.phase = ""
    state.nextThinkAt = 0
end)
