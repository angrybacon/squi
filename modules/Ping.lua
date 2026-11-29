---@type string, Squi
local _, S = ...

local function ConfigureBinding()
  SetBinding("ALT-F", "TOGGLEPINGLISTENER")
end

table.insert(S.Modules, function()
  SetCVar("enablePings", "1")
  SetCVar("showPingsInChat", "0")
  ConfigureBinding()
end)
