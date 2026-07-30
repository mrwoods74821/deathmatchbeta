DMB = DMB or {}

local NET_STATE = "DMB_ModeVote_State"
local NET_CAST = "DMB_ModeVote_Cast"
local NET_RESULT = "DMB_ModeVote_Result"

local COLORS = {
    panel = Color(62, 70, 55),
    header = Color(71, 84, 64),
    button = Color(71, 84, 64),
    buttonHover = Color(81, 95, 73),
    buttonSelected = Color(88, 104, 79),
    buttonDisabled = Color(53, 60, 48),
    lightEdge = Color(112, 127, 101),
    darkEdge = Color(40, 46, 34),
    text = Color(216, 222, 211),
    textMuted = Color(160, 170, 149),
    selected = Color(202, 224, 178)
}

local MODE_COLORS = {
    tdm = Color(220, 224, 207),
    ctf = Color(243, 207, 25),
    domination = Color(105, 190, 255),
    koth = Color(210, 145, 255)
}

surface.CreateFont("DMBModeVoteTitle", {
    font = "Tahoma",
    size = 15,
    weight = 700,
    antialias = true
})

surface.CreateFont("DMBModeVoteName", {
    font = "Tahoma",
    size = 14,
    weight = 700,
    antialias = true
})

surface.CreateFont("DMBModeVoteDetail", {
    font = "Tahoma",
    size = 11,
    weight = 500,
    antialias = true
})

local voteState = {
    active = false,
    endsAt = 0,
    currentModeID = "tdm",
    selectedModeID = "",
    ownVote = "",
    counts = {}
}

local panels = setmetatable({}, { __mode = "k" })

local function drawBevel(x, y, width, height, raised)
    local topLeft = raised and COLORS.lightEdge or COLORS.darkEdge
    local bottomRight = raised and COLORS.darkEdge or COLORS.lightEdge

    surface.SetDrawColor(topLeft)
    surface.DrawRect(x, y, width, 1)
    surface.DrawRect(x, y, 1, height)

    surface.SetDrawColor(bottomRight)
    surface.DrawRect(x, y + height - 1, width, 1)
    surface.DrawRect(x + width - 1, y, 1, height)
end

local function modeDefinition(modeID)
    return DMB.GetModeDefinition and DMB.GetModeDefinition(modeID) or nil
end

local function modeName(modeID)
    local definition = modeDefinition(modeID)
    return definition and definition.name or string.upper(tostring(modeID or ""))
end

function DMB.GetModeVoteState()
    return voteState
end

function DMB.CastModeVote(modeID)
    modeID = string.lower(tostring(modeID or ""))
    if not voteState.active or CurTime() >= voteState.endsAt then return false end
    if not modeDefinition(modeID) then return false end

    net.Start(NET_CAST)
    net.WriteString(modeID)
    net.SendToServer()
    return true
end

local function refreshPanels()
    for panel in pairs(panels) do
        if IsValid(panel) and panel.RefreshVoteState then
            panel:RefreshVoteState()
        end
    end
end

net.Receive(NET_STATE, function()
    voteState.active = net.ReadBool()
    voteState.endsAt = net.ReadFloat()
    voteState.currentModeID = net.ReadString()
    voteState.selectedModeID = net.ReadString()
    voteState.ownVote = net.ReadString()
    voteState.counts = {}

    local count = net.ReadUInt(8)
    for _ = 1, count do
        voteState.counts[net.ReadString()] = net.ReadUInt(16)
    end

    refreshPanels()

    if DMB.SyncModeVoteWindow then
        DMB.SyncModeVoteWindow()
    end

    hook.Run("DMB_ModeVoteUpdatedClient", voteState)
end)

net.Receive(NET_RESULT, function()
    local selectedModeID = net.ReadString()
    local wasRandom = net.ReadBool()
    local brokeTie = net.ReadBool()
    local reason = "won the vote"

    if wasRandom then
        reason = "was selected at random because no votes were cast"
    elseif brokeTie then
        reason = "was selected at random from the tied modes"
    end

    chat.AddText(
        Color(202, 224, 178),
        "[DMB Mode Vote] ",
        color_white,
        modeName(selectedModeID) .. " " .. reason .. "."
    )
    surface.PlaySound("buttons/button14.wav")
end)

