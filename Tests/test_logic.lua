-- Plain-Lua tests for catalogs, recommendations, coating selection, macros,
-- and combat-log swing handling. Secure-frame behavior still needs the client.
local state = {
    talents = { 0, 0, 0 },
    known = {},
    energy = 100,
    combo = 0,
    targetHealth = 100,
    buffs = {},
    debuffs = {},
    casting = false,
    now = 100,
    mainSubtype = "Daggers",
    offSubtype = "Daggers",
    items = {},
}
unpack = unpack or table.unpack

Enum = { PowerType = { Energy = 3 } }
C_Spell = {}
C_UnitAuras = {}
function C_UnitAuras.GetAuraDataByIndex(unit, index)
    local source = unit == "player" and state.buffs or state.debuffs
    local entries = {}
    for name, data in pairs(source) do
        if data then
            entries[#entries + 1] = type(data) == "table" and data or {
                name = name, duration = 12, expirationTime = state.now + 12,
            }
            entries[#entries].name = name
        end
    end
    return entries[index]
end
function GetTalentTabInfo(index) return "Tree", nil, state.talents[index] end
local spellIDs, nextID = {}, 1000
function GetSpellInfo(name)
    if not state.known[name] then return nil end
    if not spellIDs[name] then nextID = nextID + 1; spellIDs[name] = nextID end
    return name, nil, "icon", nil, nil, nil, spellIDs[name]
end
function GetSpellPowerCost(id)
    for name, spellID in pairs(spellIDs) do
        if spellID == id then
            local cost = (name == "Eviscerate" or name == "Rupture") and 35 or 45
            return { { type = 3, cost = cost } }
        end
    end
    return {}
end
function GetSpellCooldown() return 0, 0 end
function UnitPower() return state.energy end
function UnitPowerMax() return 100 end
function UnitExists(unit) return unit == "target" end
function UnitIsDead() return false end
function UnitCanAttack() return true end
function UnitHealth() return state.targetHealth end
function UnitHealthMax() return 100 end
function GetComboPoints() return state.combo end
function UnitCastingInfo() if state.casting then return "Fireball", nil, nil, 0, 1000, nil, nil, false end end
function UnitChannelInfo() end
function GetTime() return state.now end
function InCombatLockdown() return true end
function UnitBuff() end
function UnitDebuff() end
function GetInventoryItemLink(_, slot) return slot == 16 and "mh-link" or "oh-link" end
function GetItemInfo(link)
    local subtype = link == "mh-link" and state.mainSubtype or state.offSubtype
    return "Weapon", link, nil, nil, nil, "Weapon", subtype
end
function GetItemCount(id) return state.items[id] or 0 end
function GetItemInfoInstant(id) return id, nil, nil, nil, "icon-" .. id end
function GetInventoryItemTexture() return "weapon-icon" end
function GetWeaponEnchantInfo() return false, 0, 0, 0, false, 0 end
function UnitAttackSpeed() return 2.0, 1.4 end
function UnitGUID(unit) return unit == "player" and "player-guid" or "target-guid" end
function IsStealthed() return false end

local combatEvent = {}
function CombatLogGetCurrentEventInfo() return unpack(combatEvent, 1, 21) end

local ns = { eventHandlers = {} }
function ns:On(event, handler)
    self.eventHandlers[event] = self.eventHandlers[event] or {}
    self.eventHandlers[event][#self.eventHandlers[event] + 1] = handler
end

assert(loadfile("Abilities.lua"))("HelloRogue", ns)
assert(loadfile("SpecIndicator.lua"))("HelloRogue", ns)
assert(loadfile("Helper.lua"))("HelloRogue", ns)
HelloRogueCharDB = { mhCoating = "instant", ohCoating = "deadly" }
assert(loadfile("Coatings.lua"))("HelloRogue", ns)
assert(loadfile("SwingTimer.lua"))("HelloRogue", ns)
assert(loadfile("ActionBar.lua"))("HelloRogue", ns)

local function expect(value, message) if not value then error(message, 2) end end

state.talents = { 10, 10, 2 }
expect(ns.SpecIndicator:Detect() == "combat", "Combat should win a talent tie")
state.talents = { 20, 10, 2 }
expect(ns.SpecIndicator:Detect() == "assassination", "Assassination should win with the most points")
state.talents = { 5, 10, 22 }
expect(ns.SpecIndicator:Detect() == "subtlety", "Subtlety should win with the most points")

local withoutColdBlood = ns.Abilities:SlotMap("assassination", function(ability)
    return ability.name ~= "Cold Blood"
end)
expect(withoutColdBlood[7] == nil, "a collapsed first row should retain its boundary")
expect(withoutColdBlood[8] and withoutColdBlood[8].name == "Kick", "row two must still begin at slot 8")

for _, name in ipairs({
    "Backstab", "Sinister Strike", "Hemorrhage", "Slice and Dice", "Rupture", "Eviscerate",
    "Kick", "Gouge", "Cold Blood", "Blade Flurry", "Adrenaline Rush", "Preparation",
}) do state.known[name] = true end

state.talents = { 0, 20, 0 }
state.mainSubtype = "Daggers"
expect(ns.Helper:PreferredBuilder("combat") == "Sinister Strike",
    "Combat should not recommend positional Backstab without a behind-target API")
state.mainSubtype = "Swords"
expect(ns.Helper:PreferredBuilder("combat") == "Sinister Strike", "a sword should prefer Sinister Strike")
expect(ns.Helper:PreferredBuilder("subtlety") == "Hemorrhage", "Subtlety should prefer learned Hemorrhage")

state.combo, state.targetHealth, state.buffs, state.debuffs = 2, 80, {}, {}
local result = ns.Helper:Compute("combat")
expect(result["Slice and Dice"] and result["Slice and Dice"].optimal, "two points should recommend missing Slice and Dice")

state.buffs = { ["Slice and Dice"] = true }
state.combo = 4
result = ns.Helper:Compute("combat")
expect(result.Rupture and result.Rupture.optimal, "four points should recommend missing Rupture")

state.debuffs = { Rupture = true }
result = ns.Helper:Compute("combat")
expect(result.Eviscerate and result.Eviscerate.optimal, "satisfied maintenance should recommend Eviscerate")

state.casting = true
result = ns.Helper:Compute("combat")
expect(result.Kick and result.Kick.hard, "Kick should hard-alert during an interruptible cast")
state.casting = false

expect(ns.ActionBar.MacroFor({ name = "Backstab" }) == "#showtooltip Backstab\n/cast Backstab\n/startattack",
    "attacks should cast then start auto-attack")
expect(ns.ActionBar.MacroFor({ name = "Sprint", noStartAttack = true }) == "#showtooltip Sprint\n/cast Sprint",
    "utility should not start auto-attack")

state.items[8927] = 3
expect(ns.Coatings:FindItem("instant", 16) == 8927, "coatings should choose the highest bagged poison rank")
expect(ns.Coatings:Macro("mh") == "#showtooltip item:8927\n/use item:8927\n/use 16", "main-hand coating macro should target slot 16")
state.items[3775], state.items[3776] = 1, 1
expect(ns.Coatings:FindItem("crippling", 17) == 3776, "Crippling Poison II should be preferred over rank I")
state.items[6951] = 1
expect(ns.Coatings:FindItem("mind-numbing", 17) == 6951, "higher Mind-numbing ranks should be found")
HelloRogueCharDB.mhCoating = "stone"
state.mainSubtype, state.items[8927], state.items[12404] = "Swords", 0, 2
expect(ns.Coatings:FindItem("stone", 16) == 12404, "blades should select a sharpening stone")
state.mainSubtype, state.items[12404], state.items[12643] = "Maces", 0, 1
expect(ns.Coatings:FindItem("stone", 16) == 12643, "maces should select a weightstone")

ns.enabled, ns.SwingTimer.mhBar, ns.SwingTimer.ohBar = true, true, true
local mainStarts, offStarts = 0, 0
function ns.SwingTimer:Start(offhand) if offhand then offStarts = offStarts + 1 else mainStarts = mainStarts + 1 end end
local swingHandler = ns.eventHandlers.COMBAT_LOG_EVENT_UNFILTERED[2]
combatEvent = { 0, "SWING_DAMAGE", false, "player-guid", nil, nil, nil, "target-guid", nil, nil, nil,
    20, nil, nil, nil, nil, nil, nil, nil, nil, false }
swingHandler()
expect(mainStarts == 1 and offStarts == 0, "main-hand damage should restart only the main timer")
combatEvent[21] = true
swingHandler()
expect(offStarts == 1, "off-hand damage should restart the off-hand timer")

-- Optional HelloUI integration supplies the replacement anchor without
-- taking ownership of a saved drag position.
UIParent = {}
local clusterPoint, registration
local cluster = {
    ClearAllPoints = function() clusterPoint = nil end,
    SetPoint = function(_, ...) clusterPoint = { ... } end,
}
ns.ActionBar.container = cluster
HelloRogueCharDB.position = nil
HelloUIClassBarAPI = {
    Register = function(addonName, frame, callback)
        registration = { addonName = addonName, frame = frame, callback = callback }
        callback(true)
        return true
    end,
    GetAnchor = function() return "BOTTOM", "MainActionBar", "BOTTOM", 0, 0 end,
}
expect(ns.ActionBar:RegisterHelloUI(), "HelloUI registration should succeed")
expect(registration.addonName == "HelloRogue" and registration.frame == cluster,
    "registration should identify HelloRogue and its cluster")
expect(clusterPoint[1] == "BOTTOM" and clusterPoint[2] == "MainActionBar",
    "an untouched cluster should use HelloUI's action-bar anchor")

HelloRogueCharDB.position = { point = "TOP", relativePoint = "TOP", x = 12, y = -34 }
ns.ActionBar:UpdatePosition()
expect(clusterPoint[1] == "TOP" and clusterPoint[2] == UIParent and clusterPoint[4] == 12,
    "a saved position should remain player-owned")

HelloRogueCharDB.position = nil
registration.callback(false)
expect(clusterPoint[1] == "CENTER" and clusterPoint[2] == UIParent and clusterPoint[5] == -160,
    "disabling HelloUI should restore the standalone default")

print("HelloRogue logic tests passed")
