include("shared.lua")

for _, addonFile in ipairs(DMB.ModuleFiles.client) do
    include(addonFile)
end

include("ui/cl_beta_hud.lua")
include("client/cl_restrictions.lua")
