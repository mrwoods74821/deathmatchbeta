local NET_SPAWN_PROTECTION = "DMB_SpawnProtectionState"
local NET_WEAPON_LOST = "DMB_WeaponLostWarning"

local spawnLock = {
    active = false
}

net.Receive(NET_SPAWN_PROTECTION, function()
    local active = net.ReadBool()

    if active then
        spawnLock.active = true
        net.ReadAngle()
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
end)

local function isMovementFrozen()
    if spawnLock.active then return true end

    local phase = GetGlobalString("DMB_RoundPhase", "")
    return phase == "countdown" or phase == "results"
end

hook.Add("SetupMove", "DMB_StopFrozenPredictedMovement", function(ply, movement)
    if ply ~= LocalPlayer() or not isMovementFrozen() then return end

    movement:SetForwardSpeed(0)
    movement:SetSideSpeed(0)
    movement:SetUpSpeed(0)
    movement:SetVelocity(vector_origin)
    ply:SetLocalVelocity(vector_origin)
end)
