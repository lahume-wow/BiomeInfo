local _, ns = ...

local frame

local GROW_X = { RIGHT = 0, CENTER = 1, LEFT = 2 }
local GROW_Y = { DOWN = 0, CENTER = 1, UP = 2 }
local H_POINT = { [0] = "LEFT", [1] = "", [2] = "RIGHT" }
local V_POINT = { [0] = "TOP", [1] = "", [2] = "BOTTOM" }

local function PointName(hx, vy)
  local name = V_POINT[vy] .. H_POINT[hx]
  return name == "" and "CENTER" or name
end

local function PointSides(name)
  local hx = name:find("LEFT") and 0 or (name:find("RIGHT") and 2 or 1)
  local vy = name:find("TOP") and 0 or (name:find("BOTTOM") and 2 or 1)
  return hx, vy
end

local function Third(value, size)
  if value < size / 3 then return 0 end
  if value > size * 2 / 3 then return 2 end
  return 1
end

local function Rect()
  local left, bottom = frame:GetLeft(), frame:GetBottom()
  if not (left and bottom) then return nil end
  return left, bottom, frame:GetWidth() or 0, frame:GetHeight() or 0
end

local function ScreenSize()
  local scale = frame:GetScale() or 1
  return (UIParent:GetWidth() or 0) / scale, (UIParent:GetHeight() or 0) / scale
end

local function Sides(left, bottom, width, height)
  local screenWidth, screenHeight = ScreenSize()
  local fromLeft, fromTop = left + width / 2, screenHeight - (bottom + height / 2)
  if ns.db.layout == "HORIZONTAL" or ns.db.layout == "DOUBLE" then
    return GROW_X[ns.db.growX] or Third(fromLeft, screenWidth), fromTop < screenHeight / 2 and 0 or 2
  end
  return fromLeft < screenWidth / 2 and 0 or 2, GROW_Y[ns.db.growY] or Third(fromTop, screenHeight)
end

local function Place()
  local pos = ns.db.bannerPos
  frame:ClearAllPoints()
  frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
end

local function Round(v)
  return math.floor(v + 0.5)
end

local function Anchor(left, bottom, width, height, hx, vy)
  ns.db.bannerPos = { PointName(hx, vy), "BOTTOMLEFT", Round(left + width * hx / 2), Round(bottom + height * (1 - vy / 2)) }
  Place()
end

local function FixedSides()
  return PointSides(ns.db.bannerPos[1])
end

local function Even(size, centered)
  size = math.ceil(size)
  if centered and size % 2 == 1 then size = size + 1 end
  return size
end

local function BarLength(bar, over)
  if over then return math.ceil(bar.hoverLength) end
  local hx, vy = FixedSides()
  return Even(bar.length, (bar.vertical and vy or hx) == 1)
end

local function BaseRect()
  local left, bottom, width, height = Rect()
  if not left then return nil end
  local bar = frame.bar
  if bar and frame.hover then
    local extra = BarLength(bar, true) - BarLength(bar, false)
    if extra > 0 then
      if bar.vertical then
        height = height - extra
        if not bar.reversed then bottom = bottom + extra end
      else
        width = width - extra
        if bar.reversed then left = left + extra end
      end
    end
  end
  return left, bottom, width, height
end

local function Reanchor()
  local left, bottom, width, height = BaseRect()
  if not left then return false end
  local before = ns.db.bannerPos[1]
  Anchor(left, bottom, width, height, Sides(left, bottom, width, height))
  return ns.db.bannerPos[1] ~= before
end

local function ApplyScale()
  local new = ns.db.scale / 100
  local old = frame:GetScale() or 1
  if math.abs(new - old) < 0.001 then return end
  local pos = ns.db.bannerPos
  frame:SetScale(new)
  if pos[2] == "BOTTOMLEFT" then
    ns.db.bannerPos = { pos[1], pos[2], pos[3] * old / new, pos[4] * old / new }
  end
  Place()
end

local function StartMove()
  if ns.db.locked then return end
  frame.moving = true
  frame:StartMoving()
end

local function StopMove()
  if not frame.moving then return end
  frame:StopMovingOrSizing()
  frame.moving = nil
  Reanchor()
  if ns.RefreshUI then ns.RefreshUI() end
end

local function Draggable(widget)
  widget:RegisterForDrag("LeftButton")
  widget:SetScript("OnDragStart", StartMove)
  widget:SetScript("OnDragStop", StopMove)
end

local function FixedRect(bar)
  local pos = ns.db.bannerPos
  if pos[2] ~= "BOTTOMLEFT" then return Rect() end
  local fx, fy = PointSides(pos[1])
  local length = BarLength(bar, false)
  local width = bar.vertical and bar.thick or length
  local height = bar.vertical and length or bar.thick
  return pos[3] - width * fx / 2, pos[4] - height * (1 - fy / 2), width, height
end

local function HoldStart(bar)
  local left, bottom, width, height = FixedRect(bar)
  if not left then return end
  local hx, vy = 0, 0
  if bar.vertical then
    vy = bar.reversed and 2 or 0
  else
    hx = bar.reversed and 2 or 0
  end
  frame:ClearAllPoints()
  frame:SetPoint(PointName(hx, vy), UIParent, "BOTTOMLEFT", left + width * hx / 2, bottom + height * (1 - vy / 2))
end

ns.Position = {
  Attach = function(f) frame = f end,
  Place = Place,
  Reanchor = Reanchor,
  FixedSides = FixedSides,
  Even = Even,
  BarLength = BarLength,
  HoldStart = HoldStart,
  ApplyScale = ApplyScale,
  Draggable = Draggable,
}

function ns.ResetWindowPosition()
  ns.db.bannerPos = { unpack(ns.DEFAULTS.bannerPos) }
  if not frame then return end
  Place()
  Reanchor()
  ns.RefreshUI()
end

function ns.ReanchorWindow()
  if frame and Reanchor() then ns.RefreshUI() end
end

function ns.FixedPoint()
  local hx, vy = FixedSides()
  return hx, vy, ns.db.bannerPos[1]
end

function ns.PlaceWindowAt(x, y)
  if not frame then return end
  local left, bottom, width, height = Rect()
  if not left then return end
  local hx, vy = Sides(x - width / 2, y - height / 2, width, height)
  Anchor(x - width * hx / 2, y - height * (1 - vy / 2), width, height, hx, vy)
  ns.RefreshUI()
end

function ns.MoveWindow(left, bottom)
  if not frame then return end
  local _, _, width, height = BaseRect()
  if not width then return end
  local hx, vy = FixedSides()
  ns.db.bannerPos = { ns.db.bannerPos[1], "BOTTOMLEFT", Round(left + width * hx / 2), Round(bottom + height * (1 - vy / 2)) }
  Place()
end

function ns.WindowRect()
  if not frame then return nil end
  local left, bottom, width, height = BaseRect()
  if not left then return nil end
  local screenWidth, screenHeight = ScreenSize()
  return left, bottom, width, height, screenWidth, screenHeight
end
