DMB = DMB or {}

surface.CreateFont("DMB.Spectator.Title", {
    font = "Tahoma",
    size = 20,
    weight = 1000,
    antialias = true
})

surface.CreateFont("DMB.Spectator.Text", {
    font = "Tahoma",
    size = 15,
    weight = 800,
    antialias = true
})

local function roleName(ply)
    if not IsValid(ply) then return "NO LIVING TEAMMATE" end
    local classID = ply:GetNWString("DMB_Class", "")
    local classData = DMB.GetClassData and DMB.GetClassData(classID)
    return classData and string.upper(classData.name) or "UNKNOWN ROLE"
end

local function modeName(mode)
    if mode == OBS_MODE_IN_EYE then return "FIRST PERSON" end
    if mode == OBS_MODE_CHASE then return "CHASE CAMERA" end
    return "FREE CAMERA"
end

local function bindingName(command)
    local binding = input.LookupBinding(command)
    if not isstring(binding) or binding == "" then return "UNBOUND" end
    return string.upper(binding)
end

hook.Add("HUDPaint", "DMB_DrawSpectatorHUD", function()
    local setting = GetConVar("dmb_show_spectator_hud")
    if setting and not setting:GetBool() then return end
    if DMB.IsRoundResultVisible and DMB.IsRoundResultVisible() then return end

    local ply = LocalPlayer()
    if not IsValid(ply) or ply:Alive() then return end

    local target = ply:GetNWEntity("DMB_SpectatorTarget")
    local mode = ply:GetNWInt("DMB_SpectatorMode", OBS_MODE_ROAMING)
    local width = math.min(520, ScrW() - 40)
    local height = 104
    local x = math.floor((ScrW() - width) * 0.5)
    local y = ScrH() - 190
    local teamColor = IsValid(target) and team.GetColor(target:Team()) or Color(180, 190, 175)

    surface.SetDrawColor(Color(67, 77, 60, 235))
    surface.DrawRect(x + 1, y + 1, width - 2, height - 2)
    surface.SetDrawColor(Color(136, 145, 128))
    surface.DrawRect(x, y, width - 1, 1)
    surface.DrawRect(x, y + 1, 1, height - 2)
    surface.SetDrawColor(Color(40, 46, 34))
    surface.DrawRect(x + width - 1, y, 1, height - 1)
    surface.DrawRect(x, y + height - 1, width, 1)
    surface.SetDrawColor(teamColor)
    surface.DrawRect(x + 6, y + 6, 5, height - 12)

    local title = IsValid(target) and target:Nick() or "NO LIVING TEAMMATE"
    draw.SimpleText(title, "DMB.Spectator.Title", x + width * 0.5, y + 12, teamColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    draw.SimpleText(roleName(target) .. "  |  " .. modeName(mode), "DMB.Spectator.Text", x + width * 0.5, y + 42, Color(225, 230, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    local controls = string.format(
        "%s: NEXT   %s: PREVIOUS   %s: CAMERA",
        bindingName("+attack"),
        bindingName("+attack2"),
        bindingName("+reload")
    )
    draw.SimpleText(controls, "DMB.Spectator.Text", x + width * 0.5, y + 72, Color(185, 195, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
end)
