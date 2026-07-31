DeriveGamemode("sandbox")

GM.Name = "Deathmatch Beta"
GM.Author = "Elijah"
GM.Email = ""
GM.Website = ""
GM.TeamBased = true

include("config/sh_playermodels.lua")
include("config/sh_module_manifest.lua")

for _, addonFile in ipairs(DMB.ModuleFiles.shared) do
    include(addonFile)
end

TEAM_RESISTANCE = 1
TEAM_COMBINE = 2

DMB = DMB or {}
DMB.TeamData = {
    [TEAM_RESISTANCE] = {
        name = "Resistance",
        color = Color(255, 210, 35)
    },
    [TEAM_COMBINE] = {
        name = "Combine",
        color = Color(220, 45, 45)
    }
}

DMB.ClassData = {
    citizen = {
        name = "Citizen",
        team = TEAM_RESISTANCE,
        models = { "models/player/thefunnymann/gritty/gasmask_pm.mdl" },
        skin = 0,
        armor = 0,
        weapons = { "weapon_bp_smg2", "weapon_hl2b_pistol_2002", "weapon_bp_cocktail" },
        ammo = { bp_medium = 90, bp_molotov = 2, Pistol = 36 }
    },
    refugee = {
        name = "Refugee",
        team = TEAM_RESISTANCE,
        models = { "models/player/thefunnymann/gritty/gasmask_pm.mdl" },
        skin = 1,
        armor = 0,
        weapons = { "weapon_bp_smg3", "weapon_hl2b_pistol_2002", "weapon_bp_cocktail" },
        ammo = { bp_small = 120, bp_molotov = 2, Pistol = 36 }
    },
    conscript = {
        name = "Conscript",
        team = TEAM_RESISTANCE,
        models = {
            "models/player/group04c/female_01.mdl",
            "models/player/group04c/female_02.mdl",
            "models/player/group04c/female_03.mdl",
            "models/player/group04c/female_04.mdl",
            "models/player/group04c/female_06.mdl",
            "models/player/group04c/female_07.mdl",
            "models/player/group04c/male_01.mdl",
            "models/player/group04c/male_02.mdl",
            "models/player/group04c/male_03.mdl",
            "models/player/group04c/male_04.mdl",
            "models/player/group04c/male_05.mdl",
            "models/player/group04c/male_06.mdl",
            "models/player/group04c/male_07.mdl",
            "models/player/group04c/male_08.mdl",
            "models/player/group04c/male_09.mdl"
        },
        skin = 0,
        armor = 50,
        weapons = { "weapon_bp_ar1", "weapon_hl2b_slam_2002" },
        ammo = { bp_medium = 75, SLAM = 3 }
    },
    metropolice = {
        name = "Metropolice",
        team = TEAM_COMBINE,
        models = { "models/player/ff37tc_police.mdl" },
        skin = 0,
        armor = 65,
        weapons = { "weapon_bp_smg3", "weapon_hl2b_pistol_2002", "weapon_hl2b_stunstick_2002" },
        ammo = { bp_small = 120, Pistol = 36 }
    },
    infantry = {
        name = "Infantry",
        team = TEAM_COMBINE,
        models = { "models/player/combine_soldier_hydra_pm.mdl" },
        skin = 0,
        armor = 75,
        weapons = { "weapon_bp_oicw", "weapon_hl2b_frag_2002" },
        ammo = { bp_medium = 90, Grenade = 3 }
    },
    breacher = {
        name = "Breacher",
        team = TEAM_COMBINE,
        models = { "models/player/combine_soldier_hydra_pm.mdl" },
        skin = 1,
        armor = 75,
        weapons = { "weapon_bp_shotgun", "weapon_hl2b_frag_2002" },
        ammo = { bp_shotgun = 24, Grenade = 3 }
    }
}

DMB.ClassesByTeam = {
    [TEAM_RESISTANCE] = { "citizen", "refugee", "conscript" },
    [TEAM_COMBINE] = { "metropolice", "infantry", "breacher" }
}

