local proximityEnabled = CreateConVar("proximity_enabled", 1, { FCVAR_ARCHIVE, FCVAR_REPLICATED }, "Switches between global and proximity voice chat.", 0, 1)
local maxDistance = CreateConVar("proximity_radius", 3000, { FCVAR_ARCHIVE, FCVAR_REPLICATED }, "Radius, in which players can hear each other.")
local muteVolume = CreateConVar("proximity_mute", 0.3, { FCVAR_ARCHIVE, FCVAR_REPLICATED }, "Volume of players/sounds, when they're behind the walls. (0-1)", 0, 1)

local function isOpenVoicePhase()
    local phase = GetGlobalString("DMB_RoundPhase", "")
    return phase == "results" or phase == "mode_vote"
end

local function updateVoiceDSP(listener, talker)
    if not IsValid(listener) or not IsValid(talker) or listener == talker then return end

    if isOpenVoicePhase() or not proximityEnabled:GetBool() then
        talker:SetVoiceVolumeScale(1)
        return
    end

    local hearingPosition = listener
    if IsValid(listener:GetObserverTarget()) then
        hearingPosition = listener:GetObserverTarget()
    end
    if IsValid(listener.fh_target_player) then
        hearingPosition = listener.fh_target_player
    end

    local distance = hearingPosition:GetPos():Distance(talker:GetPos())
    if distance > maxDistance:GetInt() then return end

    local trace = util.TraceLine({
        start = hearingPosition:EyePos(),
        endpos = talker:EyePos(),
        filter = function(entity)
            return entity ~= hearingPosition
                and entity ~= talker
                and not entity:IsPlayer()
                and not entity:IsNPC()
                and entity:GetClass() ~= "prop_physics"
        end
    })

    local volume = 1
    local mute = muteVolume:GetFloat()

    if distance < 200 then
        mute = math.min(muteVolume:GetFloat() * 2, 1)
    end
    if talker:WaterLevel() == 3 then
        mute = math.max(muteVolume:GetFloat() / 2, 0)
    end

    if (trace.Hit and (trace.MatType or 0) ~= 71) or talker:WaterLevel() == 3 then
        volume = (((distance / maxDistance:GetInt()) * -1) + 1) * mute
    else
        volume = ((distance / maxDistance:GetInt()) * -1) + 1
    end

    talker:SetVoiceVolumeScale(volume)
end

hook.Add("Think", "ClientVoiceFilterThink", function()
    local listener = LocalPlayer()
    if not IsValid(listener) then return end

    for _, talker in ipairs(player.GetAll()) do
        if talker ~= listener and talker:IsSpeaking() and not talker:IsMuted() then
            updateVoiceDSP(listener, talker)
        end
    end
end)

hook.Add("PlayerEndVoice", "ClientVoiceFilterEnd", function(ply)
    ply:SetVoiceVolumeScale(1)
end)
