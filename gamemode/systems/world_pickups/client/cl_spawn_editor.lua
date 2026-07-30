local NET_REQUEST = "DMB_SpawnEditor_Request"
local NET_SYNC = "DMB_SpawnEditor_Sync"
local NET_ADD = "DMB_SpawnEditor_Add"
local NET_REMOVE = "DMB_SpawnEditor_Remove"
local NET_UPDATE = "DMB_SpawnEditor_Update"
local NET_NOTIFY = "DMB_SpawnEditor_Notify"
local NET_ACTIVE = "DMB_SpawnEditor_Active"

DMB = DMB or {}
DMB.SpawnEditor = DMB.SpawnEditor or {}

local editor = {
    active = false,
    points = {},
    invalidPoints = {},
    mapSpawns = {},
    weapons = {
        { class = "random", label = "Rotating / automatic coverage" }
    },
    kindIndex = 1,
    weaponIndex = 1,
    nextAction = 0,
    map = game.GetMap(),
    dataFile = "",
    weaponCount = 15,
    weaponRespawnDelay = 120,
    resourceRespawnDelay = 180,
    zombieRespawnDelay = 60
}

function DMB.SpawnEditor.IsActive()
    return editor.active == true
end

local kinds = {
    { id = "weapon", label = "Weapon + matching ammo", color = Color(70, 210, 255) },
    { id = "health", label = "Health kit", color = Color(80, 255, 110) },
    { id = "armor", label = "Armor battery", color = Color(90, 150, 255) },
    { id = "zombie", label = "Regular zombie spawn", color = Color(255, 125, 70) },
    { id = "player_spawn", label = "Custom player spawn", color = Color(190, 105, 255) }
}

for _, definition in ipairs(DMB.GetOrderedTeamSpawnPointKinds and DMB.GetOrderedTeamSpawnPointKinds() or {}) do
    kinds[#kinds + 1] = {
        id = definition.id,
        label = definition.label,
        color = definition.color or color_white,
        mode = definition.mode,
        teamKey = definition.teamKey
    }
end

for _, definition in ipairs(DMB.GetOrderedObjectivePointKinds and DMB.GetOrderedObjectivePointKinds() or {}) do
    kinds[#kinds + 1] = {
        id = definition.id,
        label = definition.label,
        color = definition.color or color_white,
        model = definition.model,
        mode = definition.mode,
        maxCount = definition.maxCount
    }
end

local mapSpawnColor = Color(255, 105, 170)
local objectiveRenderModels = DMB.SpawnEditor.ObjectiveRenderModels or {}
DMB.SpawnEditor.ObjectiveRenderModels = objectiveRenderModels

local function clearObjectiveRenderModels()
    for _, model in pairs(objectiveRenderModels) do
        if IsValid(model) then model:Remove() end
    end

    objectiveRenderModels = {}
    DMB.SpawnEditor.ObjectiveRenderModels = objectiveRenderModels
end

clearObjectiveRenderModels()

local function tableToVector(value)
    if isvector(value) then return value end
    if not istable(value) then return vector_origin end

    return Vector(
        tonumber(value.x or value[1]) or 0,
        tonumber(value.y or value[2]) or 0,
        tonumber(value.z or value[3]) or 0
    )
end

local function currentKind()
    return kinds[editor.kindIndex] or kinds[1]
end

local function currentWeapon()
    return editor.weapons[editor.weaponIndex] or editor.weapons[1]
end

local function isPlayerSpawnKind(kindID)
    return kindID == "player_spawn"
        or (DMB.IsTeamSpawnPointKind and DMB.IsTeamSpawnPointKind(kindID))
end

local function getWeaponLabel(className)
    for _, entry in ipairs(editor.weapons) do
        if entry.class == className then
            return entry.label
        end
    end
    return className or "Rotating"
end

local function requestSync()
    net.Start(NET_REQUEST)
    net.SendToServer()
