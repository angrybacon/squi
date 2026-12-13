---@type string, Squi
local _, S = ...

local GAP = 4
local OFFSET = 120

local function ConfigurePosition()
  S.Commons.ConfigureLayout({
    [Enum.EditModeSystem.CooldownViewer] = {
      [Enum.EditModeCooldownViewerSystemIndices.BuffIcon] = {
        anchor = {
          anchor = "BOTTOM",
          anchored = "TOP",
          on = "EssentialCooldownViewer",
          x = 0,
          y = -GAP,
        },
      },
      [Enum.EditModeCooldownViewerSystemIndices.Essential] = {
        anchor = {
          anchor = "CENTER",
          anchored = "TOP",
          on = "UIParent",
          x = 0,
          y = -OFFSET,
        },
      },
    },
  })
end

table.insert(S.Modules, function()
  SetCVar("cooldownViewerEnabled", "0")
  ConfigurePosition()
end)
