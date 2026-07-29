DMB = DMB or {}

local NET_KILLFEED = "DMB_KillFeed"
local SKIN = "Steam 2004"
local entries = {}
local MAX_ENTRIES = 8

surface.CreateFont("DMB.Killfeed.Text", {
    font = "Tahoma",
    size = 15,
    weight = 800,
    antialias = true
})

local fallback = {
    background = Color(76, 88, 68, 235),
    light = Color(136, 145, 128),
    dark = Color(40, 46, 34),
    text = Color(225, 230, 220),
    muted = Color(175, 184, 166)
}

local function palette()
    local skin = derma.GetNamedSkin and derma.GetNamedSkin(SKIN)
    local colors = skin and skin.Colours
    local exclusive = colors and colors.SkinExclusive
    if not exclusive then return fallback end

    return {
        background = ColorAlpha(exclusive.Background or fallback.background, 235),
        light = exclusive.Border and exclusive.Border.LightSide or fallback.light,
        dark = exclusive.Border and exclusive.Border.DarkSide or fallback.dark,
        text = colors.Label and colors.Label.Dark or fallback.text,
        muted = colors.Label and colors.Label.Default or fallback.muted
    }
end

local function teamColor(teamID)
    local data = DMB.TeamData and DMB.TeamData[teamID]
    return data and data.color or Color(210, 210, 210)
end

local function formatEntry(entry)
    if entry.kind == "suicide" then
        return entry.victim .. "  SUICIDE"
    elseif entry.kind == "teamkill" then
        return entry.attacker .. "  TEAM KILL  " .. entry.victim
    elseif entry.kind == "environment" then
        return entry.victim .. "  ENVIRONMENT"
    elseif entry.kind == "zombie_death" then
        return entry.attacker .. "  >  " .. entry.victim .. "  [" .. entry.weapon .. "]"
    elseif entry.kind == "zombie_kill" then
        return entry.attacker .. "  >  ZOMBIE  [" .. entry.weapon .. "]"
    end

    return entry.attacker .. "  >  " .. entry.victim .. "  [" .. entry.weapon .. "]"
end

net.Receive(NET_KILLFEED, function()
    local entry = {
        kind = net.ReadString(),
        attacker = net.ReadString(),
        victim = net.ReadString(),
        attackerTeam = net.ReadUInt(3),
        victimTeam = net.ReadUInt(3),
        weapon = net.ReadString(),
        createdAt = CurTime()
    }

    if entry.kind == "zombie_kill" then return end

    table.insert(entries, 1, entry)
    while #entries > MAX_ENTRIES do table.remove(entries) end
end)

-- Garry's Mod paints its default killfeed through this gamemode method.
-- CHudDeathNotice is an inert HUD element in GMod, so HUDShouldDraw cannot hide it.
function GM:DrawDeathNotice()
end

hook.Add("HUDPaint", "DMB_DrawKillFeed", function()
    local enabled = GetConVar("dmb_show_killfeed")
    if enabled and not enabled:GetBool() then return end

    local life = math.max(DMB.GetSettingNumber("dmb_killfeed_time", 6), 0.5)
    local now = CurTime()
    local y = 92
    local colors = palette()

    for index = #entries, 1, -1 do
        if now - entries[index].createdAt > life then
            table.remove(entries, index)
        end
    end

    for _, entry in ipairs(entries) do
        local age = now - entry.createdAt
        local alpha = 255
        if age > life - 1 then alpha = math.Clamp((life - age) * 255, 0, 255) end

        local text = formatEntry(entry)
        surface.SetFont("DMB.Killfeed.Text")
        local textWidth, textHeight = surface.GetTextSize(text)
        local width = math.min(math.max(textWidth + 28, 220), math.floor(ScrW() * 0.48))
        local height = 28
        local x = ScrW() - width - 18

        surface.SetDrawColor(ColorAlpha(colors.background, math.floor(alpha * 0.92)))
        surface.DrawRect(x + 1, y + 1, width - 2, height - 2)
        surface.SetDrawColor(ColorAlpha(colors.light, alpha))
        surface.DrawRect(x, y, width - 1, 1)
        surface.DrawRect(x, y + 1, 1, height - 2)
        surface.SetDrawColor(ColorAlpha(colors.dark, alpha))
        surface.DrawRect(x + width - 1, y, 1, height - 1)
        surface.DrawRect(x, y + height - 1, width, 1)

        local zombieEntry = entry.kind == "zombie_kill" or entry.kind == "zombie_death"
        local accent = zombieEntry
            and Color(255, 125, 70)
            or teamColor(entry.attackerTeam ~= 0 and entry.attackerTeam or entry.victimTeam)
        surface.SetDrawColor(ColorAlpha(accent, alpha))
        surface.DrawRect(x + 4, y + 4, 4, height - 8)

        draw.SimpleText(text, "DMB.Killfeed.Text", x + 14, y + height * 0.5, ColorAlpha(colors.text, alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        y = y + height + 5
    end
end)

hook.Add("OnReloaded", "DMB_ResetKillFeed", function()
    entries = {}
end)
