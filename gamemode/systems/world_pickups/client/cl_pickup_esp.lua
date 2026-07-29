DMB = DMB or {}
DMB.SpawnEditor = DMB.SpawnEditor or {}

local colors = {
    weapon = Color(70, 210, 255),
    ammo = Color(255, 210, 70),
    health = Color(80, 255, 110),
    armor = Color(90, 150, 255),
    zombie = Color(255, 125, 70)
}

local prefixes = {
    weapon = "WEAPON",
    ammo = "AMMO",
    health = "HEALTH",
    armor = "ARMOR",
    zombie = "ZOMBIE"
}

local cached = {}

local function editorIsActive()
    return DMB.SpawnEditor
        and isfunction(DMB.SpawnEditor.IsActive)
        and DMB.SpawnEditor.IsActive()
end

local function refreshCache()
    cached = {}

    if not editorIsActive() then return end

    for _, entity in ipairs(ents.GetAll()) do
        if entity:GetNWBool("DMB_ManagedPickup", false)
            or entity:GetNWBool("DMB_ManagedZombie", false) then
            cached[#cached + 1] = entity
        end
    end
end

timer.Create("DMB_PickupESPRefresh", 0.35, 0, refreshCache)
hook.Add("InitPostEntity", "DMB_PickupESPRefresh", refreshCache)
hook.Add("OnReloaded", "DMB_PickupESPRefresh", refreshCache)

hook.Add("PreDrawHalos", "DMB_PickupESPHalos", function()
    if not editorIsActive() then return end

    local grouped = {
        weapon = {},
        ammo = {},
        health = {},
        armor = {},
        zombie = {}
    }

    for _, entity in ipairs(cached) do
        if IsValid(entity) then
            local kind = entity:GetNWString("DMB_PickupKind", "ammo")
            grouped[kind] = grouped[kind] or {}
            grouped[kind][#grouped[kind] + 1] = entity
        end
    end

    for kind, entities in pairs(grouped) do
        if #entities > 0 then
            halo.Add(entities, colors[kind] or color_white, 2, 2, 1, true, true)
        end
    end
end)

hook.Add("HUDPaint", "DMB_PickupESPLabels", function()
    if not editorIsActive() then return end

    local localPlayer = LocalPlayer()
    if not IsValid(localPlayer) then return end

    for _, entity in ipairs(cached) do
        if IsValid(entity) then
            local screen = entity:WorldSpaceCenter():ToScreen()
            if screen.visible then
                local kind = entity:GetNWString("DMB_PickupKind", "ammo")
                local label = entity:GetNWString("DMB_PickupLabel", entity:GetClass())
                local slot = entity:GetNWInt("DMB_PickupSlot", 0)
                local distance = math.floor(localPlayer:GetPos():Distance(entity:GetPos()))
                local color = colors[kind] or color_white
                local text = string.format("[%s] %s  #%d  %du", prefixes[kind] or string.upper(kind), label, slot, distance)

                draw.SimpleTextOutlined(
                    text,
                    "DermaDefaultBold",
                    screen.x,
                    screen.y,
                    color,
                    TEXT_ALIGN_CENTER,
                    TEXT_ALIGN_CENTER,
                    1,
                    Color(0, 0, 0, 230)
                )
            end
        end
    end
end)
