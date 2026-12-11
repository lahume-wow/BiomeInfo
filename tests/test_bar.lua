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

local function ShownGlyph(list, texture)
  for _, glyph in ipairs(list.glyphs) do
    if glyph:IsShown() and glyph.tex:GetTexture() == texture then return glyph end
  end
end

local function X(w) return w._points.TOPLEFT[2] end
local function Y(w) return w._points.TOPLEFT[3] end

local function ShownRules(banner)
  local found = {}
  for _, rule in ipairs(banner.rules) do
    if rule:IsShown() then found[#found + 1] = rule end
  end
  return found
end

local function Hover(f, over)
  f._mouseOver = over
  f._scripts.OnUpdate(f, 0.5)
end

local function TrayX(b) return b._points.LEFT[2] end

tests["barres: un ? après les biomes dans un raid aux données provisoires"] = function()
  local env, ns = Load("enUS", { layout = "HORIZONTAL", itemView = "CHANGES", autoEquip = false })
  local h = ns.GetBanner()
  env.WoW.SetPlace("Hyjal Summit", "", "Hyjal Summit", 2981)
  local mark, first, last, beast = h.provisional, h.icons[1], h.icons[2], h.monsterIcons[1]
  T.ok(mark:IsShown())
  T.eq(mark:GetWidth(), 16)
  local gap = X(last) - (X(first) + 24)
  T.eq(X(mark), X(last) + 24 + gap, "juste après le dernier biome")
  T.ok(X(beast) > X(mark) + 16, "les monstres ensuite")
  T.eq(Y(mark), Y(last) - 4, "centré sur la rangée")
  local before = ns.GetFrame():GetWidth()
  env.WoW.SetPlace("Hyjal Summit", "Pics Australs", "Hyjal Summit", 2981)
  T.eq(X(mark), X(h.icons[3]) + 24 + gap, "après le troisième biome")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.ok(not mark:IsShown(), "caché ailleurs")
  T.ok(ns.GetFrame():GetWidth() < before)
end

tests["barres: le ? suit le sens de lecture, de droite à gauche et en colonne"] = function()
  local env, ns = Load("enUS", { layout = "HORIZONTAL", growX = "LEFT", autoEquip = false })
  env.WoW.SetPlace("Hyjal Summit", "", "Hyjal Summit", 2981)
  local h = ns.GetBanner()
  local function Main(w) return -w._points.TOPRIGHT[2] end
  T.ok(ns.ReadingReversed())
  T.ok(h.provisional._points.TOPRIGHT, "lu depuis la droite")
  T.ok(Main(h.provisional) > Main(h.icons[2]), "après les biomes, vers la gauche")
  T.ok(Main(h.monsterIcons[1]) > Main(h.provisional))

  local venv, vns = Load("enUS", { layout = "VERTICAL", autoEquip = false })
  venv.WoW.SetPlace("Hyjal Summit", "", "Hyjal Summit", 2981)
  local vh = vns.GetBanner()
  T.ok(Y(vh.provisional) < Y(vh.icons[2]), "sous les biomes")
  T.ok(Y(vh.monsterIcons[1]) < Y(vh.provisional), "au-dessus des monstres")
  local center = X(vh.icons[2]) + 12
  T.eq(X(vh.provisional) + 16 / 2, center, "centré sur la colonne")
end

tests["barre horizontale: lieu, biomes, types puis objets, sur une ligne"] = function()
  local env, ns = Load("enUS", { layout = "HORIZONTAL", itemView = "CHANGES", autoEquip = false })
  env.WoW.Give(9999, 13)
  env.WoW.Give(19120)
  env.WoW.Give(270226)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local f, h, list = ns.GetFrame(), ns.GetBanner(), ns.GetItemsFrame()
  T.ok(not Find(list, 9999), "rien de ce qui est porté")
  env.WoW.Click(Find(list, 19120))
  T.eq(env.WoW.equipped[13], 19120)
  T.ok(not Find(list, 19120), "équipé : il quitte la barre")
  local biome, beast = h.icons[1], h.monsterIcons[1]
  local better, back = Find(list, 270226), Find(list, 9999)
  local arrow, backArrow = ShownGlyph(list, ns.ARROW_ICON), ShownGlyph(list, ns.BACK_ICON)
  T.ok(biome:IsShown() and beast:IsShown() and better and back and arrow and backArrow)
  T.eq(h.title:GetText(), "Elwynn Forest")
  T.ok(h.title:IsShown() and h.subzone:IsShown())
  T.eq(X(h.title), math.min(-Y(biome), -Y(better)), "le nom au début, aussi loin du bord que le haut des icônes")
  T.ok(X(h.title) > 6, "les points de présence comptent aussi au bout de la barre")
  local order = { h.title, h.subzone, biome, beast, arrow, better, backArrow, back }
  for i = 2, #order do T.ok(X(order[i]) > X(order[i - 1]), "de gauche à droite (" .. i .. ")") end
  local function Middle(w) return Y(w) - w:GetHeight() / 2 end
  for _, w in ipairs({ beast, arrow, better, back }) do
    T.ok(math.abs(Middle(w) - Middle(biome)) <= 1, "centrés sur la même ligne")
  end
  local rules = ShownRules(h)
  T.eq(#rules, 4, "un séparateur entre lieu, biomes, monstres, meilleurs objets et objets à remettre")
  T.ok(X(rules[4]) > X(better) and X(rules[4]) < X(backArrow), "les objets à remettre à part")
  T.ok(f:GetHeight() < 2 * better:GetHeight(), "une seule ligne")
  T.eq(f:GetWidth(), X(back) + back:GetWidth() + X(h.title), "la longueur suit le contenu, même marge aux deux bouts")
  T.ok(not f.grip:IsShown(), "pas de poignée")
  env.WoW.Click(back)
  T.eq(env.WoW.equipped[13], 9999, "un clic remet l'objet")
end

tests["barre horizontale: la ligne des icônes au milieu, avec ou sans les points"] = function()
  local env, ns = Load("enUS", { layout = "HORIZONTAL", itemView = "CHANGES", autoEquip = false })
  env.WoW.Give(270226)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local f, h = ns.GetFrame(), ns.GetBanner()
  local biome, beast, item = h.icons[1], h.monsterIcons[1], Find(ns.GetItemsFrame(), 270226)
  local function Gaps(w)
    local top = -Y(w)
    return top, f:GetHeight() - top - w:GetHeight()
  end
  T.ok(beast.dots[1]:IsShown(), "les points de présence sous les types")
  local top, bottom = Gaps(biome)
  T.eq(top, bottom, "autant d'espace au-dessus qu'en dessous des icônes")
  local itemTop, itemBottom = Gaps(item)
  T.eq(itemTop, itemBottom, "pareil pour les objets")
  T.eq(Y(beast), Y(biome), "toutes les icônes sur la même ligne")
  local height = f:GetHeight()
  ns.db.showPresence = false
  ns.RefreshUI()
  top, bottom = Gaps(biome)
  T.eq(top, bottom, "sans les points aussi")
  T.ok(f:GetHeight() < height, "et la barre est plus fine")
end

tests["barre: boutons hors de la barre au survol, la barre garde sa longueur"] = function()
  local env, ns = Load("enUS", { layout = "HORIZONTAL", itemView = "CHANGES" })
  local f, h = ns.GetFrame(), ns.GetBanner()
  local width, height = f:GetSize()
  local left = f:GetLeft()
  local tray = f.tray
  T.ok(not tray:IsShown(), "cachés")
  Hover(f, true)
  T.ok(tray:IsShown(), "visibles au survol")
  local buttons = { h.list, h.auto, h.gear, f.lock }
  for i, b in ipairs(buttons) do
    T.eq(b:GetParent(), tray, "dans la rangée hors de la barre")
    T.ok(b.badge:IsShown() and b.tex:IsDesaturated(), "gris, sur une pastille sombre")
    if i > 1 then T.ok(TrayX(b) > TrayX(buttons[i - 1]), "chevron, auto, rouage puis cadenas") end
  end
  T.eq(f:GetWidth(), width, "la barre ne s'allonge plus")
  T.eq(f:GetHeight(), height)
  T.eq(f:GetLeft(), left)
  Hover(f, false)
  T.ok(not tray:IsShown(), "cachés quand la souris s'en va")
  Hover(f, true)
  env.WoW.Click(h.list)
  T.eq(ns.db.showItems, false)
  T.ok(tray:IsShown(), "toujours là après un clic")
end

tests["barre: les familles d'un type s'insèrent juste après lui"] = function()
  local env, ns = Load("enUS", { layout = "HORIZONTAL", itemView = "CHANGES" })
  env.WoW.SetPlace("Un'Goro Crater", "")
  local h = ns.GetBanner()
  local beast, following = h.monsterIcons[1], h.monsterIcons[2]
  local before = X(following)
  T.ok(not h.familyIcons[1]:IsShown())
  env.WoW.Click(beast)
  T.eq(ns.MonsterFilter(), "BEAST")
  local dinosaur, silithid = h.familyIcons[1], h.familyIcons[2]
  T.eq(dinosaur.key, "DINOSAUR")
  T.eq(silithid.key, "SILITHID")
  T.ok(X(beast) < X(dinosaur) and X(dinosaur) < X(silithid) and X(silithid) < X(following))
  T.eq(Y(dinosaur), Y(beast), "sur la même ligne")
  T.eq(dinosaur:GetWidth(), beast:GetWidth(), "à la même taille")
  T.eq(X(following) - before, 2 * (24 + 4), "les types suivants se décalent")
  env.WoW.Click(beast)
  T.ok(not dinosaur:IsShown())
  T.eq(X(following), before)
end

tests["barre verticale: une colonne, le lieu dans l'infobulle des biomes"] = function()
  local env, ns = Load("enUS", { layout = "VERTICAL", itemView = "CHANGES", autoEquip = false })
  env.WoW.Give(270226)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local f, h, list = ns.GetFrame(), ns.GetBanner(), ns.GetItemsFrame()
  local biome, beast, item = h.icons[1], h.monsterIcons[1], Find(list, 270226)
  T.ok(item)
  T.ok(not h.title:IsShown() and not h.subzone:IsShown(), "pas de nom dans la barre")
  T.ok(Y(beast) < Y(biome) and Y(item) < Y(beast), "de haut en bas")
  local function Center(w) return X(w) + w:GetWidth() / 2 end
  for _, w in ipairs({ beast, item }) do T.ok(math.abs(Center(w) - Center(biome)) <= 1, "dans la même colonne") end
  local width, height = f:GetSize()
  T.ok(width < 2 * item:GetWidth(), "la largeur d'une icône")
  T.ok(height > width)
  biome._scripts.OnEnter(biome)
  T.eq(env.WoW.TooltipText(), "Elwynn Forest\nGoldshire\n" .. biome.label)
  Hover(f, true)
  T.ok(f.tray:IsShown(), "les boutons au survol, hors de la barre")
  T.eq(f:GetHeight(), height, "la barre ne s'allonge plus")
  T.eq(f:GetWidth(), width)
end

tests["barre: Tous, une catégorie par bloc, les objets portés en doré"] = function()
  local env, ns = Load("enUS", { layout = "HORIZONTAL", itemView = "ALL", autoEquip = false })
  env.WoW.Give(9999, 13)
  env.WoW.Give(19120)
  env.WoW.Give(270226)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local h, list = ns.GetBanner(), ns.GetItemsFrame()
  env.WoW.Click(Find(list, 19120))
  T.eq(env.WoW.equipped[13], 19120)
  local worn, other, old = Find(list, 19120), Find(list, 270226), Find(list, 9999)
  T.ok(worn and other and old, "porté, à porter et à remettre, tous dans la barre")
  T.ok(worn.border:IsShown(), "l'objet porté en doré")
  T.ok(not other.border:IsShown())
  T.eq(worn.reason:GetTexture(), ns.BIOMES.FOREST.icon, "le panneau du coin remplace le titre de la catégorie")
  T.ok(not ShownGlyph(list, ns.ARROW_ICON), "pas de flèche : tout est montré")
  local backArrow = ShownGlyph(list, ns.BACK_ICON)
  T.ok(backArrow and X(backArrow) > X(other) and X(old) > X(backArrow), "les objets à remettre à la fin")
  local rules = ShownRules(h)
  T.eq(#rules, 4, "lieu, biomes, monstres, Terrain, objets à remettre")
  T.ok(X(rules[3]) < X(worn) and X(rules[4]) > X(other))
  T.eq(Y(worn), Y(other), "sur la même ligne")
end

tests["barre: vignettes de forme, noms grisés en barre, retour à la fenêtre"] = function()
  local env, ns = Load("enUS", { layout = "HORIZONTAL", itemView = "CHANGES" })
  local f, h = ns.GetFrame(), ns.GetBanner()
  ns.ToggleOptions()
  local shape = ns.GetLayoutTab().shape
  T.eq(shape.label:GetText(), "Shape")
  T.eq(shape[1].label:GetText(), "Window")
  T.eq(shape[2].label:GetText(), "Horizontal bar")
  T.eq(shape[3].label:GetText(), "Double bar")
  T.eq(shape[4].label:GetText(), "Vertical bar")
  T.ok(shape[2].selected and not shape[1].selected, "la forme actuelle a le liseré")
  local names = Check(ns, "showNames")
  T.ok(not names:IsEnabled(), "pas de noms en barre")
  names._scripts.OnEnter(names)
  T.contains(env.WoW.TooltipText(), "Window only")
  env.WoW.Click(names)
  T.eq(ns.db.showNames, false, "une case grisée ne change pas")
  env.WoW.Click(shape[1])
  T.eq(ns.db.layout, "WINDOW")
  T.ok(shape[1].selected)
  T.ok(names:IsEnabled(), "en fenêtre : les noms se choisissent")
  T.eq(h.gear:GetParent(), f.tray, "les boutons restent hors de la fenêtre")
  T.ok(f.grip:IsShown(), "la poignée revient")
  T.eq(X(h.title), 8, "le nom reprend sa place en haut")
  T.ok(not h.title._points.LEFT)
  T.eq(#ShownRules(h), 0)
  T.eq(f:GetWidth(), 220)
  env.WoW.Click(shape[4])
  T.eq(ns.db.layout, "VERTICAL")
  T.ok(not names:IsEnabled())
end

local function FromBottom(f, w) return f:GetHeight() + Y(w) - w:GetHeight() end

tests["barre double: lieu, biomes et types sur une ligne, objets sur l'autre"] = function()
  local env, ns = Load("enUS", { layout = "DOUBLE", itemView = "CHANGES", autoEquip = false })
  local f, h, list = ns.GetFrame(), ns.GetBanner(), ns.GetItemsFrame()
  local oneLine = f:GetHeight()
  T.eq(ns.db.bannerPos[1], "TOPLEFT")
  env.WoW.Give(270226)
  env.WoW.Give(19120)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local biome, beast, item = h.icons[1], h.monsterIcons[1], Find(list, 270226)
  local arrow = ShownGlyph(list, ns.ARROW_ICON)
  T.eq(Y(beast), Y(biome), "lieu, biomes et types sur la première ligne")
  T.ok(Y(item) < Y(biome) - biome:GetHeight(), "les objets sur la ligne du dessous")
  T.eq(X(arrow), X(h.title), "la ligne des objets commence au bord, sans séparateur devant")
  T.ok(f:GetHeight() > oneLine, "la barre gagne une ligne")
  T.eq(f:GetTop(), 1068, "le haut fixe ne bouge pas")
  T.eq(#ShownRules(h), 2, "séparateurs : lieu | biomes | types, rien entre les deux lignes")
  local itemsEnd = X(Find(list, 19120)) + item:GetWidth()
  T.ok(f:GetWidth() >= itemsEnd + 6, "la largeur suit la ligne la plus longue")
  local width, height = f:GetSize()
  Hover(f, true)
  T.ok(f.tray:IsShown(), "les boutons au survol, hors de la barre")
  T.eq(f:GetWidth(), width, "la barre garde sa taille")
  T.eq(f:GetHeight(), height)
  Hover(f, false)
  ns.db.showItems = false
  ns.RefreshUI()
  T.eq(f:GetHeight(), oneLine, "sans objets : une seule ligne")
end

tests["barre double: posée en bas, les objets au-dessus de la ligne du lieu"] = function()
  local env, ns = Load("enUS", { layout = "DOUBLE", itemView = "CHANGES", autoEquip = false,
    bannerPos = { "BOTTOMLEFT", "BOTTOMLEFT", 100, 20 } })
  local f, h, list = ns.GetFrame(), ns.GetBanner(), ns.GetItemsFrame()
  T.eq(ns.db.bannerPos[1], "BOTTOMLEFT")
  local biome = h.icons[1]
  local before = FromBottom(f, biome)
  env.WoW.Give(270226)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local item = Find(list, 270226)
  T.eq(f:GetBottom(), 20, "le bas fixe ne bouge pas")
  T.eq(FromBottom(f, biome), before, "la ligne du lieu reste contre le bord fixe")
  T.ok(Y(item) > Y(biome), "les objets au-dessus")
end

tests["barre double: lue de droite à gauche quand le bord droit est fixe"] = function()
  local env, ns = Load("enUS", { layout = "DOUBLE", itemView = "CHANGES", growX = "LEFT", autoEquip = false })
  env.WoW.Give(270226)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local item = Find(ns.GetItemsFrame(), 270226)
  T.ok(ns.ReadingReversed())
  T.ok(item._points.TOPRIGHT and ns.GetBanner().icons[1]._points.TOPRIGHT, "les deux lignes partent de la droite")
  local _, kept = T.load("enUS", { layout = "DOUBLE" })
  T.eq(kept.db.layout, "DOUBLE", "réglage gardé au chargement")
end

tests["barre: même marge aux deux bouts, survolée ou non"] = function()
  for _, case in ipairs({
    { "HORIZONTAL", "LEFT", "TOPLEFT", 2 },
    { "HORIZONTAL", "RIGHT", "TOPRIGHT", 2 },
    { "VERTICAL", "TOP", "TOPLEFT", 3 },
    { "VERTICAL", "BOTTOM", "BOTTOMLEFT", 3 },
  }) do
    local layout, side, point, axis = case[1], case[2], case[3], case[4]
    local x = side == "RIGHT" and 1900 or 100
    local y = side == "BOTTOM" and 20 or 1068
    local env, ns = Load("enUS", { layout = layout, itemView = "CHANGES", autoEquip = false,
      bannerPos = { point, "BOTTOMLEFT", x, y } })
    env.WoW.Give(19120)
    env.WoW.Fire("BAG_UPDATE_DELAYED")
    local f, list = ns.GetFrame(), ns.GetItemsFrame()
    local length = layout == "VERTICAL" and f:GetHeight() or f:GetWidth()
    Hover(f, true)
    T.eq(layout == "VERTICAL" and f:GetHeight() or f:GetWidth(), length, layout .. " " .. side .. " : même longueur au survol")
    local h = ns.GetBanner()
    local first, last = layout == "VERTICAL" and h.icons[1] or h.title, Find(list, 19120)
    local lead = math.abs(first._points[next(first._points)][axis])
    local tail = length - math.abs(last._points[next(last._points)][axis]) - last:GetWidth()
    T.eq(lead, layout == "VERTICAL" and 6 or 10, layout .. " " .. side .. " : la marge du début")
    T.eq(tail, lead, layout .. " " .. side .. " : la même à la fin")
  end
end

tests["barre centrée: largeur paire, bords sur des pixels entiers"] = function()
  local env, ns = Load("enUS", { layout = "HORIZONTAL", itemView = "CHANGES", growX = "CENTER", autoEquip = false })
  local f = ns.GetFrame()
  for _, id in ipairs({ 270226, 19120, 279891 }) do
    env.WoW.Give(id)
    env.WoW.Fire("BAG_UPDATE_DELAYED")
    T.eq(f:GetWidth() % 2, 0, "largeur paire")
    T.eq(f:GetLeft() % 1, 0, "bord gauche sur un pixel entier")
  end
end

tests["barre verticale: sans le nom du lieu, l'infobulle n'a que le biome"] = function()
  local env, ns = Load("enUS", { layout = "VERTICAL", showPlace = false })
  local biome = ns.GetBanner().icons[1]
  biome._scripts.OnEnter(biome)
  T.eq(env.WoW.TooltipText(), biome.label)
end
return tests
