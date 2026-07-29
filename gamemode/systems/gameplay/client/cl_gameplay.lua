local NET_SPAWN_PROTECTION = "DMB_SpawnProtectionState"
local NET_WEAPON_LOST = "DMB_WeaponLostWarning"

local spawnLock = {
    active = false,
    angles = angle_zero
}

local function enforceCrosshair()
    local crosshair = GetConVar("crosshair")
    if crosshair and crosshair:GetInt() ~= 1 then
        RunConsoleCommand("crosshair", "1")
    end
end

timer.Simple(0, enforceCrosshair)
hook.Add("InitPostEntity", "DMB_ForceCrosshair", enforceCrosshair)
hook.Add("OnReloaded", "DMB_ForceCrosshair", enforceCrosshair)
timer.Create("DMB_ForceCrosshair", 2, 0, enforceCrosshair)

net.Receive(NET_SPAWN_PROTECTION, function()
    local active = net.ReadBool()

    if active then
        spawnLock.active = true
        spawnLock.angles = net.ReadAngle()
        return
    end

    local playEndSound = net.ReadBool()
    spawnLock.active = false

    if playEndSound then
        surface.PlaySound("buttons/combine_button7.wav")
    end
end)

net.Receive(NET_WEAPON_LOST, function()
    surface.PlaySound("common/warning.wav")
end)

hook.Add("CreateMove", "DMB_LockSpawnProtectionInput", function(command)
    if not spawnLock.active then return end

    command:ClearMovement()
    command:ClearButtons()
    command:SetViewAngles(spawnLock.angles)
end)
