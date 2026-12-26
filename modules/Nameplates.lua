---@type string, Squi
local _, S = ...

local TOTEM_ICON_SIZE = 48

---Shorthand toggler for multiple flags
---@param key string
---@param flags table<number, boolean>
local function SetFlags(key, flags)
  for flag, enabled in pairs(flags) do
    C_CVar.SetCVarBitfield(key, flag, enabled)
  end
end

local function ConfigureAuras()
  SetCVar("nameplateAuraScale", 1.0)
  SetCVar("nameplateDebuffPadding", 0.0)
  SetFlags("nameplateEnemyNpcAuraDisplay", {
    [Enum.NamePlateEnemyNpcAuraDisplay.Buffs] = true,
    [Enum.NamePlateEnemyNpcAuraDisplay.CrowdControl] = false,
    [Enum.NamePlateEnemyNpcAuraDisplay.Debuffs] = true,
  })
  SetFlags("nameplateEnemyPlayerAuraDisplay", {
    [Enum.NamePlateEnemyPlayerAuraDisplay.Buffs] = true,
    [Enum.NamePlateEnemyPlayerAuraDisplay.Debuffs] = true,
    [Enum.NamePlateEnemyPlayerAuraDisplay.LossOfControl] = false,
  })
  SetFlags("nameplateFriendlyPlayerAuraDisplay", {
    [Enum.NamePlateFriendlyPlayerAuraDisplay.Buffs] = true,
    [Enum.NamePlateFriendlyPlayerAuraDisplay.Debuffs] = true,
    [Enum.NamePlateFriendlyPlayerAuraDisplay.LossOfControl] = false,
  })
end

local function ConfigureCastbars()
  SetFlags("nameplateCastBarDisplay", {
    [Enum.NamePlateCastBarDisplay.HighlightImportantCasts] = false,
    [Enum.NamePlateCastBarDisplay.HighlightWhenCastTarget] = false,
    [Enum.NamePlateCastBarDisplay.SpellIcon] = false,
    [Enum.NamePlateCastBarDisplay.SpellName] = true,
    [Enum.NamePlateCastBarDisplay.SpellTarget] = true,
  })
end

local function ConfigureNames()
  SetCVar("UnitNameEnemyMinionName", "1")
  SetCVar("UnitNameEnemyPlayerName", "1")
  SetCVar("UnitNameFriendlyMinionName", "0")
  SetCVar("UnitNameFriendlyPlayerName", "1")
  SetCVar("UnitNameFriendlySpecialNPCName", "1")
  SetCVar("UnitNameFriendlyTotemName", "0")
  SetCVar("UnitNameHostleNPC", "1") -- NOTE Also misspelled in Blizzard's UI
  SetCVar("UnitNameInteractiveNPC", "1")
  SetCVar("UnitNameNPC", "0")
  SetCVar("UnitNameNonCombatCreatureName", "1")
  SetCVar("UnitNameOwn", "0")
  SetCVar("UnitSurnameOwn", "0")
  SetCVar("nameplateShowFriendlyRealmName", "0")
end

local function ConfigurePets()
  SetCVar("nameplateShowEnemyMinions", "1")
  SetCVar("nameplateShowFriendlyPlayerMinions", "0")
end

local function ConfigurePlayers()
  SetCVar("nameplateShowClassColor", "0")
  SetCVar("nameplateShowFriendlyClassColor", "0")
  SetCVar("nameplateShowOnlyNameForFriendlyPlayerUnits", "0")
  SetCVar("nameplateShowSelf", "0")
  SetCVar("nameplateUseClassColorForFriendlyPlayerUnitNames", "1")
  -- NOTE Drop the plates of friendly players where it's crowded e.g. capitals
  local frame = CreateFrame("Frame")
  frame:RegisterEvent("PLAYER_ENTERING_WORLD")
  frame:RegisterEvent("PLAYER_UPDATE_RESTING")
  frame:SetScript("OnEvent", function()
    SetCVar("nameplateShowFriendlyPlayers", IsResting() and "0" or "1")
  end)
