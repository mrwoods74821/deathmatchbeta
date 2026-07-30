DMB = DMB or {}

DMB.ModeOrder = {
    "tdm",
    "ctf",
    "domination",
    "koth"
}

DMB.Modes = {
    tdm = {
        id = "tdm",
        name = "Team Deathmatch",
        shortName = "TDM",
        description = "Score by eliminating players on the opposing team.",
        implemented = true
    },
    ctf = {
        id = "ctf",
        name = "Capture the Flag",
        shortName = "CTF",
        description = "Steal the opposing flag and return it to your base.",
        implemented = false
    },
    domination = {
        id = "domination",
        name = "Domination",
        shortName = "DOM",
        description = "Control multiple authored points to build team score.",
        implemented = false
    },
    koth = {
        id = "koth",
        name = "King of the Hill",
        shortName = "KOTH",
        description = "Hold one hill selected from the map's shared control points.",
        implemented = false
    }
}

DMB.TeamSpawnPointOrder = {
    "ctf_resistance_spawn",
    "ctf_combine_spawn"
}

DMB.TeamSpawnPointKinds = {
    ctf_resistance_spawn = {
        id = "ctf_resistance_spawn",
        mode = "ctf",
        teamKey = "resistance",
        label = "Resistance Player Spawn",
        shortLabel = "Resistance Spawn",
        color = Color(255, 210, 35)
    },
    ctf_combine_spawn = {
        id = "ctf_combine_spawn",
        mode = "ctf",
        teamKey = "combine",
        label = "Combine Player Spawn",
        shortLabel = "Combine Spawn",
        color = Color(220, 45, 45)
    }
}

DMB.ObjectivePointOrder = {
    "ctf_resistance_flag",
    "ctf_combine_flag",
    "domination_point"
}

DMB.ControlPointCaptureRadius = 192
DMB.ControlPointCaptureHeight = 128
DMB.ControlPointCaptureTime = 10
DMB.ControlPointRingFadeNear = 450
DMB.ControlPointRingFadeFar = 1400
DMB.ControlPointOwnerColors = {
    neutral = Color(145, 150, 145),
    resistance = Color(255, 210, 35),
    combine = Color(220, 45, 45)
}

DMB.ObjectivePointKinds = {
    ctf_resistance_flag = {
        id = "ctf_resistance_flag",
        mode = "ctf",
        label = "CTF — Resistance Flag",
        shortLabel = "Resistance Flag",
        model = "models/combine_flags/combine_flags.mdl",
        material = "models/debug/debugwhite",
        maxCount = 1,
        teamKey = "resistance",
        color = Color(255, 210, 35)
    },
    ctf_combine_flag = {
        id = "ctf_combine_flag",
        mode = "ctf",
        label = "CTF — Combine Flag",
        shortLabel = "Combine Flag",
        model = "models/combine_flags/combine_flags.mdl",
        material = "models/debug/debugwhite",
        maxCount = 1,
        teamKey = "combine",
        color = Color(220, 45, 45)
    },
    domination_point = {
        id = "domination_point",
        mode = "domination",
        modes = {
            domination = true,
            koth = true
        },
        label = "Control Point",
        shortLabel = "Control Point",
        model = "models/combine_statue/combine_statue.mdl",
        color = Color(105, 190, 255)
    }
}

function DMB.GetModeDefinition(modeID)
    return DMB.Modes[tostring(modeID or "")]
end

function DMB.NormalizeModeID(modeID)
    modeID = string.lower(tostring(modeID or ""))
    return DMB.Modes[modeID] and modeID or "tdm"
end

function DMB.GetOrderedModeIDs()
    return table.Copy(DMB.ModeOrder)
end

function DMB.GetTeamSpawnPointDefinition(kindID)
    return DMB.TeamSpawnPointKinds[tostring(kindID or "")]
end

function DMB.IsTeamSpawnPointKind(kindID)
    return DMB.GetTeamSpawnPointDefinition(kindID) ~= nil
end

function DMB.GetOrderedTeamSpawnPointKinds()
    local definitions = {}

    for _, kindID in ipairs(DMB.TeamSpawnPointOrder) do
        local definition = DMB.TeamSpawnPointKinds[kindID]
        if definition then
            definitions[#definitions + 1] = definition
        end
    end

    return definitions
end

function DMB.NormalizeTeamKey(teamValue)
    if teamValue == 1 or teamValue == "1" then return "resistance" end
    if teamValue == 2 or teamValue == "2" then return "combine" end

    teamValue = string.lower(tostring(teamValue or ""))
    if teamValue == "resistance" or teamValue == "combine" then
        return teamValue
    end

    return nil
end

function DMB.NormalizeControlPointOwner(ownerValue)
    return DMB.NormalizeTeamKey(ownerValue) or "neutral"
end

function DMB.GetControlPointOwnerColor(ownerValue)
    local ownerKey = DMB.NormalizeControlPointOwner(ownerValue)
    return DMB.ControlPointOwnerColors[ownerKey] or DMB.ControlPointOwnerColors.neutral
end

function DMB.NormalizeObjectivePointKind(kindID)
    kindID = tostring(kindID or "")

    if kindID == "koth_point" then
        return "domination_point"
    end

    return kindID
end

function DMB.GetObjectivePointDefinition(kindID)
    return DMB.ObjectivePointKinds[DMB.NormalizeObjectivePointKind(kindID)]
end

function DMB.IsObjectivePointKind(kindID)
    return DMB.GetObjectivePointDefinition(kindID) ~= nil
end

function DMB.ObjectivePointSupportsMode(kindID, modeID)
    local definition = DMB.GetObjectivePointDefinition(kindID)
    if not definition then return false end

    modeID = string.lower(tostring(modeID or ""))

    if definition.modes then
        return definition.modes[modeID] == true
    end

    return definition.mode == modeID
end

function DMB.GetOrderedObjectivePointKinds()
    local definitions = {}

    for _, kindID in ipairs(DMB.ObjectivePointOrder) do
        local definition = DMB.ObjectivePointKinds[kindID]
        if definition then
            definitions[#definitions + 1] = definition
        end
    end

    return definitions
end
