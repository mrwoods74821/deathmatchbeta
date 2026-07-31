local CROSSHAIR_TEXTURE_PATH = "hl1/sprites/crosshairs"
local CROSSHAIR_TEXTURE_X = 48
local CROSSHAIR_TEXTURE_Y = 24
local CROSSHAIR_TEXTURE_WIDTH = 24
local CROSSHAIR_TEXTURE_HEIGHT = 24
local RESISTANCE_CROSSHAIR_COLOR = Color(255, 180, 0, 255)
local COMBINE_CROSSHAIR_COLOR = Color(220, 45, 45, 255)

-- Per-weapon defaults describe the weapon's practical spread/aiming profile.
-- Individual SWEPs may override these with SWEP.DMBCrosshairScale.
local weaponScales = {
    weapon_bp_ar1 = 1.00,
    weapon_bp_cocktail = 1.15,
    weapon_bp_flaregun = 1.05,
    weapon_bp_hmg1 = 1.20,
    weapon_bp_hopwire = 1.15,
    weapon_bp_iceaxe = 0.85,
    weapon_bp_immolator = 1.25,
    weapon_bp_oicw = 1.00,
    weapon_bp_rlauncher = 0.95,
    weapon_bp_shotgun = 1.55,
    weapon_bp_smg2 = 1.10,
    weapon_bp_smg3 = 1.15,
    weapon_bp_sniper = 0.72,
    weapon_hl2b_pistol_2002 = 0.92,
    weapon_hl2b_slam_2002 = 1.20,
    weapon_hl2b_stunstick_2002 = 0.85,
    weapon_hl2b_frag_2002 = 1.15
}

local crosshairTexture = surface.GetTextureID(CROSSHAIR_TEXTURE_PATH)
local textureWidth
local textureHeight

local function getTextureSize()
    if textureWidth and textureHeight then
        return textureWidth, textureHeight
    end

    textureWidth, textureHeight = surface.GetTextureSize(crosshairTexture)
    return textureWidth, textureHeight
end

local function getFallbackWeaponScale(weapon)
    if not IsValid(weapon) then return 1 end

    local primary = weapon.Primary or {}
    local cone = tonumber(primary.Cone) or tonumber(primary.Spread) or 0
    local projectiles = math.max(tonumber(primary.NumShots) or 1, 1)
    local coneBonus = math.Clamp(cone * 4, 0, 0.35)
    local projectileBonus = math.Clamp((projectiles - 1) * 0.04, 0, 0.3)

    return 1 + coneBonus + projectileBonus
end

local function getWeaponScale(weapon)
    if not IsValid(weapon) then return 1 end

    local explicitScale = tonumber(weapon.DMBCrosshairScale)
    if explicitScale then
        return math.Clamp(explicitScale, 0.5, 2.5)
    end

    return weaponScales[weapon:GetClass()] or getFallbackWeaponScale(weapon)
end

local function getCrosshairColor(ply)
    if ply:Team() == TEAM_COMBINE then
        return COMBINE_CROSSHAIR_COLOR
    end

    return RESISTANCE_CROSSHAIR_COLOR
end

hook.Add("HUDShouldDraw", "DMB_HideEngineCrosshair", function(name)
    if name == "CHudCrosshair" then
        return false
    end
end)

hook.Add("HUDPaint", "DMB_DrawHL2BCrosshair", function()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end
    if gui.IsGameUIVisible() then return end

    local weapon = ply:GetActiveWeapon()
    if IsValid(weapon) and weapon.DMBHideCrosshair == true then return end

    local sourceWidth, sourceHeight = getTextureSize()
    if sourceWidth <= 0 or sourceHeight <= 0 then return end

    local scale = getWeaponScale(weapon)
    local width = CROSSHAIR_TEXTURE_WIDTH * scale
    local height = CROSSHAIR_TEXTURE_HEIGHT * scale
    local x = ScrW() * 0.5 - width * 0.5
    local y = ScrH() * 0.5 - height * 0.5 + 1

    surface.SetDrawColor(getCrosshairColor(ply))
    surface.SetTexture(crosshairTexture)
    surface.DrawTexturedRectUV(
        x,
        y,
        width,
        height,
        CROSSHAIR_TEXTURE_X / sourceWidth,
        CROSSHAIR_TEXTURE_Y / sourceHeight,
        (CROSSHAIR_TEXTURE_X + CROSSHAIR_TEXTURE_WIDTH) / sourceWidth,
        (CROSSHAIR_TEXTURE_Y + CROSSHAIR_TEXTURE_HEIGHT) / sourceHeight
    )
end)
