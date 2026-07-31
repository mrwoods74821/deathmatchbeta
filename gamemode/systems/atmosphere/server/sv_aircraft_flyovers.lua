DMB = DMB or {}

DMB.AtmosphericFlyoverMaps = {
    ["d4_streetwar_01"] = {
        startPoints = {
            Vector(-7244.777832, 1322.827881, 1113.158325),
            Vector(-3644.512207, -2583.872314, 1021.993164)
        },
        endPoints = {
            Vector(2317.280518, 4311.775879, 855.085999),
            Vector(2365.520020, -2560.732178, 861.158081)
        }
    }
}

local SPAWN_TIMER = "DMB_AtmosphericFlyoverSpawn"
local SECOND_SPAWN_TIMER = "DMB_AtmosphericFlyoverSecondSpawn"
local MONITOR_HOOK = "DMB_AtmosphericFlyoverMonitor"
local DAMAGE_HOOK = "DMB_AtmosphericFlyoverNoDamage"
local RELATIONSHIP_HOOK = "DMB_AtmosphericFlyoverRelationships"
local TRACK_PREFIX = "dmb_atmospheric_flyover_"
local ZERO_VECTOR = Vector(0, 0, 0)
local ARRIVAL_DISTANCE = 700
local MONITOR_INTERVAL = 0.5
local STALL_RETRY_TIME = 9
local STALL_REMOVE_TIME = 18
local STARTUP_GRACE_TIME = 8
local RRT_ITERATIONS = 360
local RRT_STEP = 640
local ROUTE_HORIZONTAL_SPACING = 360
local ROUTE_TRACK_SPACING = 300
local AIRSPACE_VERTICAL_STEP = 128
local AIRSPACE_SCAN_BELOW = 768
local AIRSPACE_SCAN_ABOVE = 3072
local AIRSPACE_LAYER_LIMIT = 12
local AIRSPACE_MAX_VERTICAL_CHANGE = 768
local ROUTE_SEPARATION = 1100
local FORWARD_SCAN_DISTANCE = 700
local FORWARD_SCAN_GRACE_TIME = 5
local REPLAN_COOLDOWN = 5
local MAX_REPLANS = 3
local ENDPOINT_VERTICAL_STEP = 128
local ENDPOINT_MAX_LOWER_OFFSET = 512
local ENDPOINT_MAX_VERTICAL_OFFSET = 2048
local ENDPOINT_HORIZONTAL_RADII = { 256, 512, 768 }
local ENDPOINT_DIRECTION_COUNT = 8

local aircraftTypes = {
    {
        id = "helicopter",
        class = "npc_helicopter",
        label = "helicopter",
        speed = 560,
        hullMins = Vector(-300, -300, -130),
        hullMaxs = Vector(300, 300, 170),
        plannerPadding = Vector(150, 150, 90)
    },
    {
        id = "dropship",
        class = "npc_combinedropship",
        label = "dropship",
        speed = 500,
        hullMins = Vector(-430, -430, -190),
        hullMaxs = Vector(430, 430, 230),
        plannerPadding = Vector(180, 180, 110)
    }
}

local routeProfiles = {
    { name = "central", lateral = 0, climb = 650, wave = 0 },
    { name = "left sweep", lateral = 850, climb = 760, wave = 220 },
    { name = "right sweep", lateral = -850, climb = 760, wave = -220 },
    { name = "high left sweep", lateral = 1450, climb = 1050, wave = -280 },
    { name = "high right sweep", lateral = -1450, climb = 1050, wave = 280 }
}

local activeFlights = {}
local pendingSecondFlight
local nextMonitor = 0
local flightSerial = 0
local scheduleNextFlyover
local suppressScheduling = false

local function getMapConfiguration()
    return DMB.AtmosphericFlyoverMaps[game.GetMap()]
end

local function getSettingNumber(name, fallback)
    if DMB.GetSettingNumber then
        return DMB.GetSettingNumber(name, fallback)
    end

    local convar = GetConVar(name)
    return convar and convar:GetFloat() or fallback
end

local function getSettingBool(name, fallback)
    if DMB.GetSettingBool then
        return DMB.GetSettingBool(name, fallback)
    end

    local convar = GetConVar(name)
    return convar and convar:GetBool() or fallback
end

local function flyoversEnabled()
    return getSettingBool("dmb_aircraft_flyovers_enabled", true)
end

local function randomInterval()
    local minimum = getSettingNumber("dmb_aircraft_flyover_min_interval", 90)
    local maximum = getSettingNumber("dmb_aircraft_flyover_max_interval", 180)

    if minimum > maximum then
        minimum, maximum = maximum, minimum
    end

    return math.Rand(minimum, maximum)
end

local function randomSecondSpawnDelay()
    local minimum = math.max(
        getSettingNumber("dmb_aircraft_flyover_second_min_delay", 18),
        15
    )
    local maximum = math.max(
        getSettingNumber("dmb_aircraft_flyover_second_max_delay", 32),
        minimum
    )

    return math.Rand(minimum, maximum)
end

local function getMaximumActiveFlights()
    return math.Clamp(
        math.floor(getSettingNumber("dmb_aircraft_flyover_max_active", 2) + 0.5),
        1,
        2
    )
end

local function shuffle(values)
    for index = #values, 2, -1 do
        local swapIndex = math.random(index)
        values[index], values[swapIndex] = values[swapIndex], values[index]
    end

    return values
end

local function shouldTraceHit(entity)
    if not IsValid(entity) then return true end
    if entity.DMBAtmosphericFlyover or entity.DMBAtmosphericFlyoverTrack then return false end
    if entity:IsPlayer() or entity:IsNPC() or entity:IsWeapon() then return false end

    local class = entity:GetClass()
    if class == "path_track" or class == "phys_bone_follower" then return false end
    if string.StartWith(class, "item_") then return false end

    return true
end

local function getAircraftHull(aircraftType, padded)
    if not padded then
        return aircraftType.hullMins, aircraftType.hullMaxs
    end

    local padding = aircraftType.plannerPadding or ZERO_VECTOR
    return aircraftType.hullMins - padding, aircraftType.hullMaxs + padding
end

local function pointHasClearance(position, aircraftType, padded)
    if not util.IsInWorld(position) then return false end

    local hullMins, hullMaxs = getAircraftHull(aircraftType, padded)
    local trace = util.TraceHull({
        start = position,
        endpos = position,
        mins = hullMins,
        maxs = hullMaxs,
        mask = MASK_NPCSOLID,
        filter = shouldTraceHit
    })

    return not trace.StartSolid and not trace.AllSolid
end

