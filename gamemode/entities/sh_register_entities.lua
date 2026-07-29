DMB = DMB or {}

local entityDefinitions = {
    { class = "bp_flare_ammo", init = true, client = true },
    { class = "bp_hopwire_ammo", init = true, client = true },
    { class = "bp_immolator_ammo", init = true, client = true },
    { class = "bp_large_ammo", init = true, client = true },
    { class = "bp_medium_ammo", init = true, client = true },
    { class = "bp_molotov_ammo", init = true, client = true },
    { class = "bp_rocket_ammo", init = true, client = true },
    { class = "bp_shotgun_ammo", init = true, client = true },
    { class = "bp_small_ammo", init = true, client = true },
    { class = "bp_sniper_ammo", init = true, client = true },
    { class = "headcrabbonemerge", init = false, client = false },
    { class = "sent_bp_hopwire", init = true, client = true },
    { class = "sent_bp_molotov", init = true, client = true },
    { class = "sent_bp_rpgpiercing", init = true, client = true },
    { class = "sent_spectate", init = false, client = false },
    { class = "takeoveranimation", init = false, client = false },
    { class = "takeoverhitbox", init = false, client = false },
}

local function registerEntity(definition)
    local previousENT = ENT
    ENT = {}

    local basePath = "scripted/" .. definition.class .. "/"
    include(basePath .. "shared.lua")

    if SERVER and definition.init then
        include(basePath .. "init.lua")
    elseif CLIENT and definition.client then
        include(basePath .. "cl_init.lua")
    end

    if ENT.Base == "base_gmodentity" then
        ENT.Base = "base_anim"
    end
    ENT.Base = ENT.Base or "base_anim"
    ENT.ClassName = definition.class
    ENT.Spawnable = false
    ENT.AdminSpawnable = false
    scripted_ents.Register(ENT, definition.class)
    ENT = previousENT
end

for _, definition in ipairs(entityDefinitions) do
    registerEntity(definition)
end
