DMB = DMB or {}

local RING_MATERIAL = CreateMaterial("DMB_ControlPointCaptureRing", "UnlitGeneric", {
    ["$basetexture"] = "vgui/white",
    ["$vertexcolor"] = "1",
    ["$vertexalpha"] = "1",
    ["$translucent"] = "1"
})
local RING_SEGMENTS = 72
local RING_HEIGHT = 3
local cachedControlPoints = {}
local nextRefreshAt = 0
local unitCircle = {}

if IsValid(DMB.ControlPointCapturePanel) then
    DMB.ControlPointCapturePanel:Remove()
end

local capturePanel = nil
local captureProgress
local captureTarget
local displayedFraction = 0

local HUD_COLORS = {
    panel = Color(62, 70, 55, 242),
    header = Color(71, 84, 64, 250),
    lightEdge = Color(112, 127, 101),
    darkEdge = Color(40, 46, 34),
    text = Color(216, 222, 211),
    muted = Color(160, 170, 149)
}

surface.CreateFont("DMBControlPointTitle", {
    font = "Tahoma",
    size = 14,
    weight = 700,
    italic = true,
    antialias = true
})

surface.CreateFont("DMBControlPointStatus", {
    font = "Tahoma",
    size = 12,
    weight = 600,
    antialias = true
})

surface.CreateFont("DMBControlPointCounts", {
    font = "Tahoma",
    size = 11,
    weight = 500,
    antialias = true
})

for index = 0, RING_SEGMENTS do
    local angle = math.rad((index / RING_SEGMENTS) * 360)
    unitCircle[index + 1] = Vector(math.cos(angle), math.sin(angle), 0)
end