function DMB.CreateModeVotePanel(parent)
    local panel = vgui.Create("DPanel", parent)
    panel:SetSkin(DMB.Steam2004SkinName or "Steam 2004")
    panel.ModeButtons = {}
    panels[panel] = true

    panel.Paint = function(_, width, height)
        surface.SetDrawColor(COLORS.panel)
        surface.DrawRect(0, 0, width, height)
        surface.SetDrawColor(COLORS.header)
        surface.DrawRect(1, 1, width - 2, 28)
        drawBevel(0, 0, width, height, false)

        draw.SimpleText("VOTE FOR THE NEXT MODE", "DMBModeVoteTitle", 10, 7, COLORS.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local status
        if voteState.active then
            local remaining = math.max(math.ceil(voteState.endsAt - CurTime()), 0)
            status = string.format("%d second%s remaining", remaining, remaining == 1 and "" or "s")
        elseif voteState.selectedModeID ~= "" then
            status = "Selected: " .. modeName(voteState.selectedModeID)
        else
            status = "Waiting for the server"
        end

        draw.SimpleText(status, "DMBModeVoteDetail", width - 10, 8, COLORS.textMuted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
    end

    for _, modeID in ipairs(DMB.GetOrderedModeIDs and DMB.GetOrderedModeIDs() or { "tdm" }) do
        local definition = modeDefinition(modeID)
        local button = vgui.Create("DButton", panel)
        button:SetText("")
        button:SetSkin(DMB.Steam2004SkinName or "Steam 2004")
        button.ModeID = modeID
        button.DoClick = function()
            DMB.CastModeVote(modeID)
        end
        button.Paint = function(self, width, height)
            local enabled = voteState.active and CurTime() < voteState.endsAt
            local selected = voteState.ownVote == modeID
            local background = COLORS.button

            if not enabled then
                background = COLORS.buttonDisabled
            elseif selected then
                background = COLORS.buttonSelected
            elseif self:IsHovered() then
                background = COLORS.buttonHover
            end

            surface.SetDrawColor(background)
            surface.DrawRect(0, 0, width, height)
            drawBevel(0, 0, width, height, not self:IsDown())

            local accent = MODE_COLORS[modeID] or COLORS.text
            surface.SetDrawColor(accent)
            surface.DrawRect(2, 2, 4, height - 4)

            draw.SimpleText(definition and definition.name or modeID, "DMBModeVoteName", 12, 7, accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            draw.SimpleText(definition and definition.description or "", "DMBModeVoteDetail", 12, 27, COLORS.textMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

            local votes = voteState.counts[modeID] or 0
            draw.SimpleText(string.format("%d VOTE%s", votes, votes == 1 and "" or "S"), "DMBModeVoteName", width - 10, 7, COLORS.text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

            if selected then
                draw.SimpleText("YOUR VOTE", "DMBModeVoteDetail", width - 10, 29, COLORS.selected, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
            end
        end

        panel.ModeButtons[#panel.ModeButtons + 1] = button
    end

    function panel:RefreshVoteState()
        local enabled = voteState.active and CurTime() < voteState.endsAt
        for _, button in ipairs(self.ModeButtons) do
            button:SetEnabled(enabled)
        end
    end

    panel.PerformLayout = function(self, width, height)
        local gap = 6
        local margin = 8
        local top = 35
        local availableWidth = width - margin * 2 - gap
        local buttonWidth = math.floor(availableWidth * 0.5)
        local availableHeight = height - top - margin - gap
        local buttonHeight = math.floor(availableHeight * 0.5)

        for index, button in ipairs(self.ModeButtons) do
            local column = (index - 1) % 2
            local row = math.floor((index - 1) / 2)
            button:SetPos(margin + column * (buttonWidth + gap), top + row * (buttonHeight + gap))
            button:SetSize(column == 0 and buttonWidth or width - margin * 2 - gap - buttonWidth, buttonHeight)
        end
    end

    panel.Think = function(self)
        if self.NextVoteRefresh and self.NextVoteRefresh > CurTime() then return end
        self.NextVoteRefresh = CurTime() + 0.2
        self:RefreshVoteState()
    end

    panel:RefreshVoteState()
    return panel
end

local voteFrame

local function closeVoteFrame()
    if IsValid(voteFrame) then
        voteFrame:Remove()
    end

    voteFrame = nil
end

function DMB.IsModeVoteVisible()
    return IsValid(voteFrame) and voteFrame:IsVisible()
end

function DMB.SyncModeVoteWindow()
    local shouldShow = voteState.active and CurTime() < voteState.endsAt

    if not shouldShow then
        closeVoteFrame()
        return
    end

    if DMB.IsRoundResultVisible and DMB.IsRoundResultVisible() then
        return
    end

    if IsValid(voteFrame) then
        voteFrame:MoveToFront()
        return
    end

    if GAMEMODE and GAMEMODE.ScoreboardHide then
        GAMEMODE:ScoreboardHide()
    end

    local frame = vgui.Create("DFrame")
    voteFrame = frame

    frame:SetTitle("Next Mode Vote")
    frame:SetSkin(DMB.Steam2004SkinName or "Steam 2004")
    frame:SetIcon("skinexclusive/icon_steam.png")
    frame:SetDeleteOnClose(true)
    frame:SetDraggable(false)
    frame:ShowCloseButton(false)
    frame:SetSize(math.min(760, ScrW() - 30), math.min(286, ScrH() - 30))
    frame:Center()
    frame:SetZPos(32760)
    frame:MakePopup()
    frame:SetKeyboardInputEnabled(false)

    frame.Paint = function(_, width, height)
        surface.SetDrawColor(Color(71, 84, 64))
        surface.DrawRect(0, 0, width, height)
        surface.SetDrawColor(Color(76, 90, 69))
        surface.DrawRect(1, 1, width - 2, 23)
        drawBevel(0, 0, width, height, true)
    end

    local panel = DMB.CreateModeVotePanel(frame)
    local basePerformLayout = frame.PerformLayout

    frame.PerformLayout = function(self, width, height)
        basePerformLayout(self, width, height)
        width, height = self:GetSize()
        panel:SetPos(10, 30)
        panel:SetSize(width - 20, height - 40)
    end

    frame.Think = function()
        if not voteState.active or CurTime() >= voteState.endsAt then
            closeVoteFrame()
        end
    end

    frame.OnRemove = function()
        if voteFrame == frame then
            voteFrame = nil
        end
    end
end

hook.Add("DMB_RoundResultClosedClient", "DMB_OpenSeparateModeVote", function()
    if DMB.SyncModeVoteWindow then
        DMB.SyncModeVoteWindow()
    end
end)

hook.Add("DMB_RoundStartedClient", "DMB_CloseModeVoteOnRoundStart", closeVoteFrame)
