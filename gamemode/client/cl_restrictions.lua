local blockedCommands = {
    "gm_spawn", "gmod_spawnnpc", "gm_spawnsent", "gm_giveswep", "gm_spawnswep",
    "gm_spawnvehicle", "gm_save", "spawnmenu_reload", "dupe_show",
    "open_playermodel_selector", "gmod_noclip"
}

for _, commandName in ipairs(blockedCommands) do
    concommand.Remove(commandName)
end

function GM:SpawnMenuEnabled() return false end
function GM:SpawnMenuOpen() return false end
function GM:ContextMenuEnabled() return false end
function GM:ContextMenuOpen() return false end
hook.Remove("PopulateToolMenu", "AddSubCategory")
hook.Remove("PopulateToolMenu", "addtakeoversettings")
hook.Remove("AddToolMenuCategories", "addtakeovercategory")

hook.Add("HUDShouldDraw", "DMB_HideSandboxHUD", function(name)
    if name == "CHudVoiceStatus" then return false end
end)
