local _, ns = ...
local L = ns.L

ns.SLASH_ALIASES = { "/biome" }

ns.DEFAULTS.showBiome = true
ns.DEFAULTS.showItems = true
ns.DEFAULTS.locked = false
ns.DEFAULTS.tooltip = true
ns.DEFAULTS.autoEquip = false
ns.DEFAULTS.bannerPos = { "TOPRIGHT", "TOPRIGHT", -230, -12 }
ns.DEFAULTS.itemsPos = { "TOPRIGHT", "TOPRIGHT", -230, -58 }
ns.DEFAULTS.sets = { DEFAULT = {} }
for _, key in ipairs(ns.BIOME_ORDER) do ns.DEFAULTS.sets[key] = {} end

ns.Migrate(function(db)
  db.greetOnLogin = nil
  db.names = nil
end)

function ns.DefaultCommand() ns.ToggleOptions() end

ns.RegisterCommand("where", function()
  local loc = ns.RefreshLocation()
  ns.Print(L.WHERE_ZONE, loc.zone or "-")
  if loc.subzone then ns.Print(L.WHERE_SUBZONE, loc.subzone) end
  if loc.instance then ns.Print(L.WHERE_INSTANCE, loc.instance, loc.instanceID or "?") end
  if loc.place then
    ns.Print(L.WHERE_BIOMES, loc.place.name, ns.BiomeNames(loc.list))
  else
    ns.Print(L.UNKNOWN_BIOME)
  end
end, L.HELP_WHERE)

ns.RegisterCommand("equip", function() ns.EquipSets(true) end, L.HELP_EQUIP)

local SET_KEYS = { "DEFAULT" }
for _, key in ipairs(ns.BIOME_ORDER) do SET_KEYS[#SET_KEYS + 1] = key end
local SET_ICONS = { DEFAULT = "Interface\\Icons\\INV_Misc_Map_01" }

local function SetName(key)
  return key == "DEFAULT" and L.OUTSIDE_BIOMES or ns.BIOMES[key].name
end

local function ParseItem(text)
  text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if text == "" then return nil end
  local id = text:match("item:(%d+)") or text:match("^(%d+)$")
  return id and tonumber(id) or text
end

local function ItemLabel(value)
  local _, icon, label = ns.ItemDisplay(value)
  return label, icon
end

local selected = "DEFAULT"
local setList

local function SelectorButton(parent, key, x, y, select)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(26, 26)
  b:SetPoint("TOPLEFT", x, y)
  b.border = b:CreateTexture(nil, "BACKGROUND")
  b.border:SetAllPoints()
  b.border:SetColorTexture(1, 0.82, 0, 1)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetPoint("TOPLEFT", 2, -2)
  b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
  b.icon:SetTexture(SET_ICONS[key] or ns.BIOMES[key].icon)
  b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  b.key = key
  b:SetScript("OnClick", function() select(key) end)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(SetName(key), 1, 1, 1)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

ns.DefineOptions(function(o)
  local refresh = { onChange = function() ns.RefreshUI() end }
  o:Header(L.SECTION_GENERAL)
  o:Checkbox("chatMessages", L.CHAT_MESSAGES, L.CHAT_MESSAGES_TIP)
  o:Checkbox("showBiome", L.SHOW_BIOME, nil, refresh)
  o:Checkbox("showItems", L.SHOW_ITEMS, nil, refresh)
  o:Checkbox("locked", L.LOCK_WINDOWS)
  o:Checkbox("tooltip", L.TOOLTIP_OPTION)

  o:Header(L.SECTION_EQUIPMENT)
  o:Checkbox("autoEquip", L.AUTO_EQUIP, L.AUTO_EQUIP_TIP)
  o:Space(4)
  o:Custom(52, function(parent, y)
    local buttons = {}
    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("TOPLEFT", 22, y - 32)
    local function Refresh()
      for _, b in ipairs(buttons) do b.border:SetShown(b.key == selected) end
      label:SetText(L.LIST_OF:format(SetName(selected)))
    end
    local function Select(key)
      selected = key
      Refresh()
      if setList then
        setList.ResetScroll()
        setList.Refresh()
      end
    end
    for i, key in ipairs(SET_KEYS) do
      buttons[i] = SelectorButton(parent, key, 20 + (i - 1) * 30, y, Select)
    end
    parent.setButtons = buttons
    parent.setLabel = label
    return Refresh
  end)
  setList = o:List("sets", L.SET_HINT, {
    rows = 6,
    get = function() return ns.db.sets[selected] end,
    parse = ParseItem,
    label = ItemLabel,
  })
end)

if ChatEdit_InsertLink then
  hooksecurefunc("ChatEdit_InsertLink", function(link)
    local input = setList and setList.input
    if input and input:HasFocus() and type(link) == "string" then input:Insert(link) end
  end)
end
