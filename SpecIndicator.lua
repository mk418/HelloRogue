local _, ns = ...
ns.SpecIndicator = {}
local SI = ns.SpecIndicator

local labels = { assassination = "ASSASSIN", combat = "COMBAT", subtlety = "SUBTLETY" }

function SI:Detect()
    -- Combat wins all ties, which is the least surprising leveling default.
    local points = { assassination = 0, combat = 0, subtlety = 0 }
    for tab = 1, 3 do
        local _, _, spent = GetTalentTabInfo(tab)
        if tab == 1 then points.assassination = spent or 0
        elseif tab == 2 then points.combat = spent or 0
        else points.subtlety = spent or 0 end
    end
    local result, best = "combat", points.combat
    if points.assassination > best then result, best = "assassination", points.assassination end
    if points.subtlety > best then result = "subtlety" end
    self.current = result
    if self.text then self.text:SetText(labels[result]) end
    return result
end

function SI:Current()
    return self.current or self:Detect()
end

function SI:Build(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(62, 22)
    local text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    text:SetPoint("CENTER")
    self.frame, self.text = frame, text
    self:Detect()
    return frame
end

local function refresh()
    if not ns.enabled or InCombatLockdown() then return end
    local before = SI.current
    SI:Detect()
    if before and before ~= SI.current and ns.ActionBar then ns.ActionBar:RefreshSecureState() end
end

ns:On("PLAYER_LOGIN", refresh)
ns:On("PLAYER_TALENT_UPDATE", refresh)
ns:On("CHARACTER_POINTS_CHANGED", refresh)
