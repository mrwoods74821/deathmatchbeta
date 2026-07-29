DMB = DMB or {}
DMB.SafeSpawns = DMB.SafeSpawns or {}

local recentDeaths = DMB.SafeSpawns.RecentDeaths or {}
DMB.SafeSpawns.RecentDeaths = recentDeaths

local DEATH_MEMORY = 20
local USE_MEMORY = 18
local ZOMBIE_RADIUS = 1200
local HAZARD_RADIUS = 650

local hazardClasses = {
    sent_bp_hopwire = true,
    sent_bp_molotov = true,
    sent_bp_rpgpiercing = true,
    npc_grenade_frag = true,
    grenade_ar2 = true,
    prop_combine_ball = true
}

local function spawnPosition(spawn)
    return spawn:GetPos() + Vector(0, 0, 2)
end

local function hasStandingClearance(spawn)
    local position = spawnPosition(spawn)
    local trace = util.TraceHull({
        start = position,
        endpos = position,
        mins = Vector(-16, -16, 0),
        maxs = Vector(16, 16, 72),
        mask = MASK_PLAYERSOLID,
        filter = spawn
    })

    return not trace.StartSolid and not trace.AllSolid and not trace.Hit
end

local function enemyCanSeeSpawn(enemy, position)
    local trace = util.TraceLine({
        start = enemy:EyePos(),
        endpos = position + Vector(0, 0, 64),
        mask = MASK_SHOT,
        filter = enemy
    })

    return not trace.Hit
end

local function pruneRecentDeaths()
    local cutoff = CurTime() - DEATH_MEMORY
    for index = #recentDeaths, 1, -1 do
        if recentDeaths[index].time < cutoff then
            table.remove(recentDeaths, index)
        end
    end
end

local function scoreSpawn(ply, spawn)
    if not IsValid(spawn) or not hasStandingClearance(spawn) then return -math.huge end

    local position = spawnPosition(spawn)
    local enemyRadius = math.max(DMB.GetSettingNumber("dmb_safe_spawn_enemy_radius", 2500), 500)
    local score = math.Rand(-20, 20)
    local closestEnemy = enemyRadius * 2
    local enemyCount = 0
    local teammateCount = 0

    for _, other in ipairs(player.GetAll()) do
        if other ~= ply and other:Alive() then
            local distance = position:Distance(other:GetPos())

            if other:Team() == ply:Team() then
                if distance < 1000 then
                    teammateCount = teammateCount + 1
                    score = score + math.Remap(distance, 0, 1000, 20, 140)
                end
            else
                enemyCount = enemyCount + 1
                closestEnemy = math.min(closestEnemy, distance)
                score = score + math.min(distance, enemyRadius) * 0.35

                if distance < enemyRadius then
                    score = score - (enemyRadius - distance) * 1.15
                end

                if distance < enemyRadius * 1.2 and enemyCanSeeSpawn(other, position) then
                    score = score - 2400
                end
            end
        end
    end

    if enemyCount > 0 then
        score = score + math.min(closestEnemy, enemyRadius * 2) * 0.25
    else
        score = score + 500
    end

    if teammateCount == 0 then score = score - 80 end

    for _, entity in ipairs(ents.FindInSphere(position, ZOMBIE_RADIUS)) do
        if IsValid(entity) and entity:IsNPC() then
            local className = string.lower(entity:GetClass() or "")
            if string.find(className, "zombie", 1, true)
                or string.find(className, "zombine", 1, true)
                or string.find(className, "headcrab", 1, true) then
                local distance = position:Distance(entity:GetPos())
                score = score - math.Remap(distance, 0, ZOMBIE_RADIUS, 1500, 100)
            end
        end
    end

    for _, death in ipairs(recentDeaths) do
        local age = CurTime() - death.time
        local distance = position:Distance(death.position)
        if distance < 1400 then
            local distancePenalty = math.Remap(distance, 0, 1400, 1100, 0)
            local ageScale = math.Clamp(1 - age / DEATH_MEMORY, 0, 1)
            score = score - distancePenalty * ageScale
        end
    end

    local sinceUse = CurTime() - (spawn.DMBLastUsedAt or -math.huge)
    if sinceUse < USE_MEMORY then
        score = score - math.Remap(sinceUse, 0, USE_MEMORY, 1200, 0)
    end

    for _, entity in ipairs(ents.FindInSphere(position, HAZARD_RADIUS)) do
        if IsValid(entity) and hazardClasses[entity:GetClass()] then
            local distance = position:Distance(entity:GetPos())
            score = score - math.Remap(distance, 0, HAZARD_RADIUS, 1800, 150)
        end
    end

    return score
end

function DMB.SelectSafeSpawn(ply, candidates)
    if not DMB.GetSettingBool("dmb_safe_spawns", true) then
        local fallback = candidates[math.random(#candidates)]
        if IsValid(fallback) then fallback.DMBLastUsedAt = CurTime() end
        return fallback
    end

    pruneRecentDeaths()

    local bestSpawn
    local bestScore = -math.huge
    for _, spawn in ipairs(candidates) do
        local score = scoreSpawn(ply, spawn)
        if score > bestScore then
            bestScore = score
            bestSpawn = spawn
        end
    end

    if not IsValid(bestSpawn) then
        bestSpawn = candidates[math.random(#candidates)]
    end

    if IsValid(bestSpawn) then
        bestSpawn.DMBLastUsedAt = CurTime()
        bestSpawn.DMBLastSafeScore = bestScore
    end

    return bestSpawn
end

hook.Add("PlayerDeath", "DMB_RecordRecentSpawnDeath", function(victim)
    if not IsValid(victim) then return end

    recentDeaths[#recentDeaths + 1] = {
        position = victim:GetPos(),
        time = CurTime(),
        team = victim:Team()
    }
    pruneRecentDeaths()
end)

hook.Add("PostCleanupMap", "DMB_ClearSafeSpawnHistory", function()
    table.Empty(recentDeaths)
end)
