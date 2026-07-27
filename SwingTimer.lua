local _, ns = ...
ns.SwingTimer = {}
local ST = ns.SwingTimer

local function createBar(parent, name, anchor, color)
    local bar = CreateFrame("StatusBar", name, parent)
    bar:SetHeight(6)
    bar:SetPoint("LEFT", anchor, "LEFT")
    bar:SetPoint("RIGHT", anchor, "RIGHT")
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetStatusBarColor(color[1], color[2], color[3])
    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(); bg:SetColorTexture(0, 0, 0, 0.55)
    local label = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("CENTER")
    bar.label = label
    bar:Hide()
    return bar
end

function ST:Build(parent, energyBar)
    if self.mhBar then return end
    local mh = createBar(parent, "HelloRogue_MainHandSwing", energyBar, { 0.85, 0.75, 0.2 })
    mh:SetPoint("TOP", energyBar, "BOTTOM", 0, -2)
    local oh = createBar(parent, "HelloRogue_OffHandSwing", energyBar, { 0.55, 0.45, 0.85 })
    oh:SetPoint("TOP", mh, "BOTTOM", 0, -1)
    self.mhBar, self.ohBar = mh, oh
    local function update(bar, state)
        if not state.started then return end
        local elapsed = GetTime() - state.started
        if elapsed >= state.duration then bar:SetValue(state.duration); bar.label:SetText("")
        else bar:SetValue(elapsed); bar.label:SetText(("%.1f"):format(state.duration - elapsed)) end
    end
    mh:SetScript("OnUpdate", function() update(mh, ST.mh) end)
    oh:SetScript("OnUpdate", function() update(oh, ST.oh) end)
end

ST.mh, ST.oh = {}, {}

function ST:Start(offhand)
    local speedMH, speedOH = UnitAttackSpeed("player")
    local state, bar, speed
    if offhand then state, bar, speed = self.oh, self.ohBar, speedOH
    else state, bar, speed = self.mh, self.mhBar, speedMH end
    if not bar or not speed or speed <= 0 then return end
    state.started, state.duration = GetTime(), speed
    bar:SetMinMaxValues(0, speed)
    bar:SetValue(0)
    bar:Show()
end

local function rescale(state, bar, speed)
    if not state.started or not speed or speed <= 0 then return end
    local fraction = math.min(1, (GetTime() - state.started) / state.duration)
    state.duration, state.started = speed, GetTime() - fraction * speed
    bar:SetMinMaxValues(0, speed)
end

ns:On("COMBAT_LOG_EVENT_UNFILTERED", function()
    if not ns.enabled or not ST.mhBar then return end
    local _, subtype, _, sourceGUID, _, _, _, _, _, _, _, _, payload13,
        _, _, _, _, _, _, _, payload21 = CombatLogGetCurrentEventInfo()
    if sourceGUID ~= UnitGUID("player") then return end
    if subtype == "SWING_DAMAGE" then ST:Start(payload21 and true or false)
    elseif subtype == "SWING_MISSED" then ST:Start(payload13 and true or false) end
end)

ns:On("UNIT_ATTACK_SPEED", function(unit)
    if unit ~= "player" or not ST.mhBar then return end
    local mh, oh = UnitAttackSpeed("player")
    rescale(ST.mh, ST.mhBar, mh)
    rescale(ST.oh, ST.ohBar, oh)
end)

ns:On("PLAYER_REGEN_ENABLED", function()
    ST.mh.started, ST.oh.started = nil, nil
    if ST.mhBar then ST.mhBar:Hide(); ST.ohBar:Hide() end
end)
