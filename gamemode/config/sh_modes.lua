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

DMB.ObjectivePointOrder = {
    "ctf_resistance_flag",
    "ctf_combine_flag",
    "domination_point"
}

DMB.ObjectivePointKinds = {
    ctf_resistance_flag = {
        id = "ctf_resistance_flag",
        mode = "ctf",
        label = "CTF — Resistance Flag",
        shortLabel = "Resistance Flag",
        model = "models/combine_flags/combine_flags.mdl",
        maxCount = 1,
        teamKey = "resistance",
        color = Color(243, 207, 25)
    },
    ctf_combine_flag = {
        id = "ctf_combine_flag",
        mode = "ctf",
        label = "CTF — Combine Flag",
        shortLabel = "Combine Flag",
        model = "models/combine_flags/combine_flags.mdl",
        maxCount = 1,
        teamKey = "combine",
        color = Color(232, 55, 55)
    },
    domination_point = {
        id = "domination_point",
        mode = "domination",
        modes = {
            domination = true,
            koth = true
        },
        label = "Domination Control Point",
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
