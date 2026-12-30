---@type string, Squi
local _, S = ...

---@class TodoItem
---@field character? string Who to remind, everyone when nil
---@field cooldown? string Key in COOLDOWNS for the captured ones
---@field due? number Server time, ready from the start when nil
---@field owner? string Who the captured cooldown belongs to
---@field title? string
---@field where? string "Resting" or a city name, anywhere when nil

local CITIES = {
  Alliance = { "Darnassus", "Ironforge", "Stormwind City" },
  Horde = { "Orgrimmar", "Thunder Bluff", "Undercity" },
}

local COOLDOWNS = {
  Mooncloth = { label = "Mooncloth", recipe = 18560 },
  SaltShaker = { item = 15846, label = "Salt Shaker", spell = 19566 },
}

local GAP = 12
---Seconds to wait after the loading screen, for the client to settle and the
---reminders to show below the other login messages
local LOGIN_DELAY = 3
local PADDING = 16
local ROW_HEIGHT = 28
---Room for the unit written after a duration field
local SUFFIX = 12
local TITLE_BAR = 24
---Distance of the window from the top, as a fraction of the screen's height
local TOP = 0.2
local WIDTHS = {
  title = 240,
  days = 32,
  hours = 32,
  minutes = 32,
  due = 120,
  where = 130,
  character = 130,
  delete = 60,
  move = 50,
}

---Redraw the window, a no-op until it exists
local Redraw = nop

---@return string
local function GetPlayer()
  return UnitName("player") .. "-" .. GetRealmName()
end

---@param character string
---@return string name Without the realm, colored by class
local function GetColoredName(character)
  local name = character:match("^[^-]+")
  local class = SquiTodos.characters[character]
  local color = class and C_ClassColor.GetClassColor(class)
  return color and color:WrapTextInColorCode(name) or name
end

---@param item TodoItem
---@return string
local function GetTitle(item)
  if not item.cooldown then
    return item.title or ""
  end
  local label = COOLDOWNS[item.cooldown].label
  return ("%s's %s"):format(GetColoredName(item.owner), label)
end

---@param item TodoItem
---@return boolean
local function IsReady(item)
  return not item.due or item.due <= GetServerTime()
end

---@return { resting: boolean, zone: string }
local function GetPlace()
  return { resting = IsResting(), zone = GetRealZoneText() }
end

---@param item TodoItem
---@param place { resting: boolean, zone: string }
---@return boolean
local function IsAt(item, place)
  if not item.where then
    return true
  end
  if item.where == "Resting" then
    return place.resting
  end
  return item.where == place.zone
end

---@param item TodoItem
---@return boolean
local function IsDue(item)
  return IsReady(item) and (not item.character or item.character == GetPlayer())
end

---Items waiting for combat to end
---@type table<TodoItem, boolean>
local held = {}

