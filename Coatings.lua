local _, ns = ...
ns.Coatings = {}
local C = ns.Coatings

C.ORDER = { "none", "instant", "deadly", "wound", "crippling", "mind-numbing", "stone" }
local LABELS = {
    none = "None",
    instant = "Instant Poison",
    deadly = "Deadly Poison",
    wound = "Wound Poison",
    crippling = "Crippling Poison",
    ["mind-numbing"] = "Mind-numbing Poison",
    stone = "Weapon Stone",
}

-- Highest rank first. Item IDs avoid locale-sensitive bag scans while item
-- names remain available for tooltips once the client cache has resolved them.
local ITEMS = {
    instant = { 8928, 8927, 8926, 6950, 6949, 6947 },
    deadly = { 20844, 8985, 8984, 2893, 2892 },
    wound = { 10922, 10921, 10920, 10918 },
    crippling = { 3776, 3775 },
    ["mind-numbing"] = { 9186, 6951, 5237 },
    sharpening = { 18262, 12404, 7964, 2871, 2863, 2862 },
    weightstone = { 12643, 7965, 3241, 3240, 3239 },
}

function C:Label(key) return LABELS[key] or key or "None" end

function C:IsValid(key)
    for _, candidate in ipairs(self.ORDER) do if candidate == key then return true end end
    return false
end

local function weaponFamily(slot)
    local link = GetInventoryItemLink("player", slot)
    if not link then return nil end
    local _, _, _, _, _, itemType, subtype = GetItemInfo(link)
    if itemType ~= "Weapon" then return nil end
    if subtype == "Maces" or subtype == "Two-Handed Maces" then return "weightstone" end
    if subtype == "Daggers" or subtype == "Swords" or subtype == "Two-Handed Swords"
        or subtype == "Axes" or subtype == "Two-Handed Axes" then return "sharpening" end
end

function C:Catalog(key, slot)
    if key ~= "stone" then return ITEMS[key] end
    local family = weaponFamily(slot)
    return family and ITEMS[family] or nil
end

function C:FindItem(key, slot)
    local catalog = self:Catalog(key, slot)
    if not catalog then return nil end
    for _, itemID in ipairs(catalog) do
        if GetItemCount(itemID) > 0 then return itemID end
    end
end

function C:Selection(hand)
    return HelloRogueCharDB and HelloRogueCharDB[hand .. "Coating"] or (hand == "mh" and "instant" or "deadly")
end

function C:Macro(hand)
    local slot = hand == "mh" and 16 or 17
    local itemID = self:FindItem(self:Selection(hand), slot)
    if not itemID then return "" end
    return ("#showtooltip item:%d\n/use item:%d\n/use %d"):format(itemID, itemID, slot)
end

function C:Icon(hand)
    local slot = hand == "mh" and 16 or 17
    local itemID = self:FindItem(self:Selection(hand), slot)
    if itemID then
        local _, _, _, _, icon = GetItemInfoInstant(itemID)
        return icon, itemID
    end
    return GetInventoryItemTexture("player", slot), nil
end

function C:EnchantState(hand)
    local hasMH, mhExpiration, _, _, hasOH, ohExpiration = GetWeaponEnchantInfo()
    if hand == "mh" then return hasMH and true or false, (mhExpiration or 0) / 1000 end
    return hasOH and true or false, (ohExpiration or 0) / 1000
end

function C:SetSelection(hand, key)
    if (hand ~= "mh" and hand ~= "oh") or not self:IsValid(key) then return false end
    if InCombatLockdown() then
        print("|cffffd100HelloRogue|r can't change coatings in combat.")
        return true
    end
    HelloRogueCharDB[hand .. "Coating"] = key
    if ns.ActionBar then ns.ActionBar:RefreshCoatings() end
    print(("|cffffd100HelloRogue|r %s set to %s."):format(hand:upper(), self:Label(key)))
    return true
end

function C:PrintChoices()
    print("|cffffd100HelloRogue|r coating choices: none, instant, deadly, wound, crippling, mind-numbing, stone")
    print("  /hr coat <mh||oh> <choice>")
end

ns:On("BAG_UPDATE_DELAYED", function()
    if ns.enabled and ns.ActionBar and not InCombatLockdown() then ns.ActionBar:RefreshCoatings() end
end)
ns:On("PLAYER_EQUIPMENT_CHANGED", function()
    if ns.enabled and ns.ActionBar and not InCombatLockdown() then ns.ActionBar:RefreshCoatings() end
end)
