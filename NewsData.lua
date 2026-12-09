local ADDON_NAME, ns = ...
local L = ns.L

local function Media(file)
  return "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\" .. file
end

ns.NEWS = {
  version = "1.4.0",
  slides = {
    { id = "LAYOUT", scene = "layout", tab = "DISPLAY", focus = "grow", title = L.NEWS_LAYOUT_TITLE, text = L.NEWS_LAYOUT_TEXT },
    { id = "BARS", scene = "doubleBar", tab = "DISPLAY", focus = "shape", title = L.NEWS_BARS_TITLE, text = L.NEWS_BARS_TEXT },
    { id = "ITEMS", scene = "items", tab = "DISPLAY", focus = "itemView", title = L.NEWS_ITEMS_TITLE, text = L.NEWS_ITEMS_TEXT },
    { id = "QUEUE", scene = "queue", title = L.NEWS_QUEUE_TITLE, text = L.NEWS_QUEUE_TEXT },
    { id = "COLORS", scene = "colors", tab = "DISPLAY", title = L.NEWS_COLORS_TITLE, text = L.NEWS_COLORS_TEXT },
  },
}
