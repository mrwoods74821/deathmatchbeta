DMB = DMB or {}
DMB.ChatBox = DMB.ChatBox or {}

local CHAT_SKIN = "Steam 2004"
local MAX_HISTORY = 200
local PREVIEW_MESSAGES = 6
local PREVIEW_HOLD_TIME = 6
local PREVIEW_FADE_TIME = 2

local state = DMB.ChatBox
state.entries = state.entries or {}
state.sentHistory = state.sentHistory or {}
state.sentHistoryIndex = state.sentHistoryIndex or 0
state.originalAddText = state.originalAddText or chat.AddText
state.teamChat = false
state.open = false

surface.CreateFont("DMB.Chat.Text", {
    font = "Tahoma",
    size = 15,
    weight = 600,
    antialias = true
})

surface.CreateFont("DMB.Chat.Input", {
    font = "Tahoma",
    size = 15,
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
    highlight = Color(196, 181, 80),
    selection = Color(149, 136, 49)
}

local function getPalette()
    local skin = derma.GetNamedSkin and derma.GetNamedSkin(CHAT_SKIN)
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
        highlight = colors.Label and colors.Label.Highlight or fallbackColors.highlight,
        selection = exclusive.Selection or fallbackColors.selection
    }
end

local function getTeamColor(ply)
    if not IsValid(ply) or not ply:IsPlayer() then
        return getPalette().highlight
    end

    local teamData = DMB.TeamData and DMB.TeamData[ply:Team()]
    local color = teamData and teamData.color or team.GetColor(ply:Team())
    return IsColor(color) and color or color_white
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

local function appendSegments(richText, segments)
    if not IsValid(richText) then return end

    for _, segment in ipairs(segments) do
        local color = segment.color or color_white
        richText:InsertColorChange(color.r, color.g, color.b, color.a or 255)
        richText:AppendText(tostring(segment.text or ""))
    end

    richText:AppendText("\n")
end

local function rebuildHistory()
    if not IsValid(state.history) then return end

    state.history:SetText("")
    for _, entry in ipairs(state.entries) do
        appendSegments(state.history, entry.segments)
    end
    state.history:GotoTextEnd()
end

