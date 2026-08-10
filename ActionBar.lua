local ADDON_NAME, ns = ...
ns.ActionBar = {}
local AB = ns.ActionBar

local BUTTON, GAP, ROW_GAP, SECTION = 36, 4, 4, 10
local COLS, HEADER, WIDTH, MAX_SLOTS = 7, 32, 356, 21
local ENERGY = Enum and Enum.PowerType and Enum.PowerType.Energy or 3
local SpellInRange = IsSpellInRange or (C_Spell and C_Spell.IsSpellInRange)

local function rowSpan(count) return count > 0 and count * BUTTON + (count - 1) * GAP or 0 end
local function known(ability)
    return ability and (ability.special == "coating" or GetSpellInfo(ability.name) ~= nil)
end
local function hidden(ability) return not ability or (ability.talentOnly and not known(ability)) end
local function map(mode)
    return ns.Abilities:SlotMap(mode, function(ability) return not hidden(ability) end)
end

local function macroFor(ability)
    if not ability or hidden(ability) then return "" end
    if ability.special == "coating" then return ns.Coatings:Macro(ability.hand) end
    local lines = { "#showtooltip " .. ability.name, "/cast " .. ability.name }
    if not ability.noStartAttack then lines[#lines + 1] = "/startattack" end
    return table.concat(lines, "\n")
end
AB.MacroFor = macroFor

local function pulseBorder(button)
    local frame = CreateFrame("Frame", nil, button)
    frame:SetPoint("CENTER", 0, -1); frame:SetSize(BUTTON + 4, BUTTON + 4)
    frame:SetFrameLevel((button:GetFrameLevel() or 0) + 5)
    local function edge()
        local texture = frame:CreateTexture(nil, "OVERLAY")
        texture:SetTexture("Interface\\Buttons\\WHITE8x8")
        texture:SetVertexColor(1, 0.82, 0.15, 0.95); texture:SetBlendMode("ADD")
        return texture
    end
    local top = edge(); top:SetHeight(4); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT")
    local bottom = edge(); bottom:SetHeight(4); bottom:SetPoint("BOTTOMLEFT"); bottom:SetPoint("BOTTOMRIGHT")
    local left = edge(); left:SetWidth(4); left:SetPoint("TOPLEFT"); left:SetPoint("BOTTOMLEFT")
    local right = edge(); right:SetWidth(4); right:SetPoint("TOPRIGHT"); right:SetPoint("BOTTOMRIGHT")
    frame:Hide()
    return frame
end

local function showFallback(button)
    if button.hard:IsShown() then return end
    button.hard._time = 0
    button.hard:SetScript("OnUpdate", function(self, elapsed)
        self._time = self._time + elapsed
        self:SetAlpha(0.55 + 0.45 * math.abs(math.sin(self._time * 5)))
    end)
    button.hard:Show()
end

local function hideFallback(button)
    button.hard:SetScript("OnUpdate", nil)
    button.hard:Hide()
end

-- Match HelloWarrior's recommendation-glow path exactly: use an addon-owned
-- ActionButtonSpellAlertTemplate on current Era, Blizzard's pooled overlay on
-- older clients, and our pulsing border only as the final fallback.
local SQUARE_KEY = "_hrSavedVertex"

local function forEachSquareRegion(overlay, handler)
    if not overlay or not overlay.GetRegions then return end
    for _, region in ipairs({ overlay:GetRegions() }) do
        if region.GetTexture then
            local texture = region:GetTexture()
            if type(texture) == "string" then
                local lower = texture:lower()
                if lower:find("spellactivationoverlay", 1, true)
                    and not lower:find("ants", 1, true) then
                    handler(region)
                end
            end
        end
    end
end

local function suppressOverlaySquare(overlay)
    forEachSquareRegion(overlay, function(region)
        if not region[SQUARE_KEY] then
            local red, green, blue, alpha = region:GetVertexColor()
            region[SQUARE_KEY] = { red or 1, green or 1, blue or 1, alpha or 1 }
        end
        region:SetVertexColor(1, 1, 1, 0)
    end)
end

local function restoreOverlaySquare(overlay)
    forEachSquareRegion(overlay, function(region)
        local saved = region[SQUARE_KEY]
        if saved then
            region:SetVertexColor(saved[1], saved[2], saved[3], saved[4])
            region[SQUARE_KEY] = nil
        end
    end)
end

local function releaseOverlay(button)
    local overlay = button.overlay
    if not overlay then return end
    pcall(restoreOverlaySquare, overlay)
    if overlay.animIn and overlay.animIn:IsPlaying() then overlay.animIn:Stop() end
    if overlay.animOut and overlay.animOut:IsPlaying() then overlay.animOut:Stop() end
    if ActionButton_OverlayGlowAnimOutFinished and overlay.animOut then
        pcall(ActionButton_OverlayGlowAnimOutFinished, overlay.animOut)
    else
        overlay:Hide()
        button.overlay = nil
    end
end

local function acquireSpellAlert(button)
    if not button.hrSpellAlert then
        local alert = CreateFrame("Frame", nil, button, "ActionButtonSpellAlertTemplate")
        local width, height = button:GetSize()
        alert:SetSize(width * 1.4, height * 1.4)
        alert:SetPoint("CENTER", button, "CENTER", 0, 0)
        button.hrSpellAlert = alert
    end
    return button.hrSpellAlert
end

local function showSpellAlert(button)
    local alert = acquireSpellAlert(button)
    alert:Show()
    alert.playingAnimation = true
    alert.ProcStartAnim:Play()
end

local function hideSpellAlert(button)
    local alert = button.hrSpellAlert
    if not alert then return end
    alert:Hide()
    alert.ProcStartAnim:Stop()
    alert.playingAnimation = false
end

local function showHardGlow(button)
    if button.hardGlowOn == "overlay" and not button.overlay then button.hardGlowOn = nil end
    if button.hardGlowOn then return end
    if ActionButtonSpellAlertMixin then
        if pcall(showSpellAlert, button) then
            button.hardGlowOn = "alert"
            return
        end
        pcall(hideSpellAlert, button)
    elseif ActionButton_ShowOverlayGlow then
        local ok = pcall(ActionButton_ShowOverlayGlow, button)
        if ok and button.overlay then
            suppressOverlaySquare(button.overlay)
            button.hardGlowOn = "overlay"
            return
        end
        releaseOverlay(button)
    end
    showFallback(button)
    button.hardGlowOn = "fallback"
end

local function hideHardGlow(button)
    if not button.hardGlowOn and not button.overlay then return end
    if button.hardGlowOn == "alert" then pcall(hideSpellAlert, button) end
    if button.hardGlowOn == "fallback" then hideFallback(button) end
    releaseOverlay(button)
    button.hardGlowOn = nil
end

local function setHard(button, enabled)
    if enabled and button:IsVisible() then showHardGlow(button) else hideHardGlow(button) end
end

local function createButton(parent, suffix)
    local button = CreateFrame("Button", "HelloRogue_" .. suffix, parent, "SecureActionButtonTemplate")
    button:SetSize(BUTTON, BUTTON); button:RegisterForClicks("AnyUp")
    button:SetAttribute("useOnKeyDown", false); button:SetAttribute("type", "macro")
    local icon = button:CreateTexture(nil, "BACKGROUND")
    icon:SetAllPoints(); icon:SetTexCoord(0.08, 0.92, 0.08, 0.92); button.icon = icon
    local frame = button:CreateTexture(nil, "ARTWORK")
    frame:SetTexture("Interface\\Buttons\\UI-Quickslot2"); frame:SetSize(BUTTON * 1.7, BUTTON * 1.7); frame:SetPoint("CENTER", 0, -1)
    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    cooldown:SetAllPoints(icon); cooldown.noCooldownCount = true
    if cooldown.SetHideCountdownNumbers then cooldown:SetHideCountdownNumbers(true) end
    button.cooldown = cooldown
    local count = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    local font = count:GetFont(); if font then count:SetFont(font, 20, "OUTLINE") end
    count:SetPoint("CENTER"); count:Hide(); button.count = count
    local subtext = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
    subtext:SetPoint("BOTTOM", 0, 2); button.subtext = subtext
    button.hard = pulseBorder(button)
    ns:AttachShine(button, BUTTON)
    button:SetScript("OnEnter", function(self)
        local ability = self.currentAbility
        if not ability then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if ability.special == "coating" then
            local selection = ns.Coatings:Selection(ability.hand)
            GameTooltip:SetText((ability.hand == "mh" and "Main-hand: " or "Off-hand: ") .. ns.Coatings:Label(selection))
            GameTooltip:AddLine("Applies the highest available configured coating.", 0.75, 0.75, 0.75, true)
        else
            local spellID = select(7, GetSpellInfo(ability.name))
            if spellID then GameTooltip:SetSpellByID(spellID)
            else GameTooltip:SetText(ability.name); GameTooltip:AddLine("Not learned yet", 0.7, 0.7, 0.7) end
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    return button
end

local function applyAbility(button, ability)
    button.currentAbility = ability
    if not ability then button.icon:SetTexture(nil); button.subtext:SetText(""); return end
    local icon
    if ability.special == "coating" then
        icon = ns.Coatings:Icon(ability.hand)
        button.subtext:SetText(ability.hand:upper())
    else
        icon = select(3, GetSpellInfo(ability.name)); button.subtext:SetText("")
    end
    button.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    button.icon:SetDesaturated(not known(ability))
end

local function placeVisible(buttons, parent)
    local visible = {}
    for _, button in ipairs(buttons) do if button:IsShown() then visible[#visible + 1] = button end end
    local start = (parent:GetWidth() - rowSpan(#visible)) / 2
    for index, button in ipairs(visible) do
        button:ClearAllPoints(); button:SetPoint("TOPLEFT", start + (index - 1) * (BUTTON + GAP), 0)
    end
end

local function createStatus(parent)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    local bg = bar:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0, 0, 0, 0.55)
    local label = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); label:SetPoint("CENTER")
    bar.label = label
    return bar
end

function AB:Build()
    if self.container then return end
    local height = HEADER + SECTION + BUTTON + SECTION + 3 * BUTTON + 2 * ROW_GAP
    local container = CreateFrame("Frame", "HelloRogueContainer", UIParent)
    container:SetSize(WIDTH, height); container:SetMovable(true); container:RegisterForDrag("LeftButton")
    container:SetScript("OnDragStart", function(self) if not HelloRogueCharDB.locked then self:StartMoving() end end)
    container:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); AB:SavePosition() end)
    local move = container:CreateTexture(nil, "BACKGROUND"); move:SetAllPoints(); move:SetColorTexture(0.55, 0.3, 0.7, 0.15)
    self.container, self.moveBg = container, move
    self:UpdatePosition(); self:SetLocked(HelloRogueCharDB.locked ~= false)
    if HelloRogueCharDB.showBars == false then container:Hide() end

    local range = container:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    range:SetPoint("BOTTOM", container, "TOP", 0, SECTION); range:SetHeight(18); self.rangeText = range

    local combo = CreateFrame("Frame", nil, container); combo:SetSize(70, 24); combo:SetPoint("TOPLEFT", 0, -3)
    self.comboPips = {}
    for index = 1, 5 do
        local pip = combo:CreateTexture(nil, "ARTWORK"); pip:SetSize(10, 10)
        pip:SetPoint("LEFT", (index - 1) * 13 + 2, 0); pip:SetTexture("Interface\\Buttons\\WHITE8x8")
        self.comboPips[index] = pip
    end
    local spec = ns.SpecIndicator:Build(container); spec:SetPoint("TOPRIGHT", 0, -3)

    local energy = createStatus(container)
    energy:SetPoint("LEFT", combo, "RIGHT", SECTION, 7); energy:SetPoint("RIGHT", spec, "LEFT", -SECTION, 7); energy:SetHeight(9)
    self.energyBar = energy; ns.SwingTimer:Build(container, energy)

    local utility = CreateFrame("Frame", "HelloRogue_UtilityBar", container)
    utility:SetSize(WIDTH, BUTTON); utility:SetPoint("TOP", container, "TOP", 0, -(HEADER + SECTION))
    self.utilityBar, self.utilityButtons = utility, {}
    local defs = {}
    for _, ability in ipairs(ns.Abilities.utility) do defs[#defs + 1] = ability end
    defs[#defs + 1] = { name = "Main-hand coating", special = "coating", hand = "mh", noStartAttack = true }
    defs[#defs + 1] = { name = "Off-hand coating", special = "coating", hand = "oh", noStartAttack = true }
    local _, race = UnitRace("player")
    for _, racial in ipairs(ns.Abilities.racials[race] or {}) do defs[#defs + 1] = { name = racial, noStartAttack = true } end
    for index, ability in ipairs(defs) do
        local button = createButton(utility, "Utility" .. index)
        button:SetAttribute("macrotext", macroFor(ability)); applyAbility(button, ability)
        button:SetShown(ability.special == "coating" or macroFor(ability) ~= "")
        self.utilityButtons[#self.utilityButtons + 1] = button
    end
    placeVisible(self.utilityButtons, utility)

    local bar = CreateFrame("Frame", "HelloRogue_AbilityBar", container, "SecureHandlerStateTemplate")
    bar:SetSize(WIDTH, 3 * BUTTON + 2 * ROW_GAP); bar:SetPoint("TOP", utility, "BOTTOM", 0, -SECTION)
    self.bar, self.buttons = bar, {}
    local specMode = ns.SpecIndicator:Current()
    local combatMap, stealthMap = map(specMode), map("stealth")
    for index = 1, MAX_SLOTS do
        local button = createButton(bar, ("Slot%02d"):format(index))
        local row, column = math.floor((index - 1) / COLS), (index - 1) % COLS
        button:SetPoint("TOPLEFT", (WIDTH - rowSpan(COLS)) / 2 + column * (BUTTON + GAP), -row * (BUTTON + ROW_GAP))
        button.abilities = { combat = combatMap[index], stealth = stealthMap[index] }
        button:SetAttribute("macrotext-combat", macroFor(button.abilities.combat))
        button:SetAttribute("macrotext-stealth", macroFor(button.abilities.stealth))
        bar:SetFrameRef("button" .. index, button); self.buttons[index] = button
    end
    bar:SetAttribute("buttonCount", MAX_SLOTS)
    bar:SetAttribute("_onstate-stealth", [[
        local state = newstate or "combat"
        local count = self:GetAttribute("buttonCount") or 0
        for i = 1, count do
            local button = self:GetFrameRef("button" .. i)
            local macro = button and button:GetAttribute("macrotext-" .. state)
            if button then
                if macro and macro ~= "" then button:SetAttribute("macrotext", macro); button:Show()
                else button:Hide() end
            end
        end
        self:SetAttribute("effectiveState", state)
    ]])
    bar:HookScript("OnAttributeChanged", function(_, name, value)
        if name and name:lower() == "effectivestate" then AB:ApplyState(value) end
    end)
    RegisterStateDriver(bar, "stealth", "[stealth] stealth; combat")
    self:ApplyState(IsStealthed() and "stealth" or "combat")
    ns.CastBar:Build(container)
    self.ticker = C_Timer.NewTicker(0.1, function() AB:Tick() end)
    self:RegisterHelloUI()
end

function AB:ApplyState(state)
    self.state = state or "combat"
    for _, button in ipairs(self.buttons or {}) do applyAbility(button, button.abilities[self.state]) end
    if not InCombatLockdown() then
        for _, button in ipairs(self.buttons or {}) do
            local macro = button:GetAttribute("macrotext-" .. self.state)
            button:SetAttribute("macrotext", macro or ""); button:SetShown(macro and macro ~= "")
        end
        if self.bar:GetAttribute("effectiveState") ~= self.state then
            self.bar:SetAttribute("effectiveState", self.state)
        end
        ns.Keybinds:Apply(); ns.Keybinds:RefreshLabels()
    end
    self:Tick()
end

function AB:RefreshSecureState()
    if not self.bar or InCombatLockdown() then return end
    ns.SpecIndicator:Detect()
    local combatMap, stealthMap = map(ns.SpecIndicator:Current()), map("stealth")
    for index, button in ipairs(self.buttons) do
        button.abilities.combat, button.abilities.stealth = combatMap[index], stealthMap[index]
        button:SetAttribute("macrotext-combat", macroFor(button.abilities.combat))
        button:SetAttribute("macrotext-stealth", macroFor(button.abilities.stealth))
    end
    UnregisterStateDriver(self.bar, "stealth"); RegisterStateDriver(self.bar, "stealth", "[stealth] stealth; combat")
    self:ApplyState(IsStealthed() and "stealth" or "combat")
end

function AB:RefreshCoatings()
    if not self.utilityButtons or InCombatLockdown() then return end
    for _, button in ipairs(self.utilityButtons) do
        if button.currentAbility.special == "coating" then
            button:SetAttribute("macrotext", macroFor(button.currentAbility)); applyAbility(button, button.currentAbility)
        end
    end
    ns.Keybinds:Apply(); ns.Keybinds:RefreshLabels()
end

function AB:SavePosition()
    local point, _, relativePoint, x, y = self.container:GetPoint()
    HelloRogueCharDB.position = { point = point, relativePoint = relativePoint, x = x, y = y }
end
function AB:UpdatePosition()
    self.container:ClearAllPoints(); local position = HelloRogueCharDB.position
    if position then self.container:SetPoint(position.point, UIParent, position.relativePoint, position.x, position.y)
    elseif self.helloUIIntegrated and HelloUIClassBarAPI and HelloUIClassBarAPI.GetAnchor then
        local point, relativeTo, relativePoint, x, y = HelloUIClassBarAPI.GetAnchor()
        if point then self.container:SetPoint(point, relativeTo, relativePoint, x, y)
        else self.container:SetPoint("CENTER", UIParent, "CENTER", 0, -160) end
    else self.container:SetPoint("CENTER", UIParent, "CENTER", 0, -160) end
end
function AB:RegisterHelloUI()
    local api = HelloUIClassBarAPI
    if not (api and api.Register and self.container) then return false end

    return api.Register(ADDON_NAME, self.container, function(integrated)
        self.helloUIIntegrated = integrated and true or false
        if not HelloRogueCharDB.position then self:UpdatePosition() end
    end)
end
function AB:ResetPosition()
    if InCombatLockdown() then print("|cffffd100HelloRogue|r can't move the bars in combat."); return end
    HelloRogueCharDB.position = nil; self:UpdatePosition()
end
function AB:SetLocked(locked)
    HelloRogueCharDB.locked = locked and true or false
    if self.container then self.container:EnableMouse(not HelloRogueCharDB.locked); self.moveBg:SetShown(not HelloRogueCharDB.locked) end
end
function AB:SetVisible(visible)
    if InCombatLockdown() then print("|cffffd100HelloRogue|r can't toggle bars in combat."); return end
    HelloRogueCharDB.showBars = visible and true or false; self.container:SetShown(HelloRogueCharDB.showBars)
    ns.CastBar:SyncBlizzard(); ns.Keybinds:Apply()
end

local function spellRange(name)
    if not SpellInRange or not UnitExists("target") or not UnitCanAttack("player", "target") then return nil end
    local value = SpellInRange(name, "target")
    if value == true then return 1 elseif value == false then return 0 end
    return value
end

local function updateButton(button, result)
    local ability = button.currentAbility
    if not ability then return end
    local hard = result and result.hard
    if ability.special == "coating" then
        local hasEnchant, seconds = ns.Coatings:EnchantState(ability.hand)
        local _, itemID = ns.Coatings:Icon(ability.hand)
        hard = ns.Coatings:Selection(ability.hand) ~= "none" and (not hasEnchant or seconds <= 300)
        button.count:SetText(itemID and GetItemCount(itemID) or 0); button.count:Show()
        button.subtext:SetText(hasEnchant and seconds > 0 and (("%dm"):format(math.ceil(seconds / 60))) or ability.hand:upper())
        button.icon:SetVertexColor(itemID and 1 or 0.4, itemID and 1 or 0.4, itemID and 1 or 0.4)
        setHard(button, hard)
        ns:SetShine(button, false)
        return
    end
    setHard(button, hard)
    ns:SetShine(button, result and result.soft, 0.55, 0.4, 0.9)
    local start, duration
    if ability.name == "Slice and Dice" then start, duration = ns.Helper:BuffTimer("Slice and Dice")
    elseif ability.name == "Rupture" then start, duration = ns.Helper:DebuffTimer("Rupture")
    else start, duration = GetSpellCooldown(ability.name) end
    if start and duration and duration > 0 then button.cooldown:SetCooldown(start, duration) else button.cooldown:Clear() end
    local usable, noPower = IsUsableSpell(ability.name)
    if not known(ability) then button.icon:SetVertexColor(0.35, 0.35, 0.35)
    elseif not usable and noPower then button.icon:SetVertexColor(0.55, 0.55, 0.9)
    elseif spellRange(ability.name) == 0 then button.icon:SetVertexColor(0.9, 0.35, 0.35)
    elseif not usable then button.icon:SetVertexColor(0.5, 0.5, 0.5)
    else button.icon:SetVertexColor(1, 1, 1) end
    local points = ns.Helper:ComboPoints()
    if points > 0 and (ability.rule == "slice" or ability.rule == "rupture" or ability.rule == "eviscerate" or ability.name == "Expose Armor" or ability.name == "Kidney Shot") then
        button.count:SetText(points); button.count:SetTextColor(points == 5 and 0.2 or 1, points == 5 and 1 or 0.85, 0.2); button.count:Show()
    else button.count:Hide() end
end

function AB:Tick()
    if not self.container or not self.container:IsShown() then return end
    local state = self.bar:GetAttribute("effectiveState") or (IsStealthed() and "stealth" or "combat")
    if state ~= self.state then self:ApplyState(state) end
    local energy, maximum = UnitPower("player", ENERGY), UnitPowerMax("player", ENERGY)
    self.energyBar:SetMinMaxValues(0, math.max(1, maximum)); self.energyBar:SetValue(energy); self.energyBar.label:SetText(energy)
    if ns.Helper:IsEnergyCapping() then self.energyBar:SetStatusBarColor(1, 0.45, 0.1)
    else self.energyBar:SetStatusBarColor(0.95, 0.85, 0.2) end
    local combo = ns.Helper:ComboPoints()
    for index, pip in ipairs(self.comboPips) do
        if index <= combo then pip:SetVertexColor(1, 0.15, 0.1) else pip:SetVertexColor(0.22, 0.22, 0.22) end
    end
    local results = state == "combat" and ns.Helper:Compute(ns.SpecIndicator:Current()) or {}
    for _, button in ipairs(self.buttons) do
        if button:IsShown() and button.currentAbility then updateButton(button, results[button.currentAbility.name])
        else setHard(button, false); ns:SetShine(button, false) end
    end
    for _, button in ipairs(self.utilityButtons) do updateButton(button, results[button.currentAbility.name]) end
    if not UnitExists("target") or not UnitCanAttack("player", "target") then self.rangeText:SetText("")
    elseif spellRange(ns.Helper:PreferredBuilder(ns.SpecIndicator:Current())) == 1 then self.rangeText:SetText("MELEE"); self.rangeText:SetTextColor(0.2, 1, 0.2)
    else self.rangeText:SetText("OUT"); self.rangeText:SetTextColor(1, 0.2, 0.2) end
end

ns:On("PLAYER_LOGIN", function() if ns.enabled then AB:Build() end end)
ns:On("UPDATE_STEALTH", function() AB:Tick() end)
ns:On("UNIT_POWER_UPDATE", function(unit) if unit == "player" then AB:Tick() end end)
ns:On("PLAYER_TARGET_CHANGED", function() AB:Tick() end)
ns:On("UNIT_AURA", function(unit) if unit == "player" or unit == "target" then AB:Tick() end end)
ns:On("SPELLS_CHANGED", function() AB:RefreshSecureState() end)
ns:On("PLAYER_TALENT_UPDATE", function() AB:RefreshSecureState() end)
ns:On("PLAYER_REGEN_ENABLED", function() AB:RefreshSecureState(); AB:RefreshCoatings() end)
