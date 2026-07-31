if CLIENT then
    local particleFiles = {
        "particles/blood_impact.pcf",
        "particles/antlion_blood.pcf",
        "particles/water_impact.pcf",
        "particles/devtest.pcf"
    }

    for _, particleFile in ipairs(particleFiles) do
        game.AddParticles(particleFile)
    end

    -- v_0icw.mdl fires these compiled particle events directly.
    -- Registering devtest.pcf alone is insufficient until the systems are precached.
    PrecacheParticleSystem("weapon_muzzle_flash_assaultrifl3")
    PrecacheParticleSystem("weapon_muzzle_smoke")
end