local function rebuildPreview()
    if not IsValid(state.previewText) then return end

    state.previewText:SetText("")
    local first = math.max(#state.entries - PREVIEW_MESSAGES + 1, 1)
    for index = first, #state.entries do
        appendSegments(state.previewText, state.entries[index].segments)
    end
    state.previewText:GotoTextEnd()
end

local function addEntry(segments)
    state.entries[#state.entries + 1] = {
        segments = segments,
        createdAt = RealTime()
    }

    while #state.entries > MAX_HISTORY do
        table.remove(state.entries, 1)
    end

    state.lastMessageAt = RealTime()
    rebuildHistory()
    rebuildPreview()
end

local function genericSegments(...)
    local segments = {}
    local currentColor = getPalette().text

    for index = 1, select("#", ...) do
        local value = select(index, ...)

        if IsColor(value) then
            currentColor = value
        elseif IsValid(value) and value:IsPlayer() then
            segments[#segments + 1] = {
                color = getTeamColor(value),
                text = value:Nick()
            }
        elseif value ~= nil then
            segments[#segments + 1] = {
                color = currentColor,
                text = tostring(value)
            }
        end
    end

    return segments
end

chat.AddText = function(...)
    addEntry(genericSegments(...))
end

local function filteredChatText(ply, text)
    local filterContext = TEXT_FILTER_GAME_CONTENT
    if bit.band(GetConVarNumber("cl_chatfilters"), 64) ~= 0 then
        filterContext = TEXT_FILTER_CHAT
    end

    return util.FilterText(text, filterContext, IsValid(ply) and ply or nil)
end

local function addPlayerMessage(ply, text, teamOnly, dead)
    local palette = getPalette()
    local segments = {}

    if dead then
        segments[#segments + 1] = {
            color = Color(255, 90, 90),
            text = "[DEAD] "
        }
    end

    if teamOnly then
        segments[#segments + 1] = {
            color = Color(90, 220, 110),
            text = "[TEAM] "
        }
    end

    if IsValid(ply) then
        segments[#segments + 1] = {
            color = getTeamColor(ply),
            text = ply:Nick()
        }
    else
        segments[#segments + 1] = {
            color = palette.highlight,
            text = language.GetPhrase("chat.console")
        }
    end

    segments[#segments + 1] = {
        color = palette.text,
        text = ": " .. filteredChatText(ply, text)
    }

    addEntry(segments)
end

local function closeChat()
    if not state.open then return end

    state.open = false

    if IsValid(state.frame) then
        state.frame:SetVisible(false)
    end

    if IsValid(state.input) then
        state.input:SetText("")
        state.input:KillFocus()
    end

    gui.EnableScreenClicker(false)
end

local function submitChat()
    if not IsValid(state.input) then return end

    local text = string.Trim(state.input:GetText() or "")
    if text ~= "" then
        state.sentHistory[#state.sentHistory + 1] = text
        while #state.sentHistory > 50 do
            table.remove(state.sentHistory, 1)
        end
        state.sentHistoryIndex = #state.sentHistory + 1

        RunConsoleCommand(state.teamChat and "say_team" or "say", text)
    end

    if chat.Close then
        chat.Close()
    else
        closeChat()
    end
end

local function navigateSentHistory(direction)
    if not IsValid(state.input) or #state.sentHistory == 0 then return end

    state.sentHistoryIndex = math.Clamp(
        (state.sentHistoryIndex or (#state.sentHistory + 1)) + direction,
        1,
        #state.sentHistory + 1
    )

    if state.sentHistoryIndex > #state.sentHistory then
        state.input:SetText("")
    else
        state.input:SetText(state.sentHistory[state.sentHistoryIndex] or "")
    end

    state.input:SetCaretPos(#state.input:GetText())
end

local function positionPreview()
    if not IsValid(state.preview) then return end

    local width = math.min(540, ScrW() - 48)
    local height = 132
    state.preview:SetSize(width, height)
    state.preview:SetPos(24, math.max(ScrH() - height - 170, 24))
end

local function createPreview()
    if IsValid(state.preview) then return state.preview end

    local panel = vgui.Create("DPanel")
    panel:SetSkin(CHAT_SKIN)
    panel:ParentToHUD()
    panel:SetPaintBackground(false)
    panel:SetMouseInputEnabled(false)
    panel:SetKeyboardInputEnabled(false)
    panel:SetVisible(false)
    panel.Paint = nil

    local richText = vgui.Create("RichText", panel)
    richText:Dock(FILL)
    richText:SetFontInternal("DMB.Chat.Text")
    richText:SetVerticalScrollbarEnabled(false)
    richText:SetMouseInputEnabled(false)

    state.preview = panel
    state.previewText = richText
    positionPreview()
    rebuildPreview()
    return panel
end

local function createChatbox()
    if IsValid(state.frame) then return state.frame end

    local frame = vgui.Create("DFrame")
    frame:SetSkin(CHAT_SKIN)
    frame:SetSize(math.min(580, ScrW() - 48), math.min(340, ScrH() - 72))
    frame:SetPos(24, math.max(ScrH() - frame:GetTall() - 48, 24))
    frame:SetTitle("CHAT")
    frame:SetDraggable(true)
    frame:SetSizable(false)
    frame:ShowCloseButton(false)
    frame:SetDeleteOnClose(false)
    frame:SetVisible(false)
    frame.OnClose = closeChat

    local content = vgui.Create("DPanel", frame)
    content:SetSkin(CHAT_SKIN)
    content:Dock(FILL)
    content:DockMargin(6, 4, 6, 6)
    content.Paint = function(_, width, height)
        drawBevel(0, 0, width, height, getPalette().inside, true)
    end

    local input = vgui.Create("DTextEntry", content)
    input:SetSkin(CHAT_SKIN)
    input:Dock(BOTTOM)
    input:SetTall(28)
    input:DockMargin(6, 4, 6, 6)
    input:SetFont("DMB.Chat.Input")
    input:SetTextColor(getPalette().text)
    input:SetCursorColor(getPalette().highlight)
    input:SetHighlightColor(getPalette().selection)
    input:SetUpdateOnType(true)
    input.OnEnter = submitChat
    input.OnValueChange = function(_, value)
        hook.Run("ChatTextChanged", value)
    end
    input.OnKeyCodeTyped = function(self, keyCode)
        if keyCode == KEY_ENTER or keyCode == KEY_PAD_ENTER then
            submitChat()
            return
        end

        if keyCode == KEY_ESCAPE then
            if chat.Close then chat.Close() else closeChat() end
            return
        end

        if keyCode == KEY_TAB then
            local completed = hook.Run("OnChatTab", self:GetText()) or self:GetText()
            self:SetText(completed)
            self:SetCaretPos(#completed)
            return
        end

        if keyCode == KEY_UP then
            navigateSentHistory(-1)
            return
        end

        if keyCode == KEY_DOWN then
            navigateSentHistory(1)
        end
    end

    local historyBackground = vgui.Create("DPanel", content)
    historyBackground:SetSkin(CHAT_SKIN)
    historyBackground:Dock(FILL)
    historyBackground:DockMargin(6, 6, 6, 0)
    historyBackground.Paint = function(_, width, height)
        drawBevel(0, 0, width, height, getPalette().inside, true)
    end

    local history = vgui.Create("RichText", historyBackground)
    history:Dock(FILL)
    history:DockMargin(7, 6, 7, 6)
    history:SetFontInternal("DMB.Chat.Text")

    state.frame = frame
    state.content = content
    state.input = input
    state.history = history

    rebuildHistory()
    return frame
end

local function openChat(teamOnly)
    local frame = createChatbox()
    createPreview()

    state.teamChat = teamOnly == true
    state.open = true
    state.sentHistoryIndex = #state.sentHistory + 1

    frame:SetTitle(state.teamChat and "TEAM CHAT" or "CHAT")
    frame:SetVisible(true)
    frame:MakePopup()
    frame:MoveToFront()

    state.input:SetText("")
    state.input:RequestFocus()
    state.history:GotoTextEnd()
end

function GM:StartChat(teamOnly)
    openChat(teamOnly)
    return true
end

function GM:FinishChat()
    closeChat()
end

function GM:ChatTextChanged(text)
    if not state.open or not IsValid(state.input) then return end
    if state.input:GetText() == text then return end

    state.input:SetText(text or "")
    state.input:SetCaretPos(#state.input:GetText())
end

function GM:OnPlayerChat(ply, text, teamOnly, dead)
    addPlayerMessage(ply, text, teamOnly, dead)
    return true
end

function GM:ChatText(_, playerName, text, filter)
    local palette = getPalette()
    local segments = {}

    if filter == "chat" and playerName and playerName ~= "" then
        segments[#segments + 1] = {
            color = palette.highlight,
            text = playerName
        }
        segments[#segments + 1] = {
            color = palette.text,
            text = ": " .. tostring(text or "")
        }
    else
        segments[#segments + 1] = {
            color = palette.muted,
            text = tostring(text or "")
        }
    end

    addEntry(segments)
    return true
end

hook.Add("Think", "DMB_Steam2004ChatPreview", function()
    local preview = createPreview()

    if state.open or not state.lastMessageAt then
        preview:SetVisible(false)
        return
    end

    local age = RealTime() - state.lastMessageAt
    if age >= PREVIEW_HOLD_TIME + PREVIEW_FADE_TIME then
        preview:SetVisible(false)
        return
    end

    local alpha = 255
    if age > PREVIEW_HOLD_TIME then
        alpha = math.floor(255 * (1 - (age - PREVIEW_HOLD_TIME) / PREVIEW_FADE_TIME))
    end

    preview:SetVisible(true)
    preview:SetAlpha(alpha)
end)

hook.Add("OnScreenSizeChanged", "DMB_PositionSteam2004Chatbox", function()
    if IsValid(state.frame) then
        state.frame:SetSize(math.min(580, ScrW() - 48), math.min(340, ScrH() - 72))
        state.frame:SetPos(24, math.max(ScrH() - state.frame:GetTall() - 48, 24))
    end

    positionPreview()
end)

hook.Add("InitPostEntity", "DMB_CreateSteam2004Chatbox", function()
    timer.Simple(0, function()
        createChatbox()
        createPreview()
    end)
end)

hook.Add("OnReloaded", "DMB_RecreateSteam2004Chatbox", function()
    if IsValid(state.frame) then state.frame:Remove() end
    if IsValid(state.preview) then state.preview:Remove() end

    state.frame = nil
    state.content = nil
    state.input = nil
    state.history = nil
    state.preview = nil
    state.previewText = nil
    state.open = false

    timer.Simple(0, function()
        createChatbox()
        createPreview()
    end)
end)
