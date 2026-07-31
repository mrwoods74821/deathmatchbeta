DMB = DMB or {}

DMB.Settings = {
    { name = "dmb_round_countdown_time", default = 10, min = 3, max = 60 },
    { name = "dmb_round_active_time", default = 600, min = 60, max = 3600 },
    { name = "dmb_round_result_time", default = 15, min = 15, max = 30 },
    { name = "dmb_score_limit", default = 0, min = 0, max = 500 },
    { name = "dmb_friendly_fire", default = 0, min = 0, max = 1, boolean = true },
    { name = "dmb_respawn_delay", default = 10, min = 1, max = 60 },
    { name = "dmb_spawn_protection_time", default = 1, min = 0, max = 10 },
    { name = "dmb_safe_spawns", default = 1, min = 0, max = 1, boolean = true },
    { name = "dmb_safe_spawn_enemy_radius", default = 2500, min = 500, max = 6000 },
    { name = "dmb_weapon_respawn_time", default = 120, min = 10, max = 600 },
    { name = "dmb_resource_respawn_time", default = 180, min = 10, max = 600 },
    { name = "dmb_zombie_respawn_time", default = 30, min = 30, max = 30 },
    { name = "dmb_zombie_enabled", default = 1, min = 0, max = 1, boolean = true },
    { name = "dmb_zombie_max", default = 24, min = 0, max = 128 },
    { name = "dmb_bots_enabled", default = 1, min = 0, max = 1, boolean = true },
    { name = "dmb_bots_target_players", default = 8, min = 0, max = 64 },
    { name = "dmb_bots_max", default = 8, min = 0, max = 32 },
    { name = "dmb_bots_difficulty", default = 2, min = 1, max = 3 },
    { name = "dmb_bots_think_rate", default = 0.10, min = 0.05, max = 0.50 },
    { name = "dmb_music_volume", default = 0.20, min = 0, max = 1 },
    { name = "dmb_show_round_results", default = 1, min = 0, max = 1, boolean = true },
    { name = "dmb_show_killfeed", default = 1, min = 0, max = 1, boolean = true },
    { name = "dmb_killfeed_time", default = 6, min = 2, max = 15 },
    { name = "dmb_show_spectator_hud", default = 1, min = 0, max = 1, boolean = true },
    { name = "dmb_aircraft_flyovers_enabled", default = 1, min = 0, max = 1, boolean = true },
    { name = "dmb_aircraft_flyover_helicopters_enabled", default = 1, min = 0, max = 1, boolean = true },
    { name = "dmb_aircraft_flyover_dropships_enabled", default = 1, min = 0, max = 1, boolean = true },
    { name = "dmb_aircraft_flyover_max_active", default = 2, min = 1, max = 2 },
    { name = "dmb_aircraft_flyover_min_interval", default = 90, min = 15, max = 900 },
    { name = "dmb_aircraft_flyover_max_interval", default = 180, min = 15, max = 1200 },
    { name = "dmb_aircraft_flyover_second_min_delay", default = 18, min = 15, max = 120 },
    { name = "dmb_aircraft_flyover_second_max_delay", default = 32, min = 15, max = 180 }
}

function DMB.FindSetting(name)
    for _, setting in ipairs(DMB.Settings or {}) do
        if setting.name == name then return setting end
    end
end

function DMB.GetSettingNumber(name, fallback)
    local setting = DMB.FindSetting(name)
    local convar = GetConVar(name)
    local value = convar and convar:GetFloat()
        or setting and tonumber(setting.default)
        or tonumber(fallback)
        or 0

    if setting then
        value = math.Clamp(value, tonumber(setting.min) or value, tonumber(setting.max) or value)
    end
    return value
end

function DMB.GetSettingBool(name, fallback)
    return DMB.GetSettingNumber(name, fallback and 1 or 0) >= 0.5
end
