game.AddParticles("particles/choreo_dog_v_strider.pcf")
game.AddParticles("particles/skybox_smoke.pcf")

local particleSystems = {
    "smoke_dog_v_strider_dropship",
    "skybox_smoke_04",
    "skybox_smoke_01",
    "skybox_haze_01"
}

for _, particleName in ipairs(particleSystems) do
    PrecacheParticleSystem(particleName)
end