end

local function sendActiveState()
    net.Start(NET_ACTIVE)
    net.WriteBool(editor.active == true)
    net.SendToServer()
end

local function editorMessage(message, isError)
    local accent = isError and Color(255, 90, 90) or Color(80, 220, 255)
    chat.AddText(accent, "[DMB Spawn Editor] ", color_white, tostring(message or ""))
end

local function toggleEditor(forceState)
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local nextState = forceState
    if nextState == nil then
        nextState = not editor.active
    end

    if nextState and not ply:IsAdmin() then
        editorMessage("Administrator access is required.", true)
        return
    end

    editor.active = nextState
    sendActiveState()

    if editor.active then
        requestSync()
        editorMessage("Editor enabled. Authored points are stored per map.")
    else
        clearObjectiveRenderModels()
        editorMessage("Editor disabled.")
    end
end

concommand.Add("dmb_spawn_editor", function()
    toggleEditor()
end)

concommand.Add("dmb_spawn_editor_refresh", function()
    requestSync()
end)

hook.Add("InitPostEntity", "DMB_SpawnEditorResetActiveState", function()
    editor.active = false
    sendActiveState()
end)

hook.Add("OnReloaded", "DMB_SpawnEditorResetActiveStateAfterReload", function()
    editor.active = false
    clearObjectiveRenderModels()
    sendActiveState()
end)

hook.Add("PlayerButtonDown", "DMB_SpawnEditorToggleKey", function(ply, button)
    if ply ~= LocalPlayer() or button ~= KEY_F6 then return end
    toggleEditor()
end)

