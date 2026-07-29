DMB = DMB or {}
DMB.Steam2004SkinName = "Steam 2004"

include("steamgreen.lua")
include("dproperties.lua")
include("uiskinmgr_controls.lua")

function GM:ForceDermaSkin()
    return DMB.Steam2004SkinName
end

hook.Add("ForceDermaSkin", "DMB_Steam2004Skin", function()
    return DMB.Steam2004SkinName
end)

local function forceSteam2004Skin()
    if derma.GetNamedSkin and not derma.GetNamedSkin(DMB.Steam2004SkinName) then return end
    if derma.RefreshSkins then
        derma.RefreshSkins()
    end

    for _, panel in ipairs(vgui.GetAll()) do
        if IsValid(panel) and panel.SetSkin then
            panel:SetSkin(DMB.Steam2004SkinName)
        end
    end
end

forceSteam2004Skin()
timer.Simple(0, forceSteam2004Skin)
hook.Add("InitPostEntity", "DMB_ForceSteam2004Skin", forceSteam2004Skin)
hook.Add("OnReloaded", "DMB_ForceSteam2004Skin", function()
    timer.Simple(0, forceSteam2004Skin)
end)
