DMB = DMB or {}

local NET_MESSAGE = "DMB_ChatMessage"
local PREFIX_COLOR = Color(202, 224, 178)
local TEXT_COLOR = Color(235, 238, 231)
local TEAM_COLORS = {
    Resistance = Color(255, 210, 35),
    Combine = Color(220, 45, 45)
}

local function appendColoredTeamNames(parts, message)
    local cursor = 1
    local length = #message

    while cursor <= length do
        local resistanceStart, resistanceEnd = string.find(message, "Resistance", cursor, true)
        local combineStart, combineEnd = string.find(message, "Combine", cursor, true)
        local teamStart
        local teamEnd
        local teamLabel

        if resistanceStart and (not combineStart or resistanceStart < combineStart) then
            teamStart = resistanceStart
            teamEnd = resistanceEnd
            teamLabel = "Resistance"
        elseif combineStart then
            teamStart = combineStart
            teamEnd = combineEnd
            teamLabel = "Combine"
        end

        if not teamStart then
            parts[#parts + 1] = TEXT_COLOR
            parts[#parts + 1] = string.sub(message, cursor)
            break
        end

        if teamStart > cursor then
            parts[#parts + 1] = TEXT_COLOR
            parts[#parts + 1] = string.sub(message, cursor, teamStart - 1)
        end

        parts[#parts + 1] = TEAM_COLORS[teamLabel]
        parts[#parts + 1] = teamLabel
        cursor = teamEnd + 1
    end
end

function DMB.AddGamemodeChatMessage(message)
    message = string.Trim(tostring(message or ""))
    if message == "" then return false end

    local parts = {
        PREFIX_COLOR,
        "[DMB] "
    }

    appendColoredTeamNames(parts, message)
    chat.AddText(unpack(parts))
    return true
end

net.Receive(NET_MESSAGE, function()
    DMB.AddGamemodeChatMessage(net.ReadString())
end)
