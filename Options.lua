local ADDON_NAME, ns = ...
local L = ns.L

local WIDTH = 440
local ROW_H = 22
local TOP = -30
local TAB_H = 28

local frame
local builder
local builderOptions = {}
local refreshers = {}
local layout

local function Objects(f)
  local set = {}
  for _, child in ipairs({ f:GetChildren() }) do set[child] = true end
  for _, region in ipairs({ f:GetRegions() }) do set[region] = true end
  return set
end

local function Move(obj, dy, parent)
  local points = {}
  for i = 1, obj:GetNumPoints() or 0 do points[i] = { obj:GetPoint(i) } end
  for _, p in ipairs(points) do
    if p[2] == nil or p[2] == parent then obj:SetPoint(p[1], parent, p[3], p[4] or 0, (p[5] or 0) + dy) end
  end
end

local function Saved(blocks)
  local total = 0
  for _, block in ipairs(blocks) do total = total + block.declared - block.height end
  return total
end

local function LayOutPage(page)
  for _, segment in ipairs(page.segments) do
    local shift = Saved(segment.above)
    if shift ~= segment.shift then
      for obj in pairs(segment.objects) do Move(obj, shift - segment.shift, page.frame) end
      segment.shift = shift
    end
  end
  local bottom = page.top
  for _, column in ipairs(page.columns) do
    bottom = math.min(bottom, column.bottom + Saved(column.blocks))
  end
  return bottom
end

local function Relayout()
  if not layout then return end
  local f = layout.f
  local bottom = TOP
  for i, page in ipairs(layout.pages) do
    local pageBottom = LayOutPage(page)
    if i == layout.current then bottom = pageBottom end
  end
  local height = -bottom + 16
  if math.abs((f:GetHeight() or 0) - height) < 0.5 then return end
  local left, top = f:GetLeft(), f:GetTop()
  f:SetHeight(height)
  if left and top then
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
  end
end

local function RefreshAll()
  for _, refresh in ipairs(refreshers) do refresh() end
  Relayout()
end

