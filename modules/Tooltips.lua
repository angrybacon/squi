---@type string, Squi
local _, S = ...

local BACKGROUND = S.Colors.Background
local BACKGROUND_ALPHA = 0.8
local OFFSET = 16

---Draw a full width line centered on a blank line
---@param tooltip GameTooltip
---@param index? number Existing blank line to use instead of adding one
---@param inset? number Distance below the line's top, instead of its center
local function AddDivider(tooltip, index, inset)
  if not index then
    -- NOTE A trailing blank line is as good as a new one
    local last = tooltip:NumLines()
    local right = _G[tooltip:GetName() .. "TextRight" .. last]
    local text = _G[tooltip:GetName() .. "TextLeft" .. last]:GetText()
    if not canaccessvalue(text) or text ~= " " or right:IsShown() then
      tooltip:AddLine(" ")
      last = tooltip:NumLines()
    end
    index = last
  end
  local line = _G[tooltip:GetName() .. "TextLeft" .. index]
  local dividers = tooltip.__Squi_Tooltips_Dividers
  if not dividers then
    dividers = { count = 0, textures = {} }
    -- NOTE Each call gets its own texture, they all reset with the tooltip
    tooltip:HookScript("OnTooltipCleared", function()
      for _, texture in ipairs(dividers.textures) do
        texture:Hide()
      end
      dividers.count = 0
    end)
    tooltip.__Squi_Tooltips_Dividers = dividers
  end
  dividers.count = dividers.count + 1
  local divider = dividers.textures[dividers.count]
  if not divider then
    divider = tooltip:CreateTexture(nil, "OVERLAY")
    divider:SetColorTexture(S.Colors.Outline:GetRGBA())
    divider:SetHeight(S.Commons.PixelSize(2))
    divider.Left = tooltip:CreateTexture()
    divider.Right = tooltip:CreateTexture()
    dividers.textures[dividers.count] = divider
  end
  divider:Show()
  -- NOTE Anchors can follow secret geometry, measuring cannot. Each helper
  --      spans between the tooltip's edge and the line, so its bottom corner
  --      combines the tooltip's x with the line's vertical position.
  local edge, y = inset and "TOP" or "", inset and -inset or 0
  local left, right = divider.Left, divider.Right
  left:ClearAllPoints()
  left:SetPoint("TOPLEFT", tooltip, "TOPLEFT")
  left:SetPoint("BOTTOMRIGHT", line, edge .. "RIGHT", 0, y)
  right:ClearAllPoints()
  right:SetPoint("TOPRIGHT", tooltip, "TOPRIGHT")
  right:SetPoint("BOTTOMLEFT", line, edge .. "LEFT", 0, y)
  divider:ClearAllPoints()
  divider:SetPoint("LEFT", left, "BOTTOMLEFT")
  divider:SetPoint("RIGHT", right, "BOTTOMRIGHT")
end

---Separate the Broke Goblin section from the rest of the item tooltip
local function ConfigureAuctioningBg()
  -- NOTE Runs after Broke Goblin added its lines, it registers its own call on
  --      load while this one waits for the login
  TooltipDataProcessor.AddTooltipPostCall(
    Enum.TooltipDataType.Item,
    function(tooltip)
      local name = tooltip:GetName()
      for index = 2, name and tooltip:NumLines() or 0 do
        local line = _G[name .. "TextLeft" .. index]
        local text = line:GetText()
        if canaccessvalue(text) and text == "Broke Goblin" then
          line:SetTextColor(COMMON_GRAY_COLOR:GetRGB())
          AddDivider(tooltip, index - 1)
          return
        end
      end
    end
  )
end

---Separate the Simple Auction Value section from the rest of the item tooltip
local function ConfigureAuctioningSav()
  ---Original labels of the rows
  local ROWS = { "Auction", "Avg Min Buyout", "Now vs Avg Min Buyout" }
  ---Reword the rows following the title
  ---@param name string
  ---@param title number Line of the title
  ---@param count number
  local function Reword(name, title, count)
    local auction
    for index = title + 1, count do
      local line = _G[name .. "TextLeft" .. index]
      local text = line:GetText()
      if not canaccessvalue(text) then
        return
      end
      if text == ROWS[1] then
        line:SetText("Now")
        auction = line
      elseif text == ROWS[2] then
        line:SetText("Average")
      elseif text == ROWS[3] then
        -- NOTE The percentage keeps its color as part of the string. The line
        -- stays blank since it can't be removed
        line:SetText(" ")
        local right = _G[name .. "TextRight" .. index]
        local trend = right:GetText()
        if auction and canaccessvalue(trend) then
          auction:SetText(("Now %s"):format(trend))
          right:Hide()
        end
      else
        return
      end
    end
  end
  TooltipDataProcessor.AddTooltipPostCall(
    Enum.TooltipDataType.Item,
    function(tooltip)
      local name = tooltip:GetName()
      for index = 2, name and tooltip:NumLines() or 0 do
        local line = _G[name .. "TextLeft" .. index]
        local text = line:GetText()
        -- NOTE The age of the data may follow the title in parentheses
        if
          canaccessvalue(text)
          and text
          and text:find("^Simple Auction Value")
        then
          -- NOTE It has no blank line above, so make room within the title
          local _, size = line:GetFont()
          line:SetText("\n" .. text)
          line:SetTextColor(COMMON_GRAY_COLOR:GetRGB())
          AddDivider(tooltip, index, size / 2)
          Reword(name, index, tooltip:NumLines())
          -- NOTE Lay the lines out again to fit the taller title
          tooltip:Show()
          return
        end
      end
    end
  )