---Print the items matching the filter, held while in combat
---@param filter fun(item: TodoItem): boolean?
local function Announce(filter)
  local due = {}
  for _, item in ipairs(SquiTodos.items) do
    if IsDue(item) and filter(item) then
      if InCombatLockdown() then
        held[item] = true
      else
        table.insert(due, item)
      end
    end
  end
  if #due == 0 then
    return
  end
  -- NOTE Clicking an addon link runs whoever registered for it
  local link =
    LIGHTBLUE_FONT_COLOR:WrapTextInColorCode("|Haddon:Squi:todo|h[Open]|h")
  print(("(Squi) %d todo(s) due %s"):format(#due, link))
  for _, item in ipairs(due) do
    print("  " .. GetTitle(item))
  end
  PlaySound(SOUNDKIT.ALARM_CLOCK_WARNING_3, "Master")
end

---Create or update the captured cooldown of the current character
---@param key string
---@param seconds number
local function StoreCooldown(key, seconds)
  local player = GetPlayer()
  local found
  for _, item in ipairs(SquiTodos.items) do
    if item.cooldown == key and item.owner == player then
      found = item
    end
  end
  if not found then
    found = { cooldown = key, owner = player }
    table.insert(SquiTodos.items, found)
  end
  found.due = GetServerTime() + math.floor(seconds + 0.5)
  Redraw()
end

local function ConfigureCooldowns()
  local mooncloth = COOLDOWNS.Mooncloth
  local shaker = COOLDOWNS.SaltShaker

  local function ReadShaker()
    local start, duration = C_Container.GetItemCooldown(shaker.item)
    -- NOTE Zero means no cooldown, short ones are the global cooldown
    if start and not issecretvalue(start) and start ~= 0 and duration > 60 then
      -- NOTE `start' is on the `GetTime' clock, which follows the computer's
      -- uptime. A cooldown used before the last reboot started before that
      -- clock did, so its negative start in milliseconds wraps around as an
      -- unsigned 32-bit number and lands in the future, adding 2^32 ms (about
      -- 49.7 days) to the time left
      if start > GetTime() then
        start = start - 2 ^ 32 / 1000
      end
      StoreCooldown("SaltShaker", start + duration - GetTime())
    end
  end

  local frame = CreateFrame("Frame")
  frame:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
  frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
  frame:SetScript("OnEvent", function(_, event, _, _, spell)
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
      if not issecretvalue(spell) and spell == shaker.spell then
        -- NOTE The cooldown isn't registered yet at the time of the cast
        C_Timer.After(1, ReadShaker)
      end
    elseif
      not C_TradeSkillUI.IsTradeSkillLinked()
      and not C_TradeSkillUI.IsTradeSkillGuild()
    then
      -- NOTE Read on window updates since the recipe cooldown can't be read
      -- while the profession window is closed
      local seconds = C_TradeSkillUI.GetRecipeCooldown(mooncloth.recipe)
      if seconds and seconds > 0 then
        StoreCooldown("Mooncloth", seconds)
      end
    end
  end)

  ReadShaker()
end

local function ConfigureReminders()
  local checked = GetServerTime()
  local place = GetPlace()

  local frame = CreateFrame("Frame")
  frame:RegisterEvent("PLAYER_ENTERING_WORLD")
  frame:RegisterEvent("PLAYER_REGEN_ENABLED")
  frame:RegisterEvent("PLAYER_UPDATE_RESTING")
  frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
  frame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" then
      local waiting = held
      held = {}
      Announce(function(item)
        return waiting[item]
      end)
    else
      -- NOTE Only what the move brought into reach, not to repeat the rest
      local previous = place
      place = GetPlace()
      Announce(function(item)
        return IsAt(item, place) and not IsAt(item, previous)
      end)
    end
  end)

  Announce(function(item)
    return IsAt(item, place)
  end)

  C_Timer.NewTicker(1, function()
    local since = checked
    checked = GetServerTime()
    local current = GetPlace()
    Announce(function(item)
      return item.due
        and item.due > since
        and item.due <= checked
        and IsAt(item, current)
    end)
  end)
end

local function ConfigureWindow()
  local draft = {}
  local rows = {}

  local window =
    CreateFrame("Frame", "SquiTodoWindow", UIParent, "DefaultPanelTemplate")
  -- NOTE Hang from the top so that rows come and go without moving the others
  window:SetPoint("TOP", UIParent, "TOP", 0, -UIParent:GetHeight() * TOP)
  window:SetFrameStrata("MEDIUM")
  window:SetToplevel(true)
  window:EnableMouse(true)
  window:Hide()
  window:SetTitle("Todo")
  CreateFrame("Button", nil, window, "UIPanelCloseButtonDefaultAnchors")
  table.insert(UISpecialFrames, "SquiTodoWindow")

  local width = 2 * PADDING + 3 * SUFFIX - GAP
  for _, column in pairs(WIDTHS) do
    width = width + column + GAP
  end

  -- NOTE Buttons swap their font object with their state, so each needs its own
  local fonts = {}
  for state, base in pairs({
    Disabled = GameFontDisable,
    Highlight = GameFontHighlight,
    Normal = GameFontNormal,
  }) do
    fonts[state] = CreateFont("SquiTodoButton" .. state)
    fonts[state]:CopyFontObject(base)
    S.Fonts.Set(fonts[state], { face = "Gothic" })
  end

  ---@param box EditBox
  ---@param enabled boolean
  local function SetEditable(box, enabled)
    box:SetEnabled(enabled)
    local color = enabled and HIGHLIGHT_FONT_COLOR or GRAY_FONT_COLOR
    box:SetTextColor(color:GetRGB())
  end

  ---Show the time left, unless it's being typed
  local function DrawTime(row)
    for _, box in ipairs(row.times) do
      if box:HasFocus() then
        return
      end
    end
    local due = row.item.due
    local minutes = math.ceil(math.max(0, (due or 0) - GetServerTime()) / 60)
    row.days:SetText(math.floor(minutes / 1440))
    row.hours:SetText(math.floor(minutes / 60) % 24)
    row.minutes:SetText(minutes % 60)
    -- NOTE The due time is absolute, shown in the computer's local time
    if IsReady(row.item) then
      row.due:SetText(GREEN_FONT_COLOR:WrapTextInColorCode("Ready"))
    else
      local day = date("%Y-%m-%d", due)
      local today = day == date("%Y-%m-%d", GetServerTime())
      row.due:SetText(date("%H:%M ", due) .. (today and "Today" or day))
    end
  end

  ---@param row table
  ---@return number? due
  local function ReadTime(row)
    local seconds = (tonumber(row.days:GetText()) or 0) * 86400
      + (tonumber(row.hours:GetText()) or 0) * 3600
      + (tonumber(row.minutes:GetText()) or 0) * 60
    return seconds > 0 and GetServerTime() + seconds or nil
  end

  local function Add()
    local row = rows[#SquiTodos.items + 1]
    local title = strtrim(row.title:GetText())
    if title == "" then
      return
    end
    draft.title = title
    draft.due = ReadTime(row)
    table.insert(SquiTodos.items, draft)
    draft = {}
    for _, box in ipairs({ row.title, unpack(row.times) }) do
      box:ClearFocus()
      box:SetText("")
    end
    Redraw()
  end

  ---@param row table
  local function OpenMenu(row)
    local items = SquiTodos.items
    local index = tIndexOf(items, row.item)
    if not index then
      return
    end
    local function Move(offset)
      items[index], items[index + offset] = items[index + offset], items[index]
      Redraw()
    end
    MenuUtil.CreateContextMenu(row, function(_, root)
      root
        :CreateButton("Move up", function()
          Move(-1)
        end)
        :SetEnabled(index > 1)
      root
        :CreateButton("Move down", function()
          Move(1)
        end)
        :SetEnabled(index < #items)
    end)
  end

  ---@param row table
  ---@param width number
  ---@param commit fun()
  local function CreateBox(row, width, commit)
    local box = CreateFrame("EditBox", nil, row, "InputBoxTemplate")
    -- NOTE InputBoxTemplate anchors its left border cap 5px outside the box
    box.Left:SetPoint("LEFT", 0, 0)
    box:SetSize(width, 20)
    box:SetAutoFocus(false)
    box:SetTextInsets(4, 4, 0, 0)
    S.Fonts.Set(box, { face = "Gothic" })
    local before
    box:SetScript("OnEditFocusGained", function()
      before = box:GetText()
      box:HighlightText()
    end)
    box:SetScript("OnEditFocusLost", function()
      box:HighlightText(0, 0)
      if row.item ~= draft and before and box:GetText() ~= before then
        commit()
        Redraw()
      end
      before = nil
    end)
    box:SetScript("OnEnterPressed", function()
      if row.item == draft then
        Add()
      else
        box:ClearFocus()
      end
    end)
    box:SetScript("OnEscapePressed", function()
      box:SetText(before or "")
      box:ClearFocus()
    end)
    return box
  end

  ---@param row table
  ---@param width number
  ---@param field "character" | "where"
  ---@param GetOptions fun(): { [1]: string, [2]: string? }[]
  local function CreateDropdown(row, width, field, GetOptions)
    local dropdown =
      CreateFrame("DropdownButton", nil, row, "WowStyle1DropdownTemplate")
    dropdown:SetWidth(width)
    dropdown:SetupMenu(function(_, root)
      for _, option in ipairs(GetOptions()) do
        root:CreateRadio(option[1], function()
          return row.item and row.item[field] == option[2]
        end, function()
          row.item[field] = option[2]
        end)
      end
    end)
    return dropdown
  end

  local function GetCharacters()
    local options = { { "Everyone" } }
    for character in pairs(SquiTodos.characters) do
      table.insert(options, { GetColoredName(character), character })
    end
    table.sort(options, function(left, right)
      return (left[2] or "") < (right[2] or "")
    end)
    return options
  end

  local function GetWheres()
    local options = { { "Anywhere" }, { "Resting", "Resting" } }
    for _, city in ipairs(CITIES[UnitFactionGroup("player")] or {}) do
      table.insert(options, { city, city })
    end
    return options
  end

  local function CreateRow(index)
    local row = CreateFrame("Frame", nil, window)
    row:SetSize(width - 2 * PADDING, ROW_HEIGHT)
    local top = TITLE_BAR + PADDING / 2 + ROW_HEIGHT * (index - 1)
    row:SetPoint("TOPLEFT", PADDING, -top)

    local offset = 0
    local function Place(key, region)
      region:SetPoint("LEFT", offset, 0)
      offset = offset + WIDTHS[key] + GAP
      row[key] = region
    end

    local function CreateButton(key)
      local button = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
      button:SetSize(WIDTHS[key], 22)
      button:SetNormalFontObject(fonts.Normal)
      button:SetHighlightFontObject(fonts.Highlight)
      button:SetDisabledFontObject(fonts.Disabled)
      Place(key, button)
      return button
    end

    local move = CreateButton("move")
    move:SetText("Move")
    move:SetScript("OnClick", function()
      OpenMenu(row)
    end)

    local function CommitTime()
      row.item.due = ReadTime(row)
    end
    Place(
      "title",
      CreateBox(row, WIDTHS.title, function()
        row.item.title = strtrim(row.title:GetText())
      end)
    )
    for _, unit in ipairs({ "days", "hours", "minutes" }) do
      local box = CreateBox(row, WIDTHS[unit], CommitTime)
      S.Fonts.Set(box, { face = "Monospace" })
      box:SetJustifyH("RIGHT")
      -- NOTE Narrower insets than the title's for two digits to fit
      box:SetTextInsets(0, 2, 0, 0)
      box:SetNumeric(true)
      box:SetMaxLetters(2)
      Place(unit, box)
      local suffix = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
      S.Fonts.Set(suffix, { face = "Gothic" })
      suffix:SetPoint("LEFT", box, "RIGHT", 2, 0)
      suffix:SetText(unit:sub(1, 1))
      offset = offset + SUFFIX
    end
    row.times = { row.days, row.hours, row.minutes }
    local due = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    S.Fonts.Set(due, { face = "Gothic" })
    due:SetWidth(WIDTHS.due)
    due:SetJustifyH("LEFT")
    Place("due", due)
    Place("where", CreateDropdown(row, WIDTHS.where, "where", GetWheres))
    Place(
      "character",
      CreateDropdown(row, WIDTHS.character, "character", GetCharacters)
    )

    local delete = CreateButton("delete")
    delete:SetScript("OnClick", function()
      if row.item == draft then
        Add()
      else
        tDeleteItem(SquiTodos.items, row.item)
        Redraw()
      end
    end)

    return row
  end

  Redraw = function()
    if not window:IsShown() then
      return
    end
    local count = #SquiTodos.items + 1
    for index = 1, count do
      rows[index] = rows[index] or CreateRow(index)
      local row = rows[index]
      local item = SquiTodos.items[index] or draft
      local isDraft = item == draft
      local isCooldown = item.cooldown ~= nil
      local isRebound = row.item ~= item
      row.item = item
      SetEditable(row.title, not isCooldown)
      for _, box in ipairs(row.times) do
        SetEditable(box, not isCooldown)
      end
      -- NOTE Leave alone what is being typed, and the new todo's fields
      if not isDraft then
        if not row.title:HasFocus() then
          row.title:SetText(GetTitle(item))
          row.title:SetCursorPosition(0)
        end
        DrawTime(row)
      elseif isRebound then
        row.title:SetText("")
        row.due:SetText("")
        for _, box in ipairs(row.times) do
          box:SetText("")
        end
      end
      row.where:GenerateMenu()
      row.character:GenerateMenu()
      -- NOTE The new todo's row adds it in place of the deletion
      row.delete:SetText(isDraft and "Add" or "Delete")
      row.delete:SetEnabled(not isCooldown)
      row.move:SetShown(not isDraft)
      row:Show()
    end
    for index = count + 1, #rows do
      rows[index]:Hide()
    end
    window:SetSize(width, TITLE_BAR + PADDING + ROW_HEIGHT * count)
  end

  -- NOTE Edit boxes keep the focus when clicking elsewhere, drop it so that
  -- the typed value is saved
  window:RegisterEvent("GLOBAL_MOUSE_DOWN")
  window:SetScript("OnEvent", function()
    local focus = GetCurrentKeyBoardFocus()
    if focus and not focus:IsForbidden() and not focus:IsMouseOver() then
      local row = focus:GetParent()
      if row and row:GetParent() == window then
        focus:ClearFocus()
      end
    end
  end)

  window:SetScript("OnShow", Redraw)
  C_Timer.NewTicker(1, function()
    if not window:IsShown() then
      return
    end
    for index, item in ipairs(SquiTodos.items) do
      local row = rows[index]
      if row and row.item == item then
        DrawTime(row)
      end
    end
  end)

  SLASH_SQUITODO1 = "/todo"
  local function Toggle()
    window:SetShown(not window:IsShown())
  end
  SlashCmdList["SQUITODO"] = Toggle
  EventRegistry:RegisterCallback("SetItemRef", function(_, link)
    if link == "addon:Squi:todo" then
      Toggle()
    end
  end, window)
end

table.insert(S.Modules, function()
  SquiTodos = SquiTodos or {}
  SquiTodos.characters = SquiTodos.characters or {}
  SquiTodos.items = SquiTodos.items or {}
  SquiTodos.characters[GetPlayer()] = UnitClassBase("player")
  ConfigureWindow()

  local frame = CreateFrame("Frame")
  frame:RegisterEvent("LOADING_SCREEN_DISABLED")
  frame:SetScript("OnEvent", function()
    frame:UnregisterEvent("LOADING_SCREEN_DISABLED")
    C_Timer.After(LOGIN_DELAY, function()
      ConfigureCooldowns()
      ConfigureReminders()
    end)
  end)
end)