local function buildEndpointSearchOffsets()
    local offsets = { ZERO_VECTOR }

    for verticalOffset = -ENDPOINT_MAX_LOWER_OFFSET,
        ENDPOINT_MAX_VERTICAL_OFFSET,
        ENDPOINT_VERTICAL_STEP do
        if verticalOffset ~= 0 then
            offsets[#offsets + 1] = Vector(0, 0, verticalOffset)
        end

        for _, radius in ipairs(ENDPOINT_HORIZONTAL_RADII) do
            for directionIndex = 0, ENDPOINT_DIRECTION_COUNT - 1 do
                local radians = math.rad(directionIndex * 360 / ENDPOINT_DIRECTION_COUNT)
                offsets[#offsets + 1] = Vector(
                    math.cos(radians) * radius,
                    math.sin(radians) * radius,
                    verticalOffset
                )
            end
        end
    end

    table.sort(offsets, function(left, right)
        local leftDistance = left:LengthSqr()
        local rightDistance = right:LengthSqr()

        if leftDistance == rightDistance then
            return math.abs(left.z) < math.abs(right.z)
        end

        return leftDistance < rightDistance
    end)

    return offsets
end

local endpointSearchOffsets = buildEndpointSearchOffsets()

local function findClearEndpoint(anchorPosition, aircraftType)
    for _, offset in ipairs(endpointSearchOffsets) do
        local candidate = anchorPosition + offset

        if pointHasClearance(candidate, aircraftType, true) then
            return candidate, offset
        end
    end
end

local function traceSegment(startPosition, endPosition, aircraftType, padded)
    local hullMins, hullMaxs = getAircraftHull(aircraftType, padded)

    return util.TraceHull({
        start = startPosition,
        endpos = endPosition,
        mins = hullMins,
        maxs = hullMaxs,
        mask = MASK_NPCSOLID,
        filter = shouldTraceHit
    })
end

local function findReachableClearEndpoint(anchorPosition, aircraftType)
    for _, offset in ipairs(endpointSearchOffsets) do
        local candidate = anchorPosition + offset

        if pointHasClearance(candidate, aircraftType, true) then
            local trace = traceSegment(anchorPosition, candidate, aircraftType, false)

            if not trace.Hit and not trace.StartSolid and not trace.AllSolid then
                return candidate, offset
            end
        end
    end
end

local function segmentHasClearance(startPosition, endPosition, aircraftType, padded)
    if not pointHasClearance(startPosition, aircraftType, padded) then return false end
    if not pointHasClearance(endPosition, aircraftType, padded) then return false end

    local trace = traceSegment(startPosition, endPosition, aircraftType, padded)
    return not trace.Hit and not trace.StartSolid and not trace.AllSolid
end

local function routeHasClearance(points, aircraftType, padded)
    if #points < 2 then return false end

    for index = 1, #points - 1 do
        if not segmentHasClearance(points[index], points[index + 1], aircraftType, padded) then
            return false
        end
    end

    return true
end

local function routeLength(points)
    local length = 0

    for index = 1, #points - 1 do
        length = length + points[index]:Distance(points[index + 1])
    end

    return length
end

local function distance2DSquared(left, right)
    local x = left.x - right.x
    local y = left.y - right.y
    return x * x + y * y
end

local function orientation2D(a, b, c)
    return (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
end

local function pointOnSegment2D(point, startPosition, endPosition)
    return point.x >= math.min(startPosition.x, endPosition.x)
        and point.x <= math.max(startPosition.x, endPosition.x)
        and point.y >= math.min(startPosition.y, endPosition.y)
        and point.y <= math.max(startPosition.y, endPosition.y)
end

local function segmentsIntersect2D(a, b, c, d)
    local firstA = orientation2D(a, b, c)
    local firstB = orientation2D(a, b, d)
    local secondA = orientation2D(c, d, a)
    local secondB = orientation2D(c, d, b)

    if firstA * firstB < 0 and secondA * secondB < 0 then
        return true
    end

    local epsilon = 0.001
    if math.abs(firstA) <= epsilon and pointOnSegment2D(c, a, b) then return true end
    if math.abs(firstB) <= epsilon and pointOnSegment2D(d, a, b) then return true end
    if math.abs(secondA) <= epsilon and pointOnSegment2D(a, c, d) then return true end
    if math.abs(secondB) <= epsilon and pointOnSegment2D(b, c, d) then return true end

    return false
end

local function pointToSegmentDistance2DSquared(point, startPosition, endPosition)
    local segmentX = endPosition.x - startPosition.x
    local segmentY = endPosition.y - startPosition.y
    local segmentLengthSquared = segmentX * segmentX + segmentY * segmentY

    if segmentLengthSquared <= 1 then
        return distance2DSquared(point, startPosition)
    end

    local fraction = ((point.x - startPosition.x) * segmentX
        + (point.y - startPosition.y) * segmentY) / segmentLengthSquared
    fraction = math.Clamp(fraction, 0, 1)

    local closest = Vector(
        startPosition.x + segmentX * fraction,
        startPosition.y + segmentY * fraction,
        point.z
    )

    return distance2DSquared(point, closest)
end

local function routePairIsSeparated(firstRoute, secondRoute)
    local requiredDistanceSquared = ROUTE_SEPARATION * ROUTE_SEPARATION

    for firstIndex = 1, #firstRoute - 1 do
        local firstStart = firstRoute[firstIndex]
        local firstEnd = firstRoute[firstIndex + 1]

        for secondIndex = 1, #secondRoute - 1 do
            local secondStart = secondRoute[secondIndex]
            local secondEnd = secondRoute[secondIndex + 1]

            if segmentsIntersect2D(firstStart, firstEnd, secondStart, secondEnd) then
                return false
            end

            local closestDistanceSquared = math.min(
                pointToSegmentDistance2DSquared(firstStart, secondStart, secondEnd),
                pointToSegmentDistance2DSquared(firstEnd, secondStart, secondEnd),
                pointToSegmentDistance2DSquared(secondStart, firstStart, firstEnd),
                pointToSegmentDistance2DSquared(secondEnd, firstStart, firstEnd)
            )

            if closestDistanceSquared < requiredDistanceSquared then
                return false
            end
        end
    end

    return true
end

local function routeKeepsFlightSeparation(route, ignoredFlightID)
    for flightID, flight in pairs(activeFlights) do
        if flightID ~= ignoredFlightID
            and not flight.cleaned
            and IsValid(flight.aircraft)
            and flight.route
            and not routePairIsSeparated(route, flight.route) then
            return false
        end
    end

    return true
end

local function buildArcRoute(startPosition, endPosition, profile)
    local flatDirection = Vector(
        endPosition.x - startPosition.x,
        endPosition.y - startPosition.y,
        0
    )
    local flatDistance = flatDirection:Length()

    if flatDistance <= 1 then return nil end
    flatDirection:Normalize()

    local perpendicular = Vector(-flatDirection.y, flatDirection.x, 0)
    local lateral = profile.lateral + math.Rand(-140, 140)
    local climb = profile.climb + math.Rand(-80, 160)
    local wave = profile.wave + math.Rand(-70, 70)
    local sampleCount = math.max(math.ceil(flatDistance / ROUTE_HORIZONTAL_SPACING), 8)
    local points = {}

    for sample = 0, sampleCount do
        local fraction = sample / sampleCount
        local arc = math.sin(math.pi * fraction)
        local lateralOffset = lateral * arc + wave * math.sin(math.pi * 2 * fraction) * arc
        local position = LerpVector(fraction, startPosition, endPosition)

        position = position + perpendicular * lateralOffset
        position.z = position.z + climb * arc
        points[#points + 1] = position
    end

    points[1] = startPosition
    points[#points] = endPosition
    return points
end

local function buildAirspaceVerticalOffsets()
    local offsets = { 0 }
    local maximum = math.max(AIRSPACE_SCAN_BELOW, AIRSPACE_SCAN_ABOVE)

    for distance = AIRSPACE_VERTICAL_STEP, maximum, AIRSPACE_VERTICAL_STEP do
        if distance <= AIRSPACE_SCAN_ABOVE then
            offsets[#offsets + 1] = distance
        end

        if distance <= AIRSPACE_SCAN_BELOW then
            offsets[#offsets + 1] = -distance
        end
    end

    return offsets
end

local airspaceVerticalOffsets = buildAirspaceVerticalOffsets()

local function reconstructScannedRoute(node)
    local reverse = {}

    while node do
        reverse[#reverse + 1] = node.position
        node = node.parent
    end

    local route = {}
    for index = #reverse, 1, -1 do
        route[#route + 1] = reverse[index]
    end

    return route
end

local function scanVerticalAirspace(preferredRoute, aircraftType)
    if #preferredRoute < 2 then return nil end

    local previousLayer = {
        {
            position = preferredRoute[1],
            cost = 0,
            verticalDelta = 0,
            parent = nil
        }
    }

    for routeIndex = 2, #preferredRoute do
        local preferredPosition = preferredRoute[routeIndex]
        local isFinal = routeIndex == #preferredRoute
        local currentLayer = {}
        local offsets = isFinal and { 0 } or airspaceVerticalOffsets

        for _, offset in ipairs(offsets) do
            local candidatePosition = Vector(
                preferredPosition.x,
                preferredPosition.y,
                preferredPosition.z + offset
            )

            if pointHasClearance(candidatePosition, aircraftType, true) then
                local bestNode
                local bestCost = math.huge

                for _, previousNode in ipairs(previousLayer) do
                    local horizontalDistance = math.sqrt(distance2DSquared(
                        previousNode.position,
                        candidatePosition
                    ))
                    local verticalDelta = candidatePosition.z - previousNode.position.z
                    local allowedVerticalChange = math.max(
                        AIRSPACE_VERTICAL_STEP * 4,
                        math.min(AIRSPACE_MAX_VERTICAL_CHANGE, horizontalDistance * 1.5)
                    )

                    if math.abs(verticalDelta) <= allowedVerticalChange
                        and segmentHasClearance(
                            previousNode.position,
                            candidatePosition,
                            aircraftType,
                            true
                        ) then
                        local slopeChange = math.abs(verticalDelta - previousNode.verticalDelta)
                        local deviation = math.abs(candidatePosition.z - preferredPosition.z)
                        local cost = previousNode.cost
                            + horizontalDistance
                            + math.abs(verticalDelta) * 0.55
                            + slopeChange * 0.35
                            + deviation * 0.12

                        if cost < bestCost then
                            bestCost = cost
                            bestNode = {
                                position = candidatePosition,
                                cost = cost,
                                verticalDelta = verticalDelta,
                                parent = previousNode
                            }
                        end
                    end
                end

                if bestNode then
                    currentLayer[#currentLayer + 1] = bestNode
                end
            end
        end

        if #currentLayer == 0 then return nil end

        table.sort(currentLayer, function(left, right)
            return left.cost < right.cost
        end)

        while #currentLayer > AIRSPACE_LAYER_LIMIT do
            table.remove(currentLayer)
        end

        previousLayer = currentLayer
    end

    return reconstructScannedRoute(previousLayer[1])
end

local function reconstructRRT(nodes, finalIndex, endPosition)
    local reverse = { endPosition }
    local index = finalIndex

    while index and index > 0 do
        reverse[#reverse + 1] = nodes[index].position
        index = nodes[index].parent
    end

    local points = {}
    for reverseIndex = #reverse, 1, -1 do
        points[#points + 1] = reverse[reverseIndex]
    end

    return points
end

local function simplifyRoute(points, aircraftType)
    if #points <= 2 then return points end

    local simplified = { points[1] }
    local currentIndex = 1

    while currentIndex < #points do
        local nextIndex = #points

        while nextIndex > currentIndex + 1 do
            if segmentHasClearance(
                points[currentIndex],
                points[nextIndex],
                aircraftType,
                true
            ) then
                break
            end
            nextIndex = nextIndex - 1
        end

        simplified[#simplified + 1] = points[nextIndex]
        currentIndex = nextIndex
    end

    return simplified
end

local function densifyRoute(points, maximumSegmentLength)
    local dense = { points[1] }

    for index = 1, #points - 1 do
        local startPosition = points[index]
        local endPosition = points[index + 1]
        local distance = startPosition:Distance(endPosition)
        local subdivisions = math.max(math.ceil(distance / maximumSegmentLength), 1)

        for subdivision = 1, subdivisions do
            dense[#dense + 1] = LerpVector(subdivision / subdivisions, startPosition, endPosition)
        end
    end

    return dense
end

local function buildFallbackRoute(startPosition, endPosition, aircraftType, ignoredFlightID)
    local directDistance = startPosition:Distance(endPosition)
    local lateralRange = math.Clamp(directDistance * 0.3, 1400, 3200)
    local minimumX = math.min(startPosition.x, endPosition.x) - lateralRange
    local maximumX = math.max(startPosition.x, endPosition.x) + lateralRange
    local minimumY = math.min(startPosition.y, endPosition.y) - lateralRange
    local maximumY = math.max(startPosition.y, endPosition.y) + lateralRange
    local baseAltitude = math.max(startPosition.z, endPosition.z)
    local minimumZ = math.min(startPosition.z, endPosition.z) - AIRSPACE_SCAN_BELOW
    local maximumZ = baseAltitude + AIRSPACE_SCAN_ABOVE
    local nodes = {
        { position = startPosition, parent = 0 }
    }

    for iteration = 1, RRT_ITERATIONS do
        local sample

        if iteration % 5 == 0 then
            sample = endPosition
        else
            sample = Vector(
                math.Rand(minimumX, maximumX),
                math.Rand(minimumY, maximumY),
                math.Rand(minimumZ, maximumZ)
            )
        end

        local nearestIndex = 1
        local nearestDistance = nodes[1].position:DistToSqr(sample)

        for nodeIndex = 2, #nodes do
            local distance = nodes[nodeIndex].position:DistToSqr(sample)
            if distance < nearestDistance then
                nearestDistance = distance
                nearestIndex = nodeIndex
            end
        end

        local nearestPosition = nodes[nearestIndex].position
        local direction = sample - nearestPosition
        local distance = direction:Length()

        if distance > 1 then
            direction:Normalize()
            local nextPosition = nearestPosition + direction * math.min(distance, RRT_STEP)

            if segmentHasClearance(nearestPosition, nextPosition, aircraftType, true) then
                nodes[#nodes + 1] = {
                    position = nextPosition,
                    parent = nearestIndex
                }

                local newIndex = #nodes
                if segmentHasClearance(nextPosition, endPosition, aircraftType, true) then
                    local route = reconstructRRT(nodes, newIndex, endPosition)
                    route = simplifyRoute(route, aircraftType)
                    route = densifyRoute(route, ROUTE_TRACK_SPACING)

                    if routeHasClearance(route, aircraftType, true)
                        and routeKeepsFlightSeparation(route, ignoredFlightID) then
                        return route, "3D airspace fallback"
                    end
                end
            end
        end
    end
end

local function buildSafeRoute(startAnchor, endAnchor, aircraftType, ignoredFlightID)
    local startPosition, startAdjustment = findClearEndpoint(startAnchor, aircraftType)
    if not startPosition then
        return nil, "no safe position was found near the selected start point"
    end

    local endPosition, endAdjustment = findClearEndpoint(endAnchor, aircraftType)
    if not endPosition then
        return nil, "no safe position was found near the selected end point"
    end

    local profileOrder = {}
    for index = 1, #routeProfiles do
        profileOrder[index] = index
    end
    shuffle(profileOrder)

    for _, profileIndex in ipairs(profileOrder) do
        local profile = routeProfiles[profileIndex]

        for _ = 1, 2 do
            local preferredRoute = buildArcRoute(startPosition, endPosition, profile)
            local scannedRoute = preferredRoute
                and scanVerticalAirspace(preferredRoute, aircraftType)

            if scannedRoute then
                scannedRoute = densifyRoute(scannedRoute, ROUTE_TRACK_SPACING)

                if routeHasClearance(scannedRoute, aircraftType, true)
                    and routeKeepsFlightSeparation(scannedRoute, ignoredFlightID) then
                    return scannedRoute,
                        profile.name .. " airspace scan",
                        startPosition,
                        endPosition,
                        startAdjustment,
                        endAdjustment
                end
            end
        end
    end

    local fallbackRoute, fallbackName = buildFallbackRoute(
        startPosition,
        endPosition,
        aircraftType,
        ignoredFlightID
    )

    if fallbackRoute then
        return fallbackRoute,
            fallbackName,
            startPosition,
            endPosition,
            startAdjustment,
            endAdjustment
    end

    return nil, "no padded, altitude-aware route could be generated"
end

local function removeTrackEntities(flight)
    for _, track in ipairs(flight and flight.tracks or {}) do
        if IsValid(track) then track:Remove() end
    end
end

local function removeOrphanedFlyoverEntities()
    for _, entity in ipairs(ents.GetAll()) do
        local name = entity:GetName() or ""
        if entity.DMBAtmosphericFlyover
            or entity.DMBAtmosphericFlyoverTrack
            or string.StartWith(name, TRACK_PREFIX) then
            entity:Remove()
        end
    end
end

local function isFlyoverEntity(entity)
    if not IsValid(entity) then return false end
    if entity.DMBAtmosphericFlyover then return true end

    local owner = entity:GetOwner()
    return IsValid(owner) and owner.DMBAtmosphericFlyover == true
end

local function neutralizeAircraft(aircraft)
    if not IsValid(aircraft) then return end

    aircraft:AddRelationship("player D_NU 99")
    aircraft:SetEnemy(NULL)

    for _, entity in ipairs(ents.GetAll()) do
        if entity ~= aircraft and entity:IsNPC() then
            aircraft:AddEntityRelationship(entity, D_NU, 99)
            entity:AddEntityRelationship(aircraft, D_NU, 99)
        end
    end
end

local function disableAircraftWeapons(aircraft, aircraftType)
    aircraft:Fire("DisableRotorWash", "", 0)

    if aircraftType.id == "helicopter" then
        aircraft:Fire("GunOff", "", 0)
        aircraft:Fire("StopCarpetBombing", "", 0)
        return
    end

    if aircraftType.id == "dropship" then
        aircraft:Fire("SetGunRange", "0", 0)
    end
end

local function createPathTracks(points, speed, prefix)
    local tracks = {}
    local names = {}

    for index = 1, #points do
        names[index] = prefix .. "track_" .. index
    end

    for index, position in ipairs(points) do
        local track = ents.Create("path_track")
        if not IsValid(track) then
            removeTrackEntities({ tracks = tracks })
            return nil, "failed to create path_track " .. index
        end

        local nextPosition = points[math.min(index + 1, #points)]
        local direction = nextPosition - position
        if direction:LengthSqr() <= 1 and index > 1 then
            direction = position - points[index - 1]
        end

        track.DMBAtmosphericFlyoverTrack = true
        track:SetPos(position)
        track:SetAngles(Angle(0, direction:Angle().y, 0))
        track:SetKeyValue("targetname", names[index])
        track:SetKeyValue("speed", tostring(speed))
        track:SetKeyValue("orientationtype", "1")

        if names[index + 1] then
            track:SetKeyValue("target", names[index + 1])
        end

        track:Spawn()
        track:Activate()
        tracks[#tracks + 1] = track
    end

    return tracks, names
end

local function isAircraftTypeEnabled(aircraftType)
    if aircraftType.id == "helicopter" then
        return getSettingBool("dmb_aircraft_flyover_helicopters_enabled", true)
    end

    if aircraftType.id == "dropship" then
        return getSettingBool("dmb_aircraft_flyover_dropships_enabled", true)
    end

    return false
end

local function hasEnabledAircraftType()
    for _, aircraftType in ipairs(aircraftTypes) do
        if isAircraftTypeEnabled(aircraftType) then return true end
    end

    return false
end

local function chooseAircraftType(forcedType)
    if forcedType and forcedType ~= "" then
        local wanted = string.lower(forcedType)

        for _, aircraftType in ipairs(aircraftTypes) do
            if wanted == aircraftType.id or wanted == aircraftType.class then
                return aircraftType
            end
        end

        return nil, "unknown aircraft type '" .. forcedType .. "'"
    end

    local enabledTypes = {}
    for _, aircraftType in ipairs(aircraftTypes) do
        if isAircraftTypeEnabled(aircraftType) then
            enabledTypes[#enabledTypes + 1] = aircraftType
        end
    end

    if #enabledTypes == 0 then
        return nil, "helicopter and dropship flyovers are both disabled"
    end

    return enabledTypes[math.random(#enabledTypes)]
end

local function getActiveFlightCount()
    local count = 0

    for _, flight in pairs(activeFlights) do
        if not flight.cleaned and IsValid(flight.aircraft) then
            count = count + 1
        end
    end

    return count
end

local function endpointPairIsReserved(startIndex, endIndex, ignorePendingReservation)
    for _, flight in pairs(activeFlights) do
        if not flight.cleaned and IsValid(flight.aircraft) then
            if flight.startIndex == startIndex or flight.endIndex == endIndex then
                return true
            end
        end
    end

    if not ignorePendingReservation and pendingSecondFlight then
        return pendingSecondFlight.startIndex == startIndex
            or pendingSecondFlight.endIndex == endIndex
    end

    return false
end

local function chooseRouteEndpoints(
    configuration,
    requestedStartIndex,
    requestedEndIndex,
    ignorePendingReservation
)
    if requestedStartIndex or requestedEndIndex then
        if not requestedStartIndex or not requestedEndIndex then
            return nil, nil, nil, nil, "both route endpoint indices are required"
        end

        if not configuration.startPoints[requestedStartIndex] then
            return nil, nil, nil, nil, "the requested start point does not exist"
        end

        if not configuration.endPoints[requestedEndIndex] then
            return nil, nil, nil, nil, "the requested end point does not exist"
        end

        if endpointPairIsReserved(
            requestedStartIndex,
            requestedEndIndex,
            ignorePendingReservation
        ) then
            return nil, nil, nil, nil, "the requested start or end point is already reserved"
        end

        return configuration.startPoints[requestedStartIndex],
            configuration.endPoints[requestedEndIndex],
            requestedStartIndex,
            requestedEndIndex
    end

    local candidates = {}

    for startIndex = 1, #configuration.startPoints do
        for endIndex = 1, #configuration.endPoints do
            if not endpointPairIsReserved(startIndex, endIndex, false) then
                candidates[#candidates + 1] = {
                    startIndex = startIndex,
                    endIndex = endIndex
                }
            end
        end
    end

    if #candidates == 0 then
        return nil, nil, nil, nil, "no unreserved start and end point pair is available"
    end

    local selection = candidates[math.random(#candidates)]
    return configuration.startPoints[selection.startIndex],
        configuration.endPoints[selection.endIndex],
        selection.startIndex,
        selection.endIndex
end

local function commandAircraftAlongPath(aircraft, flight)
    if not IsValid(aircraft) or not flight.trackNames then return end

    local firstTrack = flight.trackNames[1]
    local finalTrack = flight.trackNames[#flight.trackNames]

    aircraft:Fire("StopPatrol", "", 0)
    aircraft:Fire("StopBreakableMovement", "", 0)
    if flight.aircraftType.id == "helicopter" then
        aircraft:Fire("DisablePathVisibilityTests", "", 0)
    end
    aircraft:Fire("SetTrack", firstTrack, 0)
    aircraft:Fire("FlyToSpecificTrackViaPath", finalTrack, 0.05)
    aircraft:Fire("MoveTopSpeed", "", 0.10)
    aircraft:Fire("Activate", "", 0)
end

local function systemIsIdle()
    return getActiveFlightCount() == 0 and pendingSecondFlight == nil
end

local function scheduleIfIdle(delay)
    if suppressScheduling or not systemIsIdle() or not scheduleNextFlyover then return end
    scheduleNextFlyover(delay)
end

local function cleanupFlight(flight, reason, reschedule)
    if not flight or flight.cleaned then return false end

    flight.cleaned = true
    activeFlights[flight.id] = nil
    removeTrackEntities(flight)

    if IsValid(flight.aircraft) then
        flight.aircraft:Remove()
    end

    if reason and reason ~= "arrived" then
        print(string.format(
            "[DMB] Atmospheric %s flyover removed: %s.",
            flight.aircraftType and flight.aircraftType.label or "aircraft",
            reason
        ))
    end

    if reschedule ~= false then
        scheduleIfIdle()
    end

    return true
end

local function clearAllFlights(reason, reschedule)
    timer.Remove(SECOND_SPAWN_TIMER)
    pendingSecondFlight = nil

    local flights = {}
    for _, flight in pairs(activeFlights) do
        flights[#flights + 1] = flight
    end

    local previousSuppression = suppressScheduling
    suppressScheduling = true

    for _, flight in ipairs(flights) do
        cleanupFlight(flight, reason, false)
    end

    activeFlights = {}
    removeOrphanedFlyoverEntities()
    suppressScheduling = previousSuppression

    if reschedule ~= false then
        scheduleIfIdle()
    end

    return #flights
end

function DMB.ClearAtmosphericFlyover(reschedule)
    return clearAllFlights("cleared", reschedule) > 0
end

function DMB.ClearAtmosphericFlyovers(reschedule)
    return clearAllFlights("cleared", reschedule)
end

function DMB.SpawnAtmosphericFlyover(
    forcedType,
    requestedStartIndex,
    requestedEndIndex,
    ignorePendingReservation
)
    if getActiveFlightCount() >= getMaximumActiveFlights() then
        return false, "the atmospheric flyover limit is already active"
    end

    local configuration = getMapConfiguration()
    if not configuration then
        return false, "this map has no atmospheric flyover routes"
    end

    local aircraftType, typeReason = chooseAircraftType(forcedType)
    if not aircraftType then return false, typeReason end

    local startPosition, endPosition, startIndex, endIndex, endpointReason = chooseRouteEndpoints(
        configuration,
        requestedStartIndex,
        requestedEndIndex,
        ignorePendingReservation
    )
    if not startPosition then return false, endpointReason end

    local route,
        routeName,
        resolvedStartPosition,
        resolvedEndPosition,
        startAdjustment,
        endAdjustment = buildSafeRoute(startPosition, endPosition, aircraftType)

    if not route then
        return false, string.format(
            "%s route %d to %d failed: %s",
            aircraftType.label,
            startIndex,
            endIndex,
            tostring(routeName)
        )
    end

    flightSerial = flightSerial + 1
    local flightID = flightSerial
    local prefix = string.format("%s%d_%d_", TRACK_PREFIX, math.floor(CurTime() * 1000), flightID)
    local tracks, trackNames = createPathTracks(route, aircraftType.speed, prefix)
    if not tracks then return false, trackNames end

    local aircraft = ents.Create(aircraftType.class)
    if not IsValid(aircraft) then
        removeTrackEntities({ tracks = tracks })
        return false, "failed to create " .. aircraftType.class
    end

    local initialDirection = route[2] - route[1]

    aircraft.DMBAtmosphericFlyover = true
    aircraft.DMBAtmosphericFlyoverFlightID = flightID
    aircraft:SetPos(route[1])
    aircraft:SetAngles(Angle(0, initialDirection:Angle().y, 0))
    aircraft:SetKeyValue("target", trackNames[1])
    aircraft:SetKeyValue("InitialSpeed", tostring(aircraftType.speed))
    aircraft:SetKeyValue("PatrolSpeed", tostring(aircraftType.speed))
    -- Await Input + No Rotorwash. The aircraft remains visible and audible
    -- without affecting players or physics props below the flight path.
    aircraft:SetKeyValue("spawnflags", "96")

    if aircraftType.id == "helicopter" then
        aircraft:SetKeyValue("noncombat", "1")
    else
        aircraft:SetKeyValue("CrateType", "2")
        aircraft:SetKeyValue("GunRange", "0")
        aircraft:SetKeyValue("Invulnerable", "1")
    end

    aircraft:Spawn()
    aircraft:Activate()
    aircraft:SetHealth(1000000)
    aircraft:SetMaxHealth(1000000)
    aircraft:SetCollisionGroup(COLLISION_GROUP_WORLD)
    aircraft:AddEFlags(EFL_DONTBLOCKLOS)

    neutralizeAircraft(aircraft)
    disableAircraftWeapons(aircraft, aircraftType)

    local now = CurTime()
    local estimatedTravelTime = routeLength(route) / aircraftType.speed
    local flight = {
        id = flightID,
        aircraft = aircraft,
        aircraftType = aircraftType,
        tracks = tracks,
        trackNames = trackNames,
        route = route,
        routeName = routeName,
        startIndex = startIndex,
        endIndex = endIndex,
        startAnchor = startPosition,
        endAnchor = endPosition,
        startPosition = resolvedStartPosition,
        endPosition = resolvedEndPosition,
        startAdjustment = startAdjustment,
        endAdjustment = endAdjustment,
        startedAt = now,
        estimatedTravelTime = estimatedTravelTime,
        lastMovedAt = now,
        lastPosition = aircraft:GetPos(),
        lastReplanAt = -math.huge,
        nextForwardScanAt = now + FORWARD_SCAN_GRACE_TIME,
        replanCount = 0,
        routeCursor = 1,
        commandRetried = false,
        timeoutAt = now + math.Clamp(estimatedTravelTime * 4 + 35, 65, 240)
    }

    activeFlights[flightID] = flight

    aircraft:CallOnRemove("DMB_AtmosphericFlyoverTrackCleanup", function(removedAircraft)
        if flight.cleaned or activeFlights[flightID] ~= flight then return end

        flight.cleaned = true
        activeFlights[flightID] = nil
        removeTrackEntities(flight)
        scheduleIfIdle()
    end)

    timer.Simple(0, function()
        if not IsValid(aircraft) or activeFlights[flightID] ~= flight then return end
        neutralizeAircraft(aircraft)
        disableAircraftWeapons(aircraft, aircraftType)
        commandAircraftAlongPath(aircraft, flight)
    end)

    print(string.format(
        "[DMB] Atmospheric %s flyover started: point %d to point %d via %s.",
        aircraftType.label,
        startIndex,
        endIndex,
        routeName
    ))

    if startAdjustment:LengthSqr() > 1 or endAdjustment:LengthSqr() > 1 then
        print(string.format(
            "[DMB] %s endpoint clearance adjustment: start (%+.0f %+.0f %+.0f), end (%+.0f %+.0f %+.0f).",
            aircraftType.label,
            startAdjustment.x,
            startAdjustment.y,
            startAdjustment.z,
            endAdjustment.x,
            endAdjustment.y,
            endAdjustment.z
        ))
    end

    return true, aircraft, flight
end

local function chooseSecondRouteReservation(configuration, firstFlight)
    local candidates = {}
    local firstStart = configuration.startPoints[firstFlight.startIndex]
    local firstEnd = configuration.endPoints[firstFlight.endIndex]

    for startIndex = 1, #configuration.startPoints do
        for endIndex = 1, #configuration.endPoints do
            if startIndex ~= firstFlight.startIndex
                and endIndex ~= firstFlight.endIndex
                and not segmentsIntersect2D(
                    firstStart,
                    firstEnd,
                    configuration.startPoints[startIndex],
                    configuration.endPoints[endIndex]
                )
                and not endpointPairIsReserved(startIndex, endIndex, false) then
                candidates[#candidates + 1] = {
                    startIndex = startIndex,
                    endIndex = endIndex
                }
            end
        end
    end

    if #candidates == 0 then return nil end
    return candidates[math.random(#candidates)]
end

local function choosePairedEndpointReservations(configuration)
    local candidates = {}

    for firstStartIndex = 1, #configuration.startPoints do
        for firstEndIndex = 1, #configuration.endPoints do
            for secondStartIndex = 1, #configuration.startPoints do
                for secondEndIndex = 1, #configuration.endPoints do
                    if firstStartIndex ~= secondStartIndex
                        and firstEndIndex ~= secondEndIndex
                        and not segmentsIntersect2D(
                            configuration.startPoints[firstStartIndex],
                            configuration.endPoints[firstEndIndex],
                            configuration.startPoints[secondStartIndex],
                            configuration.endPoints[secondEndIndex]
                        ) then
                        candidates[#candidates + 1] = {
                            first = {
                                startIndex = firstStartIndex,
                                endIndex = firstEndIndex
                            },
                            second = {
                                startIndex = secondStartIndex,
                                endIndex = secondEndIndex
                            }
                        }
                    end
                end
            end
        end
    end

    if #candidates == 0 then return nil end
    return candidates[math.random(#candidates)]
end

local function scheduleSecondAircraft(firstFlight, forcedType, requestedReservation)
    if getMaximumActiveFlights() < 2 then return false end

    local configuration = getMapConfiguration()
    if not configuration then return false end

    local reservation = requestedReservation
        or chooseSecondRouteReservation(configuration, firstFlight)
    if not reservation then
        print("[DMB] Atmospheric second flyover skipped: no distinct, non-crossing endpoints are available.")
        return false
    end

    reservation.forcedType = forcedType
    reservation.delay = randomSecondSpawnDelay()
    reservation.firstFlightID = firstFlight.id
    pendingSecondFlight = reservation

    timer.Create(SECOND_SPAWN_TIMER, reservation.delay, 1, function()
        local pending = pendingSecondFlight
        pendingSecondFlight = nil

        if not pending or not flyoversEnabled() or getMaximumActiveFlights() < 2 then
            scheduleIfIdle()
            return
        end

        local spawned, reason = DMB.SpawnAtmosphericFlyover(
            pending.forcedType,
            pending.startIndex,
            pending.endIndex,
            true
        )

        if not spawned then
            print("[DMB] Atmospheric second flyover skipped: " .. tostring(reason) .. ".")
            scheduleIfIdle(30)
        end
    end)

    print(string.format(
        "[DMB] A second atmospheric flyover is scheduled in %.1f seconds using point %d to point %d.",
        reservation.delay,
        reservation.startIndex,
        reservation.endIndex
    ))

    return true
end

local function startFlyoverWave(forcedType)
    if not systemIsIdle() then
        return false, "an atmospheric flyover wave is already active"
    end

    local configuration = getMapConfiguration()
    local pairedReservations = getMaximumActiveFlights() >= 2
        and configuration
        and choosePairedEndpointReservations(configuration)
        or nil
    local firstReservation = pairedReservations and pairedReservations.first
    local spawned, result, firstFlight = DMB.SpawnAtmosphericFlyover(
        forcedType,
        firstReservation and firstReservation.startIndex,
        firstReservation and firstReservation.endIndex,
        false
    )
    if not spawned then return false, result end

    local secondScheduled = scheduleSecondAircraft(
        firstFlight,
        forcedType,
        pairedReservations and pairedReservations.second
    )
    return true, result, secondScheduled
end

DMB.StartAtmosphericFlyoverWave = startFlyoverWave

scheduleNextFlyover = function(delay)
    timer.Remove(SPAWN_TIMER)

    if not flyoversEnabled()
        or not hasEnabledAircraftType()
        or not getMapConfiguration()
        or not systemIsIdle() then
        return
    end

    timer.Create(SPAWN_TIMER, delay or randomInterval(), 1, function()
        if not flyoversEnabled() or not hasEnabledAircraftType() then return end

        if not systemIsIdle() then
            return
        end

        if player.GetCount() == 0 then
            scheduleNextFlyover(30)
            return
        end

        local spawned, reason = startFlyoverWave()
        if not spawned then
            print("[DMB] Atmospheric flyover wave skipped: " .. tostring(reason) .. ".")
            scheduleNextFlyover(30)
        end
    end)
end

local function findNearestRouteIndex(flight, position)
    local route = flight.route
    if not route or #route == 0 then return nil end

    local firstIndex = math.max((flight.routeCursor or 1) - 2, 1)
    local bestIndex = firstIndex
    local bestDistance = route[firstIndex]:DistToSqr(position)

    for index = firstIndex + 1, #route do
        local distance = route[index]:DistToSqr(position)

        if distance < bestDistance then
            bestDistance = distance
            bestIndex = index
        end
    end

    flight.routeCursor = bestIndex
    return bestIndex
end

local function getRouteLookAheadPosition(flight, position)
    local routeIndex = findNearestRouteIndex(flight, position)
    if not routeIndex then return nil end

    local previousPosition = position
    local remainingDistance = FORWARD_SCAN_DISTANCE

    for index = math.min(routeIndex + 1, #flight.route), #flight.route do
        local routePosition = flight.route[index]
        local segmentLength = previousPosition:Distance(routePosition)

        if segmentLength >= remainingDistance and segmentLength > 0 then
            return LerpVector(remainingDistance / segmentLength, previousPosition, routePosition)
        end

        remainingDistance = remainingDistance - segmentLength
        previousPosition = routePosition
    end

    return flight.route[#flight.route]
end

local function forwardCorridorIsClear(flight, position)
    local lookAheadPosition = getRouteLookAheadPosition(flight, position)
    if not lookAheadPosition or position:DistToSqr(lookAheadPosition) <= 64 * 64 then
        return true
    end

    local trace = traceSegment(
        position,
        lookAheadPosition,
        flight.aircraftType,
        true
    )

    return not trace.Hit and not trace.StartSolid and not trace.AllSolid, trace
end

local function replanFlight(flight, now)
    if flight.replanCount >= MAX_REPLANS then
        return false, "maximum airspace replans reached"
    end

    if now - flight.lastReplanAt < REPLAN_COOLDOWN then
        return nil, "airspace replan is cooling down"
    end

    local aircraft = flight.aircraft
    if not IsValid(aircraft) then return false, "aircraft is no longer valid" end

    local currentPosition = aircraft:GetPos()
    local reachableStart, escapeAdjustment = findReachableClearEndpoint(
        currentPosition,
        flight.aircraftType
    )

    if not reachableStart then
        return false, "no directly reachable clear airspace was found"
    end

    local route,
        routeName,
        resolvedStartPosition,
        resolvedEndPosition,
        startAdjustment,
        endAdjustment = buildSafeRoute(
            reachableStart,
            flight.endAnchor,
            flight.aircraftType,
            flight.id
        )

    if not route then return false, routeName end

    local replanNumber = flight.replanCount + 1
    local prefix = string.format(
        "%s%d_%d_replan_%d_",
        TRACK_PREFIX,
        math.floor(now * 1000),
        flight.id,
        replanNumber
    )
    local tracks, trackNames = createPathTracks(
        route,
        flight.aircraftType.speed,
        prefix
    )

    if not tracks then return false, trackNames end

    local oldTracks = flight.tracks
    local estimatedTravelTime = routeLength(route) / flight.aircraftType.speed

    flight.tracks = tracks
    flight.trackNames = trackNames
    flight.route = route
    flight.routeName = routeName
    flight.startPosition = resolvedStartPosition
    flight.endPosition = resolvedEndPosition
    flight.startAdjustment = startAdjustment
    flight.endAdjustment = endAdjustment
    flight.estimatedTravelTime = estimatedTravelTime
    flight.routeCursor = 1
    flight.replanCount = replanNumber
    flight.lastReplanAt = now
    flight.nextForwardScanAt = now + REPLAN_COOLDOWN
    flight.lastMovedAt = now
    flight.lastPosition = aircraft:GetPos()
    flight.commandRetried = false
    flight.timeoutAt = now + math.Clamp(estimatedTravelTime * 4 + 35, 65, 240)

    removeTrackEntities({ tracks = oldTracks })
    neutralizeAircraft(aircraft)
    disableAircraftWeapons(aircraft, flight.aircraftType)
    commandAircraftAlongPath(aircraft, flight)

    print(string.format(
        "[DMB] Atmospheric %s replanned around geometry via %s (%d/%d), escape (%+.0f %+.0f %+.0f).",
        flight.aircraftType.label,
        routeName,
        replanNumber,
        MAX_REPLANS,
        escapeAdjustment.x,
        escapeAdjustment.y,
        escapeAdjustment.z
    ))

    return true
end

local function monitorFlight(flight, now)
    if flight.cleaned then return end

    local aircraft = flight.aircraft
    if not IsValid(aircraft) then
        flight.cleaned = true
        activeFlights[flight.id] = nil
        removeTrackEntities(flight)
        scheduleIfIdle()
        return
    end

    local position = aircraft:GetPos()
    if position:DistToSqr(flight.endPosition) <= ARRIVAL_DISTANCE * ARRIVAL_DISTANCE then
        cleanupFlight(flight, "arrived", true)
        return
    end

    if now >= flight.timeoutAt then
        cleanupFlight(flight, "route timeout", true)
        return
    end

    if now >= flight.nextForwardScanAt then
        flight.nextForwardScanAt = now + MONITOR_INTERVAL

        local corridorClear, trace = forwardCorridorIsClear(flight, position)
        if not corridorClear then
            local replanned, reason = replanFlight(flight, now)

            if replanned == false then
                local hitPosition = trace and trace.HitPos or position
                cleanupFlight(
                    flight,
                    string.format(
                        "forward airspace blocked near %.0f %.0f %.0f; %s",
                        hitPosition.x,
                        hitPosition.y,
                        hitPosition.z,
                        tostring(reason)
                    ),
                    true
                )
            end

            return
        end
    end

    if position:DistToSqr(flight.lastPosition) >= 64 * 64 then
        flight.lastPosition = position
        flight.lastMovedAt = now
        flight.commandRetried = false
        return
    end

    if now - flight.startedAt < STARTUP_GRACE_TIME then return end

    local stalledFor = now - flight.lastMovedAt
    if stalledFor >= STALL_REMOVE_TIME then
        cleanupFlight(flight, "aircraft stalled", true)
        return
    end

    if stalledFor >= STALL_RETRY_TIME and not flight.commandRetried then
        flight.commandRetried = true
        neutralizeAircraft(aircraft)
        disableAircraftWeapons(aircraft, flight.aircraftType)
        commandAircraftAlongPath(aircraft, flight)
    end
end

hook.Add("Think", MONITOR_HOOK, function()
    local now = CurTime()
    if now < nextMonitor then return end
    nextMonitor = now + MONITOR_INTERVAL

    local flights = {}
    for _, flight in pairs(activeFlights) do
        flights[#flights + 1] = flight
    end

    for _, flight in ipairs(flights) do
        monitorFlight(flight, now)
    end
end)

hook.Add("EntityTakeDamage", DAMAGE_HOOK, function(target, damageInfo)
    if isFlyoverEntity(target)
        or isFlyoverEntity(damageInfo:GetAttacker())
        or isFlyoverEntity(damageInfo:GetInflictor()) then
        damageInfo:SetDamage(0)
        damageInfo:SetDamageForce(ZERO_VECTOR)
        return true
    end
end)

hook.Add("OnEntityCreated", RELATIONSHIP_HOOK, function(entity)
    if getActiveFlightCount() == 0 then return end

    timer.Simple(0, function()
        if not IsValid(entity) or not entity:IsNPC() then return end

        for _, flight in pairs(activeFlights) do
            local aircraft = flight.aircraft
            if IsValid(aircraft) and entity ~= aircraft then
                aircraft:AddEntityRelationship(entity, D_NU, 99)
                entity:AddEntityRelationship(aircraft, D_NU, 99)
            end
        end
    end)
end)

local function initializeFlyovers()
    suppressScheduling = true
    timer.Remove(SPAWN_TIMER)
    timer.Remove(SECOND_SPAWN_TIMER)
    pendingSecondFlight = nil

    local flights = {}
    for _, flight in pairs(activeFlights) do
        flights[#flights + 1] = flight
    end

    for _, flight in ipairs(flights) do
        cleanupFlight(flight, "system reinitialized", false)
    end

    activeFlights = {}
    removeOrphanedFlyoverEntities()
    suppressScheduling = false

    if flyoversEnabled() and hasEnabledAircraftType() and getMapConfiguration() then
        scheduleNextFlyover(math.Rand(20, 45))
    end
end

hook.Add("InitPostEntity", "DMB_InitializeAtmosphericFlyovers", initializeFlyovers)
hook.Add("OnReloaded", "DMB_ReloadAtmosphericFlyovers", function()
    timer.Simple(0, initializeFlyovers)
end)

cvars.AddChangeCallback("dmb_aircraft_flyovers_enabled", function(_, _, newValue)
    timer.Simple(0, function()
        if tonumber(newValue) and tonumber(newValue) >= 0.5 then
            scheduleIfIdle(5)
            return
        end

        timer.Remove(SPAWN_TIMER)
        clearAllFlights("disabled", false)
    end)
end, "DMB_AtmosphericFlyoverEnabled")

cvars.AddChangeCallback("dmb_aircraft_flyover_max_active", function()
    timer.Simple(0, function()
        local maximum = getMaximumActiveFlights()

        if maximum < 2 then
            timer.Remove(SECOND_SPAWN_TIMER)
            pendingSecondFlight = nil
        end

        local flights = {}
        for _, flight in pairs(activeFlights) do
            flights[#flights + 1] = flight
        end

        table.sort(flights, function(left, right)
            return left.startedAt < right.startedAt
        end)

        for index = maximum + 1, #flights do
            cleanupFlight(flights[index], "simultaneous aircraft limit reduced", false)
        end

        scheduleIfIdle(5)
    end)
end, "DMB_AtmosphericFlyoverMaximum")

local function aircraftTypeSettingChanged()
    timer.Simple(0, function()
        if hasEnabledAircraftType() then
            scheduleIfIdle(5)
            return
        end

        timer.Remove(SPAWN_TIMER)
        timer.Remove(SECOND_SPAWN_TIMER)
        pendingSecondFlight = nil
    end)
end

cvars.AddChangeCallback(
    "dmb_aircraft_flyover_helicopters_enabled",
    aircraftTypeSettingChanged,
    "DMB_AtmosphericFlyoverHelicopters"
)
cvars.AddChangeCallback(
    "dmb_aircraft_flyover_dropships_enabled",
    aircraftTypeSettingChanged,
    "DMB_AtmosphericFlyoverDropships"
)

local function canManageFlyovers(playerEntity)
    return not IsValid(playerEntity) or playerEntity:IsAdmin()
end

local function notifyManager(playerEntity, message)
    if IsValid(playerEntity) and DMB.SendGamemodeChat then
        DMB.SendGamemodeChat(playerEntity, message)
        return
    end

    print("[DMB] " .. message)
end

concommand.Add("dmb_aircraft_flyover_force", function(playerEntity, _, arguments)
    if not canManageFlyovers(playerEntity) then return end

    clearAllFlights("replaced by administrator", false)
    local spawned, result, secondScheduled = startFlyoverWave(arguments[1])

    if not spawned then
        notifyManager(playerEntity, tostring(result))
        return
    end

    notifyManager(
        playerEntity,
        secondScheduled
            and "Spawned the first atmospheric aircraft and scheduled a delayed second aircraft."
            or "Spawned an atmospheric aircraft."
    )
end)

concommand.Add("dmb_aircraft_flyover_clear", function(playerEntity)
    if not canManageFlyovers(playerEntity) then return end

    local removed = clearAllFlights("cleared by administrator", true)
    notifyManager(
        playerEntity,
        removed > 0 and "Cleared all atmospheric flyovers." or "There are no active flyovers."
    )
end)

timer.Simple(0, function()
    if game.GetMap() ~= "" then initializeFlyovers() end
end)
