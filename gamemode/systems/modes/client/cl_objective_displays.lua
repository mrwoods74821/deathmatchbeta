DMB = DMB or {}

local RING_MATERIAL = Material("sprites/physbeam")
local RING_SEGMENTS = 72
local RING_HEIGHT = 3
local cachedControlPoints = {}
local nextRefreshAt = 0
local unitCircle = {}

for index = 0, RING_SEGMENTS do
    local angle = math.rad((index / RING_SEGMENTS) * 360)
    unitCircle[index + 1] = Vector(math.cos(angle), math.sin(angle), 0)
end

local function refreshControlPoints()
    cachedControlPoints = {}

    for _, entity in ipairs(ents.FindByClass("prop_dynamic_override")) do
        if IsValid(entity)
            and entity:GetNWBool("DMB_ModeObjectiveDisplay", false)
            and entity:GetNWString("DMB_ObjectiveKind", "") == "domination_point" then
            cachedControlPoints[#cachedControlPoints + 1] = entity
        end
    end

    nextRefreshAt = CurTime() + 0.5
end

local function ownerColor(entity)
    local ownerKey = entity:GetNWString("DMB_ControlPointOwner", "neutral")
    local baseColor = DMB.GetControlPointOwnerColor and DMB.GetControlPointOwnerColor(ownerKey)
        or Color(145, 150, 145)

    return Color(baseColor.r, baseColor.g, baseColor.b, 235)
end

local function drawCaptureRing(entity)
    local radius = math.max(entity:GetNWFloat("DMB_CaptureRadius", DMB.ControlPointCaptureRadius or 192), 1)
    local center = entity:GetPos() + Vector(0, 0, RING_HEIGHT)
    local color = ownerColor(entity)
    local shadow = Color(15, 18, 15, 190)

    for index = 1, RING_SEGMENTS do
        local startPosition = center + unitCircle[index] * radius
        local endPosition = center + unitCircle[index + 1] * radius

        render.DrawBeam(startPosition, endPosition, 8, 0, 1, shadow)
        render.DrawBeam(startPosition, endPosition, 4, 0, 1, color)
    end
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

hook.Add("InitPostEntity", "DMB_RefreshControlPointCaptureAreas", function()
    nextRefreshAt = 0
end)

hook.Add("OnReloaded", "DMB_ReloadControlPointCaptureAreas", function()
    cachedControlPoints = {}
    nextRefreshAt = 0
end)
