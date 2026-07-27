local _, ns = ...
ns.Config = {}
local Config = ns.Config

local defaults = {
    schema = 1,
    showBars = true,
    showCastBar = true,
    locked = true,
    mhCoating = "instant",
    ohCoating = "deadly",
}

local function applyDefaults(target, source)
    for key, value in pairs(source) do
        if target[key] == nil then target[key] = value end
    end
end

function Config:Init()
    HelloRogueDB = HelloRogueDB or { schema = 1 }
    HelloRogueCharDB = HelloRogueCharDB or {}
    applyDefaults(HelloRogueCharDB, defaults)
end

local function checkbox(parent, label, anchor, gap)
    local button = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    button:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, gap or -6)
    local text = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("LEFT", button, "RIGHT", 2, 0)
    text:SetText(label)
    return button
end

local function coatingDropDown(parent, label, anchor, hand)
    local text = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -14)
    text:SetText(label)
    local dropdown = CreateFrame("Frame", "HelloRogue" .. hand .. "CoatingDropDown", parent, "UIDropDownMenuTemplate")
    dropdown:SetPoint("LEFT", text, "RIGHT", -8, -2)
    UIDropDownMenu_SetWidth(dropdown, 150)
    UIDropDownMenu_Initialize(dropdown, function(_, level)
        for _, key in ipairs(ns.Coatings.ORDER) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = ns.Coatings:Label(key)
            info.checked = HelloRogueCharDB[hand .. "Coating"] == key
            info.func = function()
                ns.Coatings:SetSelection(hand, key)
                UIDropDownMenu_SetText(dropdown, ns.Coatings:Label(key))
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)
    return text, dropdown
end

function Config:CreatePanel()
    local panel = CreateFrame("Frame")
    panel.name = "HelloRogue"
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("HelloRogue")
    local subtitle = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    subtitle:SetText("Spec-aware Rogue ability manager for Classic Era.")

    local bars = checkbox(panel, "Show HelloRogue bars", subtitle, -18)
    local locked = checkbox(panel, "Lock position", bars)
    local castbar = checkbox(panel, "Show cast bar (hides Blizzard's)", locked)
    local mhLabel, mh = coatingDropDown(panel, "Main-hand coating", castbar, "mh")
    local ohLabel, oh = coatingDropDown(panel, "Off-hand coating", mhLabel, "oh")

    local reset = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reset:SetSize(120, 22)
    reset:SetPoint("TOPLEFT", ohLabel, "BOTTOMLEFT", 0, -18)
    reset:SetText("Reset position")
    reset:SetScript("OnClick", function() ns.ActionBar:ResetPosition() end)

    local function sync()
        bars:SetChecked(HelloRogueCharDB.showBars ~= false)
        locked:SetChecked(HelloRogueCharDB.locked ~= false)
        castbar:SetChecked(HelloRogueCharDB.showCastBar ~= false)
        UIDropDownMenu_SetText(mh, ns.Coatings:Label(HelloRogueCharDB.mhCoating))
        UIDropDownMenu_SetText(oh, ns.Coatings:Label(HelloRogueCharDB.ohCoating))
    end
    bars:SetScript("OnClick", function(self) ns.ActionBar:SetVisible(self:GetChecked()); sync() end)
    locked:SetScript("OnClick", function(self) ns.ActionBar:SetLocked(self:GetChecked()); sync() end)
    castbar:SetScript("OnClick", function(self) ns.CastBar:SetVisible(self:GetChecked()); sync() end)
    panel:SetScript("OnShow", sync)

    local help = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    help:SetPoint("TOPLEFT", reset, "BOTTOMLEFT", 0, -16)
    help:SetJustifyH("LEFT")
    help:SetText("The combat layout follows your dominant talent tree; stealth swaps securely in combat.\n" ..
        "Use /hr keys and hover a button to edit its binding. Weapon Stone chooses\n" ..
        "a sharpening stone for blades or a weightstone for maces.")

    if Settings and Settings.RegisterCanvasLayoutCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
        self.category = category
    end
    self.panel = panel
end

function Config:OpenPanel()
    if Settings and Settings.OpenToCategory and self.category then
        Settings.OpenToCategory(self.category:GetID())
    end
end
