---@type string, Squi
local _, S = ...

local MARGIN = S.Commons.Bars.Margin

local function ConfigureLabels()
  local cooldownFontId = "SquiCooldownFont"
  local cooldownFont = CreateFont(cooldownFontId)
  S.Fonts.Set(
    cooldownFont,
    { face = "Gothic", outline = true, scale = "Heading1" }
  )
  for _, prefix in ipairs({
    "ActionButton", -- Primary 1
    "MultiBarBottomLeftButton", -- Primary 2
    "MultiBarLeftButton", -- Primary 3
    "MultiBarBottomRightButton", -- Secondary 1
    "MultiBarRightButton", -- Secondary 2
  }) do
    for index = 1, NUM_ACTIONBAR_BUTTONS do
      local button = _G[prefix .. index]
      S.Commons.Hide(button.HotKey)
      S.Commons.Hide(button.Name)
      button.cooldown:SetCountdownFont(cooldownFontId)
    end
  end
  for index = 1, NUM_PET_ACTION_SLOTS do
    S.Commons.Hide(_G["PetActionButton" .. index].HotKey)
  end
end

local function ConfigureModifiers()
  -- NOTE Primary bars
  RegisterStateDriver(MainActionBar, "visibility", "[mod:ctrl] hide;show")
  RegisterStateDriver(MultiBarBottomLeft, "visibility", "[mod:ctrl] hide;show")
  -- NOTE Secondary bars
  RegisterStateDriver(MultiBarRight, "visibility", "[mod:ctrl] show;hide")
  RegisterStateDriver(MultiBarBottomRight, "visibility", "[mod:ctrl] show;hide")
end

-- NOTE Bars anchored on one another get snapped by Edit Mode, hiding a bar
--      then moves the snapped ones which is blocked in combat. Anchor every
--      bar on the screen from its bottom edge, one row above the other.
local function ConfigurePosition()
  local pitch = S.Commons.Bars.Pitch()
  S.Commons.ConfigureLayout({
    [Enum.EditModeSystem.ActionBar] = {
      [Enum.EditModeActionBarSystemIndices.MainBar] = {
        anchor = {
          anchor = "BOTTOM",
          anchored = "BOTTOM",
          on = "UIParent",
          x = 0,
          y = MARGIN,
        },
      },
      [Enum.EditModeActionBarSystemIndices.Bar2] = {
        anchor = {
          anchor = "BOTTOM",
          anchored = "BOTTOM",
          on = "UIParent",
          x = 0,
          y = MARGIN + pitch,
        },
      },
      [Enum.EditModeActionBarSystemIndices.Bar3] = {
        anchor = {
          anchor = "BOTTOM",
          anchored = "BOTTOM",
          on = "UIParent",
          x = 0,
          y = MARGIN,
        },
      },
      [Enum.EditModeActionBarSystemIndices.RightBar1] = {
        anchor = {
          anchor = "BOTTOM",
          anchored = "BOTTOM",
          on = "UIParent",
          x = 0,
          y = MARGIN + pitch,
        },
        settings = {
          [Enum.EditModeActionBarSetting.Orientation] = Enum.ActionBarOrientation.Horizontal,
        },
      },
      [Enum.EditModeActionBarSystemIndices.RightBar2] = {
        anchor = {
          anchor = "BOTTOM",
          anchored = "BOTTOM",
          on = "UIParent",
          x = 0,
          y = MARGIN + pitch * 2,
        },
        settings = {
          [Enum.EditModeActionBarSetting.Orientation] = Enum.ActionBarOrientation.Horizontal,
        },
      },
      [Enum.EditModeActionBarSystemIndices.PetActionBar] = {
        anchor = {
          anchor = "BOTTOM",
          anchored = "BOTTOM",
          on = "UIParent",
          x = 0,
          y = MARGIN + pitch * 3,
        },
      },
    },
    [Enum.EditModeSystem.TotemActionBar] = {
      anchor = {
        anchor = "BOTTOM",
        anchored = "BOTTOM",
        on = "UIParent",
        x = 0,
        y = MARGIN + pitch * 3,
      },
    },
  })
end

local function ConfigureVisibility()
  SetActionBarToggles(true, true, true, true, false, false, false, "")
  S.Commons.Hide(MainActionBar.EndCaps)
  S.Commons.Hide(MainActionBar.ActionBarPageNumber)
  S.Commons.Hide(MainActionBar.BorderArt)
  for _, pool in ipairs({
    MainActionBar.HorizontalDividersPool,
    MainActionBar.VerticalDividersPool,
  }) do
    for divider in pool:EnumerateActive() do
      S.Commons.Hide(divider)
    end
  end
  S.Commons.Peek(
    MultiCastActionBarFrame,
    -- NOTE The flyouts hang above the bar, outside of its rectangle but should
    --      still catch hover events.
    MultiCastFlyoutFrame,
    MultiCastFlyoutFrameOpenButton
  )
end

table.insert(S.Modules, function()
  SetCVar("countdownForCooldowns", "1")
  ConfigureLabels()
  ConfigureModifiers()
  ConfigurePosition()
  ConfigureVisibility()
end)
