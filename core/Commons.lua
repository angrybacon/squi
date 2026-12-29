---@type string, Squi
local NAME, S = ...

---Tolerance when comparing frame anchor offsets
local EPSILON = 0.001
---@type fun(indoors: boolean)[]
local INDOORS_CALLBACKS = {}

---@type FunctionContainer?
local indoorsTicker

---@return table?
local function GetLayout()
  if
    InCombatLockdown()
    or not C_EditMode
    or not C_EditMode.GetLayouts
    or not C_EditMode.SaveLayouts
  then
    return nil
  end

  -- NOTE Never write while _Edit Mode_ is open: it keeps its own copy of the
  --      layout for the session and overwrites this on its next save anyway.
  local frame = EditModeManagerFrame
  if
    frame and (frame.editModeActive or (frame.IsShown and frame:IsShown()))
  then
    return nil
  end

  local ok, layout = pcall(C_EditMode.GetLayouts)
  if not ok or type(layout) ~= "table" or type(layout.layouts) ~= "table" then
    return nil
  end

  if
    not (
      EditModePresetLayoutManager
      and EditModePresetLayoutManager.GetCopyOfPresetLayouts
    )
  then
    return nil
  end
  local presets = EditModePresetLayoutManager:GetCopyOfPresetLayouts()
  if type(presets) ~= "table" or #presets == 0 then
    return nil
  end
  tAppendAll(presets, layout.layouts)
  layout.layouts = presets

  return layout
end

---Convert a physical screen pixels into UI coordinate units
---@param pixels number
---@return number
local function PixelSize(pixels)
  local _, height = GetPhysicalScreenSize()
  local factor = (768 / height) / UIParent:GetScale()
  return pixels * factor
end