local function CloseSegment(panel)
  local now = Objects(panel.p)
  local objects = {}
  for obj in pairs(now) do
    if not panel.seen[obj] then objects[obj] = true end
  end
  panel.seen = now
  panel.segment.objects = objects
  local segments = panel.page.segments
  segments[#segments + 1] = panel.segment
end

local function OpenSegment(panel, above)
  panel.segment = { above = above, shift = 0 }
end

local function NewPage(panel)
  local frame = CreateFrame("Frame", nil, panel.f)
  frame:SetPoint("TOPLEFT")
  frame:SetPoint("BOTTOMRIGHT")
  panel.column = { blocks = {} }
  panel.page = { frame = frame, top = panel.top, segments = {}, columns = { panel.column } }
  layout.pages[#layout.pages + 1] = panel.page
  panel.p = frame
  panel.x, panel.y = 0, panel.top
  panel.seen = Objects(frame)
  OpenSegment(panel, {})
end

local function ClosePage(panel)
  CloseSegment(panel)
  panel.column.bottom = panel.y
  panel.page.width = panel.x + panel.w
end

local function SelectTab(index)
  layout.current = index
  for i, page in ipairs(layout.pages) do
    local selected = i == index
    page.frame:SetShown(selected)
    if page.tab then
      page.tab.line:SetShown(selected)
      if selected then
        page.tab.text:SetTextColor(1, 1, 1)
      else
        page.tab.text:SetTextColor(1, 0.82, 0)
      end
    end
  end
  Relayout()
end

local function CreateTabs(f)
  f.tabs = {}
  local x = 14
  for i, page in ipairs(layout.pages) do
    local b = CreateFrame("Button", nil, f)
    b.text = b:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    b.text:SetPoint("CENTER", 0, 1)
    b.text:SetText(page.label or "")
    b:SetSize((b.text:GetStringWidth() or 60) + 24, 22)
    b:SetPoint("TOPLEFT", x, TOP + 2)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    b.line = b:CreateTexture(nil, "ARTWORK")
    b.line:SetPoint("BOTTOMLEFT", 6, 0)
    b.line:SetPoint("BOTTOMRIGHT", -6, 0)
    b.line:SetHeight(2)
    b.line:SetColorTexture(1, 0.82, 0, 1)
    b:SetScript("OnClick", function() SelectTab(i) end)
    x = x + b:GetWidth() + 4
    page.tab = b
    f.tabs[i] = { button = b, page = page.frame }
  end
  local rule = f:CreateTexture(nil, "ARTWORK")
  rule:SetPoint("TOPLEFT", 12, TOP - 21)
  rule:SetPoint("TOPRIGHT", -12, TOP - 21)
  rule:SetHeight(1)
  rule:SetColorTexture(0.75, 0.62, 0.35, 0.5)
end

local function Trim(text)
  local s = (text or ""):gsub("^%s+", "")
  return (s:gsub("%s+$", ""))
end

local function Reason(opts)
  if not (opts.enabled and opts.disabledTip) or opts.enabled() then return nil end
  if type(opts.disabledTip) == "function" then return opts.disabledTip() end
  return opts.disabledTip
end

local function Explain(owner, label, tooltip, opts)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:SetText(label, 1, 1, 1)
  if tooltip then GameTooltip:AddLine(tooltip, nil, nil, nil, true) end
  local reason = Reason(opts)
  if reason then GameTooltip:AddLine(reason, 1, 0.5, 0.25, true) end
  GameTooltip:Show()
end

local function Explained(page, fs, widget, label, tooltip, opts)
  if not (tooltip or opts.disabledTip) then return end
  local function Show(owner) Explain(owner, label, tooltip, opts) end
  local function Hide() GameTooltip:Hide() end
  pcall(widget.SetMotionScriptsWhileDisabled, widget, true)
  widget:SetScript("OnEnter", Show)
  widget:SetScript("OnLeave", Hide)
  local hover = CreateFrame("Frame", nil, page)
  hover:SetAllPoints(fs)
  hover:EnableMouse(true)
  pcall(hover.SetMouseClickEnabled, hover, false)
  hover:SetScript("OnEnter", Show)
  hover:SetScript("OnLeave", Hide)
  widget.labelHover = hover
end

local Panel = {}
Panel.__index = Panel

function Panel:Space(px) self.y = self.y - (px or 8) end

function Panel:Column()
  CloseSegment(self)
  self.column.bottom = self.y
  self.column = { blocks = {} }
  local columns = self.page.columns
  columns[#columns + 1] = self.column
  OpenSegment(self, {})
  self.x = self.x + self.w
  self.y = self.top
end

function Panel:Tab(label)
  if self.tabbed then
    ClosePage(self)
    NewPage(self)
  else
    self.tabbed = true
    self.top = self.top - TAB_H
    self.page.top = self.top
    self.y = self.top
  end
  self.page.label = label
end

function Panel:Header(text)
  self:Space(6)
  local fs = self.p:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  fs:SetPoint("TOPLEFT", self.x + 16, self.y)
  fs:SetText(text)
  self.y = self.y - 18
  return fs
end

function Panel:Hint(text)
  local fs = self.p:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  fs:SetPoint("TOPLEFT", self.x + 20, self.y)
  fs:SetWidth(self.w - 40)
  fs:SetJustifyH("LEFT")
  fs:SetText(text)
  self.y = self.y - math.max(16, (fs:GetStringHeight() or 0) + 4)
  return fs
end

function Panel:Slider(key, label, minValue, maxValue, step, opts)
  opts = opts or {}
  local fs = self.p:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  fs:SetPoint("TOPLEFT", self.x + 20, self.y - 4)
  fs:SetText(label)
  local slider = CreateFrame("Slider", nil, self.p, BackdropTemplateMixin and "BackdropTemplate" or nil)
  slider:SetOrientation("HORIZONTAL")
  slider:SetSize(120, 16)
  slider:SetPoint("TOPLEFT", self.x + self.w - 175, self.y - 3)
  if slider.SetBackdrop then
    slider:SetBackdrop({
      bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
      edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
      tile = true, tileSize = 8, edgeSize = 8,
      insets = { left = 3, right = 3, top = 6, bottom = 6 },
    })
  end
  slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
  slider:SetMinMaxValues(minValue, maxValue)
  slider:SetValueStep(step)
  if slider.SetObeyStepDuringDrag then slider:SetObeyStepDuringDrag(true) end
  slider.valueText = slider:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  slider.valueText:SetPoint("LEFT", slider, "RIGHT", 8, 0)

  local format = opts.format or tostring
  slider:SetScript("OnValueChanged", function(s, value)
    value = math.floor(value / step + 0.5) * step
    s.valueText:SetText(format(value))
    if ns.db[key] ~= value then
      ns.db[key] = value
      if opts.onChange then opts.onChange(value) end
    end
  end)
  refreshers[#refreshers + 1] = function()
    slider:SetValue(ns.db[key])
    slider.valueText:SetText(format(ns.db[key]))
    if opts.enabled then
      local on = opts.enabled() and true or false
      slider:SetEnabled(on)
      local shade = on and 1 or 0.5
      fs:SetTextColor(shade, shade, shade)
      slider.valueText:SetTextColor(shade, shade, shade)
    end
  end
  slider.label = fs
  Explained(self.p, fs, slider, label, opts.tooltip, opts)
  self.f.sliders[key] = slider
  self.y = self.y - 26
  return slider
end

function Panel:Choice(key, label, choices, opts)
  opts = opts or {}
  local fs = self.p:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  fs:SetPoint("TOPLEFT", self.x + 20, self.y - 4)
  fs:SetText(label)
  local prev = CreateFrame("Button", nil, self.p, "UIPanelButtonTemplate")
  prev:SetSize(22, 20)
  prev:SetPoint("TOPLEFT", self.x + self.w - 175, self.y - 1)
  prev:SetText("<")
  local value = self.p:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  value:SetPoint("LEFT", prev, "RIGHT", 4, 0)
  value:SetWidth(84)
  value:SetJustifyH("CENTER")
  local nextButton = CreateFrame("Button", nil, self.p, "UIPanelButtonTemplate")
  nextButton:SetSize(22, 20)
  nextButton:SetPoint("LEFT", value, "RIGHT", 4, 0)
  nextButton:SetText(">")

  local function Index()
    for i, choice in ipairs(choices) do
      if choice.value == ns.db[key] then return i end
    end
    return 1
  end
  local function Refresh() value:SetText(choices[Index()].text) end
  local function Step(delta)
    local i = (Index() - 1 + delta) % #choices + 1
    ns.db[key] = choices[i].value
    if opts.onChange then opts.onChange(ns.db[key]) end
    Refresh()
  end
  prev:SetScript("OnClick", function() Step(-1) end)
  nextButton:SetScript("OnClick", function() Step(1) end)

  refreshers[#refreshers + 1] = Refresh
  local widget = { label = fs, prev = prev, next = nextButton, value = value, Refresh = Refresh }
  self.f.choices[key] = widget
  self.y = self.y - 26
  return widget
end

function ns.AttachMenu(button, choices, opts)
  opts = opts or {}
  local visible = opts.rows or 10
  local rowHeight = 18
  local menu = CreateFrame("Frame", nil, button:GetParent(), BackdropTemplateMixin and "BackdropTemplate" or nil)
  menu:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, -2)
  menu:SetFrameStrata("FULLSCREEN_DIALOG")
  if menu.SetBackdrop then
    menu:SetBackdrop({
      bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true, tileSize = 16, edgeSize = 16,
      insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    menu:SetBackdropColor(0, 0, 0, 0.95)
  end
  menu:EnableMouse(true)
  menu:EnableMouseWheel(true)
  menu:Hide()
  menu.rows = {}

  local get, set = opts.get, opts.set
  local list, offset = {}, 0
  local function Choices()
    if type(choices) == "function" then return choices() end
    return choices
  end
  local function Current()
    for i, choice in ipairs(list) do
      if choice.value == get() then return i end
    end
  end
  local function Selected()
    list = Choices()
    return list[Current() or 1]
  end
  local function Fill()
    offset = math.max(0, math.min(offset, #list - visible))
    for i = 1, visible do
      local row = menu.rows[i]
      local choice = list[offset + i]
      row.value = choice and choice.value
      if choice then
        row.text:SetText(choice.text)
        if opts.preview then opts.preview(row.text, choice) end
        row.check:SetShown(choice.value == get())
        row:Show()
      else
        row:Hide()
      end
    end
    menu:SetSize(170, math.min(#list, visible) * rowHeight + 10)
  end

  for i = 1, visible do
    local row = CreateFrame("Button", nil, menu)
    row:SetSize(160, rowHeight)
    row:SetPoint("TOPLEFT", 5, -5 - (i - 1) * rowHeight)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.check = row:CreateTexture(nil, "ARTWORK")
    row.check:SetSize(14, 14)
    row.check:SetPoint("LEFT", 0, 0)
    row.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.text:SetPoint("LEFT", 16, 0)
    row.text:SetPoint("RIGHT", -2, 0)
    row.text:SetJustifyH("LEFT")
    row:SetScript("OnClick", function(self)
      if self.value == nil then return end
      menu:Hide()
      set(self.value)
      if opts.onChange then opts.onChange(get()) end
    end)
    menu.rows[i] = row
  end

  local function Open()
    if menu:IsShown() then
      menu:Hide()
      return
    end
    list = Choices()
    offset = (Current() or 1) - 1
    Fill()
    menu:Show()
  end
  button:SetScript("OnClick", Open)
  menu:SetScript("OnMouseWheel", function(_, delta)
    offset = offset - delta
    Fill()
  end)
  return { menu = menu, rows = menu.rows, Open = Open, Selected = Selected }
end

function Panel:Dropdown(key, label, choices, opts)
  opts = opts or {}
  local fs = self.p:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  fs:SetPoint("TOPLEFT", self.x + 20, self.y - 4)
  fs:SetText(label)
  local button = CreateFrame("Button", nil, self.p, "UIPanelButtonTemplate")
  button:SetSize(150, 22)
  button:SetPoint("TOPLEFT", self.x + self.w - 175, self.y - 1)
  local get = opts.get or function() return ns.db[key] end
  local menu
  local function Refresh()
    local choice = menu.Selected()
    button:SetText(choice and choice.text or "")
    if opts.enabled then
      local on = opts.enabled() and true or false
      button:SetEnabled(on)
      if on then fs:SetTextColor(1, 1, 1) else fs:SetTextColor(0.5, 0.5, 0.5) end
    end
  end
  menu = ns.AttachMenu(button, choices, {
    rows = opts.rows,
    preview = opts.preview,
    get = get,
    set = opts.set or function(v) ns.db[key] = v end,
    onChange = function(v)
      Refresh()
      if opts.onChange then opts.onChange(v) end
      RefreshAll()
    end,
  })
  Explained(self.p, fs, button, label, opts.tooltip, opts)

  refreshers[#refreshers + 1] = Refresh
  local widget = { label = fs, button = button, menu = menu.menu, rows = menu.rows, Refresh = Refresh, Open = menu.Open }
  self.f.dropdowns[key] = widget
  self.y = self.y - 26
  return widget
end

function Panel:Checkbox(key, label, tooltip, opts)
  opts = opts or {}
  local cb = CreateFrame("CheckButton", nil, self.p, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  cb:SetPoint("TOPLEFT", self.x + 16 + (opts.indent or 0), self.y)
  local fs = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  fs:SetPoint("LEFT", cb, "RIGHT", 2, 1)
  fs:SetText(label)
  cb.label = fs
  cb.key = key

  local get = opts.get or function() return ns.db[key] end
  local set = opts.set or function(v) ns.db[key] = v end
  cb:SetScript("OnClick", function(btn)
    local value = btn:GetChecked() and true or false
    set(value)
    if opts.onChange then opts.onChange(value) end
    RefreshAll()
  end)
  Explained(self.p, fs, cb, label, tooltip, opts)
  refreshers[#refreshers + 1] = function()
    cb:SetChecked(get() and true or false)
    if opts.enabled then
      local on = opts.enabled() and true or false
      cb:SetEnabled(on)
      if on then fs:SetTextColor(1, 1, 1) else fs:SetTextColor(0.5, 0.5, 0.5) end
    end
  end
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
  local input = CreateFrame("EditBox", nil, self.p, "InputBoxTemplate")
  input:SetSize(self.w - 140, 20)
  input:SetPoint("TOPLEFT", self.x + 24, self.y - 2)
  input:SetAutoFocus(false)
  local add = CreateFrame("Button", nil, self.p, "UIPanelButtonTemplate")
  add:SetSize(86, 22)
  add:SetPoint("LEFT", input, "RIGHT", 8, 0)
  add:SetText(L.ADD)
  self.y = self.y - 30

  local box = CreateFrame("Frame", nil, self.p)
  box:SetSize(self.w - 40, rows * ROW_H + 8)
  box:SetPoint("TOPLEFT", self.x + 20, self.y)
  local bg = box:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0, 0, 0, 0.35)
  self.y = self.y - (rows * ROW_H + 8)

  local counter = self.p:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  counter:SetPoint("TOPLEFT", self.x + 22, self.y - 4)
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
    line:SetSize(self.w - 48, ROW_H)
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
  local refresh = build(self.p, self.y, self.x)
  self.y = self.y - height
  if not refresh then return nil end
  local block = { declared = height, height = height }
  local function Run()
    local current = refresh()
    if type(current) == "number" then block.height = current end
    return current
  end
  refreshers[#refreshers + 1] = Run
  CloseSegment(self)
  self.column.blocks[#self.column.blocks + 1] = block
  local above = {}
  for _, b in ipairs(self.segment.above) do above[#above + 1] = b end
  above[#above + 1] = block
  OpenSegment(self, above)
  return Run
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
  f.checks, f.lists, f.sliders, f.choices, f.dropdowns = {}, {}, {}, {}, {}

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

  local panel = setmetatable({ f = f, w = builderOptions.columnWidth or WIDTH, top = TOP }, Panel)
  layout = { f = f, pages = {}, current = 1 }
  NewPage(panel)
  if builder then builder(panel) end
  ClosePage(panel)
  local width = 0
  for _, page in ipairs(layout.pages) do width = math.max(width, page.width) end
  f:SetSize(width, -LayOutPage(layout.pages[1]) + 16)
  if panel.tabbed then CreateTabs(f) end
  SelectTab(1)
  f:SetScript("OnShow", RefreshAll)
end

function ns.SelectOptionsTab(index)
  if not frame then CreateOptionsFrame() end
  if layout.pages[index] then SelectTab(index) end
end

function ns.DefineOptions(fn, opts)
  builder = fn
  builderOptions = opts or {}
end

function ns.ToggleOptions()
  if not frame then CreateOptionsFrame() end
  frame:SetShown(not frame:IsShown())
end

function ns.RefreshOptions()
  if frame and frame:IsShown() then RefreshAll() end
end

function ns.GetOptionsFrame() return frame end
