local _, ns = ...
ns.Helper = {}
local H = ns.Helper

local GetAuraDataByIndex = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
local ENERGY = Enum and Enum.PowerType and Enum.PowerType.Energy or 3
local riposteUntil = 0

local function aura(unit, filter, name)
    if GetAuraDataByIndex then
        for index = 1, 40 do
            local data = GetAuraDataByIndex(unit, index, filter)
            if not data then break end
            if data.name == name then return data end
        end
        return nil
    end
    local getter = filter:find("HELPFUL") and UnitBuff or UnitDebuff
    for index = 1, 40 do
        local auraName, _, count, _, duration, expiration = getter(unit, index, filter:find("PLAYER") and "PLAYER" or nil)
        if not auraName then break end
        if auraName == name then
            return { name = auraName, applications = count, duration = duration, expirationTime = expiration }
        end
    end
end

local function remaining(data)
    if not data then return 0 end
    if not data.expirationTime or data.expirationTime == 0 then return math.huge end
    return math.max(0, data.expirationTime - GetTime())
end

local function hostileTarget()
    return UnitExists("target") and not UnitIsDead("target") and UnitCanAttack("player", "target")
end

local function healthPercent()
    local maximum = UnitHealthMax("target")
    if not maximum or maximum == 0 then return 100 end
    return UnitHealth("target") / maximum * 100
end

local function offCooldown(name)
    local start, duration = GetSpellCooldown(name)
    return not start or not duration or duration <= 1.5 or start + duration <= GetTime()
end

local function affordable(name)
    local spellID = select(7, GetSpellInfo(name))
    if not spellID or not GetSpellPowerCost then return true end
    local costs = GetSpellPowerCost(spellID)
    if not costs then return true end
    for _, cost in ipairs(costs) do
        if (cost.cost or 0) > UnitPower("player", cost.type) then return false end
    end
    return true
end

local function targetCasting()
    if not hostileTarget() then return false end
    local name, _, _, _, _, _, _, blocked = UnitCastingInfo("target")
    if name then return not blocked end
    local channel, _, _, _, _, _, channelBlocked = UnitChannelInfo("target")
    return channel and not channelBlocked or false
end

function H:HasBuff(name) return aura("player", "HELPFUL", name) ~= nil end
function H:BuffRemaining(name) return remaining(aura("player", "HELPFUL", name)) end
function H:Debuff(name) return hostileTarget() and aura("target", "HARMFUL|PLAYER", name) or nil end
function H:DebuffRemaining(name) return remaining(self:Debuff(name)) end
function H:BuffTimer(name)
    local data = aura("player", "HELPFUL", name)
    if data and data.duration and data.duration > 0 then return data.expirationTime - data.duration, data.duration end
end
function H:DebuffTimer(name)
    local data = self:Debuff(name)
    if data and data.duration and data.duration > 0 then return data.expirationTime - data.duration, data.duration end
end
function H:ComboPoints() return UnitExists("target") and (GetComboPoints("player", "target") or 0) or 0 end
function H:IsEnergyCapping()
    local maximum = UnitPowerMax("player", ENERGY)
    return InCombatLockdown() and maximum and maximum > 0 and UnitPower("player", ENERGY) / maximum >= 0.8
end

function H:PreferredBuilder(mode)
    if mode == "subtlety" and GetSpellInfo("Hemorrhage") then return "Hemorrhage" end
    -- Classic Era exposes no reliable behind-target check. Backstab remains on
    -- the grid for manual use, but recommending it from weapon type alone
    -- produces a false cue whenever the Rogue is in front of the target.
    return "Sinister Strike"
end

function H:Compute(mode)
    local result = {}
    if not hostileTarget() then return result end

    local combo, targetHealth = self:ComboPoints(), healthPercent()
    local sliceRemaining, ruptureRemaining = self:BuffRemaining("Slice and Dice"), self:DebuffRemaining("Rupture")
    local best

    if GetTime() < riposteUntil and GetSpellInfo("Riposte") and offCooldown("Riposte") and affordable("Riposte") then
        best = "Riposte"
    elseif combo >= 2 and targetHealth > 35 and sliceRemaining <= 3 and affordable("Slice and Dice") then
        best = "Slice and Dice"
    elseif combo >= 4 and targetHealth > 40 and ruptureRemaining <= 3 and affordable("Rupture") then
        best = "Rupture"
    elseif combo >= 4 and (targetHealth <= 40 or ruptureRemaining > 3) and affordable("Eviscerate") then
        best = "Eviscerate"
    else
        local builder = self:PreferredBuilder(mode)
        if GetSpellInfo(builder) and affordable(builder) then best = builder end
    end
    if best then result[best] = { hard = true, optimal = true } end

    if targetCasting() then
        if GetSpellInfo("Kick") and offCooldown("Kick") and affordable("Kick") then
            result.Kick = { hard = true, independent = true }
        elseif GetSpellInfo("Gouge") and offCooldown("Gouge") and affordable("Gouge") then
            result.Gouge = { hard = true, independent = true }
        end
    end

    for _, name in ipairs({ "Cold Blood", "Blade Flurry", "Adrenaline Rush", "Preparation" }) do
        if GetSpellInfo(name) and offCooldown(name) then result[name] = result[name] or { soft = true, independent = true } end
    end
    return result
end

ns:On("COMBAT_LOG_EVENT_UNFILTERED", function()
    if not ns.enabled then return end
    local _, subtype, _, _, _, _, _, destination = CombatLogGetCurrentEventInfo()
    if destination ~= UnitGUID("player") then return end
    if subtype == "SWING_MISSED" then
        local missType = select(12, CombatLogGetCurrentEventInfo())
        if missType == "PARRY" then riposteUntil = GetTime() + 5 end
    end
end)
