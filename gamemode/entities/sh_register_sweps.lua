DMB = DMB or {}

local weaponDefinitions = {
    { class = "weapon_bp_ar1", init = false, client = false },
    { class = "weapon_bp_cocktail", init = false, client = false },
    { class = "weapon_bp_flaregun", init = false, client = false },
    { class = "weapon_bp_hmg1", init = false, client = false },
    { class = "weapon_bp_hopwire", init = true, client = true },
    { class = "weapon_bp_iceaxe", init = false, client = false },
    { class = "weapon_bp_immolator", init = false, client = false },
    { class = "weapon_bp_oicw", init = false, client = false },
    { class = "weapon_bp_rlauncher", init = true, client = true },
    { class = "weapon_bp_shotgun", init = false, client = false },
    { class = "weapon_bp_smg2", init = false, client = false },
    { class = "weapon_bp_smg3", init = false, client = false },
    { class = "weapon_bp_sniper", init = false, client = false },
    { class = "weapon_hl2b_pistol_2002", init = false, client = false },
    { class = "weapon_hl2b_slam_2002", init = false, client = false },
    { class = "weapon_hl2b_stunstick_2002", init = false, client = false },
    { class = "weapon_hl2b_frag_2002", init = false, client = false },
}

local function registerWeapon(definition)
    local previousSWEP = SWEP
    SWEP = {
        Primary = {},
        Secondary = {}
    }

    local basePath = "sweps/" .. definition.class .. "/"
    include(basePath .. "shared.lua")

    if SERVER and definition.init then
        include(basePath .. "init.lua")
    elseif CLIENT and definition.client then
        include(basePath .. "cl_init.lua")
    end

    SWEP.Base = SWEP.Base or "weapon_base"
    SWEP.ClassName = definition.class
    SWEP.UseHands = false
    SWEP.DrawCrosshair = false
    weapons.Register(SWEP, definition.class)
    SWEP = previousSWEP
end

for _, definition in ipairs(weaponDefinitions) do
    registerWeapon(definition)
end
