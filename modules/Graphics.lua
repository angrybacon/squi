---@type string, Squi
local _, S = ...

table.insert(S.Modules, function()
  SetCVar("Brightness", 49)
  SetCVar("Contrast", 55)
  SetCVar("Gamma", 1.0)
  SetCVar("graphicsEnvironmentDetail", 9.0)
  SetCVar("graphicsGroundClutter", 9.0)
  SetCVar("graphicsQuality", 9.0)
  SetCVar("graphicsViewDistance", 9.0)
  SetCVar("uiScale", 0.65)
  SetCVar("useUiScale", "1")
end)
