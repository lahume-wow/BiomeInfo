local ADDON_NAME, ns = ...
local L = ns.L

local function Media(file)
  return "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\" .. file
end

ns.NEWS = {
  version = "1.5.0",
  slides = {
    { id = "DAYNIGHT", scene = "dayNight", tab = "EQUIPMENT", focus = "TIME", title = L.NEWS_DAYNIGHT_TITLE, text = L.NEWS_DAYNIGHT_TEXT },
    { id = "PRIORITY", scene = "priority", tab = "EQUIPMENT", focus = "priority", title = L.NEWS_PRIORITY_TITLE, text = L.NEWS_PRIORITY_TEXT },
    { id = "RAIDS", scene = "provisional", title = L.NEWS_RAIDS_TITLE, text = L.NEWS_RAIDS_TEXT },
    { id = "BARS", scene = "doubleBar", tab = "DISPLAY", focus = "shape", title = L.NEWS_BARS_TITLE, text = L.NEWS_BARS_TEXT },
    { id = "LAYOUT", scene = "layout", tab = "DISPLAY", focus = "grow", title = L.NEWS_LAYOUT_TITLE, text = L.NEWS_LAYOUT_TEXT },
  },
}
