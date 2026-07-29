DMB = DMB or {}

local VOICE_SKIN = "Steam 2004"
local CARD_WIDTH = 300
local CARD_HEIGHT = 58
local CARD_GAP = 6
local HUD_SAFE_BOTTOM = 76
local FADE_TIME = 0.35

local voiceRoot
local voiceCards = {}

surface.CreateFont("DMB.Voice.Name", {
    font = "Tahoma",
    size = 16,
    weight = 900,
    antialias = true
})

surface.CreateFont("DMB.Voice.Meta", {
    font = "Tahoma",
    size = 12,
    weight = 700,
    antialias = true
})

local fallbackColors = {
    background = Color(76, 88, 68),
    inside = Color(62, 70, 55),
    light = Color(136, 145, 128),
    dark = Color(40, 46, 34),
    text = Color(216, 222, 211),
    muted = Color(160, 170, 149),
    selection = Color(149, 136, 49),
    progress = Color(196, 181, 80)
}

local function getPalette()
    local skin = derma.GetNamedSkin and derma.GetNamedSkin(VOICE_SKIN)
    local colors = skin and skin.Colours
    local exclusive = colors and colors.SkinExclusive

    if not exclusive then return fallbackColors end

    return {
        background = exclusive.Background or fallbackColors.background,
        inside = exclusive.BackgroundInside or fallbackColors.inside,
        light = exclusive.Border and exclusive.Border.LightSide or fallbackColors.light,
        dark = exclusive.Border and exclusive.Border.DarkSide or fallbackColors.dark,
        text = colors.Label and colors.Label.Dark or fallbackColors.text,
        muted = colors.Label and colors.Label.Default or fallbackColors.muted,
        selection = exclusive.Selection or fallbackColors.selection,
        progress = exclusive.Progress2 or fallbackColors.progress
    }
end

local function getTeamColor(ply)
    local teamData = DMB.TeamData and DMB.TeamData[ply:Team()]
    local color = teamData and teamData.color or team.GetColor(ply:Team())

    if not IsColor(color) then
        return color_white
    end

    return color
end

local function getRoleName(ply)
    local classID = ply:GetNWString("DMB_Class", "")
    local classData = DMB.ClassData and DMB.ClassData[classID]
    return classData and classData.name or "Unassigned"
end

local function drawBevel(x, y, width, height, background, inverted)
    local palette = getPalette()
    local alpha = background and background.a or 255
    local sourceLight = inverted and palette.dark or palette.light
    local sourceDark = inverted and palette.light or palette.dark
    local light = Color(sourceLight.r, sourceLight.g, sourceLight.b, alpha)
    local dark = Color(sourceDark.r, sourceDark.g, sourceDark.b, alpha)

    surface.SetDrawColor(background or ColorAlpha(palette.background, alpha))
    surface.DrawRect(x + 1, y + 1, width - 2, height - 2)

    surface.SetDrawColor(light)
    surface.DrawRect(x, y, width - 1, 1)
    surface.DrawRect(x, y + 1, 1, height - 2)

    surface.SetDrawColor(dark)
    surface.DrawRect(x + width - 1, y, 1, height - 1)
    surface.DrawRect(x, y + height - 1, width, 1)
end

local PANEL = {}

function PANEL:Init()
    self:SetSkin(VOICE_SKIN)
    self:SetSize(CARD_WIDTH, CARD_HEIGHT)
    self:Dock(BOTTOM)
    self:DockMargin(0, CARD_GAP, 0, 0)
    self:SetAlpha(255)
    self.DisplayVolume = 0
    self.FadeStartedAt = nil

    self.Avatar = vgui.Create("AvatarImage", self)
    self.Avatar:SetPos(7, 7)
    self.Avatar:SetSize(44, 44)
end

function PANEL:Setup(ply)
    self.Player = ply
    self.FadeStartedAt = nil
    self:SetAlpha(255)

    if IsValid(self.Avatar) then
        self.Avatar:SetPlayer(ply, 48)
    end
end

function PANEL:BeginFade()
    if self.FadeStartedAt then return end
    self.FadeStartedAt = RealTime()
end

function PANEL:CancelFade()
    self.FadeStartedAt = nil
    self:SetAlpha(255)
end

function PANEL:Think()
    local ply = self.Player
    if not IsValid(ply) then
        self:Remove()
        return
    end

    local voiceVolume = math.Clamp(tonumber(ply:VoiceVolume()) or 0, 0, 1)
    self.DisplayVolume = Lerp(math.min(FrameTime() * 14, 1), self.DisplayVolume, voiceVolume)

    if not self.FadeStartedAt then return end

    local fraction = math.Clamp((RealTime() - self.FadeStartedAt) / FADE_TIME, 0, 1)
    self:SetAlpha(math.floor(255 * (1 - fraction)))

    if fraction >= 1 then
        self:Remove()
    end
end

function PANEL:OnRemove()
    local ply = self.Player
    if ply and voiceCards[ply] == self then
        voiceCards[ply] = nil
    end
end

