local NET_ROUND_ENDED = "DMB_RoundEnded"
local NET_ROUND_STARTED = "DMB_RoundStarted"

net.Receive(NET_ROUND_STARTED, function()
    surface.PlaySound("buttons/combine_button7.wav")
    hook.Run("DMB_RoundStartedClient")
end)

net.Receive(NET_ROUND_ENDED, function()
    surface.PlaySound("ambient/alarms/warningbell1.wav")
    hook.Run("DMB_RoundEndedClient")
end)

hook.Add("CreateMove", "DMB_LockInactiveRoundMovement", function(command)
    local phase = GetGlobalString("DMB_RoundPhase", "")
    if phase ~= "countdown" and phase ~= "results" and phase ~= "mode_vote" then return end

    command:ClearMovement()
    command:ClearButtons()
end)
