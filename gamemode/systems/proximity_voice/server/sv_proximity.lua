CreateConVar("proximity_deadtalk", 0, { FCVAR_ARCHIVE, FCVAR_REPLICATED }, "Can dead people talk? Huh?", 0, 1)
CreateConVar("proximity_radius", 3000, { FCVAR_ARCHIVE, FCVAR_REPLICATED }, "Radius, in which players can hear each other.")
CreateConVar("proximity_mute", 0.3, { FCVAR_ARCHIVE, FCVAR_REPLICATED }, "Volume of players, when they're behind the walls. (0-1)", 0, 1)
CreateConVar("proximity_enabled", 1, { FCVAR_ARCHIVE, FCVAR_REPLICATED }, "Switches between global and proximity voice chat.", 0, 1)

local function isOpenVoicePhase()
    local phase = GetGlobalString("DMB_RoundPhase", "")
    return phase == "results" or phase == "mode_vote"
end

hook.Add("PlayerCanHearPlayersVoice", "Maximum Range", function(listener, talker)
    if isOpenVoicePhase() then
        return true, false
    end

    local canSpec = GetConVar("proximity_deadtalk"):GetInt()
    local maxDistance = GetConVar("proximity_radius"):GetInt()
    local proximityEnabled = GetConVar("proximity_enabled"):GetInt()

    if not talker:Alive() or talker:Team() == TEAM_SPECTATOR then
        if canSpec == 0 then
            return false, false
        end

        return true, false
    end

    if proximityEnabled == 0 then
        return true, false
    end

    local hearingPosition = listener
    if IsValid(listener:GetObserverTarget()) then
        hearingPosition = listener:GetObserverTarget()
    end
    if IsValid(listener.fh_target_player) then
        hearingPosition = listener.fh_target_player
    end

    local distance = hearingPosition:GetPos():Distance(talker:GetPos())
    if distance > maxDistance then
        return false, false
    end

    return true, true
end)
