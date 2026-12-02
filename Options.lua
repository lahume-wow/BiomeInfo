local ADDON_NAME, ns = ...
local L = ns.L

local WIDTH = 440
local ROW_H = 22

local frame
local builder
local refreshers = {}

local function RefreshAll()
  for _, refresh in ipairs(refreshers) do refresh() end
end

local function Trim(text)
  local s = (text or ""):gsub("^%s+", "")
  return (s:gsub("%s+$", ""))
end

local Panel = {}
Panel.__index = Panel

function Panel:Space(px) self.y = self.y - (px or 8) end

function Panel:Header(text)
  self:Space(6)
  local fs = self.f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  fs:SetPoint("TOPLEFT", 16, self.y)
  fs:SetText(text)
  self.y = self.y - 18
  return fs
end

function Panel:Hint(text)
  local fs = self.f:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  fs:SetPoint("TOPLEFT", 20, self.y)
  fs:SetWidth(WIDTH - 40)
  fs:SetJustifyH("LEFT")
  fs:SetText(text)
  self.y = self.y - 16
  return fs
end

function Panel:Checkbox(key, label, tooltip, opts)
  opts = opts or {}
  local cb = CreateFrame("CheckButton", nil, self.f, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  cb:SetPoint("TOPLEFT", 16 + (opts.indent or 0), self.y)
  local fs = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  fs:SetPoint("LEFT", cb, "RIGHT", 2, 1)
  fs:SetText(label)
  cb.label = fs

  local get = opts.get or function() return ns.db[key] end
  local set = opts.set or function(v) ns.db[key] = v end
  cb:SetScript("OnClick", function(btn)
    local value = btn:GetChecked() and true or false
    set(value)
    if opts.onChange then opts.onChange(value) end
    RefreshAll()
  end)
  if tooltip then
    cb:SetScript("OnEnter", function(btn)
      GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
      GameTooltip:SetText(label, 1, 1, 1)
      GameTooltip:AddLine(tooltip, nil, nil, nil, true)
      GameTooltip:Show()
    end)
    cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end
  refreshers[#refreshers + 1] = function() cb:SetChecked(get() and true or false) end
  self.f.checks[#self.f.checks + 1] = cb
  self.y = self.y - 24
  return cb
end

function Panel:List(key, hint, opts)
  opts = opts or {}
  local rows = opts.rows or 6
  local parse = opts.parse or function(text) text = Trim(text); return text ~= "" and text or nil end
  local labelOf = opts.label or function(value) return tostring(value) end
  local same = opts.same or function(a, b) return tostring(a):lower() == tostring(b):lower() end
  local function Items() return opts.get and opts.get() or ns.db[key] end
  local offset = 0
  local widget = {}

  if hint then self:Hint(hint) end
  local input = CreateFrame("EditBox", nil, self.f, "InputBoxTemplate")
  input:SetSize(WIDTH - 140, 20)
  input:SetPoint("TOPLEFT", 24, self.y - 2)
  input:SetAutoFocus(false)
  local add = CreateFrame("Button", nil, self.f, "UIPanelButtonTemplate")
  add:SetSize(86, 22)
  add:SetPoint("LEFT", input, "RIGHT", 8, 0)
  add:SetText(L.ADD)
  self.y = self.y - 30

  local box = CreateFrame("Frame", nil, self.f)
  box:SetSize(WIDTH - 40, rows * ROW_H + 8)
  box:SetPoint("TOPLEFT", 20, self.y)
  local bg = box:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0, 0, 0, 0.35)
  self.y = self.y - (rows * ROW_H + 8)

  local counter = self.f:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  counter:SetPoint("TOPLEFT", 22, self.y - 4)
  self.y = self.y - 20

  local lines = {}
  local function Refresh()
    local list = Items()
    local maxOffset = math.max(0, #list - rows)
    if offset > maxOffset then offset = maxOffset end
    for i, line in ipairs(lines) do
      local index = offset + i
      local value = list[index]
      if value ~= nil then
        local text, icon = labelOf(value)
        line.text:SetText(text)
        line.icon:SetTexture(icon)
        line.icon:SetShown(icon ~= nil)
        line.index = index
        line:Show()
      else
        line.index = nil
        line:Hide()
      end
    end
    if #list == 0 then
      counter:SetText(L.LIST_EMPTY)
    else
      counter:SetText(("%d-%d / %d%s"):format(offset + 1, math.min(offset + rows, #list), #list,
        #list > rows and ("  " .. L.SCROLL_HINT) or ""))
    end
  end

  for i = 1, rows do
    local line = CreateFrame("Button", nil, box)
    line:SetSize(WIDTH - 48, ROW_H)
    line:SetPoint("TOPLEFT", 4, -4 - (i - 1) * ROW_H)
    line.icon = line:CreateTexture(nil, "ARTWORK")
    line.icon:SetSize(18, 18)
    line.icon:SetPoint("LEFT", 2, 0)
    line.text = line:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    line.text:SetPoint("LEFT", 26, 0)
    line.text:SetPoint("RIGHT", -30, 0)
    line.text:SetJustifyH("LEFT")
    line.remove = CreateFrame("Button", nil, line, "UIPanelButtonTemplate")
    line.remove:SetSize(22, 18)
    line.remove:SetPoint("RIGHT", -2, 0)
    line.remove:SetText("X")
    line.remove:SetScript("OnClick", function()
      if line.index then
        table.remove(Items(), line.index)
        Refresh()
      end
    end)
    lines[i] = line
  end

  local function Add(text)
    local value = parse(text)
    if value == nil then return end
    local list = Items()
    for _, existing in ipairs(list) do
      if same(existing, value) then
        ns.Log(L.ALREADY_LISTED)
        return
      end
    end
    table.insert(list, value)
    offset = math.max(0, #list - rows)
    input:SetText("")
    Refresh()
  end
  input:SetScript("OnEnterPressed", function(eb) Add(eb:GetText()) end)
  input:SetScript("OnEscapePressed", function(eb) eb:ClearFocus() end)
  add:SetScript("OnClick", function() Add(input:GetText()) end)
  box:EnableMouseWheel(true)
  box:SetScript("OnMouseWheel", function(_, delta)
    offset = math.max(0, offset - delta)
    Refresh()
  end)

  refreshers[#refreshers + 1] = Refresh
  widget.input, widget.addButton, widget.box, widget.lines, widget.counter = input, add, box, lines, counter
  widget.Refresh = Refresh
  widget.ResetScroll = function() offset = 0 end
  self.f.lists[key] = widget
  return widget
end

function Panel:Custom(height, build)
  local refresh = build(self.f, self.y)
  if refresh then refreshers[#refreshers + 1] = refresh end
  self.y = self.y - height
  return refresh
end

local function CreateOptionsFrame()
  local name = ADDON_NAME .. "OptionsFrame"
  local ok, f = pcall(CreateFrame, "Frame", name, UIParent, "BasicFrameTemplateWithInset")
  if not ok or not f then
    f = CreateFrame("Frame", name, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    if f.SetBackdrop then
      f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
      })
    end
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
  end
  frame = f
  f.checks, f.lists = {}, {}

  f:SetPoint("CENTER")
  f:SetFrameStrata("DIALOG")
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  f:Hide()
  table.insert(UISpecialFrames, name)

  local title = rawget(f, "TitleText")
  if type(title) ~= "table" then
    title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    title:SetPoint("TOP", 0, -6)
  end
  title:SetText(ns.title .. "  |cff888888" .. ns.VERSION .. "|r")
  f.title = title

  local panel = setmetatable({ f = f, y = -30 }, Panel)
  if builder then builder(panel) end
  f:SetSize(WIDTH, -panel.y + 16)
  f:SetScript("OnShow", RefreshAll)
end

function ns.DefineOptions(fn) builder = fn end

function ns.ToggleOptions()
  if not frame then CreateOptionsFrame() end
  frame:SetShown(not frame:IsShown())
end

function ns.RefreshOptions()
  if frame and frame:IsShown() then RefreshAll() end
end

function ns.GetOptionsFrame() return frame end
