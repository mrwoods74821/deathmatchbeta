DMB = DMB or {}

local NET_MESSAGE = "DMB_ChatMessage"

util.AddNetworkString(NET_MESSAGE)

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
