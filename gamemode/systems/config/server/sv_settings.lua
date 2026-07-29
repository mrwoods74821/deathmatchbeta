DMB = DMB or {}

for _, setting in ipairs(DMB.Settings or {}) do
    if not GetConVar(setting.name) then
        CreateConVar(
            setting.name,
            tostring(setting.default),
            bit.bor(FCVAR_ARCHIVE, FCVAR_NOTIFY, FCVAR_REPLICATED),
            "Deathmatch Beta setting",
            setting.min,
            setting.max
        )
    end
end

local function requireAdmin(ply)
    if not IsValid(ply) then return true end
    if ply:IsAdmin() then return true end
    ply:ChatPrint("[Deathmatch Beta] Administrator access required.")
    return false
end

local function notify(ply, message)
    if IsValid(ply) then
        ply:ChatPrint("[Deathmatch Beta] " .. message)
    else
        print("[Deathmatch Beta] " .. message)
    end
end

concommand.Add("dmb_round_force_start", function(ply)
    if not requireAdmin(ply) then return end
    if DMB.BeginActiveRound then
        DMB.BeginActiveRound(true)
        notify(ply, "Forced the active round to start.")
    end
end)

concommand.Add("dmb_round_force_end", function(ply)
    if not requireAdmin(ply) then return end
    if DMB.EndRound and DMB.EndRound("admin") then
        notify(ply, "Ended the active round.")
    else
        notify(ply, "There is no active round to end.")
    end
end)

concommand.Add("dmb_spawns_reload", function(ply)
    if not requireAdmin(ply) then return end
    if DMB.ReloadAuthoredWorld then
        DMB.ReloadAuthoredWorld()
        notify(ply, "Reloaded the current map configuration.")
    end
end)

concommand.Add("dmb_spawns_validate", function(ply)
    if not requireAdmin(ply) then return end
    if DMB.ValidateAuthoredWorld then
        DMB.ValidateAuthoredWorld(ply)
    end
end)

concommand.Add("dmb_spawns_export", function(ply)
    if not requireAdmin(ply) then return end
    if DMB.ExportAuthoredWorld then
        local path, reason = DMB.ExportAuthoredWorld()
        notify(ply, path and ("Exported map configuration to data/" .. path) or (reason or "Export failed."))
    end
end)

concommand.Add("dmb_spawns_import", function(ply, _, args)
    if not requireAdmin(ply) then return end
    local name = tostring(args[1] or "")
    if DMB.ImportAuthoredWorld then
        local ok, reason = DMB.ImportAuthoredWorld(name)
        notify(ply, ok and "Imported and reloaded the map configuration." or (reason or "Import failed."))
    end
end)

concommand.Add("dmb_spawns_invalid", function(ply)
    if not requireAdmin(ply) then return end
    if DMB.ReportInvalidAuthoredPoints then
        DMB.ReportInvalidAuthoredPoints(ply)
    end
end)

concommand.Add("dmb_managed_counts", function(ply)
    if not requireAdmin(ply) then return end
    if DMB.ReportManagedCounts then
        DMB.ReportManagedCounts(ply)
    end
end)

concommand.Add("dmb_zombies_clear", function(ply)
    if not requireAdmin(ply) then return end
    if DMB.RemoveManagedZombies then
        DMB.RemoveManagedZombies(true)
        notify(ply, "Removed all managed zombies and reset their timers.")
    end
end)

concommand.Add("dmb_bots_refresh", function(ply)
    if not requireAdmin(ply) then return end
    if DMB.RefreshManagedBots then
        DMB.RefreshManagedBots(true)
        notify(ply, "Refreshed the managed bot quota.")
    end
end)
