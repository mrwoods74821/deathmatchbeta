DMB = DMB or {}

local SCOREBOARD_SKIN = "Steam 2004"
local scoreboard

surface.CreateFont("DMB.Scoreboard.Team", {
    font = "Tahoma",
    size = 18,
    weight = 900,
    antialias = true
})

surface.CreateFont("DMB.Scoreboard.Footer", {
    font = "Tahoma",
    size = 13,
    weight = 700,
    antialias = true
})

surface.CreateFont("DMB.Scoreboard.Row", {
    font = "Tahoma",
    size = 13,
    weight = 500,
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
    highlight = Color(196, 181, 80)
}

local function getPalette()
    local skin = derma.GetNamedSkin and derma.GetNamedSkin(SCOREBOARD_SKIN)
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
        highlight = exclusive.Progress2 or fallbackColors.highlight
    }
end

local function drawBevel(x, y, width, height, background, inverted)
    local palette = getPalette()
    local light = inverted and palette.dark or palette.light
    local dark = inverted and palette.light or palette.dark

    surface.SetDrawColor(background or palette.background)
    surface.DrawRect(x + 1, y + 1, width - 2, height - 2)

    surface.SetDrawColor(light)
    surface.DrawRect(x, y, width - 1, 1)
    surface.DrawRect(x, y + 1, 1, height - 2)

    surface.SetDrawColor(dark)
    surface.DrawRect(x + width - 1, y, 1, height - 1)
    surface.DrawRect(x, y + height - 1, width, 1)
end

local function getClassName(ply)
    local classID = ply:GetNWString("DMB_Class", "")
    local classData = DMB.ClassData and DMB.ClassData[classID]
    return classData and classData.name or "Unassigned"
end

local function getPlayerStatus(ply)
    return ply:Alive() and "ALIVE" or "DEAD"
end

local function getSortedTeamPlayers(teamID)
    local players = team.GetPlayers(teamID)

    table.sort(players, function(left, right)
        local leftKills = left:GetNWInt("DMB_RoundKills", 0)
        local rightKills = right:GetNWInt("DMB_RoundKills", 0)
        if leftKills ~= rightKills then
            return leftKills > rightKills
        end

        local leftDeaths = left:GetNWInt("DMB_RoundDeaths", 0)
        local rightDeaths = right:GetNWInt("DMB_RoundDeaths", 0)
        if leftDeaths ~= rightDeaths then
            return leftDeaths < rightDeaths
        end

        return string.lower(left:Nick()) < string.lower(right:Nick())
    end)

    return players
end

local function configureList(list)
    list:SetSkin(SCOREBOARD_SKIN)
    list:SetSortable(false)
    list:SetMultiSelect(false)
    list:SetDataHeight(24)
    list:SetHeaderHeight(22)

    list:AddColumn("PLAYER"):SetFixedWidth(146)
    list:AddColumn("CLASS"):SetFixedWidth(88)
    list:AddColumn("STATUS"):SetFixedWidth(74)
    list:AddColumn("K"):SetFixedWidth(28)
    list:AddColumn("D"):SetFixedWidth(28)
    list:AddColumn("PING"):SetFixedWidth(42)
end

local function styleListLine(line)
    if not IsValid(line) then return end

    for columnIndex, column in ipairs(line.Columns or {}) do
        if IsValid(column) then
            local index = columnIndex

            -- DListViewLabel's inherited paint path is drawn twice by the bundled
            -- Steam 2004 skin on some clients. Paint each cell exactly once here.
            column.Paint = function(self, width, height)
                local palette = getPalette()
                local selected = IsValid(line) and line:IsLineSelected()
                local color = selected and color_white or palette.text
                local numeric = index >= 4

                draw.SimpleText(
                    tostring(self.Value or ""),
                    "DMB.Scoreboard.Row",
                    numeric and width * 0.5 or 5,
                    height * 0.5,
                    color,
                    numeric and TEXT_ALIGN_CENTER or TEXT_ALIGN_LEFT,
                    TEXT_ALIGN_CENTER
                )

                return true
            end
        end
    end
