std = "lua51"
max_line_length = false
exclude_files = { "Tests/**" }
unused_args = false
ignore = { "211/ADDON_NAME", "432/self" }

globals = {
    "HelloRogueDB", "HelloRogueCharDB", "SlashCmdList",
    "SLASH_HELLOROGUE1", "SLASH_HELLOROGUE2",
}

read_globals = {
    "_G", "CreateFrame", "UIParent", "GameTooltip", "GameTooltip_Hide", "Settings", "ReloadUI",
    "RegisterStateDriver", "UnregisterStateDriver", "InCombatLockdown", "print", "C_Timer", "C_Spell",
    "C_UnitAuras", "Enum", "SetOverrideBindingClick", "ClearOverrideBindings", "GetMouseFocus",
    "HelloUIClassBarAPI",
    "GetMouseFoci", "IsShiftKeyDown", "IsControlKeyDown", "IsAltKeyDown", "AutoCastShine_AutoCastStart",
    "AutoCastShine_AutoCastStop", "AutoCastOverlayMixin", "ActionButtonSpellAlertMixin",
    "ActionButton_ShowOverlayGlow", "ActionButton_OverlayGlowAnimOutFinished",
    "GetInventoryItemTexture", "GetInventoryItemLink",
    "GetItemInfo", "GetItemInfoInstant", "GetItemCount", "GetWeaponEnchantInfo", "GetSpellInfo",
    "GetSpellCooldown", "GetSpellPowerCost", "IsUsableSpell", "IsSpellInRange", "UnitCastingInfo",
    "UnitChannelInfo", "GetTalentTabInfo", "UnitClass", "UnitRace", "UnitAttackSpeed", "UnitCanAttack",
    "UnitPower", "UnitPowerMax", "UnitExists", "UnitIsDead", "UnitHealth", "UnitHealthMax", "UnitBuff",
    "UnitDebuff", "UnitGUID", "GetComboPoints", "CombatLogGetCurrentEventInfo", "GetTime", "IsStealthed",
    "UIDropDownMenu_SetWidth", "UIDropDownMenu_Initialize", "UIDropDownMenu_CreateInfo",
    "UIDropDownMenu_AddButton", "UIDropDownMenu_SetText", "wipe",
}
