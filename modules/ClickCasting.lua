---@type string, Squi
local _, S = ...

local Spells = {
  -- Shaman
  ChainHeal1 = 1064,
  CureDisease = 2870,
  CurePoison = 526,
  HealingWave6 = 959,
  HealingWave7 = 8005,
}

local Modifiers = {
  Alt = 48,
  Ctrl = 12,
  None = 0,
  Shift = 3,
}

---Spells per click button and modifier, per class
local PROFILES = {
  SHAMAN = {
    Button4 = { [Modifiers.None] = Spells.CureDisease },
    Button5 = { [Modifiers.None] = Spells.CurePoison },
    LeftButton = {
      [Modifiers.None] = Spells.HealingWave6,
      [Modifiers.Ctrl] = Spells.HealingWave7,
    },
    RightButton = {
      [Modifiers.None] = Spells.ChainHeal1,
      [Modifiers.Ctrl] = Spells.ChainHeal1,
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
