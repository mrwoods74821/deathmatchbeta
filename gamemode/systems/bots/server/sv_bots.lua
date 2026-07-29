DMB = DMB or {}
DMB.Bots = DMB.Bots or {}

local state = DMB.Bots
local QUOTA_TIMER = "DMB_BotQuota"
local THINK_FALLBACK = 0.10
local ZOMBIE_FLEE_DURATION = 3.5
local ZOMBIE_FLEE_DISTANCE = 900
local ZOMBIE_FLEE_REPATH = 0.65
local COMBAT_MOVE_MIN_DISTANCE = 280
local COMBAT_MOVE_MAX_DISTANCE = 640
local COMBAT_MOVE_REACHED_DISTANCE = 105
local COMBAT_MOVE_MIN_DURATION = 2.0
local COMBAT_MOVE_MAX_DURATION = 3.2
local COMBAT_NAV_SEARCH_LIMIT = 128
local COMBAT_NAV_SEARCH_RADIUS_SQR = 1100 * 1100
local NAV_RECOVERY_REACHED_DISTANCE = 56
local NAV_RECOVERY_DURATION = 0.75

local botNames = {
    "Gordon Freeman",
    "Alyx Vance",
    "Barney Calhoun",
    "G-Man",
    "The Consul",
    "Captain Vance",
    "Eli Maxwell",
    "Odell",
    "Cohrt",
    "Elena Mossman",
    "Johanson",
    "Cyril",
    "Fred",
    "Skitch",
    "Cremator",
    "Combine Guard",
    "Combine Assassin",
    "Combine Super Soldier",
    "Alien Assassin",
    "Hydra",
    "Antlion King",
    "Bullsquid",
    "Houndeye",
    "Sacktick",
    "Mortar Synth",
    "Crab Synth",
    "Wasteland Scanner"
}

local difficultyProfiles = {
    [1] = { reaction = 0.38, aimError = 4.5, aggression = 0.72 },
    [2] = { reaction = 0.20, aimError = 2.0, aggression = 0.86 },
    [3] = { reaction = 0.08, aimError = 0.65, aggression = 0.96 }
}

local closeWeapons = {
    "weapon_bp_shotgun",
    "weapon_bp_smg3",
    "weapon_bp_smg2",
    "weapon_bp_iceaxe",
    "weapon_bp_ar1"
}

local mediumWeapons = {
    "weapon_bp_oicw",
    "weapon_bp_ar1",
    "weapon_bp_smg2",
    "weapon_bp_smg3",
    "weapon_bp_hmg1"
}

local longWeapons = {
    "weapon_bp_sniper",
    "weapon_bp_oicw",
    "weapon_bp_ar1",
    "weapon_bp_hmg1",
    "weapon_bp_rlauncher"
}

