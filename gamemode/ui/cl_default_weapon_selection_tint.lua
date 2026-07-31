DMB = DMB or {}

local tintedWeaponClasses = {
    weapon_bp_ar1 = true,
    weapon_bp_cocktail = true,
    weapon_bp_flaregun = true,
    weapon_bp_hmg1 = true,
    weapon_bp_hopwire = true,
    weapon_bp_iceaxe = true,
    weapon_bp_immolator = true,
    weapon_bp_oicw = true,
    weapon_bp_rlauncher = true,
    weapon_bp_shotgun = true,
    weapon_bp_smg2 = true,
    weapon_bp_smg3 = true,
    weapon_bp_sniper = true,
    weapon_hl2b_pistol_2002 = true,
    weapon_hl2b_slam_2002 = true,
    weapon_hl2b_stunstick_2002 = true,
    weapon_hl2b_frag_2002 = true
}

-- Clean up the removed custom selector after a clientside Lua reload.
hook.Remove("InitPostEntity", "DMB_CreateWeaponSelection")
hook.Remove("OnReloaded", "DMB_RecreateWeaponSelection")
hook.Remove("OnScreenSizeChanged", "DMB_ResizeWeaponSelection")
hook.Remove("Think", "DMB_AnimateWeaponSelection")
hook.Remove("HUDShouldDraw", "DMB_HideDefaultWeaponSelection")
hook.Remove("PlayerBindPress", "DMB_CustomWeaponSelectionBinds")
hook.Remove("PlayerSwitchWeapon", "DMB_TrackWeaponSelection")

if DMB.WeaponSelection and IsValid(DMB.WeaponSelection.panel) then
    DMB.WeaponSelection.panel:Remove()
end
DMB.WeaponSelection = nil

local function getTeamColor()
    local ply = LocalPlayer()
    if not IsValid(ply) then return color_white end

    local teamData = DMB.TeamData and DMB.TeamData[ply:Team()]
    local color = teamData and teamData.color or team.GetColor(ply:Team())
    if not IsColor(color) then return color_white end

    return color
end

local function drawTeamColoredSelection(self, x, y, wide, tall, alpha)
    local color = getTeamColor()
    surface.SetDrawColor(color.r, color.g, color.b, alpha)
    surface.SetTexture(self.WepSelectIcon)

    local bounce = 0
    if self.BounceWeaponIcon == true then
        bounce = math.sin(CurTime() * 10) * 5
    end

    y = y + 10
    x = x + 10
    wide = wide - 20

    surface.DrawTexturedRect(
        x + bounce,
        y - bounce,
        wide - bounce * 2,
        (wide / 2) + bounce
    )

    if self.DrawWeaponInfoBox ~= false and self.PrintWeaponInfo then
        self:PrintWeaponInfo(x + wide + 20, y + tall * 0.95, alpha)
    end
end

local function applyTintToStoredWeapons()
    for className in pairs(tintedWeaponClasses) do
        local stored = weapons.GetStored(className)
        if stored then
            stored.DrawWeaponSelection = drawTeamColoredSelection
        end
    end
end

local function applyTintToEntity(entity)
    if not IsValid(entity) or not tintedWeaponClasses[entity:GetClass()] then return end
    entity.DrawWeaponSelection = drawTeamColoredSelection
end

local function refreshTintedWeapons()
    applyTintToStoredWeapons()

    for _, entity in ipairs(ents.GetAll()) do
        applyTintToEntity(entity)
    end
end

applyTintToStoredWeapons()
hook.Add("InitPostEntity", "DMB_TintDefaultWeaponSelection", refreshTintedWeapons)
hook.Add("OnReloaded", "DMB_TintDefaultWeaponSelection", refreshTintedWeapons)
hook.Add("OnEntityCreated", "DMB_TintDefaultWeaponSelection", function(entity)
    timer.Simple(0, function()
        applyTintToEntity(entity)
    end)
end)
