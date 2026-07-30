DMB = DMB or {}
DMB.ModeObjectiveDisplay = DMB.ModeObjectiveDisplay or {}

local state = DMB.ModeObjectiveDisplay
state.entities = state.entities or {}
state.selectedKOTHPointID = tonumber(state.selectedKOTHPointID) or nil

local function clearDisplays()
    for _, entity in ipairs(state.entities or {}) do
        if IsValid(entity) then
            entity:Remove()
        end
    end

    state.entities = {}
    SetGlobalInt("DMB_ObjectiveDisplayCount", 0)
end

local function currentModeID()
    if DMB.GetCurrentModeID then
        return DMB.GetCurrentModeID()
    end

    return DMB.NormalizeModeID and DMB.NormalizeModeID(GetGlobalString("DMB_CurrentMode", "tdm")) or "tdm"
end

local function findPointByID(points, pointID)
    for _, point in ipairs(points or {}) do
        if point.id == pointID then
            return point
        end
    end
end

local function chooseKOTHPoint(points, chooseNew)
    if #points == 0 then
        state.selectedKOTHPointID = nil
        return nil
    end

    if not chooseNew then
        local existing = findPointByID(points, state.selectedKOTHPointID)
        if existing then return existing end
    end

    local selected = points[math.random(#points)]
    state.selectedKOTHPointID = selected and selected.id or nil
    return selected
end

local function createDisplay(point, modeID)
    if not point or not isvector(point.position) then return nil end

    local model = tostring(point.model or "")
    if model == "" or not util.IsValidModel(model) then
        print(string.format(
            "[Deathmatch Beta] Objective point #%s has an invalid display model: %s",
            tostring(point.id or "?"),
            model
        ))
        return nil
    end

    local definition = DMB.GetObjectivePointDefinition and DMB.GetObjectivePointDefinition(point.kind) or nil
    local isControlPoint = point.kind == "domination_point"
    local entity = ents.Create("prop_dynamic_override")
    if not IsValid(entity) then return nil end

    entity.DMBModeObjectiveDisplay = true
    entity.DMBObjectivePointID = point.id
    entity.DMBObjectiveMode = modeID
    entity.DMBObjectiveKind = point.kind
    entity:SetName(string.format("dmb_%s_objective_display_%d", modeID, point.id))
    entity:SetModel(model)
    entity:SetPos(point.position)
    entity:SetAngles(Angle(0, point.yaw or 0, 0))
    entity:SetKeyValue("solid", isControlPoint and "6" or "0")
    entity:SetKeyValue("DisableBoneFollowers", "1")

    entity:Spawn()
    entity:Activate()

    entity:SetNWBool("DMB_ModeObjectiveDisplay", true)
    entity:SetNWString("DMB_ObjectiveMode", modeID)
    entity:SetNWString("DMB_ObjectiveKind", point.kind or "")
    entity:SetNWInt("DMB_ObjectivePointID", point.id)

    if isControlPoint then
        entity:SetNWString("DMB_ControlPointOwner", "neutral")
        entity:SetNWString("DMB_CaptureTeam", "neutral")
        entity:SetNWString("DMB_CaptureActor", "neutral")
        entity:SetNWString("DMB_CaptureStatus", "idle")
        entity:SetNWFloat("DMB_CaptureProgress", 0)
        entity:SetNWInt("DMB_ResistanceInside", 0)
        entity:SetNWInt("DMB_CombineInside", 0)
        entity:SetNWFloat("DMB_CaptureRadius", DMB.ControlPointCaptureRadius or 192)
    elseif definition and definition.teamKey then
        entity:SetNWString("DMB_ObjectiveTeam", definition.teamKey)
    end

    if definition and definition.material then
        entity:SetMaterial(definition.material)
    end

    if definition and definition.color then
        entity:SetColor(definition.color)
    end

    if isControlPoint then
        entity:PhysicsInit(SOLID_VPHYSICS)
        entity:SetMoveType(MOVETYPE_NONE)
        entity:SetSolid(SOLID_VPHYSICS)
        entity:SetCollisionGroup(COLLISION_GROUP_NONE)

        local physics = entity:GetPhysicsObject()
        if IsValid(physics) then
            physics:EnableMotion(false)
            physics:Sleep()
        end
    else
        entity:SetMoveType(MOVETYPE_NONE)
        entity:SetSolid(SOLID_NONE)
        entity:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE)
    end

    return entity
end

function DMB.ClearModeObjectiveDisplays()
    clearDisplays()
    state.selectedKOTHPointID = nil
    SetGlobalInt("DMB_KOTHPointID", 0)
end

function DMB.RebuildModeObjectiveDisplays(chooseNewKOTHPoint)
    clearDisplays()

    local modeID = currentModeID()
    local points = {}

    if modeID == "ctf" and DMB.GetAuthoredObjectivePoints then
        points = DMB.GetAuthoredObjectivePoints("ctf")
        state.selectedKOTHPointID = nil
    elseif modeID == "domination" and DMB.GetAuthoredObjectivePoints then
        points = DMB.GetAuthoredObjectivePoints("domination")
        state.selectedKOTHPointID = nil
    elseif modeID == "koth" and DMB.GetKOTHSpawnCandidates then
        local selected = chooseKOTHPoint(DMB.GetKOTHSpawnCandidates(), chooseNewKOTHPoint == true)
        if selected then points[1] = selected end
    else
        state.selectedKOTHPointID = nil
    end

    for _, point in ipairs(points) do
        local entity = createDisplay(point, modeID)
        if IsValid(entity) then
            state.entities[#state.entities + 1] = entity
        end
    end

    SetGlobalInt("DMB_KOTHPointID", modeID == "koth" and (state.selectedKOTHPointID or 0) or 0)
    SetGlobalInt("DMB_ObjectiveDisplayCount", #state.entities)
    hook.Run("DMB_ObjectiveDisplaysRebuilt", modeID, #state.entities, state.selectedKOTHPointID)

    return #state.entities
end

function DMB.GetModeObjectiveDisplayEntities()
    local valid = {}

    for _, entity in ipairs(state.entities or {}) do
        if IsValid(entity) then
            valid[#valid + 1] = entity
        end
    end

    return valid
end

function DMB.SetControlPointOwner(pointID, ownerValue)
    pointID = tonumber(pointID)
    if not pointID then return false end

    local ownerKey = DMB.NormalizeControlPointOwner and DMB.NormalizeControlPointOwner(ownerValue) or "neutral"
    local updated = false

    for _, entity in ipairs(state.entities or {}) do
        if IsValid(entity)
            and entity.DMBObjectiveKind == "domination_point"
            and entity.DMBObjectivePointID == pointID then
            entity:SetNWString("DMB_ControlPointOwner", ownerKey)
            entity:SetNWString("DMB_CaptureTeam", ownerKey)
            entity:SetNWString("DMB_CaptureActor", "neutral")
            entity:SetNWString("DMB_CaptureStatus", ownerKey == "neutral" and "idle" or "secured")
            entity:SetNWFloat("DMB_CaptureProgress", ownerKey == "neutral" and 0 or 1)
            updated = true
        end
    end

    if updated then
        hook.Run("DMB_ControlPointOwnerChanged", pointID, ownerKey)
    end

    return updated
end

function DMB.GetControlPointOwner(pointID)
    pointID = tonumber(pointID)
    if not pointID then return "neutral" end

    for _, entity in ipairs(state.entities or {}) do
        if IsValid(entity)
            and entity.DMBObjectiveKind == "domination_point"
            and entity.DMBObjectivePointID == pointID then
            return entity:GetNWString("DMB_ControlPointOwner", "neutral")
        end
    end

    return "neutral"
end

function DMB.GetSelectedKOTHPointID()
    return state.selectedKOTHPointID
end

hook.Add("DMB_ModeChanged", "DMB_RebuildObjectiveDisplaysForMode", function()
    timer.Simple(0, function()
        DMB.RebuildModeObjectiveDisplays(false)
    end)
end)

hook.Add("DMB_ModeVoteFinished", "DMB_SelectObjectiveDisplaysAfterVote", function(modeID)
    DMB.RebuildModeObjectiveDisplays(modeID == "koth")
end)

hook.Add("DMB_AuthoredPointsRebuilt", "DMB_RefreshObjectiveDisplaysAfterEdit", function()
    DMB.RebuildModeObjectiveDisplays(false)
end)

hook.Add("PostCleanupMap", "DMB_RestoreModeObjectiveDisplays", function()
    timer.Simple(0.5, function()
        DMB.RebuildModeObjectiveDisplays(false)
    end)
end)

hook.Add("OnReloaded", "DMB_ReloadModeObjectiveDisplays", function()
    clearDisplays()

    timer.Simple(0.5, function()
        DMB.RebuildModeObjectiveDisplays(false)
    end)
end)

hook.Add("ShutDown", "DMB_ClearModeObjectiveDisplays", clearDisplays)
