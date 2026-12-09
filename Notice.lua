local _, ns = ...
local L = ns.L

local DURATION, FADE = 4, 1
local BACKDROP = {
  bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
  edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
  tile = true, tileSize = 16, edgeSize = 12,
  insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

local frame

local function Place()
  local pos = ns.db.noticePos
  frame:ClearAllPoints()
  frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
end

local function OptionsShown()
  local options = ns.GetOptionsFrame and ns.GetOptionsFrame()
  return options ~= nil and options:IsShown()
end

local function Create()
  frame = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  frame:SetSize(460, 30)
  frame:SetFrameStrata("HIGH")
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:RegisterForDrag("LeftButton")
  frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  frame.text:SetAllPoints()
  frame:SetScript("OnDragStart", function(self)
    if self.placing then self:StartMoving() end
  end)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local left, top = self:GetLeft(), self:GetTop()
    if left and top then ns.db.noticePos = { "TOPLEFT", "BOTTOMLEFT", left, top } end
    Place()
  end)
  frame:SetScript("OnMouseUp", function(self, button)
    if self.placing and button == "RightButton" then
      ns.db.noticePos = CopyTable(ns.DEFAULTS.noticePos)
      Place()
    end
  end)
  frame:SetScript("OnUpdate", function(self, elapsed)
    if self.placing then
      if not OptionsShown() then
        ns.PlaceNotice(false)
        ns.RefreshOptions()
      end
      return
    end
    self.age = (self.age or 0) + elapsed
    if self.age >= DURATION + FADE then
      self:Hide()
    elseif self.age > DURATION then
      self:SetAlpha(1 - (self.age - DURATION) / FADE)
    end
  end)
  frame:Hide()
end

function ns.Notice(text)
  if not frame then Create() end
  if frame.placing then return end
  Place()
  frame.text:SetText(text)
  frame.age = 0
  frame:SetAlpha(1)
  frame:Show()
end

function ns.PlacingNotice()
  return frame ~= nil and frame.placing == true
end

function ns.PlaceNotice(on)
  if not frame then Create() end
  frame.placing = on and true or false
  frame:EnableMouse(frame.placing)
  if frame.SetBackdrop then
    frame:SetBackdrop(frame.placing and BACKDROP or nil)
    if frame.placing then
      frame:SetBackdropColor(0, 0, 0, 0.7)
      frame:SetBackdropBorderColor(0.75, 0.62, 0.35, 1)
    end
  end
  Place()
  if frame.placing then
    frame.text:SetText(L.NOTICE_SAMPLE:format(ns.title))
    frame:SetAlpha(1)
    frame:Show()
  else
    frame:Hide()
  end
end

function ns.GetNoticeFrame() return frame end