function DMB.GetClassData(classID)
    return DMB.ClassData[classID]
end

function GM:CreateTeams()
    team.SetUp(TEAM_RESISTANCE, DMB.TeamData[TEAM_RESISTANCE].name, DMB.TeamData[TEAM_RESISTANCE].color, true)
    team.SetUp(TEAM_COMBINE, DMB.TeamData[TEAM_COMBINE].name, DMB.TeamData[TEAM_COMBINE].color, true)
end

-- The base gamemode applies DSP preset 35 here, which is the default
-- high-pitched ringing effect for explosive damage.
function GM:OnDamagedByExplosion() end

function DMB.IsPlayerSpawnProtected(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return false end

    local endsAt = tonumber(ply.DMBSpawnProtectionEndsAt) or 0
    if ply.DMBSpawnProtected and endsAt > CurTime() then
        return true
    end

    if SERVER and ply.DMBSpawnProtected then
        if DMB.CancelSpawnProtection then
            DMB.CancelSpawnProtection(ply, false)
        else
            ply.DMBSpawnProtected = false
            ply.DMBSpawnProtectionEndsAt = nil
            if DMB.RefreshPlayerFreeze then DMB.RefreshPlayerFreeze(ply) end
        end
    end
    return false
end

function GM:PlayerShouldTakeDamage(victim, attacker)
    if DMB.IsPlayerSpawnProtected(victim) then
        return false
    end

    if IsValid(attacker) and attacker:IsPlayer() and attacker ~= victim and attacker:Team() == victim:Team() then
        return DMB.GetSettingBool and DMB.GetSettingBool("dmb_friendly_fire", false) or false
    end

    return true
end

hook.Remove("ShouldCollide", "DMB_PlayerPassThrough")

if SERVER then
    local function restoreNormalPlayerCollision(ply)
        if not IsValid(ply) or not ply:IsPlayer() then return end

        -- Player/player ShouldCollide overrides also affect bullets and other
        -- combat traces. Use normal player collision so PvP and bot damage work.
        ply:SetCustomCollisionCheck(false)
        ply:SetCollisionGroup(COLLISION_GROUP_PLAYER)
        ply:SetAvoidPlayers(false)
        ply:CollisionRulesChanged()
    end

    hook.Add("PlayerInitialSpawn", "DMB_EnablePlayerPassThrough", restoreNormalPlayerCollision)
    hook.Add("PlayerSpawn", "DMB_RefreshPlayerPassThroughOnSpawn", function(ply)
        timer.Simple(0, function()
            restoreNormalPlayerCollision(ply)
        end)
    end)
    hook.Add("OnReloaded", "DMB_RefreshPlayerPassThrough", function()
        for _, ply in ipairs(player.GetAll()) do
            restoreNormalPlayerCollision(ply)
        end
    end)

    timer.Simple(0, function()
        for _, ply in ipairs(player.GetAll()) do
            restoreNormalPlayerCollision(ply)
        end
    end)
end

-- Sandbox is the inherited base, but its construction and editing surface is disabled.
function GM:CanTool() return false end
function GM:CanProperty() return false end
function GM:CanDrive() return false end
function GM:CanEditVariable() return false end
function GM:PlayerNoClip() return false end
function GM:PhysgunPickup() return false end
function GM:GravGunPunt() return false end
function GM:GravGunPickupAllowed() return false end
function GM:PlayerSpawnObject() return false end
function GM:PlayerSpawnRagdoll() return false end
function GM:PlayerSpawnProp() return false end
function GM:PlayerSpawnEffect() return false end
function GM:PlayerSpawnVehicle() return false end
function GM:PlayerSpawnSWEP() return false end
function GM:PlayerGiveSWEP() return false end
function GM:PlayerSpawnSENT() return false end
function GM:PlayerSpawnNPC() return false end
function GM:OnPhysgunReload() return false end
function GM:CanPlayerSuicide() return true end
function GM:PlayerSwitchFlashlight() return true end
