---@type string, Squi
local _, S = ...

local Spells = {
  Priest = {
    CureDisease = 528,
    DispelMagic1 = 527,
    Heal3 = 6063,
    Heal4 = 6064,
    PrayerOfHealing1 = 596,
  },
  Shaman = {
    ChainHeal1 = 1064,
    ChainHeal2 = 10622,
    CureDisease = 2870,
    CurePoison = 526,
    HealingWave7 = 8005,
    HealingWave8 = 10395,
  },
}

local Modifiers = {
  Alt = 48,
  Ctrl = 12,
  None = 0,
  Shift = 3,
}

---Spells per click button and modifier, per class
local PROFILES = {
  PRIEST = {
    Button4 = { [Modifiers.None] = Spells.Priest.CureDisease },
    Button5 = { [Modifiers.None] = Spells.Priest.DispelMagic1 },
    LeftButton = {
      [Modifiers.None] = Spells.Priest.Heal3,
      [Modifiers.Ctrl] = Spells.Priest.Heal4,
    },
    RightButton = {
      [Modifiers.None] = Spells.Priest.PrayerOfHealing1,
      [Modifiers.Ctrl] = Spells.Priest.PrayerOfHealing1,
    },
  },
  SHAMAN = {
    Button4 = { [Modifiers.None] = Spells.Shaman.CureDisease },
    Button5 = { [Modifiers.None] = Spells.Shaman.CurePoison },
    LeftButton = {
      [Modifiers.None] = Spells.Shaman.HealingWave7,
      [Modifiers.Ctrl] = Spells.Shaman.HealingWave8,
    },
    RightButton = {
      [Modifiers.None] = Spells.Shaman.ChainHeal1,
      [Modifiers.Ctrl] = Spells.Shaman.ChainHeal2,
    },
  },
}

local function ConfigureProfile()
  if not C_ClickBindings or InCombatLockdown() then
    -- NOTE Restricted in combat, the previous profile remains effective
    return
  end
  local _, class = UnitClass("player")
  -- NOTE The profile is replaced as a whole, re-insert the default clicks
  ---@type ClickBindingInfo[]
  local profile = {
    {
      actionID = Enum.ClickBindingInteraction.Target,
      button = "LeftButton",
      modifiers = Modifiers.Alt,
      type = Enum.ClickBindingType.Interaction,
    },
    {
      actionID = Enum.ClickBindingInteraction.OpenContextMenu,
      button = "RightButton",
      modifiers = Modifiers.Alt,
      type = Enum.ClickBindingType.Interaction,
    },
  }
  for button, bindings in pairs(PROFILES[class] or {}) do
    for modifiers, spell in pairs(bindings) do
      table.insert(profile, {
        actionID = spell,
        button = button,
        modifiers = modifiers,
        type = Enum.ClickBindingType.Spell,
      })
    end
  end
  C_ClickBindings.SetProfileByInfo(profile)
end

table.insert(S.Modules, function()
  ConfigureProfile()
end)