end

local function populateTeamList(teamPanel)
    if not IsValid(teamPanel.List) then return end

    local players = getSortedTeamPlayers(teamPanel.TeamID)
    teamPanel.PlayerCount = #players
    teamPanel.List:Clear()

    for _, ply in ipairs(players) do
        local line = teamPanel.List:AddLine(
            ply:Nick(),
            getClassName(ply),
            getPlayerStatus(ply),
            ply:GetNWInt("DMB_RoundKills", 0),
            ply:GetNWInt("DMB_RoundDeaths", 0),
            ply:IsBot() and "BOT" or ply:Ping()
        )

        line.Player = ply
        line:SetSortValue(4, ply:GetNWInt("DMB_RoundKills", 0))
        line:SetSortValue(5, ply:GetNWInt("DMB_RoundDeaths", 0))
        line:SetSortValue(6, ply:IsBot() and 0 or ply:Ping())
        styleListLine(line)

        if ply == LocalPlayer() then
            line:SetSelected(true)
        end
    end
end

local function createTeamPanel(parent, teamID)
    local panel = vgui.Create("DPanel", parent)
    panel:SetSkin(SCOREBOARD_SKIN)
    panel.TeamID = teamID
    panel.PlayerCount = 0
    panel.TeamScore = 0
    panel.Paint = function(self, width, height)
        local palette = getPalette()
        drawBevel(0, 0, width, height, palette.background, false)

        local teamData = DMB.TeamData and DMB.TeamData[self.TeamID]
        local teamColor = teamData and teamData.color or team.GetColor(self.TeamID)
        surface.SetDrawColor(teamColor)
        surface.DrawRect(5, 5, 4, 31)

        draw.SimpleText(
            string.upper(teamData and teamData.name or team.GetName(self.TeamID)),
            "DMB.Scoreboard.Team",
            17,
            11,
            Color(255, 255, 255),
            TEXT_ALIGN_LEFT,
            TEXT_ALIGN_TOP
        )

        draw.SimpleText(
            string.format("SCORE %02d   |   %d PLAYERS", self.TeamScore, self.PlayerCount),
            "DMB.Scoreboard.Footer",
            width - 12,
            14,
            palette.muted,
            TEXT_ALIGN_RIGHT,
            TEXT_ALIGN_TOP
        )
    end

    local list = vgui.Create("DListView", panel)
    list:Dock(FILL)
    list:DockMargin(6, 41, 6, 6)
    configureList(list)
    panel.List = list

    return panel
end

local function formatTime(seconds)
    seconds = math.max(math.ceil(seconds or 0), 0)
    return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function updateFooter(frame)
    local phase = GetGlobalString("DMB_RoundPhase", "")
    local remaining = math.max(GetGlobalFloat("DMB_RoundEndsAt", 0) - CurTime(), 0)
    local phaseText = phase == "countdown" and "ROUND START"
        or phase == "results" and "ROUND RESULT"
        or "ROUND"

    frame.FooterText = string.format(
        "%s    %s %s    %d PLAYERS",
        string.upper(game.GetMap()),
        phaseText,
        formatTime(remaining),
        #player.GetAll()
    )
end

local function refreshScoreboard(frame)
    if not IsValid(frame) then return end

    frame.ResistancePanel.TeamScore = GetGlobalInt("DMB_ResistanceScore", 0)
    frame.CombinePanel.TeamScore = GetGlobalInt("DMB_CombineScore", 0)
    populateTeamList(frame.ResistancePanel)
    populateTeamList(frame.CombinePanel)
    updateFooter(frame)
end

local function getServerTitle()
    local name = GetHostName and GetHostName() or ""
    if not isstring(name) or name == "" then
        return "Garry's Mod"
    end

    return name
end

