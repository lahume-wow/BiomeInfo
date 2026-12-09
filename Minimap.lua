local ADDON_NAME, ns = ...

local button

local function Place()
  local angle = math.rad(ns.db.minimapAngle)
  local radius = (Minimap:GetWidth() or 140) / 2 + 10
  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function Drag()
  local mx, my = Minimap:GetCenter()
  local px, py = GetCursorPosition()
  if not (mx and px) then return end
  local scale = Minimap:GetEffectiveScale() or 1
  local angle = math.deg(math.atan2(py / scale - my, px / scale - mx))
  ns.db.minimapAngle = math.floor(angle + 0.5) % 360
  Place()
end

local function Tooltip(self)
  GameTooltip:SetOwner(self, "ANCHOR_LEFT")
  GameTooltip:SetText(ns.title, 1, 1, 1)
  GameTooltip:Show()
end

local function Create()
  button = CreateFrame("Button", ADDON_NAME .. "MinimapButton", Minimap)
  button:SetSize(31, 31)
  button:SetFrameStrata("MEDIUM")
  button:SetFrameLevel(8)
  button:RegisterForClicks("LeftButtonUp")
  button:RegisterForDrag("LeftButton")
  button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

  local background = button:CreateTexture(nil, "BACKGROUND")
  background:SetSize(24, 24)
  background:SetPoint("CENTER")
  background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  button.icon = button:CreateTexture(nil, "ARTWORK")
  button.icon:SetSize(18, 18)
  button.icon:SetPoint("CENTER")
  button.icon:SetTexture(ns.LOGO_ICON)
  local border = button:CreateTexture(nil, "OVERLAY")
  border:SetSize(50, 50)
  border:SetPoint("TOPLEFT")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

  button:SetScript("OnClick", function() ns.ToggleOptions() end)
  button:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", Drag) end)
  button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  button:SetScript("OnEnter", Tooltip)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

function ns.RefreshMinimap()
  if not Minimap then return end
  if not button then
    if not ns.db.minimapButton then return end
    Create()
  end
  Place()
  button:SetShown(ns.db.minimapButton)
end

function ns.GetMinimapButton() return button end

local function AddonMenu()
  local menu = AddonCompartmentFrame
  if not (menu and menu.RegisterAddon) then return end
  pcall(menu.RegisterAddon, menu, {
    text = ns.title,
    icon = ns.LOGO_ICON,
    notCheckable = true,
    func = function() ns.ToggleOptions() end,
    funcOnEnter = function(owner)
      if type(owner) == "table" then pcall(Tooltip, owner) end
    end,
    funcOnLeave = function() GameTooltip:Hide() end,
  })
end

ns.OnLogin(function()
  ns.RefreshMinimap()
  AddonMenu()
end)
