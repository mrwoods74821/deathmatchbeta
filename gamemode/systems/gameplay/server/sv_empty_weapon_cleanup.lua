DMB = DMB or {}

local CHECK_INTERVAL = 0.1
local EMPTY_CONFIRMATION_TIME = 0.2
local EQUIP_GRACE_TIME = 0.75

local throwableWeaponClasses = {
    weapon_bp_cocktail = true,
    weapon_bp_hopwire = true
}

local function getPrimaryAmmoName(weapon)
    local primary = weapon.Primary
    if not istable(primary) then return nil end

    local ammoName = primary.Ammo
    if not isstring(ammoName) or ammoName == "" or string.lower(ammoName) == "none" then
        return nil
    end

    return ammoName
end

local function throwableIsEmpty(owner, weapon)
    local ammoName = getPrimaryAmmoName(weapon)
    if not ammoName then return false end
    return owner:GetAmmoCount(ammoName) <= 0
end

hook.Add("WeaponEquip", "DMB_EmptyThrowableEquipGrace", function(weapon, owner)
    if not IsValid(weapon) or not IsValid(owner) or not owner:IsPlayer() then return end
    if not throwableWeaponClasses[weapon:GetClass()] then return end

    local storedAmmoType = weapon.DMBStoredThrowableAmmoType
    local storedAmmoAmount = math.max(math.floor(tonumber(weapon.DMBStoredThrowableAmmoAmount) or 0), 0)
    if isstring(storedAmmoType) and storedAmmoType ~= "" and storedAmmoAmount > 0 then
        owner:GiveAmmo(storedAmmoAmount, storedAmmoType, true)
        weapon.DMBStoredThrowableAmmoType = nil
        weapon.DMBStoredThrowableAmmoAmount = nil
    end

    weapon.DMBEmptyRemovalReadyAt = CurTime() + EQUIP_GRACE_TIME
    weapon.DMBEmptySince = nil
end)

hook.Add("PlayerTick", "DMB_RemoveEmptyThrowables", function(ply)
    if not IsValid(ply) or not ply:Alive() then return end
    if (ply.DMBNextEmptyThrowableCheck or 0) > CurTime() then return end
    ply.DMBNextEmptyThrowableCheck = CurTime() + CHECK_INTERVAL

    for _, weapon in ipairs(ply:GetWeapons()) do
        if IsValid(weapon) and throwableWeaponClasses[weapon:GetClass()] then
            if (weapon.DMBEmptyRemovalReadyAt or 0) > CurTime() then
                weapon.DMBEmptySince = nil
            elseif throwableIsEmpty(ply, weapon) then
                weapon.DMBEmptySince = weapon.DMBEmptySince or CurTime()

                if CurTime() - weapon.DMBEmptySince >= EMPTY_CONFIRMATION_TIME then
                    if DMB.NotifyWeaponLost then
                        DMB.NotifyWeaponLost(ply)
                    end

                    weapon:Remove()
                end
            else
                weapon.DMBEmptySince = nil
            end
        end
    end
end)