function PANEL:Paint(width, height)
    local ply = self.Player
    if not IsValid(ply) then return end

    local palette = getPalette()
    local teamColor = getTeamColor(ply)
    local panelAlpha = self:GetAlpha()

    drawBevel(0, 0, width, height, ColorAlpha(palette.background, panelAlpha), false)

    surface.SetDrawColor(teamColor.r, teamColor.g, teamColor.b, panelAlpha)
    surface.DrawRect(3, 3, 3, height - 6)

    local name = ply:Nick()
    local role = getRoleName(ply)
    local status

    if ply:IsMuted() then
        status = "MUTED"
    elseif not ply:Alive() then
        status = "DEAD"
    else
        status = string.upper(role)
    end

    draw.SimpleText(
        name,
        "DMB.Voice.Name",
        59,
        7,
        Color(teamColor.r, teamColor.g, teamColor.b, panelAlpha),
        TEXT_ALIGN_LEFT,
        TEXT_ALIGN_TOP
    )

    draw.SimpleText(
        status,
        "DMB.Voice.Meta",
        59,
        27,
        Color(palette.muted.r, palette.muted.g, palette.muted.b, panelAlpha),
        TEXT_ALIGN_LEFT,
        TEXT_ALIGN_TOP
    )

    local meterX = 59
    local meterY = height - 18
    local meterWidth = width - meterX - 8
    local meterHeight = 14

    drawBevel(
        meterX,
        meterY,
        meterWidth,
        meterHeight,
        ColorAlpha(palette.inside, panelAlpha),
        true
    )

    local padding = 4
    local segmentWidth = 8
    local segmentGap = 3
    local fillWidth = math.floor((meterWidth - padding * 2) * self.DisplayVolume)

    if fillWidth > 0 then
        surface.SetDrawColor(palette.progress.r, palette.progress.g, palette.progress.b, panelAlpha)

        local segmentX = padding
        while segmentX <= fillWidth do
            surface.DrawRect(
                meterX + segmentX,
                meterY + padding,
                segmentWidth,
                meterHeight - padding * 2
            )
            segmentX = segmentX + segmentWidth + segmentGap
        end
    end
end

derma.DefineControl("DMBVoiceNotify", "Steam 2004 voice notification", PANEL, "DPanel")

local function positionVoiceRoot()
    if not IsValid(voiceRoot) then return end

    local margin = 24
    local height = math.min(math.floor(ScrH() * 0.45), 420)
    voiceRoot:SetPos(ScrW() - CARD_WIDTH - margin, ScrH() - height - HUD_SAFE_BOTTOM)
    voiceRoot:SetSize(CARD_WIDTH, height)
end

local function destroyVoiceRoot()
    for ply, card in pairs(voiceCards) do
        if IsValid(card) then
            card:Remove()
        end
        voiceCards[ply] = nil
    end

    if IsValid(voiceRoot) then
        voiceRoot:Remove()
    end

    if IsValid(g_VoicePanelList) and g_VoicePanelList ~= voiceRoot then
        g_VoicePanelList:Remove()
    end

    voiceRoot = nil
    g_VoicePanelList = nil
end

local function createVoiceRoot()
    if IsValid(voiceRoot) then return voiceRoot end

    if IsValid(g_VoicePanelList) then
        g_VoicePanelList:Remove()
    end

    local root = vgui.Create("DPanel")
    root:SetSkin(VOICE_SKIN)
    root:ParentToHUD()
    root:SetPaintBackground(false)
    root.Paint = nil
    root:SetMouseInputEnabled(false)
    root:SetKeyboardInputEnabled(false)

    voiceRoot = root
    g_VoicePanelList = root
    positionVoiceRoot()
    return root
end

hook.Remove("InitPostEntity", "CreateVoiceVGUI")

destroyVoiceRoot()

function GM:PlayerStartVoice(ply)
    if not IsValid(ply) then return end

    local root = createVoiceRoot()
    local existing = voiceCards[ply]

    if IsValid(existing) then
        existing:CancelFade()
        existing:MoveToFront()
        return
    end

    local card = root:Add("DMBVoiceNotify")
    card:Setup(ply)
    voiceCards[ply] = card
    root:InvalidateLayout(true)
end

function GM:PlayerEndVoice(ply)
    local card = voiceCards[ply]
    if IsValid(card) then
        card:BeginFade()
    end
end

hook.Add("InitPostEntity", "DMB_CreateSteam2004VoiceCards", function()
    timer.Simple(0, createVoiceRoot)
end)

hook.Add("OnScreenSizeChanged", "DMB_PositionSteam2004VoiceCards", positionVoiceRoot)

hook.Add("OnReloaded", "DMB_RecreateSteam2004VoiceCards", function()
    destroyVoiceRoot()
    timer.Simple(0, createVoiceRoot)
end)

timer.Create("DMB_CleanSteam2004VoiceCards", 5, 0, function()
    for ply, card in pairs(voiceCards) do
        if not IsValid(ply) or not IsValid(card) then
            if IsValid(card) then
                card:Remove()
            end
            voiceCards[ply] = nil
        end
    end
end)
