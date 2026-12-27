---@type string, Squi
local _, S = ...

DAMAGE_TEXT_FONT = S.Fonts.Faces.Gothic
STANDARD_TEXT_FONT = S.Fonts.Faces.Sans
UNIT_NAME_FONT = S.Fonts.Faces.Gothic

---Rename confusing global region names
local Elements = {
  Countdown = SystemFont_Shadow_Large_Outline,
  Nameplate = SystemFont_NamePlate,
  NameplateLevel = SystemFont_NamePlateLevel,
  NameplateOutlined = SystemFont_NamePlate_Outlined,
  QuestDetailBody1 = QuestFont,
  QuestDetailBody2 = QuestFontNormalSmall,
  QuestDetailHeading = QuestTitleFont,
  QuestLogBody = ObjectiveFont,
  QuestLogHeading = GameFontNormalLeft,
  SystemCategory = GameFontHighlightMedium,
  SystemLabel1 = GameFontNormal,
  SystemLabel2 = GameFontNormalSmall,
  SystemPage = GameFontHighlightHuge,
  SystemPrimary = GameFontHighlightLarge,
  WorldText = SystemFont_World,
  ZoneNamePrimary = ZoneTextString,
  ZoneNameSecondary = SubZoneTextString,
  ZoneNameTertiary = PVPInfoTextString,
}

---Rename the quest text contrast options
local QuestBackgrounds = {
  Dark = 4,
  Default = 0,
  Light1 = 1,
  Light2 = 2,
  Light3 = 3,
}

table.insert(S.Modules, function()
  SetCVar("WorldTextMinSize", 10.0)
  SetCVar("WorldTextScale_v2", 1.0)
  SetCVar("enableFloatingCombatText", "1")
  SetCVar("floatingCombatTextAuras_v2", "1")
  SetCVar("floatingCombatTextCombatDamage_v2", "1")
  SetCVar("floatingCombatTextCombatHealingAbsorbSelf_v2", "0")
  SetCVar("floatingCombatTextCombatHealingAbsorbTarget_v2", "0")
  SetCVar("floatingCombatTextCombatHealing_v2", "1")
  SetCVar("floatingCombatTextCombatLogPeriodicSpells_v2", "1")
  SetCVar("floatingCombatTextCombatState_v2", "0")
  SetCVar("floatingCombatTextComboPoints_v2", "0")
  SetCVar("floatingCombatTextDamageReduction_v2", "0")
  SetCVar("floatingCombatTextDodgeParryMiss_v2", "1")
  SetCVar("floatingCombatTextEnergyGains_v2", "1")
  SetCVar("floatingCombatTextFriendlyHealers_v2", "0")
  SetCVar("floatingCombatTextHonorGains_v2", "0")
  SetCVar("floatingCombatTextLowManaHealth_v2", "0")
  SetCVar("floatingCombatTextPeriodicEnergyGains_v2", "0")
  SetCVar("floatingCombatTextReactives_v2", "0")
  SetCVar("floatingCombatTextRepChanges_v2", "0")
  SetCVar("floatingCombatTextSpellMechanicsOther_v2", "0")
  SetCVar("floatingCombatTextSpellMechanics_v2", "0")
  SetCVar("questTextContrast", QuestBackgrounds.Dark)
  S.Fonts.Set(Elements.Countdown, { face = "Gothic" })
  S.Fonts.Set(Elements.Nameplate, { face = "Gothic" })
  S.Fonts.Set(Elements.NameplateLevel, { face = "Gothic" })
  S.Fonts.Set(Elements.NameplateOutlined, { face = "Gothic" })
  S.Fonts.Set(Elements.QuestDetailBody1, { face = "Sans" })
  S.Fonts.Set(Elements.QuestDetailBody2, { face = "Sans" })
  S.Fonts.Set(
    Elements.QuestDetailHeading,
    { face = "Gothic", scale = "Heading1" }
  )
  S.Fonts.Set(Elements.QuestLogBody, { face = "Sans", scale = "Body2" })
  S.Fonts.Set(Elements.QuestLogHeading, { face = "Gothic", scale = "Body2" })
  S.Fonts.Set(Elements.SystemCategory, { face = "Gothic" })
  S.Fonts.Set(Elements.SystemLabel1, { face = "Gothic", scale = "Body1" })
  S.Fonts.Set(Elements.SystemLabel2, { face = "Gothic", scale = "Body2" })
  S.Fonts.Set(Elements.SystemPage, { face = "Gothic" })
  S.Fonts.Set(Elements.SystemPrimary, { face = "Gothic" })
  S.Fonts.Set(Elements.WorldText, { face = "Gothic", outline = true })
  S.Fonts.Set(Elements.ZoneNamePrimary, { face = "Gothic" })
  S.Fonts.Set(Elements.ZoneNameSecondary, { face = "Gothic" })
  S.Fonts.Set(Elements.ZoneNameTertiary, { face = "Gothic" })
end)