end

---@param tooltips GameTooltip[]
local function ConfigureBackground(tooltips)
  for _, tooltip in ipairs(tooltips) do
    S.Commons.Hide(tooltip.NineSlice)
    local background = tooltip:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints(tooltip)
    background:SetColorTexture(BACKGROUND:GetRGB())
    background:SetAlpha(BACKGROUND_ALPHA)
    -- NOTE Prevent leakage into other reused tooltips
    local edges = S.Commons.Outline(tooltip, "thin", S.Colors.Outline)
    tooltip:HookScript("OnTooltipCleared", function()
      background:SetColorTexture(BACKGROUND:GetRGB())
      for _, edge in ipairs(edges) do
        edge:SetColorTexture(S.Colors.Outline:GetRGBA())
      end
    end)
    TooltipDataProcessor.AddTooltipPostCall(
      Enum.TooltipDataType.Unit,
      function(unitTooltip)
        if unitTooltip ~= tooltip then
          return
        end
        local color = S.Colors.GetClassColor(unitTooltip)
        if not color then
          return
        end
        background:SetColorTexture(S.Colors.Darken(color, 0.8):GetRGB())
        for _, edge in ipairs(edges) do
          edge:SetColorTexture(color:GetRGBA())
        end
      end
    )
  end
end

local function ConfigureDisenchant()
  TooltipDataProcessor.AddTooltipPostCall(
    Enum.TooltipDataType.Item,
    function(tooltip)
      if not tooltip.GetItem then
        return
      end
      local _, link = tooltip:GetItem()
      if not link then
        return
      end
      local _, _, quality, level, _, _, _, _, _, _, _, class =
        C_Item.GetItemInfo(link)
      if class ~= Enum.ItemClass.Armor and class ~= Enum.ItemClass.Weapon then
        return
      end
      -- TODO We currently don't handle items that can't be disenchanted
      local drops = S.Enchanting.Drops(quality, class, level)
      if not drops then
        return
      end
      AddDivider(tooltip)
      for _, drop in ipairs(drops) do
        local name = C_Item.GetItemNameByID(drop.id) or ("#" .. drop.id)
        local rarity = C_Item.GetItemQualityByID(drop.id) or 1
        local quantity = drop.minimum == drop.maximum and drop.minimum
          or drop.minimum .. "-" .. drop.maximum
        GameTooltip_AddColoredDoubleLine(
          tooltip,
          ("|T%s:0|t %s"):format(
            C_Item.GetItemIconByID(drop.id) or QUESTION_MARK_ICON,
            ITEM_QUALITY_COLORS[rarity].color:WrapTextInColorCode(name)
          ),
          ("%s%% (%s)"):format(drop.chance, quantity),
          WHITE_FONT_COLOR,
          COMMON_GRAY_COLOR,
          false
        )
      end
    end
  )
end

local function ConfigureFont()
  S.Fonts.Set(
    GameTooltipHeaderText,
    { face = "Gothic", outline = true, scale = "Heading2" }
  )
  for _, name in ipairs({
    "GameTooltipText",
    "GameTooltipTextSmall",
  }) do
    S.Fonts.Set(_G[name], { face = "Sans", outline = true, scale = "Body1" })
  end
end

---Add the value per mana to healing and shielding spells
local function ConfigureHealing()
  ---Convert a number written with thousands separators e.g. `1,116`
  ---@param text string
  ---@return number
  local function ToNumber(text)
    return tonumber((text:gsub(",", "")))
  end

  TooltipDataProcessor.AddTooltipPostCall(
    Enum.TooltipDataType.Spell,
    function(tooltip)
      if not tooltip.GetSpell then
        return
      end
      local _, id = tooltip:GetSpell()
      local costs = id and C_Spell.GetSpellPowerCost(id)
      local mana = 0
      for _, cost in ipairs(costs or {}) do
        if cost.type == Enum.PowerType.Mana then
          mana = cost.cost
        end
      end
      if mana == 0 then
        return
      end
      local name = tooltip:GetName()
      for index = 1, tooltip:NumLines() do
        local text = _G[name .. "TextLeft" .. index]:GetText()
        text = canaccessvalue(text) and text or ""
        local left, right = text:match("[Hh]eals? .* for ([%d,]+) to ([%d,]+)")
        local average = left and (ToNumber(left) + ToNumber(right)) / 2
        local overtime = text:match("[Hh]eals? .* ([%d,]+) .*over %d+ sec")
        local heal = average or overtime and ToNumber(overtime)
        local absorb = text:match("[Aa]bsorb%a* ([%d,]+) [%a ]*damage")
        local value = heal or absorb and ToNumber(absorb)
        if value then
          local color = heal and GREEN_FONT_COLOR or LIGHTBLUE_FONT_COLOR
          local unit = heal and "heal" or "damage"
          tooltip:AddDoubleLine(
            " ",
            ("%.1f %s per mana"):format(value / mana, unit),
            nil,
            nil,
            nil,
            color:GetRGB()
          )
          return
        end
      end
    end
  )