local function refreshControlPoints()
    cachedControlPoints = {}

    for _, entity in ipairs(ents.GetAll()) do
        if IsValid(entity)
            and entity:GetNWString("DMB_ObjectiveKind", "") == "domination_point" then
            cachedControlPoints[#cachedControlPoints + 1] = entity
        end
    end

    nextRefreshAt = CurTime() + 0.5
end

local function ringFade(entity)
    local ply = LocalPlayer()
    if not IsValid(ply) then return 0 end

    local nearDistance = math.max(DMB.ControlPointRingFadeNear or 450, 0)
    local farDistance = math.max(DMB.ControlPointRingFadeFar or 1400, nearDistance + 1)
    local distance = ply:EyePos():Distance(entity:GetPos())

    if distance <= nearDistance then return 1 end
    if distance >= farDistance then return 0 end

    local fraction = math.Clamp((distance - nearDistance) / (farDistance - nearDistance), 0, 1)
    local smooth = fraction * fraction * (3 - 2 * fraction)
    return 1 - smooth
end

local function ownerColor(entity, alphaScale)
    local ownerKey = entity:GetNWString("DMB_ControlPointOwner", "neutral")
    local baseColor = DMB.GetControlPointOwnerColor and DMB.GetControlPointOwnerColor(ownerKey)
        or Color(145, 150, 145)

    return Color(baseColor.r, baseColor.g, baseColor.b, math.floor(235 * alphaScale))
end

local function drawCaptureRing(entity)
    local fade = ringFade(entity)
    if fade <= 0 then return end

    local radius = math.max(entity:GetNWFloat("DMB_CaptureRadius", DMB.ControlPointCaptureRadius or 192), 1)
    local center = entity:GetPos() + Vector(0, 0, RING_HEIGHT)
    local color = ownerColor(entity, fade)
    local shadow = Color(15, 18, 15, math.floor(190 * fade))

    cam.IgnoreZ(true)

    for index = 1, RING_SEGMENTS do
        local startPosition = center + unitCircle[index] * radius
        local endPosition = center + unitCircle[index + 1] * radius

        render.DrawBeam(startPosition, endPosition, 10, 0, 1, shadow)
        render.DrawBeam(startPosition, endPosition, 5, 0, 1, color)
    end

    cam.IgnoreZ(false)
end

local function drawBevel(x, y, width, height, raised)
    local topLeft = raised and HUD_COLORS.lightEdge or HUD_COLORS.darkEdge
    local bottomRight = raised and HUD_COLORS.darkEdge or HUD_COLORS.lightEdge

    surface.SetDrawColor(topLeft)
    surface.DrawRect(x, y, width, 1)
    surface.DrawRect(x, y, 1, height)

    surface.SetDrawColor(bottomRight)
    surface.DrawRect(x, y + height - 1, width, 1)
    surface.DrawRect(x + width - 1, y, 1, height)
end

local function localTeamKey(ply)
    if not IsValid(ply) then return nil end
    if ply:Team() == TEAM_RESISTANCE then return "resistance" end
    if ply:Team() == TEAM_COMBINE then return "combine" end
    return nil
end

local function teamName(teamKey)
    if teamKey == "resistance" then return "Resistance" end
    if teamKey == "combine" then return "Combine" end
    return "Neutral"
end

local function actionSubject(teamKey, playerTeamKey)
    if teamKey == playerTeamKey then
        return "Your team is"
    end

    return "Enemies are"
end

local function statusText(entity, playerTeamKey)
    local status = entity:GetNWString("DMB_CaptureStatus", "idle")
    local ownerKey = entity:GetNWString("DMB_ControlPointOwner", "neutral")
    local captureTeam = entity:GetNWString("DMB_CaptureTeam", ownerKey)
    local actorTeam = entity:GetNWString("DMB_CaptureActor", "neutral")

    if status == "contested" then
        return "Capture paused: enemy presence"
    end

    if status == "neutralizing" then
        return actionSubject(actorTeam, playerTeamKey) .. " neutralizing the point"
    end

    if status == "reversing" then
        return actionSubject(actorTeam, playerTeamKey) .. " reversing capture progress"
    end

    if status == "capturing" then
        return actionSubject(captureTeam, playerTeamKey) .. " capturing the point"
    end

    if status == "reinforcing" then
        return actionSubject(captureTeam, playerTeamKey) .. " restoring control"
    end

    if status == "secured" then
        if ownerKey == playerTeamKey then
            return "Your team controls this point"
        end

        return teamName(ownerKey) .. " controls this point"
    end

    if ownerKey == "neutral" then
        return "Neutral point: remain inside to capture"
    end

    if ownerKey == playerTeamKey then
        return "Your team controls this point"
    end

    return teamName(ownerKey) .. " controls this point"
end

local function findLocalControlPoint()
    if GetGlobalString("DMB_RoundPhase", "") ~= "active" then return nil end

    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return nil end

    local playerPosition = ply:GetPos()
    local maximumHeight = math.max(DMB.ControlPointCaptureHeight or 128, 1)
    local closest
    local closestDistanceSquared

    for _, entity in ipairs(cachedControlPoints) do
        if IsValid(entity) then
            local delta = playerPosition - entity:GetPos()
            local radius = math.max(entity:GetNWFloat("DMB_CaptureRadius", DMB.ControlPointCaptureRadius or 192), 1)
            local distanceSquared = delta.x * delta.x + delta.y * delta.y

            if math.abs(delta.z) <= maximumHeight
                and distanceSquared <= radius * radius
                and (not closestDistanceSquared or distanceSquared < closestDistanceSquared) then
                closest = entity
                closestDistanceSquared = distanceSquared
            end
        end
    end

    return closest
end

local function layoutCapturePanel()
    if not IsValid(capturePanel) then return end

    local width = math.min(470, ScrW() - 40)
    local height = 88
    capturePanel:SetSize(width, height)
    capturePanel:SetPos(math.floor((ScrW() - width) * 0.5), math.max(20, ScrH() - 190))

    if IsValid(captureProgress) then
        captureProgress:SetPos(12, 29)
        captureProgress:SetSize(width - 24, 25)
    end
end

local function createCapturePanel()
    if IsValid(capturePanel) then
        capturePanel:Remove()
    end

    local panel = vgui.Create("DPanel")
    capturePanel = panel
    DMB.ControlPointCapturePanel = panel

    panel:SetSkin(DMB.Steam2004SkinName or "Steam 2004")
    panel:SetVisible(false)
    panel:SetMouseInputEnabled(false)
    panel:SetKeyboardInputEnabled(false)
    panel:SetZPos(32740)
    panel.TitleText = "CONTROL POINT"
    panel.StatusText = ""
    panel.CountsText = ""

    panel.OnRemove = function()
        if DMB.ControlPointCapturePanel == panel then
            DMB.ControlPointCapturePanel = nil
        end
    end

    panel.Paint = function(self, width, height)
        surface.SetDrawColor(HUD_COLORS.panel)
        surface.DrawRect(0, 0, width, height)
        surface.SetDrawColor(HUD_COLORS.header)
        surface.DrawRect(1, 1, width - 2, 23)
        drawBevel(0, 0, width, height, true)

        draw.SimpleText(self.TitleText or "CONTROL POINT", "DMBControlPointTitle", 10, 5, HUD_COLORS.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(self.CountsText or "", "DMBControlPointCounts", width - 10, 6, HUD_COLORS.muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
        draw.SimpleText(self.StatusText or "", "DMBControlPointStatus", 12, 63, HUD_COLORS.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    local progress = vgui.Create("DProgress", panel)
    captureProgress = progress
    progress:SetSkin(DMB.Steam2004SkinName or "Steam 2004")
    progress:SetFraction(0)
    progress:SetMouseInputEnabled(false)
    progress:SetKeyboardInputEnabled(false)

    layoutCapturePanel()
end

local function updateCapturePanel()
    if not IsValid(capturePanel) or not IsValid(captureProgress) then
        createCapturePanel()
    end

    if not IsValid(capturePanel) or not IsValid(captureProgress) then return end

    if nextRefreshAt <= CurTime() then
        refreshControlPoints()
    end

    local target = findLocalControlPoint()
    if not IsValid(target) then
        captureTarget = nil
        capturePanel:SetVisible(false)
        return
    end

    local targetFraction = math.Clamp(target:GetNWFloat("DMB_CaptureProgress", 0), 0, 1)

    if captureTarget ~= target then
        captureTarget = target
        displayedFraction = targetFraction
    else
        displayedFraction = Lerp(math.Clamp(FrameTime() * 12, 0, 1), displayedFraction, targetFraction)
    end

    local ply = LocalPlayer()
    local resistance = target:GetNWInt("DMB_ResistanceInside", 0)
    local combine = target:GetNWInt("DMB_CombineInside", 0)
    local objectiveMode = target:GetNWString("DMB_ObjectiveMode", GetGlobalString("DMB_CurrentMode", "domination"))

    capturePanel.TitleText = objectiveMode == "koth" and "THE HILL" or "CONTROL POINT"
    capturePanel.StatusText = statusText(target, localTeamKey(ply))
    capturePanel.CountsText = string.format("Resistance %d    Combine %d", resistance, combine)
    captureProgress:SetFraction(displayedFraction)
    capturePanel:SetVisible(true)
end

hook.Add("PostDrawTranslucentRenderables", "DMB_DrawControlPointCaptureAreas", function(_, skybox)
    if skybox then return end

    if nextRefreshAt <= CurTime() then
        refreshControlPoints()
    end

    if #cachedControlPoints == 0 then return end

    render.SetMaterial(RING_MATERIAL)

    for index = #cachedControlPoints, 1, -1 do
        local entity = cachedControlPoints[index]

        if IsValid(entity) then
            drawCaptureRing(entity)
        else
            table.remove(cachedControlPoints, index)
        end
    end

    render.SetBlend(1)
    render.SetColorModulation(1, 1, 1)
end)

hook.Add("Think", "DMB_UpdateControlPointCapturePanel", updateCapturePanel)

hook.Add("NetworkEntityCreated", "DMB_RefreshControlPointsWhenNetworked", function(entity)
    timer.Simple(0, function()
        if IsValid(entity)
            and entity:GetNWString("DMB_ObjectiveKind", "") == "domination_point" then
            nextRefreshAt = 0
        end
    end)
end)

hook.Add("EntityRemoved", "DMB_RefreshControlPointsWhenRemoved", function(entity)
    if entity == captureTarget then
        captureTarget = nil
    end

    nextRefreshAt = 0
end)

hook.Add("InitPostEntity", "DMB_RefreshControlPointCaptureAreas", function()
    cachedControlPoints = {}
    nextRefreshAt = 0

    timer.Simple(0, createCapturePanel)
end)

hook.Add("OnScreenSizeChanged", "DMB_LayoutControlPointCapturePanel", function()
    layoutCapturePanel()
end)

hook.Add("OnReloaded", "DMB_ReloadControlPointCaptureAreas", function()
    cachedControlPoints = {}
    nextRefreshAt = 0
    captureTarget = nil
    displayedFraction = 0

    if IsValid(capturePanel) then
        capturePanel:Remove()
    end

    capturePanel = nil
    captureProgress = nil
    DMB.ControlPointCapturePanel = nil
    timer.Simple(0, createCapturePanel)
end)
