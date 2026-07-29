DMB = DMB or {}

local SKIN = "Steam 2004"
local MAX_ENTRIES = 6
local ENTRY_WIDTH = 286
local ENTRY_HEIGHT = 38
local ENTRY_GAP = 6
local ENTRY_LIFETIME = 4.5
local entries = {}

surface.CreateFont("DMB.Pickup.Title", {
    font = "Tahoma",
    size = 15,
    weight = 800,
    antialias = true
})

surface.CreateFont("DMB.Pickup.Type", {
    font = "Tahoma",
    size = 11,
    weight = 700,
    antialias = true
})

local fallback = {
    background = Color(76, 88, 68, 238),
    light = Color(136, 145, 128),
    dark = Color(40, 46, 34),
    text = Color(225, 230, 220),
    muted = Color(175, 184, 166)
}

local typeData = {
    weapon = {
        label = "WEAPON ACQUIRED",
        accent = Color(229, 198, 66)
    },
    ammo = {
        label = "AMMUNITION",
        accent = Color(141, 165, 224)
    },
    item = {
        label = "SUPPLY ACQUIRED",
        accent = Color(132, 190, 116)
    }
}

local function palette()
    local skin = derma.GetNamedSkin and derma.GetNamedSkin(SKIN)
    local colors = skin and skin.Colours
    local exclusive = colors and colors.SkinExclusive
    if not exclusive then return fallback end

    return {
        background = ColorAlpha(exclusive.Background or fallback.background, 238),
        light = exclusive.Border and exclusive.Border.LightSide or fallback.light,
        dark = exclusive.Border and exclusive.Border.DarkSide or fallback.dark,
        text = colors.Label and colors.Label.Dark or fallback.text,
        muted = colors.Label and colors.Label.Default or fallback.muted
    }
end

local function resolvePhrase(value)
    value = tostring(value or "")
    if value == "" then return "UNKNOWN PICKUP" end

    local phrase = language.GetPhrase(value)
    if phrase and phrase ~= value then return phrase end

    if string.sub(value, 1, 1) == "#" then
        local withoutHash = string.sub(value, 2)
        phrase = language.GetPhrase(withoutHash)
        if phrase and phrase ~= withoutHash then return phrase end
        value = withoutHash
    end

    return string.Trim(string.gsub(value, "_", " "))
end

local function ammoName(itemName)
    local token = tostring(itemName or "") .. "_ammo"
    local phrase = language.GetPhrase(token)
    if phrase and phrase ~= token then return phrase end

    phrase = language.GetPhrase("#" .. token)
    if phrase and phrase ~= "#" .. token then return phrase end

    return resolvePhrase(itemName)
end

local function trimEntries()
    while #entries > MAX_ENTRIES do
        table.remove(entries)
    end
end

local function addEntry(kind, name, amount, mergeKey)
    local now = CurTime()

    if kind == "ammo" and mergeKey then
        for _, entry in ipairs(entries) do
            if entry.kind == "ammo" and entry.mergeKey == mergeKey then
                entry.amount = (entry.amount or 0) + math.max(tonumber(amount) or 0, 0)
                entry.createdAt = now
                return
            end
        end
    end

    table.insert(entries, 1, {
        kind = kind,
        name = name,
        amount = tonumber(amount),
        mergeKey = mergeKey,
        createdAt = now
    })

    trimEntries()
end

-- These overrides replace the inherited base-gamemode pickup history.
function GM:HUDWeaponPickedUp(weapon)
    if not IsValid(LocalPlayer()) or not LocalPlayer():Alive() then return end
    if not IsValid(weapon) then return end

    local printName = isfunction(weapon.GetPrintName) and weapon:GetPrintName() or weapon:GetClass()
    addEntry("weapon", resolvePhrase(printName))
end

function GM:HUDItemPickedUp(itemName)
    if not IsValid(LocalPlayer()) or not LocalPlayer():Alive() then return end
    addEntry("item", resolvePhrase(itemName))
end

