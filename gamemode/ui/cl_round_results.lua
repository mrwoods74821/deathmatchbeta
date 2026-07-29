local NET_ROUND_RESULT = "DMB_RoundResult"

local COLORS = {
    frame = Color(71, 84, 64),
    titleBar = Color(76, 90, 69),
    panel = Color(62, 70, 55),
    panelWinner = Color(68, 79, 61),
    panelHeader = Color(71, 84, 64),
    panelHeaderWinner = Color(76, 90, 69),
    lightEdge = Color(112, 127, 101),
    darkEdge = Color(40, 46, 34),
    text = Color(216, 222, 211),
    textMuted = Color(160, 170, 149),
    resistance = Color(243, 207, 25),
    combine = Color(232, 55, 55),
    neutral = Color(220, 224, 207)
}

surface.CreateFont("DMBResultsOutcome", {
    font = "Tahoma",
    size = 24,
    weight = 700,
    antialias = true
})

surface.CreateFont("DMBResultsTeam", {
    font = "Tahoma",
    size = 15,
    weight = 700,
    antialias = true
})

surface.CreateFont("DMBResultsScore", {
    font = "Tahoma",
    size = 34,
    weight = 700,
    antialias = true
})

surface.CreateFont("DMBResultsPlayer", {
    font = "Tahoma",
    size = 17,
    weight = 700,
    antialias = true
})

surface.CreateFont("DMBResultsLabel", {
    font = "Tahoma",
    size = 12,
    weight = 700,
    antialias = true
})

surface.CreateFont("DMBResultsValue", {
    font = "Tahoma",
    size = 16,
    weight = 700,
    antialias = true
})

local resultFrame

function DMB.IsRoundResultVisible()
    return IsValid(resultFrame) and resultFrame:IsVisible()
end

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

local function drawPanel(x, y, width, height, color)
    surface.SetDrawColor(color)
    surface.DrawRect(x, y, width, height)
    drawBevel(x, y, width, height, false)
end

local function closeResult()
    local hadResult = IsValid(resultFrame)
    if hadResult then
        resultFrame:Remove()
    end
    resultFrame = nil

    if hadResult then
        hook.Run("DMB_RoundResultClosedClient")
    end
end

local function teamName(teamID)
    if teamID == TEAM_RESISTANCE then return "RESISTANCE" end
    if teamID == TEAM_COMBINE then return "COMBINE" end
    return "DRAW"
end

