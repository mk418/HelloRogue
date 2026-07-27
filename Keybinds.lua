local _, ns = ...
ns.Keybinds = {}
local KB = ns.Keybinds
local owner = CreateFrame("Frame", "HelloRogue_BindOwner")

local function defaults()
    return {
        ability = {
            "1", "2", "3", "4", "5", "6", "7",
            "SHIFT-1", "SHIFT-2", "SHIFT-3", "SHIFT-4", "SHIFT-5", "SHIFT-6", "SHIFT-7",
            "CTRL-1", "CTRL-2", "CTRL-3", "CTRL-4", "CTRL-5", "CTRL-6", "CTRL-7",
        },
        utility = { "ALT-1", "ALT-2", "ALT-3", "ALT-4", "ALT-5", "ALT-6", "ALT-7", "ALT-8", "ALT-9" },
    }
end

local MODIFIERS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, UNKNOWN = true }
local function chord(key)
    if not key or MODIFIERS[key] then return nil end
    local value = ""
    if IsAltKeyDown() then value = value .. "ALT-" end
    if IsControlKeyDown() then value = value .. "CTRL-" end
    if IsShiftKeyDown() then value = value .. "SHIFT-" end
    return value .. key
end
local function shortKey(key)
    if not key then return "" end
    return key:gsub("ALT%-", "a"):gsub("CTRL%-", "c"):gsub("SHIFT%-", "s"):gsub("BUTTON", "m")
end
local function mouseFocus()
    if GetMouseFoci then local focused = GetMouseFoci(); return focused and focused[1] end
    if GetMouseFocus then return GetMouseFocus() end
end
local function orderedUtility()
    local result = {}
    for _, button in ipairs(ns.ActionBar.utilityButtons or {}) do if button:IsShown() then result[#result + 1] = button end end
    return result
end
local function eachList(bindings, handler)
    handler(bindings.ability); handler(bindings.utility)
end
local function removeKey(bindings, key)
    eachList(bindings, function(list)
        for position, candidate in pairs(list) do if candidate == key then list[position] = nil end end
    end)
end

function KB:Apply()
    if not ns.enabled or not ns.ActionBar.buttons or InCombatLockdown() then return end
    ClearOverrideBindings(owner)
    if HelloRogueCharDB.showBars == false then return end
    local bindings = HelloRogueCharDB.keybinds
    if not bindings then return end
    local function bind(list, buttons)
        for position, key in pairs(list) do
            local button = buttons[position]
            if button and key and key ~= "" then SetOverrideBindingClick(owner, true, key, button:GetName(), "LeftButton") end
        end
    end
    bind(bindings.ability, ns.ActionBar.buttons)
    bind(bindings.utility, orderedUtility())
end

function KB:SetLabel(button, key)
    if not button._hrKeyLabel then
        local label = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
        label:SetPoint("TOPRIGHT", -2, -2); label:SetJustifyH("RIGHT"); button._hrKeyLabel = label
    end
    button._hrKeyLabel:SetText(shortKey(key))
end

function KB:RefreshLabels()
    if not ns.ActionBar.buttons then return end
    local bindings = HelloRogueCharDB.keybinds
    for position, button in ipairs(ns.ActionBar.buttons) do self:SetLabel(button, bindings and bindings.ability[position]) end
    local utility = orderedUtility()
    for position, button in ipairs(utility) do self:SetLabel(button, bindings and bindings.utility[position]) end
    for _, button in ipairs(ns.ActionBar.utilityButtons or {}) do if not button:IsShown() then self:SetLabel(button, nil) end end
end

function KB:Assign(kind, position, key)
    local bindings = HelloRogueCharDB.keybinds
    removeKey(bindings, key); bindings[kind][position] = key
    self:Apply(); self:RefreshLabels()
    print(("|cffffd100HelloRogue|r bound %s to %s slot %d"):format(key, kind, position))
end
function KB:Clear(kind, position)
    HelloRogueCharDB.keybinds[kind][position] = nil
    self:Apply(); self:RefreshLabels()
end
function KB:ClearAll()
    HelloRogueCharDB.keybinds = { ability = {}, utility = {} }
    self:Apply(); self:RefreshLabels(); print("|cffffd100HelloRogue|r keybindings cleared.")
end
function KB:ResetDefaults()
    HelloRogueCharDB.keybinds = defaults()
    self:Apply(); self:RefreshLabels(); print("|cffffd100HelloRogue|r keybindings reset.")
end

function KB:TargetUnderMouse()
    local focused = mouseFocus()
    if not focused then return end
    for position, button in ipairs(ns.ActionBar.buttons or {}) do if button == focused then return "ability", position end end
    for position, button in ipairs(orderedUtility()) do if button == focused then return "utility", position end end
end
function KB:OnKey(key)
    if key == "ESCAPE" then self:ExitMode(); return end
    local kind, position = self:TargetUnderMouse()
    if not kind then return end
    if key == "DELETE" or key == "BACKSPACE" then self:Clear(kind, position); return end
    local binding = chord(key)
    if binding then self:Assign(kind, position, binding) end
end
function KB:EnsureUI()
    if self.capture then return end
    local capture = CreateFrame("Frame", nil, UIParent)
    capture:SetPoint("CENTER"); capture:SetSize(1, 1); capture:SetFrameStrata("FULLSCREEN_DIALOG")
    capture:EnableKeyboard(false); capture:SetPropagateKeyboardInput(false); capture:Hide()
    capture:SetScript("OnKeyDown", function(_, key) KB:OnKey(key) end)
    self.capture = capture
    local banner = capture:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    banner:SetPoint("TOP", UIParent, "TOP", 0, -140)
    banner:SetText("HelloRogue keybind mode\nHover a button and press a key. Delete clears. Esc exits.")
    banner:Hide(); self.banner = banner
end
function KB:EnterMode()
    if not ns.enabled or not ns.ActionBar.buttons then return end
    if HelloRogueCharDB.showBars == false then print("|cffffd100HelloRogue|r turn the bars on first."); return end
    if InCombatLockdown() then print("|cffffd100HelloRogue|r can't edit bindings in combat."); return end
    self.mode = true; self:EnsureUI(); self.capture:EnableKeyboard(true); self.capture:Show(); self.banner:Show()
    self:RefreshLabels(); print("|cffffd100HelloRogue|r keybind mode: hover a button and press a key.")
end
function KB:ExitMode()
    self.mode = false
    if self.capture then self.capture:EnableKeyboard(false); self.capture:Hide() end
    if self.banner then self.banner:Hide() end
    self:Apply()
end
function KB:ToggleMode() if self.mode then self:ExitMode() else self:EnterMode() end end

ns:On("ADDON_LOADED", function(name)
    if name == ns.ADDON_NAME and HelloRogueCharDB.keybinds == nil then HelloRogueCharDB.keybinds = defaults() end
end)
ns:On("PLAYER_REGEN_DISABLED", function()
    if KB.mode then KB:ExitMode(); print("|cffffd100HelloRogue|r keybind mode closed (entered combat).") end
end)
