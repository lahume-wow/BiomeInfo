local T = ...
local tests = {}

local BASE = { layout = "WINDOW", itemView = "ALL", iconSize = 24, fontSize = 12, clickMode = "BUTTONS", itemTooltip = true,
  bannerPos = { "TOPLEFT", "BOTTOMLEFT", 100, 1068 } }

local function Load(lang, saved)
  local settings = {}
  for key, value in pairs(BASE) do settings[key] = value end
  for key, value in pairs(saved or {}) do settings[key] = value end
  return T.load(lang or "enUS", settings)
end

local function Check(ns, key)
  for _, cb in ipairs(ns.GetOptionsFrame().checks) do
    if cb.key == key then return cb end
  end
  local tab = ns.GetLayoutTab()
  for _, row in ipairs({ tab.show, tab.extra }) do
    for _, b in ipairs(row) do
      if b.key == key then return b end
    end
  end
end

local function Find(list, id)
  local pools = { list.rows, list.defaultRows }
  for _, section in pairs(list.sections) do pools[#pools + 1] = section.rows end
  for _, pool in ipairs(pools) do
    for _, row in ipairs(pool) do
      if row:IsShown() and row.item and row.item.id == id then return row end
    end
  end
end

local function ShownRules(banner)
  local found = {}
  for _, rule in ipairs(banner.rules) do
    if rule:IsShown() then found[#found + 1] = rule end
  end
  return found
end

local function Hover(f, over)
  f._mouseOver = over
  f._scripts.OnUpdate(f, 0.2)
end

local function Right(f) return f:GetLeft() + f:GetWidth() end

tests["disposition: en automatique, le point fixe suit le tiers de l'écran"] = function()
  local cases = {
    { "HORIZONTAL", { "TOPLEFT", "BOTTOMLEFT", 100, 1068 }, "TOPLEFT" },
    { "HORIZONTAL", { "TOP", "BOTTOMLEFT", 960, 1068 }, "TOP" },
    { "HORIZONTAL", { "TOPRIGHT", "BOTTOMLEFT", 1900, 1068 }, "TOPRIGHT" },
    { "HORIZONTAL", { "BOTTOMRIGHT", "BOTTOMLEFT", 1900, 20 }, "BOTTOMRIGHT" },
    { "WINDOW", { "TOPLEFT", "BOTTOMLEFT", 100, 1068 }, "TOPLEFT" },
    { "WINDOW", { "LEFT", "BOTTOMLEFT", 100, 540 }, "LEFT" },
    { "WINDOW", { "BOTTOMRIGHT", "BOTTOMLEFT", 1900, 20 }, "BOTTOMRIGHT" },
    { "VERTICAL", { "BOTTOMLEFT", "BOTTOMLEFT", 100, 20 }, "BOTTOMLEFT" },
  }
  for _, case in ipairs(cases) do
    local _, ns = Load("enUS", { layout = case[1], itemView = "CHANGES", bannerPos = case[2] })
    T.eq(ns.db.bannerPos[1], case[3], case[1] .. " " .. case[2][1])
  end
  local _, ns = Load("enUS", { layout = "HORIZONTAL", bannerPos = { "TOPLEFT", "BOTTOMLEFT", 100, 1068 } })
  T.eq(ns.GetFrame():GetLeft(), 100, "la fenêtre ne bouge pas au recalcul")
  T.eq(ns.GetFrame():GetTop(), 1068)
end

tests["disposition: barre forcée vers la gauche, lue de droite à gauche"] = function()
  local env, ns = Load("enUS", { layout = "HORIZONTAL", itemView = "CHANGES", growX = "LEFT", autoEquip = false })
  local f, h, list = ns.GetFrame(), ns.GetBanner(), ns.GetItemsFrame()
  T.eq(ns.db.bannerPos[1], "TOPRIGHT", "le bord droit devient fixe")
  T.eq(f:GetLeft(), 100, "sans bouger la barre")
  local right = Right(f)
  T.ok(ns.ReadingReversed())
  T.eq(h.title._points.TOPRIGHT[2], -10, "le nom du lieu contre le bord fixe")
  T.ok(not h.title._points.TOPLEFT)
  env.WoW.Give(270226)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  T.eq(Right(f), right, "un objet en plus : le bord droit reste")
  T.ok(f:GetLeft() < 100, "la barre s'allonge à gauche")
  local item = Find(list, 270226)
  local function From(w) return -w._points.TOPRIGHT[2] end
  T.ok(From(item) > From(h.monsterIcons[1]) and From(h.monsterIcons[1]) > From(h.icons[1]),
    "de droite à gauche : biomes, types, objets")
  local itemLeft = Right(f) - From(item) - item:GetWidth()
  Hover(f, true)
  T.ok(From(h.list) > From(item), "les boutons au bout de lecture, à gauche")
  T.eq(Right(f), right, "au survol, les icônes ne bougent pas")
  T.eq(Right(f) - From(item) - item:GetWidth(), itemLeft)
  Hover(f, false)
  T.eq(Right(f), right)
end

tests["disposition: sens forcé de gauche à droite malgré un bord droit fixe"] = function()
  local _, ns = Load("enUS", { layout = "HORIZONTAL", itemView = "CHANGES", growX = "LEFT", readingOrder = "NORMAL" })
  local h = ns.GetBanner()
  T.eq(ns.db.bannerPos[1], "TOPRIGHT")
  T.ok(not ns.ReadingReversed())
  T.eq(h.title._points.TOPLEFT[2], 10, "le nom du lieu reste à gauche")
end

tests["disposition: barre verticale vers le haut, lue de bas en haut"] = function()
  local _, ns = Load("enUS", { layout = "VERTICAL", itemView = "CHANGES", growY = "UP" })
  local h = ns.GetBanner()
  T.eq(ns.db.bannerPos[1], "BOTTOMLEFT")
  T.ok(ns.ReadingReversed())
  local biome, beast = h.icons[1], h.monsterIcons[1]
  T.ok(biome._points.BOTTOMLEFT and beast._points.BOTTOMLEFT, "ancrés par le bas")
  T.ok(beast._points.BOTTOMLEFT[3] > biome._points.BOTTOMLEFT[3], "les types au-dessus des biomes")
  local rule = ShownRules(h)[1]
  T.eq(beast._points.BOTTOMLEFT[3], rule._points.BOTTOMLEFT[3] + 7 + 6, "chaque type posé au-dessus de ses points")
end

tests["disposition: barre centrée, elle grandit des deux côtés sans bouger au survol"] = function()
  local env, ns = Load("enUS", { layout = "HORIZONTAL", itemView = "CHANGES", growX = "CENTER", autoEquip = false })
  local f = ns.GetFrame()
  T.eq(ns.db.bannerPos[1], "TOP")
  T.ok(not ns.ReadingReversed(), "centrée : lecture normale")
  local center = f:GetLeft() + f:GetWidth() / 2
  env.WoW.Give(270226)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  T.eq(f:GetLeft() + f:GetWidth() / 2, center, "le centre reste en place")
  local left = f:GetLeft()
  Hover(f, true)
  T.eq(f:GetLeft(), left, "au survol, les boutons s'ajoutent à droite sans décaler les icônes")
  Hover(f, false)
  T.eq(f:GetLeft() + f:GetWidth() / 2, center)
end

tests["disposition: l'onglet, ses vignettes et sa phrase"] = function()
  local env, ns = Load()
  local f = ns.GetFrame()
  ns.ToggleOptions()
  local tab = ns.GetLayoutTab()
  local function Labels(row)
    local labels = {}
    for _, b in ipairs(row) do if b:IsShown() then labels[#labels + 1] = b.label:GetText() end end
    return table.concat(labels, ",")
  end
  T.eq(tab.grow.label:GetText(), "Grows")
  T.eq(Labels(tab.grow), "Auto,Down,Up,Both ways", "fenêtre : vers le bas ou le haut")
  T.eq(Labels(tab.reading), "Auto,Left to right,Right to left")
  T.ok(not tab.reading[2]:IsEnabled(), "pas de sens de lecture en fenêtre")
  env.WoW.Click(tab.reading[3])
  T.eq(ns.db.readingOrder, "AUTO", "vignette grisée : rien ne change")
  T.eq(tab.caption:GetText(), "Fixed point: top edge, from where the window sits on screen.")
  tab.grow[1]._scripts.OnEnter(tab.grow[1])
  T.contains(env.WoW.TooltipText(), "near an edge of the screen, it grows away from it")
  local left, top = f:GetLeft(), f:GetTop()
  env.WoW.Click(tab.grow[3])
  T.eq(ns.db.growY, "UP")
  T.eq(ns.db.bannerPos[1], "BOTTOMLEFT", "vers le haut : le bas devient fixe")
  T.eq(f:GetLeft(), left, "la fenêtre ne bouge pas")
  T.eq(f:GetTop(), top)
  T.ok(tab.grow[3].selected)
  T.eq(tab.caption:GetText(), "Fixed point: bottom edge.")
  env.WoW.Click(tab.shape[2])
  T.eq(Labels(tab.grow), "Auto,Right,Left,Both ways", "barre horizontale : vers la droite ou la gauche")
  T.ok(tab.grow[1].selected, "la barre a son propre réglage, en automatique")
  T.ok(tab.reading[2]:IsEnabled())
  env.WoW.Click(tab.grow[3])
  T.eq(ns.db.growX, "LEFT")
  T.eq(tab.caption:GetText(), "Fixed point: right edge. Reversed reading.")
  env.WoW.Click(tab.shape[3])
  T.eq(ns.db.layout, "DOUBLE")
  T.eq(Labels(tab.grow), "Auto,Right,Left,Both ways", "barre double : comme la barre horizontale")
  env.WoW.Click(tab.shape[4])
  T.eq(Labels(tab.reading), "Auto,Top to bottom,Bottom to top")
end

tests["disposition: l'aperçu montre la fenêtre et son point fixe, un clic la déplace"] = function()
  local _, ns = Load()
  local f = ns.GetFrame()
  ns.ToggleOptions()
  local screen = ns.GetLayoutTab().preview
  ns.RefreshOptions()
  T.eq(screen:GetHeight(), math.floor(342 * 1080 / 1920 + 0.5), "aux proportions de l'écran")
  local k = 342 / 1920
  local fill = screen.fill._points.TOPLEFT
  T.ok(math.abs(fill[4] - 100 * k) < 0.01, "la fenêtre à sa place")
  T.ok(math.abs(screen.fill:GetWidth() - f:GetWidth() * k) < 0.01, "et à sa taille")
  local dot = screen.dot._points.CENTER
  T.ok(math.abs(dot[4] - fill[4]) < 0.01 and math.abs(dot[5] - fill[5]) < 0.01, "pastille sur le coin haut-gauche fixe")
  T.ok(screen.thirds[1]:IsShown(), "les tiers en automatique")
  T.ok(screen.arrows[1]:IsShown(), "une flèche vers le bas")
  screen.PlaceAt(0.9, 0.1)
  T.eq(ns.db.bannerPos[1], "BOTTOMRIGHT", "posée en bas à droite : point fixe en bas à droite")
  T.eq(Right(f), 1728, "le point fixe arrive sous la souris")
  T.eq(f:GetBottom(), 108)
  ns.db.growY = "DOWN"
  ns.ReanchorWindow()
  ns.RefreshOptions()
  T.ok(not screen.thirds[1]:IsShown(), "réglage choisi : plus de tiers")
end

tests["disposition: on fait glisser la fenêtre dans l'aperçu"] = function()
  local _, ns = Load()
  local f = ns.GetFrame()
  ns.ToggleOptions()
  local screen = ns.GetLayoutTab().preview
  ns.RefreshOptions()
  local function Near(a, b) return math.abs(a - b) <= 1 end
  local handle = screen.handle
  T.ok(handle:GetWidth() >= screen.fill:GetWidth() and handle:GetHeight() >= 12, "une poignée sur la fenêtre de l'aperçu")
  T.ok(handle._scripts.OnMouseDown and handle._scripts.OnMouseUp)
  local w, h = f:GetWidth(), f:GetHeight()
  local cx, cy = (100 + w / 2) / 1920, (1068 - h / 2) / 1080
  local anchor = ns.db.bannerPos[1]
  local dot = screen.dot._points.CENTER[4]
  screen.StartDrag(cx, cy)
  screen.DragTo(cx + 0.0005, cy)
  screen.StopDrag()
  T.eq(f:GetLeft(), 100, "un simple clic ne déplace rien")
  T.eq(screen.dot._points.CENTER[4], dot, "et la pastille ne bouge pas")
  screen.StartDrag(cx, cy)
  screen.DragTo(cx + 0.5, cy - 0.5)
  T.ok(Near(f:GetLeft(), 1060) and Near(f:GetTop(), 528), "la vraie fenêtre suit la souris")
  T.eq(ns.db.bannerPos[1], anchor, "pendant le glisser, le point fixe reste le même")
  T.ok(Near(screen.fill._points.TOPLEFT[4], 1060 * 342 / 1920), "l'aperçu aussi")
  screen.StopDrag()
  T.ok(Near(f:GetLeft(), 1060) and Near(f:GetTop(), 528), "lâchée : elle reste là")
  T.eq(ns.db.bannerPos[1], "RIGHT", "le point fixe est recalculé pour ce nouvel endroit")
  T.eq(screen.grab, nil)
  screen.StartDrag(cx + 0.5, cy - 0.5)
  screen.DragTo(1.5, -1)
  T.ok(Near(f:GetLeft() + f:GetWidth(), 1920) and Near(f:GetBottom(), 0), "elle ne sort pas de l'écran")
  screen.StopDrag()
  T.eq(ns.db.bannerPos[1], "BOTTOMRIGHT")
end

tests["vignettes: dessin et libellé centrés ensemble, sur une ou deux lignes"] = function()
  local _, ns = Load("frFR")
  ns.ToggleOptions()
  ns.SelectOptionsTab(2)
  local tab = ns.GetLayoutTab()
  local lines = {}
  for _, key in ipairs({ "shape", "grow", "reading", "show", "items", "extra" }) do
    for _, b in ipairs(tab[key]) do
      if b:IsShown() then
        local top = -b.art._points.TOP[3]
        local textH = b.label:GetStringHeight()
        lines[textH / 12] = true
        local bottom = b:GetHeight() - top - b.art:GetHeight() - 3 - textH
        T.ok(math.abs(top - bottom) <= 1, key .. " « " .. b.label:GetText() .. " » : autant de marge en haut qu'en bas")
        T.ok(top >= 4 and bottom >= 4, key .. " « " .. b.label:GetText() .. " » : rien contre les bords")
        T.eq(b.label._points.TOP[2], b.art, "le libellé juste sous le dessin")
      end
    end
  end
  T.ok(lines[1] and lines[2], "des libellés sur une ligne et sur deux")
end

tests["vignettes et options grisées: l'infobulle dit pourquoi"] = function()
  local env, ns = Load("enUS", { layout = "HORIZONTAL", showMonsterTypes = false, showItems = false, showBiome = false })
  ns.ToggleOptions()
  ns.SelectOptionsTab(2)
  local tab = ns.GetLayoutTab()
  local function Reason(b)
    T.ok(not b:IsEnabled(), "grisée")
    T.eq(b._motionWhileDisabled, true, "le survol marche même grisée")
    b._scripts.OnEnter(b)
    return env.WoW.TooltipText()
  end
  T.contains(Reason(Check(ns, "showNames")), "Inactive with the “Horizontal bar” shape.")
  T.contains(Reason(Check(ns, "showPresence")), "Inactive: turn on “Types” first.")
  T.contains(Reason(Check(ns, "topMonsterTypes")), "Inactive: turn on “Types” first.")
  for _, key in ipairs({ "showMonsterItems", "showFamilyItems", "showDefaultItems" }) do
    T.contains(Reason(Check(ns, key)), "Inactive while “Items” is on “None”.")
  end
  Check(ns, "showPlace")._scripts.OnEnter(Check(ns, "showPlace"))
  T.ok(not env.WoW.TooltipText():find("Inactive", 1, true), "une vignette active ne parle pas de raison")
  ns.db.layout = "WINDOW"
  ns.RefreshOptions()
  T.contains(Reason(tab.reading[2]), "Inactive with the “Window” shape.")

  ns.SelectOptionsTab(1)
  local combat = Check(ns, "hideInCombat")
  T.contains(Reason(combat), "Inactive: turn on “Show the biome window” first.")
  combat.labelHover._scripts.OnEnter(combat.labelHover)
  T.contains(env.WoW.TooltipText(), "Inactive: turn on “Show the biome window” first.", "aussi sur le libellé")
  local slider = ns.GetOptionsFrame().sliders.fadeAlpha
  slider.labelHover._scripts.OnEnter(slider.labelHover)
  T.contains(env.WoW.TooltipText(), "Show the biome window")
  env.WoW.Click(Check(ns, "showBiome"))
  slider.labelHover._scripts.OnEnter(slider.labelHover)
  T.contains(env.WoW.TooltipText(), "Inactive: turn on “Fade when the mouse is away” first.")
end

tests["déplacement: d'un tiers à l'autre, sans retour en arrière ni décalage"] = function()
  local env, ns = Load("enUS", { layout = "HORIZONTAL", itemView = "CHANGES",
    bannerPos = { "TOPRIGHT", "BOTTOMLEFT", 1900, 1068 } })
  local f = ns.GetFrame()
  T.eq(ns.db.bannerPos[1], "TOPRIGHT")
  T.ok(ns.ReadingReversed())
  local base = f:GetWidth()
  Hover(f, true)
  local extra = f:GetWidth() - base
  T.ok(extra > 0, "au survol, les boutons à gauche")
  f._scripts.OnDragStart(f)
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", env.UIParent, "BOTTOMLEFT", 100, 1068)
  ns.RefreshUI()
  T.eq(f:GetLeft(), 100, "une mise à jour pendant le déplacement ne la ramène pas en arrière")
  f._scripts.OnDragStop(f)
  T.eq(ns.db.bannerPos[1], "TOPLEFT", "posée à gauche : le bord gauche devient fixe")
  T.ok(not ns.ReadingReversed(), "et la lecture repart de la gauche")
  Hover(f, false)
  T.eq(f:GetLeft(), 100 + extra, "les icônes restent où on les a lâchées, sans la place des boutons")
  T.eq(f:GetWidth(), base)
end

return tests