net.Receive(NET_SYNC, function()
    clearObjectiveRenderModels()

    local length = net.ReadUInt(32)
    local compressed = length > 0 and net.ReadData(length) or ""
    local json = compressed ~= "" and util.Decompress(compressed) or "{}"
    local payload = util.JSONToTable(json or "{}")
    if not istable(payload) then return end

    editor.map = payload.map or game.GetMap()
    editor.dataFile = payload.dataFile or ""
    editor.weaponCount = tonumber(payload.weaponCount) or 15
    editor.weaponRespawnDelay = tonumber(payload.weaponRespawnDelay) or 120
    editor.resourceRespawnDelay = tonumber(payload.resourceRespawnDelay) or 180
    editor.zombieRespawnDelay = tonumber(payload.zombieRespawnDelay) or 60
    editor.weapons = istable(payload.weapons) and payload.weapons or editor.weapons
    editor.points = {}
    editor.invalidPoints = istable(payload.invalidPoints) and payload.invalidPoints or {}
    editor.mapSpawns = {}

    for _, raw in ipairs(payload.mapSpawns or {}) do
        editor.mapSpawns[#editor.mapSpawns + 1] = {
            class = raw.class or "info_player_start",
            pos = tableToVector(raw.pos),
            yaw = tonumber(raw.yaw) or 0
        }
    end

    for _, raw in ipairs(payload.points or {}) do
        editor.points[#editor.points + 1] = {
            id = tonumber(raw.id) or 0,
            kind = raw.kind or "weapon",
            weapon = raw.weapon or "random",
            pos = tableToVector(raw.pos),
            yaw = tonumber(raw.yaw) or 0
        }
    end

    table.sort(editor.points, function(left, right)
        return left.id < right.id
    end)

    editor.weaponIndex = math.Clamp(editor.weaponIndex, 1, math.max(#editor.weapons, 1))
end)

hook.Add("ShutDown", "DMB_SpawnEditorClearObjectiveModels", clearObjectiveRenderModels)

net.Receive(NET_NOTIFY, function()
    local isError = net.ReadBool()
    local message = net.ReadString()
    editorMessage(message, isError)
end)

local function placementTrace()
    local ply = LocalPlayer()
    if not IsValid(ply) then return nil end

    return util.TraceLine({
        start = ply:EyePos(),
        endpos = ply:EyePos() + ply:EyeAngles():Forward() * 8192,
        mask = MASK_PLAYERSOLID,
        filter = ply
    })
end

local function localPlacementValid(trace)
    if not trace or not trace.Hit or trace.HitSky then return false end
    if trace.HitNormal.z < 0.9 then return false end

    local position = trace.HitPos + Vector(0, 0, 3)
    local waterMask = bit.bor(CONTENTS_WATER, CONTENTS_SLIME)

    for _, height in ipairs({ 0, 20, 44, 68 }) do
        if bit.band(util.PointContents(position + Vector(0, 0, height)), waterMask) ~= 0 then
            return false
        end
    end

    local standingSpawn = isPlayerSpawnKind(currentKind().id) or currentKind().id == "zombie"
    local clearance = util.TraceHull({
        start = position,
        endpos = position,
        mins = standingSpawn and Vector(-16, -16, 0) or Vector(-40, -40, 0),
        maxs = standingSpawn and Vector(16, 16, 72) or Vector(40, 40, 68),
        mask = MASK_PLAYERSOLID
    })

    return not clearance.StartSolid and not clearance.AllSolid and not clearance.Hit
end

local function nearestPoint(trace, maximumDistance)
    if not trace or not trace.Hit then return nil end

    local nearest
    local bestDistance = (maximumDistance or 110) ^ 2

    for _, point in ipairs(editor.points) do
        local distance = point.pos:DistToSqr(trace.HitPos)
        if distance <= bestDistance then
            bestDistance = distance
            nearest = point
        end
    end

    return nearest
end

local function actionReady()
    if not editor.active then return false end
    if editor.nextAction > CurTime() then return false end
    editor.nextAction = CurTime() + 0.12
    return true
end

local function countPointsOfKind(kindID, ignoredPointID)
    local count = 0

    for _, point in ipairs(editor.points) do
        if point.kind == kindID and point.id ~= ignoredPointID then
            count = count + 1
        end
    end

    return count
end

local function kindLimitAvailable(kind, ignoredPointID)
    local maximum = tonumber(kind and kind.maxCount)
    if not maximum then return true end

    if countPointsOfKind(kind.id, ignoredPointID) < maximum then
        return true
    end

    editorMessage(string.format("%s allows a maximum of %d point(s) on this map.", kind.label, maximum), true)
    return false
end

local function addPoint()
    if not actionReady() then return end

    local kind = currentKind()
    local weapon = currentWeapon()
    if not kindLimitAvailable(kind) then return end

    net.Start(NET_ADD)
    net.WriteString(kind.id)
    net.WriteString(kind.id == "weapon" and weapon.class or "random")
    net.WriteFloat(LocalPlayer():EyeAngles().y)
    net.SendToServer()
end

local function removePoint()
    if not actionReady() then return end

    local point = nearestPoint(placementTrace(), 120)
    if not point then
        editorMessage("Aim near an authored point before removing it.", true)
        return
    end

    net.Start(NET_REMOVE)
    net.WriteUInt(point.id, 32)
    net.SendToServer()
end

local function updatePoint()
    if not actionReady() then return end

    local point = nearestPoint(placementTrace(), 120)
    if not point then
        editorMessage("Aim near an authored point before updating it.", true)
        return
    end

    local kind = currentKind()
    local weapon = currentWeapon()
    if not kindLimitAvailable(kind, point.id) then return end

    net.Start(NET_UPDATE)
    net.WriteUInt(point.id, 32)
    net.WriteString(kind.id)
    net.WriteString(kind.id == "weapon" and weapon.class or "random")
    net.WriteFloat(LocalPlayer():EyeAngles().y)
    net.SendToServer()
end

local function cycleKind(direction)
    editor.kindIndex = editor.kindIndex + direction
    if editor.kindIndex > #kinds then editor.kindIndex = 1 end
    if editor.kindIndex < 1 then editor.kindIndex = #kinds end
end

local function cycleWeapon(direction)
    if currentKind().id ~= "weapon" then return end

    editor.weaponIndex = editor.weaponIndex + direction
    if editor.weaponIndex > #editor.weapons then editor.weaponIndex = 1 end
    if editor.weaponIndex < 1 then editor.weaponIndex = #editor.weapons end
end

hook.Add("PlayerBindPress", "DMB_SpawnEditorControls", function(_, bind, pressed)
    if not editor.active or not pressed then return end

    bind = string.lower(bind)

    if string.find(bind, "+attack2", 1, true) then
        removePoint()
        return true
    end

    if string.find(bind, "+attack", 1, true) then
        addPoint()
        return true
    end

    if string.find(bind, "+reload", 1, true) then
        cycleKind(1)
        return true
    end

    if string.find(bind, "+use", 1, true) then
        updatePoint()
        return true
    end

    if string.find(bind, "invnext", 1, true) then
        cycleWeapon(1)
        return true
    end

    if string.find(bind, "invprev", 1, true) then
        cycleWeapon(-1)
        return true
    end
end)

local function markerColor(kind)
    for _, definition in ipairs(kinds) do
        if definition.id == kind then
            return definition.color
        end
    end
    return color_white
end

local function invalidReason(point)
    return editor.invalidPoints[tostring(point.id)]
        or editor.invalidPoints[tonumber(point.id)]
end

local function pointLabel(point)
    local label
    local objective = DMB.GetObjectivePointDefinition and DMB.GetObjectivePointDefinition(point.kind) or nil
    local teamSpawn = DMB.GetTeamSpawnPointDefinition and DMB.GetTeamSpawnPointDefinition(point.kind) or nil

    if objective then
        label = string.format("#%d  %s\n%s", point.id, string.upper(objective.label), objective.model)
    elseif teamSpawn then
        label = string.format("#%d  %s", point.id, string.upper(teamSpawn.label))
    elseif point.kind == "weapon" then
        label = string.format("#%d  WEAPON + AMMO\n%s", point.id, getWeaponLabel(point.weapon))
    elseif point.kind == "zombie" then
        label = string.format("#%d  REGULAR ZOMBIE\n%d SECOND RESPAWN", point.id, editor.zombieRespawnDelay)
    elseif point.kind == "player_spawn" then
        label = string.format("#%d  CUSTOM PLAYER SPAWN", point.id)
    else
        label = string.format("#%d  %s", point.id, string.upper(point.kind))
    end

    local reason = invalidReason(point)
    if reason then
        label = label .. "\nINVALID: " .. tostring(reason)
    end
    return label
end

local function drawWorldLabel(position, text, color)
    local eyeAngles = EyeAngles()
    local angles = Angle(0, eyeAngles.y - 90, 90)

    cam.Start3D2D(position, angles, 0.075)
        local lines = string.Explode("\n", text)
        local width = 0

        surface.SetFont("DermaDefaultBold")
        for _, line in ipairs(lines) do
            local lineWidth = surface.GetTextSize(line)
            width = math.max(width, lineWidth)
        end

        local height = #lines * 20 + 10
        draw.RoundedBox(5, -width * 0.5 - 8, -5, width + 16, height, Color(0, 0, 0, 190))

        for index, line in ipairs(lines) do
            draw.SimpleText(line, "DermaDefaultBold", 0, (index - 1) * 20, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        end
    cam.End3D2D()
end

local function drawPlayerHull(position, yaw, color)
    local angles = Angle(0, yaw or 0, 0)
    render.DrawWireframeBox(
        position,
        angles,
        Vector(-16, -16, 0),
        Vector(16, 16, 72),
        color,
        true
    )
    render.DrawLine(position + Vector(0, 0, 36), position + angles:Forward() * 34 + Vector(0, 0, 36), color, true)
end

local function drawObjectiveModel(cacheKey, position, yaw, definition, color, alpha)
    if not definition or not definition.model then return false, 50 end

    local model = objectiveRenderModels[cacheKey]
    if IsValid(model) and model:GetModel() ~= definition.model then
        model:Remove()
        model = nil
    end

    if not IsValid(model) then
        model = ClientsideModel(definition.model, RENDERGROUP_TRANSLUCENT)
        if not IsValid(model) then return false, 50 end

        model:SetNoDraw(true)
        objectiveRenderModels[cacheKey] = model
    end

    local angles = Angle(0, yaw or 0, 0)
    model:SetPos(position)
    model:SetAngles(angles)
    model:SetMaterial(definition.material or "")

    render.SetColorModulation(color.r / 255, color.g / 255, color.b / 255)
    render.SetBlend(alpha or 0.7)
    model:DrawModel()
    render.SetBlend(1)
    render.SetColorModulation(1, 1, 1)

    local mins, maxs = model:GetRenderBounds()
    render.DrawWireframeBox(position, angles, mins, maxs, color, true)
    return true, math.max((maxs and maxs.z or 42) + 10, 50)
end

local function drawMapSpawnMarker(spawn)
    drawPlayerHull(spawn.pos, spawn.yaw, mapSpawnColor)
    drawWorldLabel(
        spawn.pos + Vector(0, 0, 78),
        "MAP SPAWN\n" .. tostring(spawn.class),
        mapSpawnColor
    )
end

local function drawPointMarker(point, highlighted)
    local color = markerColor(point.kind)
    if invalidReason(point) then
        color = Color(255, 65, 65)
    elseif highlighted then
        color = Color(255, 255, 255)
    end

    local angles = Angle(0, point.yaw or 0, 0)
    local position = point.pos
    local objective = DMB.GetObjectivePointDefinition and DMB.GetObjectivePointDefinition(point.kind) or nil
    local labelHeight = 38

    if objective then
        local _, modelHeight = drawObjectiveModel("point_" .. point.id, position, point.yaw, objective, color, highlighted and 0.9 or 0.65)
        labelHeight = modelHeight
    elseif point.kind == "weapon" then
        local right = angles:Right()
        render.DrawWireframeBox(position - right * 18 + Vector(0, 0, 12), angles, Vector(-12, -8, -8), Vector(12, 8, 8), color, true)
        render.DrawWireframeBox(position + right * 18 + Vector(0, 0, 10), angles, Vector(-9, -9, -7), Vector(9, 9, 7), Color(255, 210, 70), true)
        render.DrawLine(position - right * 18 + Vector(0, 0, 2), position + right * 18 + Vector(0, 0, 2), color, true)
    elseif isPlayerSpawnKind(point.kind) or point.kind == "zombie" then
        drawPlayerHull(position, point.yaw, color)
        labelHeight = 78
    else
        render.DrawWireframeBox(position + Vector(0, 0, 10), angles, Vector(-10, -10, -8), Vector(10, 10, 8), color, true)
    end

    render.DrawLine(position, position + Vector(0, 0, 32), color, true)
    drawWorldLabel(position + Vector(0, 0, labelHeight), pointLabel(point), color)
end

hook.Add("PostDrawTranslucentRenderables", "DMB_SpawnEditorWorldMarkers", function(_, skybox)
    if skybox or not editor.active then return end

    local trace = placementTrace()
    local highlighted = nearestPoint(trace, 120)

    for _, spawn in ipairs(editor.mapSpawns) do
        drawMapSpawnMarker(spawn)
    end

    for _, point in ipairs(editor.points) do
        drawPointMarker(point, highlighted == point)
    end

    if not trace or not trace.Hit or trace.HitSky then return end

    local kind = currentKind()
    local limitReached = kind.maxCount and countPointsOfKind(kind.id) >= kind.maxCount
    local valid = localPlacementValid(trace) and not limitReached
    local preview = {
        id = 0,
        kind = kind.id,
        weapon = currentWeapon().class,
        pos = trace.HitPos + Vector(0, 0, 3),
        yaw = LocalPlayer():EyeAngles().y
    }

    local previewColor = valid and Color(80, 255, 120) or Color(255, 70, 70)
    local angles = Angle(0, preview.yaw, 0)
    local objective = DMB.GetObjectivePointDefinition and DMB.GetObjectivePointDefinition(preview.kind) or nil
    local previewHeight = 40

    if objective then
        local _, modelHeight = drawObjectiveModel("preview", preview.pos, preview.yaw, objective, previewColor, 0.55)
        previewHeight = modelHeight
    elseif preview.kind == "weapon" then
        local right = angles:Right()
        render.DrawWireframeBox(preview.pos - right * 18 + Vector(0, 0, 12), angles, Vector(-12, -8, -8), Vector(12, 8, 8), previewColor, true)
        render.DrawWireframeBox(preview.pos + right * 18 + Vector(0, 0, 10), angles, Vector(-9, -9, -7), Vector(9, 9, 7), previewColor, true)
    elseif isPlayerSpawnKind(preview.kind) or preview.kind == "zombie" then
        drawPlayerHull(preview.pos, preview.yaw, previewColor)
        previewHeight = 82
    else
        render.DrawWireframeBox(preview.pos + Vector(0, 0, 10), angles, Vector(-10, -10, -8), Vector(10, 10, 8), previewColor, true)
    end

    local previewLabel = "PLACEMENT PREVIEW"
    if limitReached then
        previewLabel = "POINT LIMIT REACHED"
    elseif not valid then
        previewLabel = "INVALID SURFACE"
    end

    drawWorldLabel(preview.pos + Vector(0, 0, previewHeight), previewLabel, previewColor)
end)

local function coverageSummary()
    local exact = {}
    local objectiveCounts = {}
    local rotating = 0
    local weaponPoints = 0
    local customPlayerSpawns = 0
    local resistancePlayerSpawns = 0
    local combinePlayerSpawns = 0
    local zombiePoints = 0

    for _, point in ipairs(editor.points) do
        if DMB.IsObjectivePointKind and DMB.IsObjectivePointKind(point.kind) then
            objectiveCounts[point.kind] = (objectiveCounts[point.kind] or 0) + 1
        elseif point.kind == "ctf_resistance_spawn" then
            resistancePlayerSpawns = resistancePlayerSpawns + 1
        elseif point.kind == "ctf_combine_spawn" then
            combinePlayerSpawns = combinePlayerSpawns + 1
        elseif point.kind == "player_spawn" then
            customPlayerSpawns = customPlayerSpawns + 1
        elseif point.kind == "zombie" then
            zombiePoints = zombiePoints + 1
        elseif point.kind == "weapon" then
            weaponPoints = weaponPoints + 1

            if point.weapon == "random" then
                rotating = rotating + 1
            else
                exact[point.weapon] = true
            end
        end
    end

    local exactCount = table.Count(exact)
    local coverage = math.min(editor.weaponCount, exactCount + rotating)
    return weaponPoints, coverage, rotating, customPlayerSpawns, resistancePlayerSpawns, combinePlayerSpawns, zombiePoints, objectiveCounts
end

hook.Add("HUDPaint", "DMB_SpawnEditorHUD", function()
    if not editor.active then return end

    local kind = currentKind()
    local weapon = currentWeapon()
    local weaponPoints, coverage, rotating, customPlayerSpawns, resistancePlayerSpawns, combinePlayerSpawns, zombiePoints, objectiveCounts = coverageSummary()
    local invalidCount = table.Count(editor.invalidPoints or {})
    local width = 500
    local x = 24
    local y = 90
    local lineHeight = 22

    draw.RoundedBox(8, x, y, width, 390, Color(7, 10, 14, 225))
    draw.SimpleText("DEATHMATCH BETA — VISUAL SPAWN EDITOR", "DermaLarge", x + 16, y + 12, Color(90, 220, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText("Map: " .. tostring(editor.map), "DermaDefaultBold", x + 16, y + 48, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText("Mode: " .. kind.label, "DermaDefaultBold", x + 16, y + 48 + lineHeight, kind.color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

    local selectionText = "No weapon selection for this point type"
    if kind.id == "weapon" then
        selectionText = weapon.label
    elseif kind.id == "zombie" then
        selectionText = "Regular npc_zombie; maximum one active per point"
    elseif kind.id == "player_spawn" then
        selectionText = "Custom spawns override every native map spawn"
    elseif DMB.IsTeamSpawnPointKind and DMB.IsTeamSpawnPointKind(kind.id) then
        selectionText = "Reserved for Capture the Flag team spawning"
    elseif DMB.IsObjectivePointKind and DMB.IsObjectivePointKind(kind.id) then
        selectionText = tostring(kind.model)
        if kind.maxCount then
            selectionText = selectionText .. string.format("; maximum %d on this map", kind.maxCount)
        else
            selectionText = selectionText .. "; host may place any amount"
        end
    end

    draw.SimpleText("Selection: " .. selectionText, "DermaDefaultBold", x + 16, y + 48 + lineHeight * 2, Color(255, 220, 100), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText(string.format("Weapon coverage: %d/%d  |  points: %d  |  rotating: %d", coverage, editor.weaponCount, weaponPoints, rotating), "DermaDefaultBold", x + 16, y + 48 + lineHeight * 3, coverage >= editor.weaponCount and Color(90, 255, 120) or Color(255, 140, 90), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText(string.format(
        "Spawns: General %d  |  CTF R %d  |  CTF C %d  |  Native %d",
        customPlayerSpawns,
        resistancePlayerSpawns,
        combinePlayerSpawns,
        #editor.mapSpawns
    ), "DermaDefaultBold", x + 16, y + 48 + lineHeight * 4, customPlayerSpawns > 0 and Color(190, 105, 255) or mapSpawnColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText(string.format("Zombie spawns: %d regular npc_zombie  |  Invalid points: %d", zombiePoints, invalidCount), "DermaDefaultBold", x + 16, y + 48 + lineHeight * 5, invalidCount > 0 and Color(255, 65, 65) or Color(255, 125, 70), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText(string.format(
        "Objectives: CTF R %d/1  C %d/1  |  Domination / KOTH candidates %d",
        objectiveCounts.ctf_resistance_flag or 0,
        objectiveCounts.ctf_combine_flag or 0,
        objectiveCounts.domination_point or 0
    ), "DermaDefaultBold", x + 16, y + 48 + lineHeight * 6, Color(202, 224, 178), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText(string.format("Respawn: weapon/ammo %ds  |  health/armor %ds  |  zombies %ds", editor.weaponRespawnDelay, editor.resourceRespawnDelay, editor.zombieRespawnDelay), "DermaDefault", x + 16, y + 48 + lineHeight * 7, Color(205, 215, 225), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

    local controls = {
        "LMB  Place point at the aimed floor",
        "RMB  Remove the aimed point",
        "R  Cycle all pickup, spawn, and objective point types",
        "Mouse wheel  Cycle exact weapon or Rotating",
        "E  Apply current mode/weapon/yaw to aimed point",
        "F6 or dmb_spawn_editor  Exit editor"
    }

    for index, line in ipairs(controls) do
        draw.SimpleText(line, "DermaDefaultBold", x + 16, y + 236 + (index - 1) * 18, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    if coverage < editor.weaponCount then
        draw.SimpleText(string.format("Add/configure %d more weapon point(s) for full simultaneous coverage.", editor.weaponCount - coverage), "DermaDefaultBold", x + 16, y + 364, Color(255, 100, 90), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end
end)