local function managedBots()
    local bots = {}
    for _, bot in ipairs(player.GetBots()) do
        if bot.DMBManagedBot or bot:GetNWBool("DMB_ManagedBot", false) then
            bot.DMBManagedBot = true
            bots[#bots + 1] = bot
        end
    end
    return bots
end

local function desiredBotCount()
    if not DMB.GetSettingBool("dmb_bots_enabled", true) then return 0 end

    local humans = #player.GetHumans()
    local managedCount = #managedBots()
    local unmanagedBots = math.max(#player.GetBots() - managedCount, 0)
    local target = math.max(math.floor(DMB.GetSettingNumber("dmb_bots_target_players", 8)), 0)
    local maximum = math.max(math.floor(DMB.GetSettingNumber("dmb_bots_max", 8)), 0)
    return math.Clamp(target - humans - unmanagedBots, 0, maximum)
end

local function nextBotName()
    state.nameIndex = (state.nameIndex or 0) + 1
    local baseName = botNames[((state.nameIndex - 1) % #botNames) + 1]
    local used = {}
    for _, ply in ipairs(player.GetAll()) do used[string.lower(ply:Nick())] = true end

    local candidate = baseName
    local suffix = 2
    while used[string.lower(candidate)] do
        candidate = baseName .. " " .. suffix
        suffix = suffix + 1
    end
    return candidate
end

local BOT_SPAWN_RESERVATION_MEMORY = 8

local function authoredBotSpawns()
    local authored = DMB.GetAuthoredPlayerSpawns and DMB.GetAuthoredPlayerSpawns() or {}
    local valid = {}
    local present = {}

    for _, spawn in ipairs(authored) do
        if IsValid(spawn) and not present[spawn] then
            present[spawn] = true
            valid[#valid + 1] = spawn
        end
    end

    state.spawnUsage = state.spawnUsage or {}
    for spawn in pairs(state.spawnUsage) do
        if not present[spawn] then
            state.spawnUsage[spawn] = nil
        end
    end

    return valid
end

local function pruneSpawnReservations()
    local cutoff = CurTime() - BOT_SPAWN_RESERVATION_MEMORY
    state.spawnReservations = state.spawnReservations or {}

    for index = #state.spawnReservations, 1, -1 do
        if state.spawnReservations[index].time < cutoff then
            table.remove(state.spawnReservations, index)
        end
    end
end

local function reserveManagedBotSpawn(bot)
    local spawns = authoredBotSpawns()
    if #spawns == 0 then return nil end

    pruneSpawnReservations()

    local lowestUsage = math.huge
    for _, spawn in ipairs(spawns) do
        lowestUsage = math.min(lowestUsage, state.spawnUsage[spawn] or 0)
    end

    local anchors = {}
    for _, reservation in ipairs(state.spawnReservations) do
        anchors[#anchors + 1] = reservation.position
    end

    for _, other in ipairs(managedBots()) do
        if other ~= bot and IsValid(other) and other:Alive() then
            anchors[#anchors + 1] = other:GetPos()
        end
    end

    local bestSpawn
    local bestDistance = -1
    local bestLastUsed = math.huge

    for _, spawn in ipairs(spawns) do
        if (state.spawnUsage[spawn] or 0) == lowestUsage then
            local position = spawn:GetPos()
            local nearestDistance = math.huge

            for _, anchor in ipairs(anchors) do
                nearestDistance = math.min(nearestDistance, position:DistToSqr(anchor))
            end

            local lastUsed = spawn.DMBLastUsedAt or -math.huge
            if nearestDistance > bestDistance
                or (nearestDistance == bestDistance and lastUsed < bestLastUsed) then
                bestSpawn = spawn
                bestDistance = nearestDistance
                bestLastUsed = lastUsed
            end
        end
    end

    if not IsValid(bestSpawn) then return nil end

    state.spawnUsage[bestSpawn] = (state.spawnUsage[bestSpawn] or 0) + 1
    state.spawnReservations[#state.spawnReservations + 1] = {
        position = bestSpawn:GetPos(),
        time = CurTime()
    }
    bestSpawn.DMBLastUsedAt = CurTime()
    bot.DMBReservedSpawn = bestSpawn
    return bestSpawn
end

DMB.ReserveManagedBotSpawn = reserveManagedBotSpawn

local function finishManagedBotSpawn(bot, attempt)
    if not IsValid(bot) then return end

    attempt = attempt or 1
    local authoredSpawns = DMB.GetAuthoredPlayerSpawns and DMB.GetAuthoredPlayerSpawns() or {}
    if #authoredSpawns == 0 and attempt < 20 then
        timer.Simple(0.25, function()
            finishManagedBotSpawn(bot, attempt + 1)
        end)
        return
    end

    if not IsValid(bot.DMBReservedSpawn) then
        reserveManagedBotSpawn(bot)
    end

    bot.DMBPendingManagedSpawn = nil
    if DMB.AssignBalancedTeam then DMB.AssignBalancedTeam(bot, false) end
    if DMB.ScheduleTeamRebalance then DMB.ScheduleTeamRebalance(0.10) end

    if not bot:Alive() then
        bot:Spawn()
        return
    end

    if DMB.SelectPlayerSpawn and DMB.PlacePlayerAtSelectedSpawn then
        local spawn = IsValid(bot.DMBReservedSpawn)
            and bot.DMBReservedSpawn
            or DMB.SelectPlayerSpawn(bot)
        if IsValid(spawn) then
            DMB.PlacePlayerAtSelectedSpawn(bot, spawn)
        end
    end
end

local function createManagedBot()
    local bot = player.CreateNextBot(nextBotName())
    if not IsValid(bot) then
        if not state.warnedNoSlots then
            state.warnedNoSlots = true
            print("[Deathmatch Beta] Could not create a managed bot because no player slot is available.")
        end
        return false
    end

    state.warnedNoSlots = false
    bot.DMBManagedBot = true
    bot.DMBPendingManagedSpawn = true
    bot:SetNWBool("DMB_ManagedBot", true)
    bot.DMBBotState = {}

    if DMB.AssignBalancedTeam then DMB.AssignBalancedTeam(bot, false) end
    timer.Simple(0, function() finishManagedBotSpawn(bot, 1) end)
    return true
end

local function removeManagedBot(bot)
    if not IsValid(bot) or not bot.DMBManagedBot then return end
    bot:Kick("Deathmatch Beta bot quota changed")
end

function DMB.RefreshManagedBots(immediate)
    local desired = desiredBotCount()
    local bots = managedBots()

    if #bots > desired then
        table.sort(bots, function(left, right)
            return (left:Frags() - left:Deaths()) < (right:Frags() - right:Deaths())
        end)
        local removeCount = #bots - desired
        for index = 1, removeCount do removeManagedBot(bots[index]) end
        if DMB.ScheduleTeamRebalance then DMB.ScheduleTeamRebalance(0.50) end
        return
    end

    if #bots < desired then
        local amount = immediate and (desired - #bots) or 1
        for _ = 1, amount do
            if not createManagedBot() then break end
        end
        if DMB.ScheduleTeamRebalance then DMB.ScheduleTeamRebalance(0.50) end
    end
end

local function isZombie(entity)
    if not IsValid(entity) or not entity:IsNPC() then return false end
    local className = string.lower(entity:GetClass() or "")
    return string.find(className, "zombie", 1, true) ~= nil
        or string.find(className, "zombine", 1, true) ~= nil
        or string.find(className, "headcrab", 1, true) ~= nil
end

local function currentZombieThreat(botState)
    if not botState or CurTime() >= (botState.zombieFleeUntil or 0) then
        if botState then
            botState.zombieThreat = nil
            botState.zombieFleeGoal = nil
        end
        return nil
    end

    local threat = botState.zombieThreat
    if not isZombie(threat) or threat:Health() <= 0 then
        botState.zombieThreat = nil
        botState.zombieFleeGoal = nil
        botState.zombieFleeUntil = 0
        return nil
    end

    return threat
end

local function zombieCandidates()
    if CurTime() < (state.nextZombieCandidateRefresh or 0) then
        local candidates = state.zombieCandidates or {}
        for index = #candidates, 1, -1 do
            local entity = candidates[index]
            if not isZombie(entity) or entity:Health() <= 0 then
                table.remove(candidates, index)
            end
        end
        return candidates
    end

    local candidates = {}
    for _, entity in ipairs(ents.GetAll()) do
        if isZombie(entity) and entity:Health() > 0 then
            candidates[#candidates + 1] = entity
        end
    end

    state.zombieCandidates = candidates
    state.nextZombieCandidateRefresh = CurTime() + 0.75
    return candidates
end

local function targetPosition(entity)
    if not IsValid(entity) then return vector_origin end
    if entity:IsPlayer() then return entity:EyePos() end
    return entity:WorldSpaceCenter()
end

local function canSee(bot, entity)
    if not IsValid(bot) or not IsValid(entity) then return false end
    local trace = util.TraceLine({
        start = bot:EyePos(),
        endpos = targetPosition(entity),
        mask = MASK_SHOT,
        filter = { bot }
    })
    return trace.Entity == entity or not trace.Hit
end

local function validEnemy(bot, entity)
    if not IsValid(entity) or entity == bot then return false end
    if entity:IsPlayer() then
        return entity:Alive()
            and not (DMB.IsPlayerSpawnProtected and DMB.IsPlayerSpawnProtected(entity))
            and entity:Team() ~= bot:Team()
    end
    return isZombie(entity) and entity:Health() > 0
end

local function goalTemporarilyUnreachable(botState, entity)
    if not botState or not IsValid(entity) then return false end
    local blockedUntil = botState.navUnreachable and botState.navUnreachable[entity]
    if not blockedUntil then return false end

    if blockedUntil <= CurTime() then
        botState.navUnreachable[entity] = nil
        return false
    end

    return true
end

local function chooseTarget(bot, botState)
    local bestPlayer
    local bestPlayerScore = math.huge
    local botPosition = bot:GetPos()

    for _, entity in ipairs(player.GetAll()) do
        if validEnemy(bot, entity) and not goalTemporarilyUnreachable(botState, entity) then
            local distance = botPosition:Distance(entity:GetPos())
            local visible = canSee(bot, entity)
            local score = distance - (visible and 2600 or 0)
            if score < bestPlayerScore then
                bestPlayer = entity
                bestPlayerScore = score
            end
        end
    end

    -- Enemy players and bots always take priority over NPC zombies.
    if IsValid(bestPlayer) then return bestPlayer end

    local zombieThreatDistanceSqr = 300 * 300
    local bestZombie
    local bestZombieDistanceSqr = math.huge
    for _, entity in ipairs(zombieCandidates()) do
        if validEnemy(bot, entity)
            and not goalTemporarilyUnreachable(botState, entity) then
            local distanceSqr = botPosition:DistToSqr(entity:GetPos())
            if distanceSqr <= zombieThreatDistanceSqr
                and distanceSqr < bestZombieDistanceSqr then
                bestZombie = entity
                bestZombieDistanceSqr = distanceSqr
            end
        end
    end

    return bestZombie
end

local function weaponUsable(bot, weapon)
    if not IsValid(weapon) then return false end

    local maxClip = weapon:GetMaxClip1()
    if maxClip > 0 and weapon:Clip1() > 0 then return true end

    local ammoType = weapon:GetPrimaryAmmoType()
    if ammoType >= 0 then
        return bot:GetAmmoCount(ammoType) > 0
    end

    return maxClip <= 0
end

local function weaponUsesPrimaryAmmo(weapon)
    if not IsValid(weapon) then return false end
    return weapon:GetPrimaryAmmoType() >= 0 or weapon:GetMaxClip1() > 0
end

local function classPrimaryWeapon(bot)
    local classData = DMB.GetClassData
        and DMB.GetClassData(bot.DMBClassID or bot:GetNWString("DMB_Class", ""))
        or nil
    local className = classData and classData.weapons and classData.weapons[1]
    if not isstring(className) or className == "" then return nil end

    local weapon = bot:GetWeapon(className)
    return IsValid(weapon) and weapon or nil, className
end

local function botNeedsResupply(bot)
    local weapons = bot:GetWeapons()
    if #weapons == 0 then return true end

    -- The first class weapon is the bot's primary combat weapon. Throwables in
    -- later loadout slots must not keep a bot fighting with an empty primary.
    local primaryWeapon, primaryClass = classPrimaryWeapon(bot)
    if primaryClass then
        if not IsValid(primaryWeapon) then return true end
        if weaponUsesPrimaryAmmo(primaryWeapon) then
            return not weaponUsable(bot, primaryWeapon)
        end
    end

    local hasAmmoWeapon = false
    for _, weapon in ipairs(weapons) do
        if weaponUsesPrimaryAmmo(weapon) then
            hasAmmoWeapon = true
            if weaponUsable(bot, weapon) then return false end
        end
    end
    return hasAmmoWeapon
end

local function chooseWeapon(bot, distance)
    local preferred = distance < 350 and closeWeapons or distance > 1500 and longWeapons or mediumWeapons
    for _, className in ipairs(preferred) do
        if bot:HasWeapon(className) then
            local weapon = bot:GetWeapon(className)
            if weaponUsable(bot, weapon) then
                bot:SelectWeapon(className)
                return weapon
            end
        end
    end

    for _, weapon in ipairs(bot:GetWeapons()) do
        if weaponUsable(bot, weapon) then
            bot:SelectWeapon(weapon:GetClass())
            return weapon
        end
    end

    return bot:GetActiveWeapon()
end

local function desiredAim(bot, target, profile)
    local direction = targetPosition(target) - bot:EyePos()
    local angle = direction:Angle()
    local error = profile.aimError
    angle.p = angle.p + math.Rand(-error, error)
    angle.y = angle.y + math.Rand(-error, error)
    angle.r = 0
    return angle
end

local function pickupNeed(bot, kind)
    if kind == "health" then return math.Clamp((100 - bot:Health()) / 100, 0, 1) end
    if kind == "armor" then return math.Clamp((75 - bot:Armor()) / 75, 0, 1) end
    if kind == "weapon" then return 0.45 end
    if kind == "ammo" then
        local weapon = bot:GetActiveWeapon()
        if not IsValid(weapon) then return 0.7 end
        local ammoType = weapon:GetPrimaryAmmoType()
        if ammoType < 0 then return 0 end
        return bot:GetAmmoCount(ammoType) <= math.max(weapon:GetMaxClip1(), 1) and 0.85 or 0.25
    end
    return 0
end

local function isAvailableResupplyPickup(entity)
    if not IsValid(entity) or not entity:GetNWBool("DMB_ManagedPickup", false) then return false end

    local kind = entity:GetNWString("DMB_PickupKind", "")
    if kind ~= "weapon" and kind ~= "ammo" then return false end
    if entity:IsWeapon() and IsValid(entity:GetOwner()) then return false end
    return true
end

local function neededAmmoNames(bot)
    local names = {}
    for _, weapon in ipairs(bot:GetWeapons()) do
        local ammoType = weapon:GetPrimaryAmmoType()
        if ammoType >= 0 and not weaponUsable(bot, weapon) then
            local ammoName = game.GetAmmoName(ammoType)
            if isstring(ammoName) and ammoName ~= "" then
                names[string.lower(ammoName)] = true
            end
        end
    end
    return names
end

local function chooseResupplyGoal(bot)
    local origin = bot:GetPos()
    local neededAmmo = neededAmmoNames(bot)
    local best
    local bestScore = math.huge
    local pickups = DMB.GetManagedResupplyPickups and DMB.GetManagedResupplyPickups() or {}

    for _, entity in ipairs(pickups) do
        if isAvailableResupplyPickup(entity) then
            local distance = origin:Distance(entity:GetPos())
            local kind = entity:GetNWString("DMB_PickupKind", "")
            local score = distance

            if kind == "ammo" then
                local ammoName = entity.DMBAmmoType or entity:GetNWString("DMB_AmmoType", "")
                ammoName = string.lower(ammoName or "")
                score = neededAmmo[ammoName] and distance * 0.45 or distance + 700
            else
                local weaponClass = entity.DMBWeaponClass or entity:GetNWString("DMB_WeaponClass", "")
                if weaponClass == "" then weaponClass = entity:GetClass() end
                score = bot:HasWeapon(weaponClass) and distance + 250 or distance - 350
            end

            if score < bestScore then
                best = entity
                bestScore = score
            end
        end
    end

    return best
end

local choosePatrolDestination

local function goalIsValid(goal)
    return isvector(goal) or IsValid(goal)
end

local function goalPosition(goal)
    if isvector(goal) then return goal end
    if IsValid(goal) then return goal:GetPos() end
end

local function goalAimPosition(goal)
    if isvector(goal) then return goal end
    if IsValid(goal) then return goal:WorldSpaceCenter() end
end

local function chooseNavigationGoal(bot, botState)
    local best
    local bestScore = -math.huge
    local origin = bot:GetPos()
    local pickups = DMB.GetManagedResupplyPickups and DMB.GetManagedResupplyPickups() or {}

    for _, entity in ipairs(pickups) do
        if IsValid(entity) and entity:GetNWBool("DMB_ManagedPickup", false) then
            if not entity:IsWeapon() or not IsValid(entity:GetOwner()) then
                local kind = entity:GetNWString("DMB_PickupKind", "")
                local need = pickupNeed(bot, kind)
                if need > 0 then
                    local distanceSqr = origin:DistToSqr(entity:GetPos())
                    if distanceSqr <= 3200 * 3200 then
                        local distance = math.sqrt(distanceSqr)
                        local score = need * 2400 - distance * 0.35
                        if score > bestScore then best, bestScore = entity, score end
                    end
                end
            end
        end
    end

    if IsValid(best) then return best end

    local closestTeammate
    local closestDistance = math.huge
    for _, teammate in ipairs(team.GetPlayers(bot:Team())) do
        if teammate ~= bot and IsValid(teammate) and teammate:Alive() then
            local distance = origin:Distance(teammate:GetPos())
            if distance < closestDistance then
                closestTeammate = teammate
                closestDistance = distance
            end
        end
    end

    if IsValid(closestTeammate) and closestDistance > 500 then return closestTeammate end
    if choosePatrolDestination then return choosePatrolDestination(bot, botState) end
end

local NAV_REPATH_MOVING = 0.8
local NAV_WAYPOINT_REACHED = 82
local NAV_TRANSITION_REACHED = 36
local NAV_GOAL_MOVED_SQR = 180 * 180
local NAV_MAX_EXPANSIONS = 1800
local NAV_MAX_STEP_UP = 68
local NAV_MAX_DROP = 220
local NAV_UNREACHABLE_RETRY = 2.0
local NAV_PATROL_MIN_DISTANCE_SQR = 700 * 700
local NAV_PATROL_SEARCH_LIMIT = 512
local NAV_PATROL_CHOICES = 16

local function navmeshAvailable()
    if state.navmeshAvailable ~= nil and CurTime() < (state.nextNavmeshCheck or 0) then
        return state.navmeshAvailable
    end

    local areas = navmesh.GetAllNavAreas()
    local available = istable(areas) and #areas > 0
    local changed = state.navmeshAvailable ~= available
    state.navmeshAvailable = available
    state.navmeshAreaCount = available and #areas or 0
    state.nextNavmeshCheck = CurTime() + (available and 30 or 5)

    if changed then
        if available then
            print(string.format(
                "[Deathmatch Beta] Smart bots are using the current map navmesh (%d areas).",
                state.navmeshAreaCount
            ))
        else
            print("[Deathmatch Beta] No navmesh is loaded; smart bots are using direct-movement fallback routing.")
        end
    end

    return available
end

local function clearNavRoute(botState, retryDelay)
    botState.navPath = nil
    botState.navIndex = nil
    botState.navGoalEntity = nil
    botState.navGoalPosition = nil
    botState.navProgressDistance = nil
    botState.navProgressAt = nil
    botState.nextNavRepath = CurTime() + (retryDelay or 0)
end

local function heapPush(heap, entry)
    heap[#heap + 1] = entry
    local index = #heap

    while index > 1 do
        local parent = math.floor(index * 0.5)
        if heap[parent].score <= entry.score then break end
        heap[index] = heap[parent]
        index = parent
    end

    heap[index] = entry
end

local function heapPop(heap)
    local root = heap[1]
    local last = table.remove(heap)
    if #heap == 0 then return root end

    local index = 1
    while true do
        local left = index * 2
        if left > #heap then break end

        local right = left + 1
        local child = right <= #heap and heap[right].score < heap[left].score and right or left
        if heap[child].score >= last.score then break end

        heap[index] = heap[child]
        index = child
    end

    heap[index] = last
    return root
end

local function navHeuristic(area, goalArea)
    return area:GetCenter():Distance(goalArea:GetCenter())
end

local function validNavConnection(current, neighbor)
    if not IsValid(neighbor) or neighbor:IsUnderwater() then return false end

    local teamAny = TEAM_ANY or -2
    if neighbor:IsBlocked(teamAny, false) or neighbor:IsDamaging() then return false end

    local height = current:ComputeAdjacentConnectionHeightChange(neighbor)
    if height > NAV_MAX_STEP_UP or height < -NAV_MAX_DROP then return false end
    return true, height
end

choosePatrolDestination = function(bot, botState)
    if not navmeshAvailable() then return nil end

    local teamAny = TEAM_ANY or -2
    local origin = bot:GetPos()
    local startArea = navmesh.GetNearestNavArea(origin, false, 1800, true, true, teamAny)
    if not IsValid(startArea) then return nil end

    local queue = { startArea }
    local visited = { [startArea:GetID()] = true }
    local candidates = {}
    local cursor = 1
    local searched = 0

    while cursor <= #queue and searched < NAV_PATROL_SEARCH_LIMIT do
        local area = queue[cursor]
        cursor = cursor + 1
        searched = searched + 1

        for _, neighbor in ipairs(area:GetAdjacentAreas()) do
            local usable = validNavConnection(area, neighbor)
            if usable then
                local areaID = neighbor:GetID()
                if not visited[areaID] then
                    visited[areaID] = true
                    queue[#queue + 1] = neighbor

                    local distanceSqr = origin:DistToSqr(neighbor:GetCenter())
                    if distanceSqr >= NAV_PATROL_MIN_DISTANCE_SQR
                        and areaID ~= botState.lastPatrolAreaID then
                        candidates[#candidates + 1] = {
                            area = neighbor,
                            distanceSqr = distanceSqr
                        }
                    end
                end
            end
        end
    end

    if #candidates == 0 then
        for index = 2, #queue do
            local area = queue[index]
            if IsValid(area) and area:GetID() ~= botState.lastPatrolAreaID then
                candidates[#candidates + 1] = {
                    area = area,
                    distanceSqr = origin:DistToSqr(area:GetCenter())
                }
            end
        end
    end

    if #candidates == 0 then
        local bestPoint = startArea:GetCenter()
        local bestDistance = origin:DistToSqr(bestPoint)

        for _ = 1, 8 do
            local point = startArea:GetRandomPoint()
            local distance = origin:DistToSqr(point)
            if distance > bestDistance then
                bestPoint = point
                bestDistance = distance
            end
        end

        bestPoint.z = startArea:GetZ(bestPoint) + 2
        botState.lastPatrolAreaID = startArea:GetID()
        return bestPoint
    end

    table.sort(candidates, function(left, right)
        return left.distanceSqr > right.distanceSqr
    end)

    local choice = candidates[math.random(1, math.min(#candidates, NAV_PATROL_CHOICES))]
    local destination = choice.area:GetRandomPoint()
    destination.z = choice.area:GetZ(destination) + 2
    botState.lastPatrolAreaID = choice.area:GetID()
    return destination
end

local function clearCombatMovementGoal(botState)
    botState.combatMovementTarget = nil
    botState.combatMovementDestination = nil
    botState.combatMovementAreaID = nil
    botState.nextCombatMovementAt = 0
end

local function chooseCombatMovementDestination(bot, botState, target)
    if not IsValid(bot) or not IsValid(target) then
        clearCombatMovementGoal(botState)
        return nil
    end

    local origin = bot:GetPos()
    local currentDestination = botState.combatMovementDestination
    local targetChanged = botState.combatMovementTarget ~= target
    local reachedCurrent = isvector(currentDestination)
        and origin:DistToSqr(currentDestination) <= COMBAT_MOVE_REACHED_DISTANCE * COMBAT_MOVE_REACHED_DISTANCE

    if not targetChanged
        and isvector(currentDestination)
        and not reachedCurrent
        and CurTime() < (botState.nextCombatMovementAt or 0) then
        return currentDestination
    end

    local targetPosition = target:GetPos()
    local toTarget = targetPosition - origin
    toTarget.z = 0
    local targetDistance = toTarget:Length()
    if targetDistance < 1 then
        toTarget = bot:GetForward()
        toTarget.z = 0
    end
    toTarget:Normalize()

    local orbitSign = botState.combatOrbitSign or (math.Rand(0, 1) >= 0.5 and 1 or -1)
    botState.combatOrbitSign = -orbitSign

    local lateral = Vector(-toTarget.y, toTarget.x, 0) * orbitSign
    local preferredDirection
    if targetDistance > 900 then
        preferredDirection = toTarget * 0.82 + lateral * 0.58
    elseif targetDistance < 280 then
        preferredDirection = toTarget * -0.78 + lateral * 0.62
    else
        preferredDirection = lateral + toTarget * 0.22
    end
    preferredDirection:Normalize()

    local travelDistance = math.Clamp(targetDistance * 0.48, COMBAT_MOVE_MIN_DISTANCE, COMBAT_MOVE_MAX_DISTANCE)
    local desiredPoint = origin + preferredDirection * travelDistance
    local bestPoint
    local bestAreaID
    local bestScore = -math.huge
    local teamAny = TEAM_ANY or -2
    local hasNavmesh = navmeshAvailable()

    if hasNavmesh then
        local currentArea = navmesh.GetNearestNavArea(origin, false, 240, true, true, teamAny)
        if not IsValid(currentArea) then
            clearCombatMovementGoal(botState)
            return nil
        end

        -- Search only through areas connected to the bot's current area. Using
        -- GetNearestNavArea on arbitrary world points can select an area across
        -- a wall, which makes bots drive directly into the separating geometry.
        local queue = { currentArea }
        local visited = { [currentArea:GetID()] = true }
        local cursor = 1
        local searched = 0

        while cursor <= #queue and searched < COMBAT_NAV_SEARCH_LIMIT do
            local area = queue[cursor]
            cursor = cursor + 1
            searched = searched + 1

            local areaCenter = area:GetCenter()
            if origin:DistToSqr(areaCenter) <= COMBAT_NAV_SEARCH_RADIUS_SQR then
                local point = area:GetClosestPointOnArea(desiredPoint)
                point.z = area:GetZ(point) + 2

                local movementDistance = origin:Distance(point)
                if movementDistance >= COMBAT_MOVE_MIN_DISTANCE * 0.58 then
                    local moveDirection = point - origin
                    moveDirection.z = 0
                    if moveDirection:LengthSqr() > 1 then
                        moveDirection:Normalize()
                    end

                    local desiredCombatRange = math.Clamp(targetDistance, 360, 720)
                    local combatRangePenalty = math.abs(point:Distance(targetPosition) - desiredCombatRange)
                    local desiredPointPenalty = point:Distance(desiredPoint)
                    local directionBonus = moveDirection:Dot(preferredDirection) * 220
                    local areaChangeBonus = area:GetID() ~= currentArea:GetID() and 150 or 0
                    local repeatAreaPenalty = botState.combatMovementAreaID == area:GetID() and 110 or 0
                    local score = movementDistance
                        + directionBonus
                        + areaChangeBonus
                        - repeatAreaPenalty
                        - desiredPointPenalty * 0.30
                        - combatRangePenalty * 0.28

                    if score > bestScore then
                        bestPoint = point
                        bestAreaID = area:GetID()
                        bestScore = score
                    end
                end
            end

            for _, neighbor in ipairs(area:GetAdjacentAreas()) do
                local usable = validNavConnection(area, neighbor)
                if usable then
                    local areaID = neighbor:GetID()
                    if not visited[areaID]
                        and origin:DistToSqr(neighbor:GetCenter()) <= COMBAT_NAV_SEARCH_RADIUS_SQR then
                        visited[areaID] = true
                        queue[#queue + 1] = neighbor
                    end
                end
            end
        end

        if not isvector(bestPoint) then
            local farthestDistance = 0
            for _ = 1, 12 do
                local point = currentArea:GetRandomPoint()
                point.z = currentArea:GetZ(point) + 2
                local distance = origin:DistToSqr(point)
                if distance > farthestDistance then
                    bestPoint = point
                    farthestDistance = distance
                end
            end
            bestAreaID = currentArea:GetID()
        end
    else
        local trace = util.TraceHull({
            start = origin + Vector(0, 0, 12),
            endpos = desiredPoint + Vector(0, 0, 12),
            mins = Vector(-14, -14, 0),
            maxs = Vector(14, 14, 50),
            mask = MASK_PLAYERSOLID,
            filter = bot
        })
        local clearDistance = travelDistance * math.max((trace.Fraction or 1) - 0.06, 0)
        if not trace.StartSolid and clearDistance >= 96 then
            bestPoint = origin + preferredDirection * clearDistance
        end
    end

    if not isvector(bestPoint) or origin:DistToSqr(bestPoint) < 96 * 96 then
        clearCombatMovementGoal(botState)
        return nil
    end

    botState.combatMovementTarget = target
    botState.combatMovementDestination = bestPoint
    botState.combatMovementAreaID = bestAreaID
    botState.nextCombatMovementAt = CurTime() + math.Rand(COMBAT_MOVE_MIN_DURATION, COMBAT_MOVE_MAX_DURATION)
    return bestPoint
end

local function chooseNavRecoveryDestination(bot, botState)
    if not IsValid(bot) then return nil end

    local origin = bot:GetPos()
    local current = botState.navRecoveryDestination
    if isvector(current)
        and CurTime() < (botState.nextNavRecoveryAt or 0)
        and origin:DistToSqr(current) > NAV_RECOVERY_REACHED_DISTANCE * NAV_RECOVERY_REACHED_DISTANCE then
        return current
    end

    local bestPoint
    local bestDistance = 0
    local teamAny = TEAM_ANY or -2
    local currentArea = navmesh.GetNearestNavArea(origin, false, 260, true, true, teamAny)

    if IsValid(currentArea) then
        for _ = 1, 14 do
            local point = currentArea:GetRandomPoint()
            point.z = currentArea:GetZ(point) + 2
            local trace = util.TraceHull({
                start = origin + Vector(0, 0, 12),
                endpos = point + Vector(0, 0, 12),
                mins = Vector(-14, -14, 0),
                maxs = Vector(14, 14, 50),
                mask = MASK_PLAYERSOLID,
                filter = bot
            })

            local distance = origin:Distance(point)
            if not trace.StartSolid and not trace.Hit and distance > bestDistance then
                bestPoint = point
                bestDistance = distance
            end
        end
    end

    -- A bot can briefly sit just outside a nav area after jumping or being
    -- pushed. In that case choose a short, hull-traced local direction instead
    -- of steering toward a distant target through a wall.
    if not isvector(bestPoint) then
        local baseYaw = bot:GetVelocity():Length2D() > 20
            and bot:GetVelocity():Angle().y
            or bot:EyeAngles().y

        for _, yawOffset in ipairs({ 0, -45, 45, -90, 90, 135, -135, 180 }) do
            local direction = Angle(0, baseYaw + yawOffset, 0):Forward()
            local distance = 180
            local trace = util.TraceHull({
                start = origin + Vector(0, 0, 12),
                endpos = origin + direction * distance + Vector(0, 0, 12),
                mins = Vector(-14, -14, 0),
                maxs = Vector(14, 14, 50),
                mask = MASK_PLAYERSOLID,
                filter = bot
            })

            local clearDistance = distance * math.max((trace.Fraction or 1) - 0.08, 0)
            if not trace.StartSolid and clearDistance > bestDistance and clearDistance >= 64 then
                bestPoint = origin + direction * clearDistance
                bestDistance = clearDistance
            end
        end
    end

    botState.navRecoveryDestination = bestPoint
    botState.nextNavRecoveryAt = CurTime() + NAV_RECOVERY_DURATION
    return bestPoint
end

local function navTransitionPoint(previous, area)
    local point = area:GetClosestPointOnArea(previous:GetCenter())
    local inward = area:GetCenter() - point
    inward.z = 0

    local inwardLength = inward:Length()
    if inwardLength > 1 then
        point = point + inward / inwardLength * math.min(inwardLength, 24)
    end

    point.z = area:GetZ(point) + 2
    return point
end

local function reconstructNavPath(cameFrom, areasByID, startArea, goalArea, goalPosition)
    local reverseAreas = { goalArea }
    local currentID = goalArea:GetID()
    local startID = startArea:GetID()

    while currentID ~= startID do
        currentID = cameFrom[currentID]
        if not currentID then return nil end

        local area = areasByID[currentID] or navmesh.GetNavAreaByID(currentID)
        if not IsValid(area) then return nil end
        reverseAreas[#reverseAreas + 1] = area
    end

    local ordered = {}
    for index = #reverseAreas, 1, -1 do
        ordered[#ordered + 1] = reverseAreas[index]
    end

    local nodes = {}
    for index = 2, #ordered do
        local previous = ordered[index - 1]
        local area = ordered[index]
        nodes[#nodes + 1] = {
            position = navTransitionPoint(previous, area),
            areaID = area:GetID(),
            heightChange = previous:ComputeAdjacentConnectionHeightChange(area)
        }
    end

    local finalPosition = goalArea:GetClosestPointOnArea(goalPosition)
    finalPosition.z = goalArea:GetZ(finalPosition) + 2
    nodes[#nodes + 1] = {
        position = finalPosition,
        areaID = goalArea:GetID(),
        heightChange = 0,
        final = true
    }
    return nodes
end

local function buildNavPath(startPosition, goalPosition)
    if not navmeshAvailable() then return nil end

    local teamAny = TEAM_ANY or -2
    local startArea = navmesh.GetNearestNavArea(startPosition, false, 1800, true, true, teamAny)
    local goalArea = navmesh.GetNearestNavArea(goalPosition, false, 2400, true, true, teamAny)
    if not IsValid(startArea) or not IsValid(goalArea) then return nil end

    if startArea == goalArea then
        local finalPosition = goalArea:GetClosestPointOnArea(goalPosition)
        finalPosition.z = goalArea:GetZ(finalPosition) + 2
        return {
            {
                position = finalPosition,
                areaID = goalArea:GetID(),
                heightChange = 0,
                final = true
            }
        }
    end

    local startID = startArea:GetID()
    local goalID = goalArea:GetID()
    local openHeap = {}
    local closed = {}
    local cameFrom = {}
    local areasByID = {
        [startID] = startArea,
        [goalID] = goalArea
    }
    local gScore = { [startID] = 0 }

    heapPush(openHeap, {
        id = startID,
        area = startArea,
        score = navHeuristic(startArea, goalArea)
    })

    local expansions = 0
    while #openHeap > 0 and expansions < NAV_MAX_EXPANSIONS do
        local entry = heapPop(openHeap)
        local current = entry.area
        local currentID = entry.id

        if not closed[currentID] then
            if currentID == goalID then
                return reconstructNavPath(cameFrom, areasByID, startArea, goalArea, goalPosition)
            end

            closed[currentID] = true
            expansions = expansions + 1

            for _, neighbor in ipairs(current:GetAdjacentAreas()) do
                local usable, height = validNavConnection(current, neighbor)
                if usable then
                    local neighborID = neighbor:GetID()
                    areasByID[neighborID] = neighbor

                    local distance = current:GetCenter():Distance(neighbor:GetCenter())
                    local climbPenalty = height > 18 and height * 5 or 0
                    local dropPenalty = height < -96 and math.abs(height) * 1.5 or 0
                    local tentative = (gScore[currentID] or math.huge) + distance + climbPenalty + dropPenalty

                    if tentative < (gScore[neighborID] or math.huge) then
                        cameFrom[neighborID] = currentID
                        gScore[neighborID] = tentative
                        closed[neighborID] = nil
                        heapPush(openHeap, {
                            id = neighborID,
                            area = neighbor,
                            score = tentative + navHeuristic(neighbor, goalArea)
                        })
                    end
                end
            end
        end
    end
end

local function navigationDestination(goal)
    return goalPosition(goal)
end

local function routeNeedsRebuild(botState, goal, destination)
    if not botState.navPath or not botState.navIndex then return true end
    if IsValid(goal) then
        if botState.navGoalEntity ~= goal then return true end
    elseif IsValid(botState.navGoalEntity) then
        return true
    end
    if not isvector(botState.navGoalPosition) then return true end
    if botState.navGoalPosition:DistToSqr(destination) > NAV_GOAL_MOVED_SQR then return true end
    return false
end

local function buildRouteForGoal(bot, botState, goal, destination)
    if CurTime() < (state.nextPathBuildAt or 0) then
        botState.nextNavRepath = state.nextPathBuildAt
        return false
    end
    state.nextPathBuildAt = CurTime() + 0.03

    local path = buildNavPath(bot:GetPos(), destination)
    if not istable(path) or #path == 0 then
        botState.navUnreachable = botState.navUnreachable or {}
        if IsValid(goal) then
            botState.navUnreachable[goal] = CurTime() + NAV_UNREACHABLE_RETRY
        end
        if botState.target == goal then botState.target = nil end
        if botState.goal == goal then botState.goal = nil end
        if isvector(goal)
            and isvector(botState.combatMovementDestination)
            and botState.combatMovementDestination:DistToSqr(goal) < 1 then
            clearCombatMovementGoal(botState)
        end
        botState.nextDecision = 0
        clearNavRoute(botState, 1.1)
        return false
    end

    if botState.navUnreachable and IsValid(goal) then
        botState.navUnreachable[goal] = nil
    end

    botState.navRecoveryDestination = nil
    botState.nextNavRecoveryAt = 0
    botState.navPath = path
    botState.navIndex = 1
    botState.navRequestedGoal = IsValid(goal) and goal or nil
    botState.navRequestedPosition = Vector(destination.x, destination.y, destination.z)
    botState.navGoalEntity = IsValid(goal) and goal or nil
    botState.navGoalPosition = Vector(destination.x, destination.y, destination.z)
    botState.navProgressDistance = nil
    botState.navProgressAt = CurTime()
    local movingGoal = IsValid(goal) and (goal:IsPlayer() or goal:IsNPC())
    botState.nextNavRepath = movingGoal and (CurTime() + NAV_REPATH_MOVING) or math.huge
    return true
end

local function advanceNavRoute(bot, botState, goalEntity)
    local path = botState.navPath
    local index = botState.navIndex or 1
    local previousIndex = index
    if not istable(path) or not path[index] then return nil end

    local teamAny = TEAM_ANY or -2
    local currentArea = navmesh.GetNearestNavArea(bot:GetPos(), false, 160, true, true, teamAny)
    while path[index] do
        local node = path[index]
        local distance = bot:GetPos():Distance(node.position)
        local enteredArea = not node.final
            and IsValid(currentArea)
            and currentArea:GetID() == node.areaID
        local reached = node.final
            and distance <= NAV_WAYPOINT_REACHED
            or not node.final and (enteredArea or distance <= NAV_TRANSITION_REACHED)
        if not reached then break end
        index = index + 1
    end

    botState.navIndex = index
    if not path[index] then
        clearNavRoute(botState, 0)
        botState.nextDecision = 0
        return nil
    end

    if index ~= previousIndex then
        botState.navProgressDistance = nil
        botState.navProgressAt = CurTime()
    end

    local node = path[index]
    local currentDistance = bot:GetPos():Distance(node.position)
    if not botState.navProgressDistance or currentDistance < botState.navProgressDistance - 12 then
        botState.navProgressDistance = currentDistance
        botState.navProgressAt = CurTime()
    elseif CurTime() - (botState.navProgressAt or CurTime()) > 2.2 then
        clearNavRoute(botState, 0)
        return nil
    end

    return node.position, node.heightChange or 0
end

local function resolveMovementRoute(bot, botState, target, targetVisible, movementGoal)
    local goal = goalIsValid(movementGoal)
        and movementGoal
        or IsValid(target) and target
        or botState.goal
    local destination = navigationDestination(goal)
    local hasNavmesh = navmeshAvailable()
    if not isvector(destination) then
        clearNavRoute(botState, 0)
        botState.navRequestedGoal = nil
        botState.navRequestedPosition = nil
        return nil, hasNavmesh, 0
    end

    if not hasNavmesh then
        return destination, false, 0
    end

    local requestedEntity = IsValid(goal) and goal or nil
    local requestedChanged = botState.navRequestedGoal ~= requestedEntity
        or not isvector(botState.navRequestedPosition)
        or botState.navRequestedPosition:DistToSqr(destination) > NAV_GOAL_MOVED_SQR
    if requestedChanged then
        clearNavRoute(botState, 0)
        botState.navRequestedGoal = requestedEntity
        botState.navRequestedPosition = Vector(destination.x, destination.y, destination.z)
    end

    if routeNeedsRebuild(botState, goal, destination)
        and CurTime() >= (botState.nextNavRepath or 0) then
        buildRouteForGoal(bot, botState, goal, destination)
    end

    local waypoint, heightChange = advanceNavRoute(bot, botState, goal)
    if isvector(waypoint) then
        return waypoint, true, heightChange
    end

    -- Never substitute the final combat goal for a missing A* waypoint. That
    -- bypasses the nav graph and makes bots steer through walls. While a route
    -- is rebuilding, move only to a short hull-traced point on the current nav
    -- area so the bot stays active without abandoning map navigation.
    return chooseNavRecoveryDestination(bot, botState), true, 0
end

local function chooseZombieFleeDestination(bot, botState, threat)
    if not IsValid(bot) or not IsValid(threat) then return nil end

    local threatPosition = threat:GetPos()
    if isvector(botState.zombieFleeGoal)
        and CurTime() < (botState.nextZombieFleeGoalAt or 0)
        and isvector(botState.zombieThreatLastPosition)
        and botState.zombieThreatLastPosition:DistToSqr(threatPosition) < 96 * 96 then
        return botState.zombieFleeGoal
    end

    local origin = bot:GetPos()
    local away = origin - threatPosition
    away.z = 0
    if away:LengthSqr() < 1 then
        away = bot:GetForward() * -1
        away.z = 0
    end
    away:Normalize()

    local baseYaw = away:Angle().y
    local bestPoint
    local bestScore = -math.huge
    local hasNavmesh = navmeshAvailable()
    local teamAny = TEAM_ANY or -2

    for _, yawOffset in ipairs({ 0, -35, 35, -70, 70, 110, -110 }) do
        local direction = Angle(0, baseYaw + yawOffset, 0):Forward()
        local desired = origin + direction * ZOMBIE_FLEE_DISTANCE
        local candidate

        if hasNavmesh then
            local area = navmesh.GetNearestNavArea(desired, false, 1100, true, true, teamAny)
            if IsValid(area)
                and not area:IsUnderwater()
                and not area:IsBlocked(teamAny, false)
                and not area:IsDamaging() then
                candidate = area:GetClosestPointOnArea(desired)
                candidate.z = area:GetZ(candidate) + 2
            end
        else
            local trace = util.TraceHull({
                start = origin + Vector(0, 0, 12),
                endpos = desired + Vector(0, 0, 12),
                mins = Vector(-14, -14, 0),
                maxs = Vector(14, 14, 50),
                mask = MASK_PLAYERSOLID,
                filter = bot
            })
            local fraction = math.max((trace.Fraction or 1) - 0.04, 0.18)
            candidate = LerpVector(fraction, origin, desired)
        end

        if isvector(candidate) then
            local escapeDistance = candidate:DistToSqr(threatPosition)
            local travelDistance = candidate:DistToSqr(origin)
            local score = escapeDistance + travelDistance * 0.15
            if score > bestScore then
                bestPoint = candidate
                bestScore = score
            end
        end
    end

    bestPoint = bestPoint or (origin + away * ZOMBIE_FLEE_DISTANCE)
    botState.zombieFleeGoal = bestPoint
    botState.zombieThreatLastPosition = Vector(threatPosition.x, threatPosition.y, threatPosition.z)
    botState.nextZombieFleeGoalAt = CurTime() + ZOMBIE_FLEE_REPATH
    return bestPoint
end

local function updateDecision(bot, botState)
    local difficulty = math.Clamp(math.floor(DMB.GetSettingNumber("dmb_bots_difficulty", 2)), 1, 3)
    local profile = difficultyProfiles[difficulty]
    botState.profile = profile
    if CurTime() >= (botState.nextStrafeChange or 0) then
        botState.strafe = math.Rand(-1, 1) >= 0 and 1 or -1
        botState.nextStrafeChange = CurTime() + math.Rand(0.75, 1.65)
    end

    local zombieThreat = currentZombieThreat(botState)
    if IsValid(zombieThreat) then
        botState.resupplying = false
        botState.goal = nil
        botState.target = zombieThreat
        botState.targetVisible = canSee(bot, zombieThreat)
        chooseWeapon(bot, bot:GetPos():Distance(zombieThreat:GetPos()))
        botState.aim = desiredAim(bot, zombieThreat, profile)
        botState.nextReaction = CurTime() + profile.reaction
        return
    end

    if botNeedsResupply(bot) then
        clearCombatMovementGoal(botState)
        botState.target = nil
        botState.targetVisible = false
        local goal = botState.goal
        local resupplyGoal = isAvailableResupplyPickup(goal) and goal or chooseResupplyGoal(bot)

        if IsValid(resupplyGoal) then
            goal = resupplyGoal
            botState.resupplying = true
            botState.nextGoalAt = CurTime() + 2
        else
            botState.resupplying = false
            local position = goalPosition(goal)
            local reached = isvector(position)
                and bot:GetPos():DistToSqr(position) < 120 * 120
            if not goalIsValid(goal)
                or reached
                or CurTime() >= (botState.nextGoalAt or 0) then
                goal = chooseNavigationGoal(bot, botState)
                botState.nextGoalAt = CurTime() + (isvector(goal) and 20 or 2)
            end
        end

        botState.goal = goal
        local aimPosition = goalAimPosition(goal)
        if isvector(aimPosition) then
            botState.aim = (aimPosition - bot:EyePos()):Angle()
        end
        return
    end

    if botState.resupplying then
        botState.resupplying = false
        botState.goal = nil
        clearNavRoute(botState, 0)
    end

    local target = chooseTarget(bot, botState)
    botState.target = target
    botState.targetVisible = IsValid(target) and canSee(bot, target) or false
    botState.nextReaction = CurTime() + profile.reaction

    if IsValid(target) then
        botState.goal = nil
        local distance = bot:GetPos():Distance(target:GetPos())
        chooseWeapon(bot, distance)
        botState.aim = desiredAim(bot, target, profile)
        return
    end

    clearCombatMovementGoal(botState)

    local goal = botState.goal
    local position = goalPosition(goal)
    local reached = isvector(position)
        and bot:GetPos():DistToSqr(position) < 120 * 120
    if not goalIsValid(goal)
        or reached
        or CurTime() >= (botState.nextGoalAt or 0) then
        goal = chooseNavigationGoal(bot, botState)
        botState.goal = goal
        botState.nextGoalAt = CurTime() + (isvector(goal) and 20 or 2)
    end

    local aimPosition = goalAimPosition(goal)
    if isvector(aimPosition) then
        botState.aim = (aimPosition - bot:EyePos()):Angle()
    elseif CurTime() >= (botState.nextWanderAt or 0) then
        botState.wanderYaw = (botState.wanderYaw or math.Rand(-180, 180)) + math.Rand(-65, 65)
        botState.aim = Angle(0, botState.wanderYaw, 0)
        botState.nextWanderAt = CurTime() + math.Rand(1.5, 3.5)
    end
end

local function obstacleAhead(bot, destination)
    local direction
    if isvector(destination) then
        direction = destination - bot:GetPos()
        direction.z = 0
    end

    if not isvector(direction) or direction:LengthSqr() < 1 then
        direction = bot:GetForward()
    else
        direction:Normalize()
    end

    local startPosition = bot:GetPos() + Vector(0, 0, 12)
    local endPosition = startPosition + direction * 58
    local lowTrace = util.TraceHull({
        start = startPosition,
        endpos = endPosition,
        mins = Vector(-14, -14, 0),
        maxs = Vector(14, 14, 50),
        mask = MASK_PLAYERSOLID,
        filter = bot
    })

    if not lowTrace.Hit then return false, false end

    local highTrace = util.TraceHull({
        start = startPosition + Vector(0, 0, 34),
        endpos = endPosition + Vector(0, 0, 34),
        mins = Vector(-14, -14, 0),
        maxs = Vector(14, 14, 30),
        mask = MASK_PLAYERSOLID,
        filter = bot
    })

    local jumpable = not highTrace.Hit and math.abs(lowTrace.HitNormal.z) < 0.65
    return true, jumpable
end

local function updateStuckState(bot, botState)
    if not botState.lastPosition then
        botState.lastPosition = bot:GetPos()
        botState.lastPositionTime = CurTime()
        return false, 0
    end

    if CurTime() - (botState.lastPositionTime or 0) < 1.25 then
        return botState.stuck == true, botState.stuckSamples or 0
    end

    local moved = bot:GetPos():Distance(botState.lastPosition)
    botState.lastPosition = bot:GetPos()
    botState.lastPositionTime = CurTime()
    botState.stuck = moved < 24
    if botState.stuck then
        botState.stuckSamples = (botState.stuckSamples or 0) + 1
        botState.strafe = botState.stuckSamples % 2 == 0 and -1 or 1
    else
        botState.stuckSamples = 0
    end
    return botState.stuck, botState.stuckSamples or 0
end

local function canBotJump(bot, botState)
    return bot:OnGround()
        and bot:WaterLevel() < 2
        and bot:GetMoveType() ~= MOVETYPE_LADDER
        and CurTime() >= (botState.nextJumpAt or 0)
end

local function beginBotJump(botState, crouchJump)
    botState.jumpUntil = CurTime() + 0.10
    botState.crouchJumpUntil = crouchJump and CurTime() + 0.28 or 0
    botState.nextJumpAt = CurTime() + math.Rand(0.65, 1.05)
end

local function updateHumanMovement(
    bot,
    command,
    botState,
    target,
    targetVisible,
    profile,
    navigationPosition,
    navActive,
    navHeightChange,
    fleeGoal,
    combatGoal
)
    local buttons = 0
    local fleeing = isvector(fleeGoal)
    local repositioning = not fleeing and isvector(combatGoal)
    local movementTarget = fleeing and fleeGoal
        or repositioning and combatGoal
        or IsValid(target) and target
        or botState.goal
    local movementPosition = isvector(navigationPosition)
        and navigationPosition
        or not navActive and goalPosition(movementTarget)
        or nil
    local routeWaiting = navActive and not isvector(navigationPosition)
    local targetDistance = IsValid(target)
        and bot:GetPos():Distance(target:GetPos())
        or isvector(movementPosition) and bot:GetPos():Distance(movementPosition)
        or math.huge

    local view = command:GetViewAngles()
    local waypointDistance = isvector(movementPosition)
        and bot:GetPos():Distance(movementPosition)
        or targetDistance
    local strafeDirection = botState.strafe or 1
    local forwardSpeed = 360
    local sideSpeed = strafeDirection * 90
    local shouldSprint = false

    if fleeing then
        forwardSpeed = 450
        sideSpeed = navActive and 0 or strafeDirection * 95
        shouldSprint = true
    elseif botState.resupplying and IsValid(movementTarget) then
        forwardSpeed = waypointDistance > 120 and 450 or 220
        sideSpeed = navActive and strafeDirection * 25 or strafeDirection * 55
        shouldSprint = true
    elseif repositioning then
        forwardSpeed = waypointDistance > 220 and 420 or 260
        sideSpeed = navActive and 0 or strafeDirection * 140
        shouldSprint = waypointDistance > 180
    elseif IsValid(target) then
        if targetDistance > 1050 then
            forwardSpeed = 450
            sideSpeed = navActive and strafeDirection * 30 or strafeDirection * 70
            shouldSprint = true
        elseif targetDistance > 600 then
            forwardSpeed = 390
            sideSpeed = navActive and strafeDirection * 45 or strafeDirection * 150
            shouldSprint = not targetVisible
        elseif targetDistance > 300 then
            forwardSpeed = navActive and 360 or 210
            sideSpeed = navActive and strafeDirection * 55 or strafeDirection * 285
        elseif targetDistance > 150 then
            forwardSpeed = navActive and 280 or -145
            sideSpeed = navActive and strafeDirection * 55 or strafeDirection * 330
        else
            forwardSpeed = navActive and 180 or -330
            sideSpeed = navActive and strafeDirection * 45 or strafeDirection * 230
        end
    elseif goalIsValid(movementTarget) then
        forwardSpeed = waypointDistance > 220 and 450 or 190
        sideSpeed = navActive and strafeDirection * 35
            or waypointDistance > 550 and strafeDirection * 45
            or strafeDirection * 115
        shouldSprint = waypointDistance > 650
    else
        forwardSpeed = 315
        sideSpeed = strafeDirection * 80
        shouldSprint = true
    end

    if repositioning and waypointDistance > 180 then
        shouldSprint = true
    end

    if navActive and not routeWaiting then
        -- Stay centered on a valid path segment or the short nav-safe recovery
        -- point returned while A* rebuilds.
        sideSpeed = 0
    elseif routeWaiting then
        -- No route and no safe local recovery point were available this frame.
        -- Do not inject geometry-blind movement toward the enemy.
        forwardSpeed = 0
        sideSpeed = 0
        shouldSprint = false
    end

    local desiredDirection = isvector(movementPosition)
        and movementPosition - bot:GetPos()
        or Vector(0, 0, 0)
    desiredDirection.z = 0
    if desiredDirection:LengthSqr() > 1 then
        desiredDirection:Normalize()
    end

    local movementBasis = Angle(0, view.y, 0)
    local forwardComponent = desiredDirection:Dot(movementBasis:Forward()) * forwardSpeed
    local sideComponent = desiredDirection:Dot(movementBasis:Right()) * forwardSpeed + sideSpeed
    command:SetForwardMove(math.Clamp(forwardComponent, -450, 450))
    command:SetSideMove(math.Clamp(sideComponent, -450, 450))

    local stuck, stuckSamples = updateStuckState(bot, botState)
    if CurTime() >= (botState.nextObstacleCheck or 0) then
        botState.blockedAhead, botState.jumpableAhead = obstacleAhead(bot, movementPosition)
        botState.nextObstacleCheck = CurTime() + 0.10
    end
    local blocked = botState.blockedAhead == true
    local jumpable = botState.jumpableAhead == true
    local navJump = navActive
        and (navHeightChange or 0) > 18
        and waypointDistance < 135

    if (jumpable or navJump) and canBotJump(bot, botState) then
        beginBotJump(botState, jumpable and not navJump)
        shouldSprint = true
    elseif stuck then
        botState.strafe = stuckSamples % 2 == 0 and -1 or 1
        command:SetForwardMove(stuckSamples % 2 == 0 and -260 or 320)
        command:SetSideMove(botState.strafe * 450)

        if navActive then
            clearNavRoute(botState, 0.05)
            if repositioning then
                clearCombatMovementGoal(botState)
            end
        end

        if blocked and canBotJump(bot, botState) then
            beginBotJump(botState, true)
        end
    elseif blocked then
        if CurTime() >= (botState.nextBlockedSteerAt or 0) then
            botState.strafe = math.Rand(0, 1) >= 0.5 and 1 or -1
            botState.nextBlockedSteerAt = CurTime() + 0.65
        end

        command:SetForwardMove(navActive and -180 or 140)
        command:SetSideMove(botState.strafe * 450)

        if navActive then
            clearNavRoute(botState, 0.05)
            if repositioning then
                clearCombatMovementGoal(botState)
            end
        end

        if jumpable and canBotJump(bot, botState) then
            beginBotJump(botState, true)
        end
    elseif IsValid(target)
        and targetVisible
        and targetDistance > 230
        and targetDistance < 1050
        and canBotJump(bot, botState)
        and CurTime() >= (botState.nextCombatJumpAt or 0) then
        local jumpChance = 0.12 + profile.aggression * 0.12
        botState.nextCombatJumpAt = CurTime() + math.Rand(1.8, 3.8)
        if math.Rand(0, 1) <= jumpChance then
            beginBotJump(botState, math.Rand(0, 1) < 0.35)
        end
    end

    if CurTime() < (botState.jumpUntil or 0) then
        buttons = bit.bor(buttons, IN_JUMP)
    end
    if CurTime() < (botState.crouchJumpUntil or 0) then
        buttons = bit.bor(buttons, IN_DUCK)
    end

    if fleeing and shouldSprint and forwardSpeed > 0 then
        buttons = bit.bor(buttons, IN_SPEED)
    elseif shouldSprint and forwardSpeed > 0 and not targetVisible then
        buttons = bit.bor(buttons, IN_SPEED)
    elseif shouldSprint and forwardSpeed > 0 and targetDistance > 700 then
        buttons = bit.bor(buttons, IN_SPEED)
    end

    return buttons, targetDistance
end

hook.Add("EntityTakeDamage", "DMB_ManagedBotFleeFromZombie", function(target, damage)
    if not IsValid(target) or not target:IsPlayer() or not target:IsBot() then return end
    if not target.DMBManagedBot and not target:GetNWBool("DMB_ManagedBot", false) then return end

    local threat = damage:GetAttacker()
    if not isZombie(threat) then
        threat = damage:GetInflictor()
    end
    if not isZombie(threat) then return end

    local botState = target.DMBBotState or {}
    target.DMBBotState = botState
    botState.zombieThreat = threat
    botState.zombieFleeUntil = math.max(botState.zombieFleeUntil or 0, CurTime() + ZOMBIE_FLEE_DURATION)
    botState.zombieFleeGoal = nil
    botState.nextZombieFleeGoalAt = 0
    botState.target = threat
    botState.nextDecision = 0
    clearNavRoute(botState, 0)
end)

hook.Add("StartCommand", "DMB_ControlManagedBots", function(bot, command)
    if not bot:IsBot() then return end
    if not bot.DMBManagedBot and bot:GetNWBool("DMB_ManagedBot", false) then
        bot.DMBManagedBot = true
    end
    if not bot.DMBManagedBot then return end
    if not bot:Alive() or bot.DMBSpawnProtected or bot.DMBRoundFrozen then
        command:ClearMovement()
        command:ClearButtons()
        return
    end

    local botState = bot.DMBBotState or {}
    bot.DMBBotState = botState
    local thinkRate = math.max(DMB.GetSettingNumber("dmb_bots_think_rate", THINK_FALLBACK), 0.05)

    local targetBecameInvalid = IsValid(botState.target) and not validEnemy(bot, botState.target)
    if targetBecameInvalid or CurTime() >= (botState.nextDecision or 0) then
        updateDecision(bot, botState)
        botState.nextDecision = CurTime() + thinkRate
    end

    local target = botState.target
    local zombieThreat = currentZombieThreat(botState)
    local fleeGoal = IsValid(zombieThreat)
        and chooseZombieFleeDestination(bot, botState, zombieThreat)
        or nil
    local profile = botState.profile or difficultyProfiles[2]
    local desired = botState.aim or bot:EyeAngles()

    if IsValid(target) then
        if CurTime() >= (botState.nextVisibilityCheck or 0) then
            botState.targetVisible = canSee(bot, target)
            botState.nextVisibilityCheck = CurTime() + 0.08
        end
        if CurTime() >= (botState.nextReaction or 0) then
            desired = desiredAim(bot, target, profile)
            botState.aim = desired
            botState.nextReaction = CurTime() + profile.reaction
        end
    end

    if not botState.targetVisible then
        clearCombatMovementGoal(botState)
    end

    local combatGoal = not isvector(fleeGoal)
        and IsValid(target)
        and botState.targetVisible
        and chooseCombatMovementDestination(bot, botState, target)
        or nil
    local movementGoal = fleeGoal
        or combatGoal
        or IsValid(target) and target
        or nil

    local current = bot:EyeAngles()
    local aimFraction = math.Clamp(FrameTime() * (8 + profile.aggression * 12), 0, 1)
    local view = LerpAngle(aimFraction, current, desired)
    command:SetViewAngles(view)
    bot:SetEyeAngles(view)

    local navigationPosition, navActive, navHeightChange = resolveMovementRoute(
        bot,
        botState,
        target,
        botState.targetVisible,
        movementGoal
    )

    local buttons, targetDistance = updateHumanMovement(
        bot,
        command,
        botState,
        target,
        botState.targetVisible,
        profile,
        navigationPosition,
        navActive,
        navHeightChange,
        fleeGoal,
        combatGoal
    )

    local weapon = bot:GetActiveWeapon()
    local reserveAmmo = IsValid(weapon)
        and weapon:GetPrimaryAmmoType() >= 0
        and bot:GetAmmoCount(weapon:GetPrimaryAmmoType())
        or 0
    if IsValid(weapon)
        and weapon:GetMaxClip1() > 0
        and weapon:Clip1() <= 0
        and reserveAmmo > 0 then
        buttons = bit.bor(buttons, IN_RELOAD)
    end

    if IsValid(target) and botState.targetVisible and weaponUsable(bot, weapon) then
        local aimDirection = (targetPosition(target) - bot:EyePos()):Angle()
        local yawError = math.abs(math.AngleDifference(view.y, aimDirection.y))
        local pitchError = math.abs(math.AngleDifference(view.p, aimDirection.p))
        local distance = targetDistance

        if yawError < 7 and pitchError < 7 and math.Rand(0, 1) <= profile.aggression then
            local activeClass = IsValid(weapon) and weapon:GetClass() or ""
            local explosive = activeClass == "weapon_bp_cocktail"
                or activeClass == "weapon_bp_hopwire"
                or activeClass == "weapon_bp_rlauncher"
            if not explosive or distance > 650 then
                buttons = bit.bor(buttons, IN_ATTACK)
            end
        end

        if distance < 170
            and CurTime() >= (botState.nextCombatDuckAt or 0)
            and math.Rand(0, 1) > 0.72 then
            botState.combatDuckUntil = CurTime() + math.Rand(0.18, 0.38)
            botState.nextCombatDuckAt = CurTime() + math.Rand(1.1, 2.4)
        end

        if CurTime() < (botState.combatDuckUntil or 0) then
            buttons = bit.bor(buttons, IN_DUCK)
        end
    end

    command:SetButtons(buttons)
end)

hook.Add("PlayerSpawn", "DMB_ResetManagedBotNavigation", function(bot)
    if not bot:IsBot() then return end
    if not bot.DMBManagedBot and not bot:GetNWBool("DMB_ManagedBot", false) then return end
    bot.DMBBotState = {}
end)

hook.Add("PlayerDeath", "DMB_RespawnManagedBot", function(bot)
    if not IsValid(bot) or not bot:IsBot() then return end
    if not bot.DMBManagedBot and not bot:GetNWBool("DMB_ManagedBot", false) then return end

    bot.DMBManagedBot = true
    bot.DMBManagedRespawnToken = (bot.DMBManagedRespawnToken or 0) + 1
    local token = bot.DMBManagedRespawnToken
    local delay = math.max(DMB.GetSettingNumber("dmb_respawn_delay", 10), 1)

    timer.Simple(delay, function()
        if not IsValid(bot) or bot:Alive() then return end
        if bot.DMBManagedRespawnToken ~= token then return end
        if not bot.DMBManagedBot and not bot:GetNWBool("DMB_ManagedBot", false) then return end

        if DMB.AssignBalancedTeam then DMB.AssignBalancedTeam(bot, false) end
        reserveManagedBotSpawn(bot)
        bot:Spawn()
    end)
end)

concommand.Add("dmb_bots_nav_status", function(ply)
    if IsValid(ply) and not ply:IsAdmin() then return end

    state.nextNavmeshCheck = 0
    local available = navmeshAvailable()
    local message = available
        and string.format("Navmesh active: %d areas. Managed bots are using A* routing.", state.navmeshAreaCount or 0)
        or "No navmesh is loaded. Managed bots are using direct-movement fallback routing."

    if IsValid(ply) then
        ply:ChatPrint("[Deathmatch Beta] " .. message)
    else
        print("[Deathmatch Beta] " .. message)
    end
end)

hook.Add("PlayerDisconnected", "DMB_UpdateBotQuotaAfterDisconnect", function()
    timer.Simple(0.5, function() DMB.RefreshManagedBots(false) end)
end)

hook.Add("PlayerInitialSpawn", "DMB_UpdateBotQuotaAfterJoin", function()
    timer.Simple(1, function() DMB.RefreshManagedBots(false) end)
end)

for _, name in ipairs({ "dmb_bots_enabled", "dmb_bots_target_players", "dmb_bots_max" }) do
    cvars.AddChangeCallback(name, function()
        timer.Simple(0, function() DMB.RefreshManagedBots(true) end)
    end, "DMB_BotQuota_" .. name)
end

timer.Create(QUOTA_TIMER, 2, 0, function()
    DMB.RefreshManagedBots(false)
end)

hook.Add("InitPostEntity", "DMB_InitialBotQuota", function()
    timer.Simple(1, function() DMB.RefreshManagedBots(true) end)
end)

hook.Add("OnReloaded", "DMB_ReloadBotQuota", function()
    timer.Simple(0, function()
        DMB.RefreshManagedBots(true)

        for _, bot in ipairs(managedBots()) do
            bot.DMBPendingManagedSpawn = true
            finishManagedBotSpawn(bot, 1)
        end
    end)
end)