function GM:HUDAmmoPickedUp(itemName, amount)
    if not IsValid(LocalPlayer()) or not LocalPlayer():Alive() then return end
    addEntry("ammo", ammoName(itemName), amount, string.lower(tostring(itemName or "")))
end

-- The base gamemode calls this from its HUDPaint path. Leaving it empty keeps
-- any stale PickupHistory entries from being rendered after a Lua refresh.
function GM:HUDDrawPickupHistory()
end

GM.PickupHistory = {}

hook.Add("HUDShouldDraw", "DMB_HideDefaultPickupHistory", function(name)
    if name == "CHudHistoryResource" then return false end
end)

hook.Add("HUDPaint", "DMB_DrawPickupNotifications", function()
    local localPlayer = LocalPlayer()
    if not IsValid(localPlayer) or not localPlayer:Alive() then return end
    if DMB.IsRoundResultVisible and DMB.IsRoundResultVisible() then return end

    local now = CurTime()
    local colors = palette()
    local x = 18
    local y = 92

    for index = #entries, 1, -1 do
        if now - entries[index].createdAt >= ENTRY_LIFETIME then
            table.remove(entries, index)
        end
    end

    for _, entry in ipairs(entries) do
        local age = now - entry.createdAt
        local alpha = 255
        local slide = 0

        if age < 0.16 then
            local fraction = math.Clamp(age / 0.16, 0, 1)
            alpha = math.floor(255 * fraction)
            slide = math.floor((1 - fraction) * -24)
        elseif age > ENTRY_LIFETIME - 0.65 then
            local fraction = math.Clamp((ENTRY_LIFETIME - age) / 0.65, 0, 1)
            alpha = math.floor(255 * fraction)
            slide = math.floor((1 - fraction) * -18)
        end

        local drawX = x + slide
        local style = typeData[entry.kind] or typeData.item

        surface.SetDrawColor(ColorAlpha(colors.background, math.floor(alpha * 0.94)))
        surface.DrawRect(drawX + 1, y + 1, ENTRY_WIDTH - 2, ENTRY_HEIGHT - 2)

        surface.SetDrawColor(ColorAlpha(colors.light, alpha))
        surface.DrawRect(drawX, y, ENTRY_WIDTH - 1, 1)
        surface.DrawRect(drawX, y + 1, 1, ENTRY_HEIGHT - 2)

        surface.SetDrawColor(ColorAlpha(colors.dark, alpha))
        surface.DrawRect(drawX + ENTRY_WIDTH - 1, y, 1, ENTRY_HEIGHT - 1)
        surface.DrawRect(drawX, y + ENTRY_HEIGHT - 1, ENTRY_WIDTH, 1)

        surface.SetDrawColor(ColorAlpha(style.accent, alpha))
        surface.DrawRect(drawX + 5, y + 5, 5, ENTRY_HEIGHT - 10)

        draw.SimpleText(
            style.label,
            "DMB.Pickup.Type",
            drawX + 17,
            y + 8,
            ColorAlpha(colors.muted, alpha),
            TEXT_ALIGN_LEFT,
            TEXT_ALIGN_CENTER
        )

        draw.SimpleText(
            entry.name,
            "DMB.Pickup.Title",
            drawX + 17,
            y + 25,
            ColorAlpha(colors.text, alpha),
            TEXT_ALIGN_LEFT,
            TEXT_ALIGN_CENTER
        )

        if entry.amount and entry.amount > 0 then
            draw.SimpleText(
                "+" .. math.floor(entry.amount),
                "DMB.Pickup.Title",
                drawX + ENTRY_WIDTH - 12,
                y + ENTRY_HEIGHT * 0.5,
                ColorAlpha(style.accent, alpha),
                TEXT_ALIGN_RIGHT,
                TEXT_ALIGN_CENTER
            )
        end

        y = y + ENTRY_HEIGHT + ENTRY_GAP
    end
end)

hook.Add("OnReloaded", "DMB_ResetPickupNotifications", function()
    entries = {}
    if GM then GM.PickupHistory = {} end
end)
