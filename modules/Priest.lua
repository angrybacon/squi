---@type string, Squi
local _, S = ...

local DEATH_FADE = 4
local DEATH_NAME = "Shadow Word: Death"
local DEATH_PATTERN = "inflicts ([%d,]+) to ([%d,]+)"
local DEATH_STRIPES = [[Interface\AddOns\Squi\textures\Stripes-16.tga]]

local function ConfigureDeath()
  local frame = CreateFrame("Frame")

  ---Lowest damage roll of the spell as per the tooltip
  ---@return number?
  local function GetLowestDamage()
    local description = C_Spell.GetSpellDescription(DEATH_NAME)
    local lowest = (description or ""):match(DEATH_PATTERN)
    return lowest and tonumber((lowest:gsub(",", "")))
  end

  ---@param nameplate table
  ---@return StatusBar
  local function GetOverlay(nameplate)
    local overlay = nameplate.__Squi_Priest_ShadowWordDeath
    if overlay then
      return overlay
    end
    local healthBar = nameplate.UnitFrame.healthBar
    overlay = CreateFrame("StatusBar", nil, healthBar)
    overlay:SetPoint("TOPLEFT", healthBar, "TOPLEFT", 0, 0)
    -- NOTE Flat bottom inset to keep the overlay from overshooting onto the
    -- border
    overlay:SetPoint("BOTTOMRIGHT", healthBar, "BOTTOMRIGHT", 0, 1)
    overlay:SetFrameLevel(healthBar:GetFrameLevel() + 1)
    -- NOTE The bar sizes the span and tints it, the stripes are tiled on top
    overlay:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    overlay:SetStatusBarColor(1, 1, 1, 0.1)
    local stripes = overlay:CreateTexture()
    stripes:SetAllPoints(overlay:GetStatusBarTexture())
    stripes:SetTexture(DEATH_STRIPES, "REPEAT", "REPEAT")
    stripes:SetHorizTile(true)
    stripes:SetVertTile(true)
    stripes:SetVertexColor(1, 1, 0, 0.5)
    -- NOTE Fade the edges to black like the health bar
    local clear = CreateColor(0, 0, 0, 0)
    local dark = CreateColor(0, 0, 0, 0.6)
    local edges = {
      { "TOPLEFT", "TOPRIGHT", "SetHeight", "VERTICAL", clear, dark },
      { "BOTTOMLEFT", "BOTTOMRIGHT", "SetHeight", "VERTICAL", dark, clear },
      { "TOPLEFT", "BOTTOMLEFT", "SetWidth", "HORIZONTAL", dark, clear },
    }
    for _, edge in ipairs(edges) do
      local fade = overlay:CreateTexture(nil, "OVERLAY")
      fade:SetPoint(edge[1], stripes, edge[1])
      fade:SetPoint(edge[2], stripes, edge[2])
      fade[edge[3]](fade, DEATH_FADE)
      fade:SetColorTexture(1, 1, 1)
      fade:SetGradient(edge[4], edge[5], edge[6])
    end
    -- NOTE The right edge is a shadow cast outside of the span instead
    local shadow = overlay:CreateTexture(nil, "OVERLAY")
    shadow:SetPoint("TOPLEFT", stripes, "TOPRIGHT")
    shadow:SetPoint("BOTTOMLEFT", stripes, "BOTTOMRIGHT")
    shadow:SetWidth(DEATH_FADE)
    shadow:SetColorTexture(1, 1, 1)
    shadow:SetGradient("HORIZONTAL", dark, clear)
    nameplate.__Squi_Priest_ShadowWordDeath = overlay
    return overlay
  end

  ---@param nameplate table
  ---@param unit string
  local function Refresh(nameplate, unit)
    local overlay = GetOverlay(nameplate)
    local damage = GetLowestDamage()
    if not damage or not UnitCanAttack("player", unit) then
      overlay:Hide()
      return
    end
    -- NOTE The max health can be secret, the bar does the division for us
    overlay:SetMinMaxValues(0, UnitHealthMax(unit))
    overlay:SetValue(damage)
    overlay:Show()
  end

  frame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
  frame:RegisterEvent("PLAYER_DAMAGE_DONE_MODS")
  frame:RegisterEvent("UNIT_MAXHEALTH")
  frame:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_DAMAGE_DONE_MODS" then
      for _, nameplate in ipairs(C_NamePlate.GetNamePlates()) do
        Refresh(nameplate, nameplate.UnitFrame.unit)
      end
      return
    end
    local nameplate = unit:find("^nameplate")
      and C_NamePlate.GetNamePlateForUnit(unit)
    if nameplate then
      Refresh(nameplate, unit)
    end
  end)
end

table.insert(S.Modules, function()
  if UnitClassBase("player") == "PRIEST" then
    ConfigureDeath()
  end
end)
