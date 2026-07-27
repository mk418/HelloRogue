local _, ns = ...
ns.Abilities = {}
local A = ns.Abilities
A.COLUMNS = 7

-- Dedicated physical grids. Talent actions from outside the dominant tree are
-- retained so useful hybrid builds never lose a learned active ability.
A.assassination = {
    { name = "Cold Blood", talentOnly = true, noStartAttack = true },
    { name = "Backstab", rule = "builder" },
    { name = "Sinister Strike", rule = "builder" },
    { name = "Slice and Dice", rule = "slice", noStartAttack = true },
    { name = "Rupture", rule = "rupture" },
    { name = "Eviscerate", rule = "eviscerate" },
    { name = "Expose Armor" },
    { name = "Kick", rule = "interrupt" },
    { name = "Gouge", rule = "interrupt_fallback" },
    { name = "Kidney Shot" },
    { name = "Feint", noStartAttack = true },
    { name = "Riposte", talentOnly = true, rule = "riposte" },
    { name = "Ghostly Strike", talentOnly = true },
    { name = "Hemorrhage", talentOnly = true, rule = "builder" },
    { name = "Blade Flurry", talentOnly = true, rule = "cooldown", noStartAttack = true },
    { name = "Adrenaline Rush", talentOnly = true, rule = "cooldown", noStartAttack = true },
    { name = "Preparation", talentOnly = true, rule = "cooldown", noStartAttack = true },
}
A.assassinationRows = { 7, 7, 3 }

A.combat = {
    { name = "Riposte", talentOnly = true, rule = "riposte" },
    { name = "Sinister Strike", rule = "builder" },
    { name = "Backstab", rule = "builder" },
    { name = "Slice and Dice", rule = "slice", noStartAttack = true },
    { name = "Rupture", rule = "rupture" },
    { name = "Eviscerate", rule = "eviscerate" },
    { name = "Expose Armor" },
    { name = "Kick", rule = "interrupt" },
    { name = "Gouge", rule = "interrupt_fallback" },
    { name = "Kidney Shot" },
    { name = "Feint", noStartAttack = true },
    { name = "Blade Flurry", talentOnly = true, rule = "cooldown", noStartAttack = true },
    { name = "Adrenaline Rush", talentOnly = true, rule = "cooldown", noStartAttack = true },
    { name = "Cold Blood", talentOnly = true, rule = "cooldown", noStartAttack = true },
    { name = "Hemorrhage", talentOnly = true, rule = "builder" },
    { name = "Ghostly Strike", talentOnly = true },
    { name = "Preparation", talentOnly = true, rule = "cooldown", noStartAttack = true },
}
A.combatRows = { 7, 7, 3 }

A.subtlety = {
    { name = "Hemorrhage", talentOnly = true, rule = "builder" },
    { name = "Ghostly Strike", talentOnly = true },
    { name = "Backstab", rule = "builder" },
    { name = "Sinister Strike", rule = "builder" },
    { name = "Slice and Dice", rule = "slice", noStartAttack = true },
    { name = "Rupture", rule = "rupture" },
    { name = "Eviscerate", rule = "eviscerate" },
    { name = "Expose Armor" },
    { name = "Kick", rule = "interrupt" },
    { name = "Gouge", rule = "interrupt_fallback" },
    { name = "Kidney Shot" },
    { name = "Feint", noStartAttack = true },
    { name = "Preparation", talentOnly = true, rule = "cooldown", noStartAttack = true },
    { name = "Cold Blood", talentOnly = true, rule = "cooldown", noStartAttack = true },
    { name = "Riposte", talentOnly = true, rule = "riposte" },
    { name = "Blade Flurry", talentOnly = true, rule = "cooldown", noStartAttack = true },
    { name = "Adrenaline Rush", talentOnly = true, rule = "cooldown", noStartAttack = true },
}
A.subtletyRows = { 7, 7, 3 }

A.stealth = {
    { name = "Pick Pocket", noStartAttack = true },
    { name = "Cheap Shot" },
    { name = "Ambush" },
    { name = "Garrote" },
    { name = "Sap", noStartAttack = true },
    { name = "Distract", noStartAttack = true },
    { name = "Premeditation", talentOnly = true, noStartAttack = true },
}
A.stealthRows = { 7 }

A.utility = {
    { name = "Stealth", noStartAttack = true },
    { name = "Vanish", noStartAttack = true },
    { name = "Sprint", noStartAttack = true },
    { name = "Evasion", noStartAttack = true },
    { name = "Blind", noStartAttack = true },
}

A.racials = {
    Human    = { "Perception" },
    Dwarf    = { "Stoneform" },
    Gnome    = { "Escape Artist" },
    NightElf = { "Shadowmeld" },
    Orc      = { "Blood Fury" },
    Scourge  = { "Will of the Forsaken", "Cannibalize" },
    Troll    = { "Berserking" },
}

function A:List(mode)
    return self[mode] or self.combat
end

function A:SlotMap(mode, include)
    local list, rows = self:List(mode), self[mode .. "Rows"] or { #self:List(mode) }
    local slots, dataIndex = {}, 1
    for rowIndex, rowSize in ipairs(rows) do
        local slotIndex = (rowIndex - 1) * self.COLUMNS + 1
        for index = dataIndex, dataIndex + rowSize - 1 do
            local ability = list[index]
            if ability and (not include or include(ability)) then
                slots[slotIndex] = ability
                slotIndex = slotIndex + 1
            end
        end
        dataIndex = dataIndex + rowSize
    end
    return slots
end