---@class Commons
local Commons = {
  ---Layout shared with the modules positioning frames around the action bars
  Bars = {
    Gap = 2,
    Margin = 24,
    ---Offset from one bar to the one stacked above it, a single bar plus a gap
    ---@return number
    Pitch = function()
      return MainActionBar:GetHeight() + S.Commons.Bars.Gap
    end,
    ---Distance from the screen's bottom to the top of the highest bar
    ---@return number
    Top = function()
      local height = MainActionBar:GetHeight()
      local bars = S.Commons.Bars
      return bars.Margin + height * 3 + bars.Gap * 2
    end,
  },

  ---@alias Anchor { anchor: string, anchored: string, on: string, x: number, y: number }
  ---@alias Options { anchor?: Anchor, settings?: table<number, number> }
  ---@param specifications table<number, Options | table<number, Options>>
  ConfigureLayout = function(specifications)
    local base = GetLayout()
    if not base then
      return
    end

    local layout = base.layouts[base.activeLayout]
    if not layout or type(layout.systems) ~= "table" then
      return
    end

    local changed = false
    for _, system in ipairs(layout.systems) do
      local bucket = specifications[system.system]
      -- NOTE Some systems such as action bars have multiple indexed instances,
      --      others are singletons with no `systemIndex` at all.
      local index = system.systemIndex
      local options = bucket and (index and bucket[index] or bucket)
      if options and options.anchor then
        local wanted = {
          offsetX = options.anchor.x,
          offsetY = options.anchor.y,
          point = options.anchor.anchored,
          relativePoint = options.anchor.anchor,
          relativeTo = options.anchor.on,
        }
        local current = system.anchorInfo
        local same = system.isInDefaultPosition == false
          and current
          and current.point == wanted.point
          and current.relativeTo == wanted.relativeTo
          and current.relativePoint == wanted.relativePoint
          and math.abs(current.offsetX - wanted.offsetX) < EPSILON
          and math.abs(current.offsetY - wanted.offsetY) < EPSILON
        if not same then
          system.anchorInfo = wanted
          system.isInDefaultPosition = false
          changed = true
        end
      end
      if options and options.settings and type(system.settings) == "table" then
        for _, setting in ipairs(system.settings) do
          local value = options.settings[setting.setting]
          if value and setting.value ~= value then
            setting.value = value
            changed = true
          end
        end
      end
    end

    if changed then
      C_EditMode.SaveLayouts(base)
      -- NOTE SaveLayouts only persists the change but not change live UI
      print(("(%s) Layout updated, /reload again to see it"):format(NAME))
    end
  end,

  ---Create a hidden popup with a selectable single-line text box. Without an
  ---explicit size, the popup matches the text box.
  ---Does not guard (yet) against repeated calls of the method.
  ---@param name string
  ---@param width? number
  ---@param height? number
  ---@return table dialog
  Dialog = function(name, width, height)
    local id = "SquiDialog" .. name
    local dialog = CreateFrame("Frame", id, UIParent)
    local background = dialog:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(S.Colors.Background:GetRGBA())
    S.Commons.Outline(dialog, "thick", S.Colors.Outline)
    dialog:SetPoint("CENTER")
    dialog:SetFrameStrata("DIALOG")
    dialog:EnableMouse(true)
    dialog:Hide()
    dialog.EditBox = CreateFrame("EditBox", nil, dialog, "InputBoxTemplate")
    -- NOTE InputBoxTemplate anchors its left border cap 5px outside the box
    dialog.EditBox.Left:SetPoint("LEFT", 0, 0)
    dialog.EditBox:SetSize(420, dialog.EditBox.Left:GetHeight())
    dialog.EditBox:SetPoint("CENTER")
    dialog.EditBox:SetAutoFocus(false)
    dialog.EditBox:SetTextInsets(4, 0, 0, 0)
    S.Fonts.Set(
      dialog.EditBox,
      { face = "Monospace", outline = false, scale = "Body2" }
    )
    local padding = 16
    dialog:SetSize(
      width or dialog.EditBox:GetWidth() + 2 * padding,
      height or dialog.EditBox:GetHeight() + 2 * padding
    )
    dialog.EditBox:HookScript("OnEscapePressed", function()
      dialog:Hide()
    end)
    dialog.EditBox:HookScript("OnKeyDown", function(box, key)
      if key == "C" and IsControlKeyDown() then
        -- NOTE Losing focus clears the selection, so wait for the native copy
        C_Timer.After(0, function()
          box:ClearFocus()
          dialog:Hide()
        end)
      end
    end)
    table.insert(UISpecialFrames, id)
    return dialog
  end,

  -- NOTE Presets are read-only so we get-or-create a profile "Squi"
  EnsureLayout = function()
    local layout = GetLayout()
    if not layout then
      return
    end
    local name = NAME
    local target
    for index, candidate in ipairs(layout.layouts) do
      if candidate.layoutName == name then
        target = index
        break
      end
    end
    if not target then
      table.insert(layout.layouts, {
        layoutName = name,
        layoutType = Enum.EditModeLayoutType.Account,
        systems = CopyTable(layout.layouts[1].systems),
      })
      target = #layout.layouts
      C_EditMode.SaveLayouts(layout)
    end
    if layout.activeLayout ~= target then
      C_EditMode.SetActiveLayout(target)
    end
  end,

  ---Hide the region, keeping it hidden even if something else tries to show
  ---it again later.
  ---@param region table
  Hide = function(region)
    region:Hide()
    if region.HookScript then
      region:HookScript("OnShow", region.Hide)
    end
  end,

  ---Run a hook once now, then again every time the provided method fires
  ---@param object table
  ---@param method string
  ---@param hook fun(object: table)
  Hook = function(object, method, hook)
    hook(object)
    hooksecurefunc(object, method, hook)
  end,

  ---Call back whenever the character enters or leaves a building, polled
  ---@param callback fun(indoors: boolean)
  OnIndoorsChange = function(callback)
    table.insert(INDOORS_CALLBACKS, callback)
    if indoorsTicker then
      return
    end
    local previous = IsIndoors()
    indoorsTicker = C_Timer.NewTicker(1, function()
      local indoors = IsIndoors()
      if indoors == previous then
        return
      end
      previous = indoors
      for _, listener in ipairs(INDOORS_CALLBACKS) do
        listener(indoors)
      end
    end)
  end,

  ---Draw a solid outline inward, overlaid on top of the region's own edges
  ---@param region table
  ---@param thickness "thick" | "thin"
  ---@param color colorRGBA
  ---@return table edges
  Outline = function(region, thickness, color)
    local function CreateEdge()
      local texture = region:CreateTexture(nil, "OVERLAY")
      texture:SetColorTexture(color:GetRGBA())
      texture:SetSnapToPixelGrid(true)
      return texture
    end
    local size = PixelSize(thickness == "thick" and 4 or 2)
    local bottom = CreateEdge()
    bottom:SetPoint("BOTTOMLEFT", region, "BOTTOMLEFT", 0, 0)
    bottom:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", 0, 0)
    bottom:SetHeight(size)
    local left = CreateEdge()
    left:SetPoint("TOPLEFT", region, "TOPLEFT", 0, 0)
    left:SetPoint("BOTTOMLEFT", region, "BOTTOMLEFT", 0, 0)
    left:SetWidth(size)
    local right = CreateEdge()
    right:SetPoint("TOPRIGHT", region, "TOPRIGHT", 0, 0)
    right:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", 0, 0)
    right:SetWidth(size)
    local top = CreateEdge()
    top:SetPoint("TOPLEFT", region, "TOPLEFT", 0, 0)
    top:SetPoint("TOPRIGHT", region, "TOPRIGHT", 0, 0)
    top:SetHeight(size)
    return { top, right, bottom, left }
  end,

  ---Hide the region until hovered, hovering any of its children counts
  ---@param region table
  ---@param ... table Extra regions that also count as hovering, when shown
  Peek = function(region, ...)
    local extras = { ... }
    region:EnableMouse(true)
    region:SetAlpha(0)
    -- NOTE Enter and leave events only target the frame under the mouse, so a
    --      child that takes the mouse would hide its parent again. Poll the
    --      region's rectangle instead, which ignores what sits on top of it.
    region:HookScript("OnUpdate", function(self)
      local hovered = self:IsMouseOver()
      for _, extra in ipairs(extras) do
        hovered = hovered or (extra:IsShown() and extra:IsMouseOver())
      end
      self:SetAlpha(hovered and 1.0 or 0.0)
    end)
  end,

  PixelSize = PixelSize,

  ---Create a ring that follows the cursor and fills in over a given duration
  ---@param size number Diameter in screen pixels, it matches a texture so
  ---nothing is resampled
  ---@return fun(duration: number) Start
  Ring = function(size)
    local texture = ([[Interface\AddOns\Squi\textures\Ring-%d.tga]]):format(
      size
    )

    -- NOTE The holder follows the cursor and carries the faint track, which has
    --      to sit below the cooldown frame that _fills_ it in.
    local holder = CreateFrame("Frame", nil, UIParent)
    holder:EnableMouse(false)
    holder:Hide()
    holder:SetFrameStrata("TOOLTIP")
    holder:SetSize(PixelSize(size), PixelSize(size))

    -- NOTE The texture is white and everything takes the player's class color
    local _, class = UnitClass("player")
    local color = C_ClassColor.GetClassColor(class)

    local track = holder:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints()
    track:SetTexture(texture)
    track:SetVertexColor(color.r, color.g, color.b, 0.1)

    local ring = CreateFrame("Cooldown", nil, holder, "CooldownFrameTemplate")
    ring:SetAllPoints()
    ring:SetDrawBling(false)
    ring:SetDrawEdge(false)
    ring:SetHideCountdownNumbers(true)
    -- NOTE Fill as time advances, full means the wait is over
    ring:SetReverse(true)
    ring:SetSwipeColor(color:GetRGBA())
    ring:SetSwipeTexture(texture)

    holder:SetScript("OnUpdate", function(self)
      local x, y = GetCursorPosition()
      local scale = UIParent:GetEffectiveScale()
      self:ClearAllPoints()
      self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
    end)

    ring:SetScript("OnCooldownDone", function()
      holder:Hide()
    end)

    return function(duration)
      holder:Show()
      ring:SetCooldown(GetTime(), duration)
    end
  end,

  ---Convert a slider value into the index _Edit Mode_ stores for it
  ---@param value number
  ---@param minimum number
  ---@param step? number
  ---@return number
  SliderIndex = function(value, minimum, step)
    return (value - minimum) / (step or 10)
  end,
}

S.Commons = Commons