local function createSummaryPanel(parent, result)
    local panel = vgui.Create("DPanel", parent)
    panel.Paint = function(_, width, height)
        drawPanel(0, 0, width, height, COLORS.panel)

        local outcomeColor = COLORS.neutral
        local outcome = "ROUND DRAW"
        if result.winner == TEAM_RESISTANCE then
            outcomeColor = COLORS.resistance
            outcome = "RESISTANCE VICTORY"
        elseif result.winner == TEAM_COMBINE then
            outcomeColor = COLORS.combine
            outcome = "COMBINE VICTORY"
        end

        draw.SimpleText(outcome, "DMBResultsOutcome", width * 0.5, height * 0.5, outcomeColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    return panel
end

local function createTeamPanel(parent, data)
    local panel = vgui.Create("DPanel", parent)
    panel.Paint = function(_, width, height)
        local isWinner = data.winner == data.teamID
        local panelColor = isWinner and COLORS.panelWinner or COLORS.panel
        local headerColor = isWinner and COLORS.panelHeaderWinner or COLORS.panelHeader
        local accent = data.teamID == TEAM_RESISTANCE and COLORS.resistance or COLORS.combine

        drawPanel(0, 0, width, height, panelColor)

        surface.SetDrawColor(headerColor)
        surface.DrawRect(1, 1, width - 2, 27)
        surface.SetDrawColor(accent)
        surface.DrawRect(1, 1, 4, height - 2)
        surface.DrawRect(5, 27, width - 6, 1)

        draw.SimpleText(teamName(data.teamID), "DMBResultsTeam", 13, 7, accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        draw.SimpleText("SCORE", "DMBResultsLabel", 14, 41, COLORS.textMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(tostring(data.score or 0), "DMBResultsScore", width - 13, 31, COLORS.text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

        surface.SetDrawColor(COLORS.darkEdge)
        surface.DrawRect(13, 76, width - 26, 1)
        surface.SetDrawColor(COLORS.lightEdge)
        surface.DrawRect(13, 77, width - 26, 1)

        draw.SimpleText("TOP PLAYER", "DMBResultsLabel", 14, 87, COLORS.textMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(data.player.name or "NO PLAYER", "DMBResultsPlayer", 14, 104, COLORS.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local stats = {
            { label = "KILLS", value = data.player.kills or 0 },
            { label = "DEATHS", value = data.player.deaths or 0 },
            { label = "NPC KILLS", value = data.player.npcKills or 0 }
        }
        local statWidth = (width - 28) / #stats
        local statTop = height - 47

        for index, stat in ipairs(stats) do
            local centerX = 14 + statWidth * (index - 0.5)
            draw.SimpleText(stat.label, "DMBResultsLabel", centerX, statTop, COLORS.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
            draw.SimpleText(tostring(stat.value), "DMBResultsValue", centerX, statTop + 16, COLORS.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

            if index < #stats then
                local dividerX = 14 + statWidth * index
                surface.SetDrawColor(COLORS.darkEdge)
                surface.DrawRect(dividerX, statTop + 1, 1, 30)
            end
        end
    end
    return panel
end

local function showResult(result)
    closeResult()

    if GAMEMODE and GAMEMODE.ScoreboardHide then
        GAMEMODE:ScoreboardHide()
    end

    local frame = vgui.Create("DFrame")
    resultFrame = frame

    frame:SetTitle("Round Result")
    frame:SetSkin(DMB.Steam2004SkinName or "Steam 2004")
    frame:SetIcon("skinexclusive/icon_steam.png")
    frame:SetDeleteOnClose(true)
    frame:SetDraggable(false)
    frame:ShowCloseButton(false)
    frame:SetSize(math.min(760, ScrW() - 30), math.min(286, ScrH() - 30))
    frame:Center()
    frame:SetZPos(32760)
    frame:SetMouseInputEnabled(false)
    frame:SetKeyboardInputEnabled(false)

    local serverEndsAt = tonumber(result.endsAt) or 0
    if serverEndsAt <= CurTime() then
        serverEndsAt = CurTime() + 15
    end
    frame.ResultEndsAt = serverEndsAt

    frame.Paint = function(_, width, height)
        surface.SetDrawColor(COLORS.frame)
        surface.DrawRect(0, 0, width, height)
        surface.SetDrawColor(COLORS.titleBar)
        surface.DrawRect(1, 1, width - 2, 23)
        drawBevel(0, 0, width, height, true)
    end

    local summary = createSummaryPanel(frame, result)
    local resistance = createTeamPanel(frame, {
        winner = result.winner,
        teamID = TEAM_RESISTANCE,
        score = result.resistanceScore,
        player = result.resistance
    })
    local combine = createTeamPanel(frame, {
        winner = result.winner,
        teamID = TEAM_COMBINE,
        score = result.combineScore,
        player = result.combine
    })

    local basePerformLayout = frame.PerformLayout
    frame.PerformLayout = function(self, width, height)
        basePerformLayout(self, width, height)
        width, height = self:GetSize()

        local margin = 12
        local titleHeight = 24
        local summaryHeight = 48
        local gap = 8

        summary:SetPos(margin, titleHeight + 7)
        summary:SetSize(width - margin * 2, summaryHeight)

        local cardsY = titleHeight + 7 + summaryHeight + gap
        local cardsHeight = height - cardsY - margin
        local cardsWidth = math.floor((width - margin * 2 - gap) * 0.5)

        resistance:SetPos(margin, cardsY)
        resistance:SetSize(cardsWidth, cardsHeight)

        combine:SetPos(margin + cardsWidth + gap, cardsY)
        combine:SetSize(width - margin * 2 - gap - cardsWidth, cardsHeight)
    end

    frame.Think = function(self)
        if CurTime() >= self.ResultEndsAt then
            closeResult()
        end
    end

    frame.OnRemove = function()
        if resultFrame == frame then
            resultFrame = nil
        end
    end
end

net.Receive(NET_ROUND_RESULT, function()
    local result = {
        winner = net.ReadUInt(3),
        resistanceScore = net.ReadUInt(16),
        combineScore = net.ReadUInt(16),
        reason = net.ReadString(),
        endsAt = net.ReadFloat()
    }

    result.resistance = {
        name = net.ReadString(),
        kills = net.ReadUInt(16),
        deaths = net.ReadUInt(16),
        npcKills = net.ReadUInt(16)
    }
    result.combine = {
        name = net.ReadString(),
        kills = net.ReadUInt(16),
        deaths = net.ReadUInt(16),
        npcKills = net.ReadUInt(16)
    }

    showResult(result)
    hook.Run("DMB_RoundResultClient", result)
end)

hook.Add("DMB_RoundStartedClient", "DMB_CloseRoundResult", closeResult)