end

local function ConfigureTotems()
  SetCVar("nameplateShowFriendlyPlayerTotems", "1")

  ---Show the totem icon in place of the nameplate content
  ---@param nameplate table
  ---@param unit string
  local function Refresh(nameplate, unit)
    local unitFrame = nameplate.UnitFrame
    if not unitFrame then
      return
    end
    local texture = nameplate.__Squi_Nameplates_Totem
    -- TODO The healthbar likely reappears in dungeons, test it without a group
    --      by printing `issecretvalue` on both `name` and `kind` to see which
    --      one is restricted.
    local name, kind = UnitName(unit), UnitCreatureType(unit)
    local icon = not issecretvalue(name)
      and not issecretvalue(kind)
      and kind == "Totem"
      and C_Spell.GetSpellTexture((name:gsub("%s+[%dIVX]+$", "")))
    -- NOTE Nameplates are recycled so always set the alpha explicitly
    unitFrame:SetAlpha(icon and 0 or 1)
    if not icon then
      if texture then
        texture:Hide()
      end
      return
    end
    if not texture then
      texture = nameplate:CreateTexture(nil, "OVERLAY")
      texture:SetSize(TOTEM_ICON_SIZE, TOTEM_ICON_SIZE)
      texture:SetPoint("BOTTOM", nameplate, "TOP", 0, 0)
      nameplate.__Squi_Nameplates_Totem = texture
    end
    texture:SetTexture(icon)
    texture:Show()
  end

  local frame = CreateFrame("Frame")
  frame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
  frame:RegisterEvent("PLAYER_REGEN_ENABLED")
  frame:SetScript("OnEvent", function(_, event, unit)
    if event == "NAME_PLATE_UNIT_ADDED" then
      local nameplate = C_NamePlate.GetNamePlateForUnit(unit)
      if nameplate then
        Refresh(nameplate, unit)
      end
      return
    end
    for _, nameplate in ipairs(C_NamePlate.GetNamePlates()) do
      local plateUnit = nameplate.UnitFrame and nameplate.UnitFrame.unit
      if plateUnit then
        Refresh(nameplate, plateUnit)
      end
    end
  end)
end

table.insert(S.Modules, function()
  SetCVar("ShowQuestUnitCircles", "1") -- NOTE Currently not working in Forever
  SetCVar("nameplateShowAll", "1")
  SetCVar("nameplateShowEnemies", "1")
  SetCVar("nameplateShowEnemyMinus", "1")
  SetCVar("nameplateShowFriendlyNpcs", "0")
  SetCVar("nameplateShowOffscreen", "0")
  SetCVar("nameplateSize", Enum.NamePlateSize.Large)
  SetCVar("nameplateStyle", Enum.NamePlateStyle.Thin)
  SetFlags("nameplateInfoDisplay", {
    [Enum.NamePlateInfoDisplay.CurrentHealthPercent] = false,
    [Enum.NamePlateInfoDisplay.CurrentHealthValue] = true,
    [Enum.NamePlateInfoDisplay.RarityIcon] = true,
  })
  SetFlags("nameplateSimplifiedTypes", {
    [Enum.NamePlateSimplifiedType.FriendlyNpc] = false,
    [Enum.NamePlateSimplifiedType.FriendlyPlayer] = false,
    [Enum.NamePlateSimplifiedType.Minion] = false,
    [Enum.NamePlateSimplifiedType.MinusMob] = false,
  })
  SetFlags("nameplateStackingTypes", {
    [Enum.NamePlateStackType.Enemy] = true,
    [Enum.NamePlateStackType.Friendly] = false,
  })
  SetFlags("nameplateThreatDisplay", {
    [Enum.NamePlateThreatDisplay.Flash] = false,
    [Enum.NamePlateThreatDisplay.HealthBarColor] = true,
    [Enum.NamePlateThreatDisplay.Progressive] = true,
  })
  ConfigureAuras()
  ConfigureCastbars()
  ConfigureNames()
  ConfigurePets()
  ConfigurePlayers()
  ConfigureTotems()
end)
