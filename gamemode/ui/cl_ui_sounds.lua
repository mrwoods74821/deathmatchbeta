DMB = DMB or {}

local SOUND_HOVER = "ui/buttonrollover.wav"
local SOUND_CLICK = "ui/buttonclickrelease.wav"
local hoveredControl

local clickableClasses = {
    DButton = true,
    DImageButton = true,
    DMenuOption = true,
    DCheckBox = true,
    DCheckBoxLabel = true,
    DComboBox = true,
    DTab = true,
    DTree_Node = true,
    DExpandButton = true
}

local function isEnabled(panel)
    if not IsValid(panel) then return false end
    if panel.IsEnabled and not panel:IsEnabled() then return false end
    if panel.IsVisible and not panel:IsVisible() then return false end
    return true
end

local function clickableAncestor(panel)
    local current = panel

    for _ = 1, 8 do
        if not IsValid(current) then return nil end

        local className = current.GetClassName and current:GetClassName() or ""
        if (clickableClasses[className] or isfunction(current.DoClick)) and isEnabled(current) then
            return current
        end

        current = current:GetParent()
    end

    return nil
end

hook.Add("Think", "DMB_DermaHoverSounds", function()
    local control = clickableAncestor(vgui.GetHoveredPanel())
    if control == hoveredControl then return end

    hoveredControl = control
    if IsValid(control) then
        surface.PlaySound(SOUND_HOVER)
    end
end)

hook.Add("VGUIMousePressed", "DMB_DermaClickSounds", function(panel, mouseCode)
    if mouseCode ~= MOUSE_LEFT then return end

    local control = clickableAncestor(panel or vgui.GetHoveredPanel())
    if IsValid(control) then
        surface.PlaySound(SOUND_CLICK)
    end
end)

hook.Add("OnReloaded", "DMB_ResetDermaSoundHover", function()
    hoveredControl = nil
end)
