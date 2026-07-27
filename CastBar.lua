local _, ns = ...
ns.CastBar = {}
local CB = ns.CastBar

local WIDTH, HEIGHT, GAP, TEXT_GAP, SECTION_GAP, HOLD = 195, 13, 4, 2, 10, 0.6

local function castInfo()
    local name, _, _, startMS, endMS = UnitCastingInfo("player")
    if name then return name, startMS, endMS, false end
    local channel, _, _, channelStart, channelEnd = UnitChannelInfo("player")
    if channel then return channel, channelStart, channelEnd, true end
end

function CB:Build(container)
    if self.bar then return end
    local bar = CreateFrame("StatusBar", "HelloRogue_CastBar", container)
    bar:SetSize(WIDTH, HEIGHT)
    bar:SetPoint("BOTTOM", container, "TOP", 0, GAP)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetStatusBarColor(0.65, 0.45, 0.85)
    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(); bg:SetColorTexture(0, 0, 0, 0.55)
    local label = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", 4, 0); label:SetPoint("RIGHT", -40, 0); label:SetJustifyH("LEFT")
    if label.SetWordWrap then label:SetWordWrap(false) end
    local timer = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    timer:SetPoint("RIGHT", -4, 0)
    self.bar, self.label, self.timer, self.container = bar, label, timer, container
    bar:SetScript("OnUpdate", function(self)
        if CB.holdUntil then
            if GetTime() >= CB.holdUntil then CB.holdUntil = nil; self:Hide() end
            return
        end
        if not CB.startTime then return end
        local now = GetTime()
        if now >= CB.endTime then CB:Stop(); return end
        local total, elapsed = CB.endTime - CB.startTime, now - CB.startTime
        self:SetValue(CB.channelling and total - elapsed or elapsed)
        CB.timer:SetText(("%.1f"):format(CB.endTime - now))
    end)
    bar:Hide()
    self:Apply()
end

function CB:Start()
    if not self.bar or HelloRogueCharDB.showCastBar == false then return end
    local name, startMS, endMS, channelling = castInfo()
    if not name then self:Stop(); return end
    self.startTime, self.endTime = startMS / 1000, endMS / 1000
    self.channelling, self.holdUntil = channelling, nil
    self.bar:SetStatusBarColor(0.65, 0.45, 0.85)
    self.bar:SetMinMaxValues(0, self.endTime - self.startTime)
    self.bar:SetValue(channelling and self.endTime - self.startTime or 0)
    self.label:SetText(name); self.bar:Show()
end

function CB:Stop()
    self.startTime, self.endTime, self.channelling = nil, nil, nil
    if self.bar and not self.holdUntil then self.bar:Hide() end
end

function CB:Fail(word)
    if not (self.bar and self.startTime) then return end
    self.startTime, self.endTime, self.channelling = nil, nil, nil
    self.bar:SetStatusBarColor(0.9, 0.25, 0.25)
    self.label:SetText(word); self.timer:SetText("")
    self.bar:SetValue(select(2, self.bar:GetMinMaxValues()))
    self.holdUntil = GetTime() + HOLD
    self.bar:Show()
end

function CB:Apply()
    if not self.bar then return end
    local enabled = HelloRogueCharDB.showCastBar ~= false
    if ns.ActionBar.rangeText then
        ns.ActionBar.rangeText:ClearAllPoints()
        if enabled then ns.ActionBar.rangeText:SetPoint("BOTTOM", self.bar, "TOP", 0, TEXT_GAP)
        else ns.ActionBar.rangeText:SetPoint("BOTTOM", self.container, "TOP", 0, SECTION_GAP) end
    end
    if not enabled then self.startTime, self.holdUntil = nil, nil; self.bar:Hide() end
    self:SyncBlizzard()
end

function CB:SyncBlizzard()
    local blizzard = _G.PlayerCastingBarFrame
    if not (blizzard and blizzard.SetAndUpdateShowCastbar) then return end
    local clusterShown = not ns.ActionBar.container or ns.ActionBar.container:IsShown()
    blizzard:SetAndUpdateShowCastbar(not (HelloRogueCharDB.showCastBar ~= false and clusterShown))
end

function CB:SetVisible(visible)
    HelloRogueCharDB.showCastBar = visible and true or false
    self:Apply()
    if visible then self:Start() end
end

local function start(unit) if unit == "player" then CB:Start() end end
local function stop(unit) if unit == "player" then CB:Stop() end end
ns:On("UNIT_SPELLCAST_START", start)
ns:On("UNIT_SPELLCAST_CHANNEL_START", start)
ns:On("UNIT_SPELLCAST_DELAYED", start)
ns:On("UNIT_SPELLCAST_CHANNEL_UPDATE", start)
ns:On("UNIT_SPELLCAST_STOP", stop)
ns:On("UNIT_SPELLCAST_CHANNEL_STOP", stop)
ns:On("UNIT_SPELLCAST_INTERRUPTED", function(unit) if unit == "player" then CB:Fail("Interrupted") end end)
ns:On("UNIT_SPELLCAST_FAILED", function(unit) if unit == "player" then CB:Fail("Failed") end end)
ns:On("PLAYER_ENTERING_WORLD", function() if CB.bar and castInfo() then CB:Start() end end)