local function createScoreboard()
    if IsValid(scoreboard) then return scoreboard end

    local width = math.min(ScrW() - 48, 980)
    local height = math.min(ScrH() - 64, 650)
    local frame = vgui.Create("DFrame")
    frame:SetSkin(SCOREBOARD_SKIN)
    frame:SetSize(width, height)
    frame:Center()
    frame:SetTitle(getServerTitle())
    frame:SetDraggable(false)
    frame:SetSizable(false)
    frame:ShowCloseButton(false)
    frame:SetKeyboardInputEnabled(false)
    frame:SetMouseInputEnabled(false)
    frame:SetVisible(false)
    frame.FooterText = ""

    local content = vgui.Create("DPanel", frame)
    content:SetSkin(SCOREBOARD_SKIN)
    content:Dock(FILL)
    content:DockMargin(7, 5, 7, 7)
    content.Paint = function(_, panelWidth, panelHeight)
        local palette = getPalette()
        drawBevel(0, 0, panelWidth, panelHeight, palette.inside, true)
    end

    local footer = vgui.Create("DPanel", content)
    footer:Dock(BOTTOM)
    footer:SetTall(32)
    footer:DockMargin(6, 0, 6, 6)
    footer.Paint = function(_, footerWidth, footerHeight)
        local palette = getPalette()
        drawBevel(0, 0, footerWidth, footerHeight, palette.background, false)
        draw.SimpleText(
            frame.FooterText,
            "DMB.Scoreboard.Footer",
            footerWidth * 0.5,
            footerHeight * 0.5,
            palette.text,
            TEXT_ALIGN_CENTER,
            TEXT_ALIGN_CENTER
        )
    end

    local teams = vgui.Create("DPanel", content)
    teams:Dock(FILL)
    teams:DockMargin(6, 6, 6, 6)
    teams.Paint = nil

    frame.ResistancePanel = createTeamPanel(teams, TEAM_RESISTANCE)
    frame.CombinePanel = createTeamPanel(teams, TEAM_COMBINE)

    teams.PerformLayout = function(_, panelWidth, panelHeight)
        local gap = 8
        local teamWidth = math.floor((panelWidth - gap) * 0.5)
        frame.ResistancePanel:SetPos(0, 0)
        frame.ResistancePanel:SetSize(teamWidth, panelHeight)
        frame.CombinePanel:SetPos(teamWidth + gap, 0)
        frame.CombinePanel:SetSize(panelWidth - teamWidth - gap, panelHeight)
    end

    frame.Think = function(self)
        if not self:IsVisible() then return end
        if (self.NextRefresh or 0) > CurTime() then return end

        self.NextRefresh = CurTime() + 0.25
        refreshScoreboard(self)
    end

    scoreboard = frame
    g_Scoreboard = frame
    return frame
end

function GM:ScoreboardShow()
    if DMB.IsRoundResultVisible and DMB.IsRoundResultVisible() then
        self:ScoreboardHide()
        return false
    end

    local frame = createScoreboard()
    frame:SetTitle(getServerTitle())
    frame:SetSize(math.min(ScrW() - 48, 980), math.min(ScrH() - 64, 650))
    frame:Center()
    frame:SetVisible(true)
    frame:MoveToFront()
    frame.NextRefresh = 0
    refreshScoreboard(frame)
    return true
end

function GM:ScoreboardHide()
    if IsValid(scoreboard) then
        scoreboard:SetVisible(false)
    end
end

hook.Add("OnScreenSizeChanged", "DMB_ResizeScoreboard", function()
    if not IsValid(scoreboard) then return end

    scoreboard:SetSize(math.min(ScrW() - 48, 980), math.min(ScrH() - 64, 650))
    scoreboard:Center()
end)

hook.Add("OnReloaded", "DMB_RecreateScoreboard", function()
    if IsValid(scoreboard) then
        scoreboard:Remove()
    end

    scoreboard = nil
    g_Scoreboard = nil
end)
