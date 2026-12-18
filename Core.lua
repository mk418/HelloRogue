local ADDON_NAME, ns = ...
ns.ADDON_NAME = ADDON_NAME

ns.eventFrame = CreateFrame("Frame")
ns.eventHandlers = {}

ns.eventFrame:SetScript("OnEvent", function(_, event, ...)
    if event ~= "ADDON_LOADED" and event ~= "PLAYER_LOGIN" and not ns.enabled then return end
    local handlers = ns.eventHandlers[event]
    if not handlers then return end
    for index = 1, #handlers do handlers[index](...) end
end)

function ns:On(event, handler)
    if not self.eventHandlers[event] then
        self.eventHandlers[event] = {}
        self.eventFrame:RegisterEvent(event)
    end
    table.insert(self.eventHandlers[event], handler)
end

-- A locally animated autocast shine avoids registering addon buttons with the
-- protected pet-bar overlay manager on recent Era clients.
local SPEEDS = { 2, 4, 6, 8 }
local function shineUpdate(self, elapsed)
    local distance = self:GetWidth()
    for index = 1, 4 do
        local speed = SPEEDS[index]
        local timer = (self._timers[index] + elapsed) % (speed * 4)
        self._timers[index] = timer
        local phase, offset = math.floor(timer / speed), (timer % speed) / speed * distance
        local a, b = self.sparkles[index], self.sparkles[index + 4]
        local c, d = self.sparkles[index + 8], self.sparkles[index + 12]
        if phase == 0 then
            a:SetPoint("CENTER", self, "TOPLEFT", offset, 0); b:SetPoint("CENTER", self, "BOTTOMRIGHT", -offset, 0)
            c:SetPoint("CENTER", self, "TOPRIGHT", 0, -offset); d:SetPoint("CENTER", self, "BOTTOMLEFT", 0, offset)
        elseif phase == 1 then
            a:SetPoint("CENTER", self, "TOPRIGHT", 0, -offset); b:SetPoint("CENTER", self, "BOTTOMLEFT", 0, offset)
            c:SetPoint("CENTER", self, "BOTTOMRIGHT", -offset, 0); d:SetPoint("CENTER", self, "TOPLEFT", offset, 0)
        elseif phase == 2 then
            a:SetPoint("CENTER", self, "BOTTOMRIGHT", -offset, 0); b:SetPoint("CENTER", self, "TOPLEFT", offset, 0)
            c:SetPoint("CENTER", self, "BOTTOMLEFT", 0, offset); d:SetPoint("CENTER", self, "TOPRIGHT", 0, -offset)
        else
            a:SetPoint("CENTER", self, "BOTTOMLEFT", 0, offset); b:SetPoint("CENTER", self, "TOPRIGHT", 0, -offset)
            c:SetPoint("CENTER", self, "TOPLEFT", offset, 0); d:SetPoint("CENTER", self, "BOTTOMRIGHT", -offset, 0)
        end
    end
end

function ns:AttachShine(button, size)
    local shine
    if AutoCastOverlayMixin then
        shine = CreateFrame("Frame", nil, button, "AutoCastOverlayTemplate")
        if shine.Corners then shine.Corners:Hide() end
        shine._localAnim = shine.sparkles and #shine.sparkles == 16
    elseif AutoCastShine_AutoCastStart then
        shine = CreateFrame("Frame", button:GetName() .. "Shine", button, "AutoCastShineTemplate")
    else
        return
    end
    shine:SetSize(size, size)
    shine:SetPoint("CENTER")
    shine:SetFrameLevel((button:GetFrameLevel() or 0) + 4)
    shine:Hide()
    button._shine, button._shineOn = shine, false
end

function ns:SetShine(button, enabled, red, green, blue)
    local shine = button and button._shine
    if not shine then return end
    enabled = enabled and true or false
    if button._shineOn == enabled then return end
    if enabled then
        shine:Show()
        if shine._localAnim then
            for _, sparkle in ipairs(shine.sparkles) do
                if red then sparkle:SetVertexColor(red, green, blue) end
                sparkle:Show()
            end
            shine._timers = { 0, 0, 0, 0 }
            shine:SetScript("OnUpdate", shineUpdate)
        elseif AutoCastShine_AutoCastStart then
            AutoCastShine_AutoCastStart(shine, red, green, blue)
        end
    else
        if shine._localAnim then
            shine:SetScript("OnUpdate", nil)
            for _, sparkle in ipairs(shine.sparkles) do sparkle:Hide() end
        elseif AutoCastShine_AutoCastStop then
            AutoCastShine_AutoCastStop(shine)
        end
        shine:Hide()
    end
    button._shineOn = enabled
end

ns.eventFrame:RegisterEvent("ADDON_LOADED")
ns.eventFrame:RegisterEvent("PLAYER_LOGIN")

ns:On("ADDON_LOADED", function(name)
    if name == ADDON_NAME then ns.Config:Init() end
end)

ns:On("PLAYER_LOGIN", function()
    local _, class = UnitClass("player")
    if class ~= "ROGUE" then return end
    ns.enabled = true
    ns.Config:CreatePanel()
    print("|cffffd100HelloRogue|r loaded")
end)

SLASH_HELLOROGUE1 = "/hr"
SLASH_HELLOROGUE2 = "/hellorogue"
SlashCmdList.HELLOROGUE = function(message)
    message = (message or ""):gsub("^%s+", ""):gsub("%s+$", ""):lower()
    local command, argument = message:match("^(%S+)%s*(.*)$")
    command = command or ""
    if command == "reset" then
        HelloRogueDB, HelloRogueCharDB = nil, nil
        ReloadUI()
    elseif command == "config" and ns.enabled then
        ns.Config:OpenPanel()
    elseif command == "bars" and ns.enabled then
        local show = argument == "on" or (argument ~= "off" and HelloRogueCharDB.showBars == false)
        ns.ActionBar:SetVisible(show)
    elseif command == "castbar" and ns.enabled then
        local show = argument == "on" or (argument ~= "off" and HelloRogueCharDB.showCastBar == false)
        ns.CastBar:SetVisible(show)
    elseif command == "pos" and ns.enabled then
        if argument == "reset" then ns.ActionBar:ResetPosition()
        elseif argument == "lock" then ns.ActionBar:SetLocked(true)
        elseif argument == "unlock" then ns.ActionBar:SetLocked(false)
        else ns.ActionBar:SetLocked(not HelloRogueCharDB.locked) end
    elseif command == "keys" and ns.enabled then
        if argument == "clear" then ns.Keybinds:ClearAll()
        elseif argument == "reset" then ns.Keybinds:ResetDefaults()
        else ns.Keybinds:ToggleMode() end
    elseif command == "coat" and ns.enabled then
        local hand, coating = argument:match("^([mo]h)%s+(%S+)$")
        if hand and coating and ns.Coatings:SetSelection(hand, coating) then return end
        ns.Coatings:PrintChoices()
    else
        print("|cffffd100HelloRogue|r commands:")
        print("  /hr config || /hr reset")
        print("  /hr bars [on||off]   /hr castbar [on||off]")
        print("  /hr pos [lock||unlock||reset]")
        print("  /hr keys [clear||reset]")
        print("  /hr coat <mh||oh> <none||instant||deadly||wound||crippling||mind-numbing||stone>")
    end
end