end

local function ConfigureIdentifiers()
  ---@param tooltip GameTooltip
  ---@return string? id
  local function GetItem(tooltip)
    if not tooltip.GetItem then
      return nil
    end
    local _, link = tooltip:GetItem()
    return link and link:match("item:(%d+)")
  end

  ---@param tooltip GameTooltip
  ---@return string? id
  local function GetNpc(tooltip)
    if not tooltip.GetUnit then
      return nil
    end
    local _, unit = tooltip:GetUnit()
    if not unit or not canaccessvalue(unit) then
      return nil
    end
    local guid = UnitGUID(unit)
    local id = guid and guid:match("-(%d+)-%x+$")
    if not id or guid:match("^%a+") == "Player" then
      return nil
    end
    return id
  end

  ---@param tooltip GameTooltip
  ---@return string? id
  local function GetSpell(tooltip)
    if not tooltip.GetSpell then
      return nil
    end
    local _, id = tooltip:GetSpell()
    return id and tostring(id)
  end

  for _, it in ipairs({
    { get = GetItem, parameter = "item", type = Enum.TooltipDataType.Item },
    { get = GetNpc, parameter = "npc", type = Enum.TooltipDataType.Unit },
    { get = GetSpell, parameter = "spell", type = Enum.TooltipDataType.Spell },
  }) do
    TooltipDataProcessor.AddTooltipPostCall(it.type, function(tooltip)
      local id = it.get(tooltip)
      if not id then
        return
      end
      AddDivider(tooltip)
      tooltip:AddLine(id, COMMON_GRAY_COLOR:GetRGB())
      local url = "https://www.wowhead.com/forever/%s=%s"
      -- NOTE Save the forged link for further reference
      tooltip.__Squi_Tooltips_Link = url:format(it.parameter, id)
    end)
  end

  GameTooltip:HookScript("OnTooltipCleared", function(tooltip)
    tooltip.__Squi_Tooltips_Link = nil
  end)
end

local function ConfigureLink()
  local dialog = S.Commons.Dialog("TooltipsLink")
  local listener = CreateFrame("Frame")
  listener:EnableKeyboard(true)
  listener:SetPropagateKeyboardInput(true)
  listener:SetScript("OnKeyDown", function(_, key)
    if
      key == "C"
      and IsControlKeyDown()
      and IsShiftKeyDown()
      and GameTooltip:IsShown()
      and GameTooltip.__Squi_Tooltips_Link
    then
      dialog:Show()
      dialog.EditBox:SetText(GameTooltip.__Squi_Tooltips_Link)
      dialog.EditBox:HighlightText()
      dialog.EditBox:SetFocus()
    end
  end)
end

local function ConfigureName()
  TooltipDataProcessor.AddTooltipPostCall(
    Enum.TooltipDataType.Unit,
    function(tooltip)
      local color = S.Colors.GetClassColor(tooltip)
      if not color then
        return
      end
      GameTooltipTextLeft1:SetTextColor(color:GetRGB())
    end
  )
end

local function ConfigurePosition()
  hooksecurefunc("GameTooltip_SetDefaultAnchor", function(tooltip, parent)
    if not parent.IsForbidden or not parent:IsForbidden() then
      tooltip:SetOwner(parent, "ANCHOR_CURSOR_RIGHT", OFFSET, 0)
    end
  end)
end

---Show the unit price under the vendor price of a stack
local function ConfigurePrice()
  TooltipDataProcessor.AddLinePostCall(
    Enum.TooltipDataLineType.SellPrice,
    function(tooltip, data)
      if tooltip.isShopping or not tooltip.GetItem or not data.price then
        return
      end
      local _, link = tooltip:GetItem()
      local unit = link and select(11, C_Item.GetItemInfo(link))
      if not unit or unit == 0 or data.price <= unit then
        return
      end
      local text = MoneyFormatterUtil.FormatMoney(unit, GameTooltipMoneyFormat)
      tooltip:AddLine(
        ("Sell Price Unit: %s"):format(text),
        HIGHLIGHT_FONT_COLOR:GetRGB()
      )
    end
  )
end

table.insert(S.Modules, function()
  S.Commons.Hide(GameTooltip.StatusBar)
  S.Commons.Hide(ShoppingTooltip1.CompareHeader)
  S.Commons.Hide(ShoppingTooltip2.CompareHeader)
  ConfigureAuctioningBg()
  ConfigureAuctioningSav()
  ConfigureBackground({ GameTooltip, ShoppingTooltip1, ShoppingTooltip2 })
  ConfigureDisenchant()
  ConfigureFont()
  ConfigureHealing()
  ConfigureIdentifiers()
  ConfigureLink()
  ConfigureName()
  ConfigurePosition()
  ConfigurePrice()
end)
