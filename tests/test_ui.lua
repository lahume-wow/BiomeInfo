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

local function Choose(env, ns, key, row)
  if not ns.GetOptionsFrame() or not ns.GetOptionsFrame():IsShown() then ns.ToggleOptions() end
  local dropdown = ns.GetOptionsFrame().dropdowns[key]
  env.WoW.Click(dropdown.button)
  env.WoW.Click(dropdown.rows[row])
end

local function ToggleNames(env, ns)
  if not ns.GetOptionsFrame() or not ns.GetOptionsFrame():IsShown() then ns.ToggleOptions() end
  env.WoW.Click(Check(ns, "showNames"))
end

tests["réglages par défaut"] = function()
  local _, ns = T.load()
  local db = ns.db
  T.eq(db.showBiome, true)
  T.eq(db.showPlace, true)
  T.eq(db.layout, "WINDOW")
  T.eq(db.itemView, "ALL")
  T.eq(db.showNames, false)
  T.eq(db.showItems, true)
  T.eq(db.showDefaultItems, true)
  T.eq(db.locked, false)
  T.eq(db.minimapButton, true)
  T.eq(db.itemTooltip, false)
  T.eq(db.clickMode, "MENU")
  T.eq(db.iconSize, 30)
  T.eq(db.font, "DEFAULT")
  T.eq(db.fontSize, 16)
  T.eq(db.scale, 100)
  T.eq(db.bgTransparency, 5)
  T.eq(db.autoEquip, true)
  T.eq(db.gridShowMissing, true)
end

tests["bandeau: zone, sous-zone et icônes des biomes"] = function()
  local env, ns = Load()
  env.WoW.SetPlace("Duskwood", "Darkshire")
  local b = ns.GetBanner()
  T.eq(b.title:GetText(), "Duskwood")
  T.eq(b.subzone:GetText(), "Darkshire")
  T.eq(b.icons[1].tex:GetTexture(), ns.BIOMES.FOREST.icon)
  T.eq(b.icons[2].tex:GetTexture(), ns.BIOMES.HAUNTED.icon)
  T.ok(not b.icons[3]:IsShown())
  T.eq(b.icons[2]._point[3], b.icons[1]._point[3], "les icônes sont sur une ligne")
  T.ok(b.icons[2]._point[2] > b.icons[1]._point[2])
  b.icons[2]:GetScript("OnEnter")(b.icons[2])
  T.eq(env.WoW.TooltipText(), "Haunted", "le nom du biome au survol")
  T.eq(env.GameTooltip._anchor, "ANCHOR_TOP")
  env.WoW.SetPlace("Stranglethorn Vale", "Booty Bay")
  T.eq(b.title:GetText(), "Stranglethorn Vale")
  T.eq(b.subzone:GetText(), "Booty Bay")
  env.WoW.SetPlace("The Deadmines", nil, "The Deadmines", 36)
  T.eq(b.title:GetText(), "The Deadmines")
  T.eq(b.subzone:GetText(), "")
end

tests["bandeau: une case pour le nom du lieu, zone et sous-zone ensemble"] = function()
  local env, ns = Load()
  env.WoW.SetPlace("Stranglethorn Vale", "Booty Bay")
  local b = ns.GetBanner()
  local full = b:GetHeight()
  ns.ToggleOptions()
  local place = Check(ns, "showPlace")
  T.eq(place.label:GetText(), "Place")
  T.ok(place.selected and place.check:IsShown(), "vignette cochée")
  place._scripts.OnEnter(place)
  T.contains(env.WoW.TooltipText(), "Place name")
  T.contains(env.WoW.TooltipText(), "In the vertical bar, it shows when you hover a biome sign.")
  env.WoW.Click(place)
  T.eq(ns.db.showPlace, false)
  T.ok(not place.selected and not place.check:IsShown(), "vignette décochée")
  T.ok(not b.title:IsShown() and not b.subzone:IsShown(), "zone et sous-zone masquées ensemble")
  T.ok(b:GetHeight() < full, "le bandeau rétrécit")
  T.ok(b.icons[1]:IsShown(), "les icônes de biome restent")
  T.eq(b.icons[1]._point[3], -7, "les icônes remontent en haut")
  env.WoW.Click(place)
  T.ok(b.title:IsShown() and b.subzone:IsShown())
  T.eq(b:GetHeight(), full)
end

tests["bandeau: lieu inconnu"] = function()
  local env, ns = Load()
  env.WoW.SetPlace("Nowhere", "")
  local b = ns.GetBanner()
  T.eq(b.title:GetText(), "Nowhere")
  T.eq(b.subzone:GetText(), "")
  T.ok(not b.subzone:IsShown(), "pas de sous-zone : ligne masquée")
  T.eq(b.icons[1].tex:GetTexture(), ns.UNKNOWN_ICON)
  T.eq(b.icons[1].label, "Unknown biome")
  T.ok(not b.icons[2]:IsShown())
end

tests["bandeau: client français"] = function()
  local env, ns = Load("frFR")
  env.WoW.SetPlace("Berceau-de-l'Hiver", "Long-guet")
  local b = ns.GetBanner()
  T.eq(b.title:GetText(), "Berceau-de-l'Hiver")
  T.eq(b.subzone:GetText(), "Long-guet")
  T.eq(b.icons[1].label, "Forêt et prairie")
  T.eq(b.icons[4].label, "Place forte ou ville")
end

local function Near(color, r, g, b)
  return math.abs(color[1] - r) < 0.01 and math.abs(color[2] - g) < 0.01 and math.abs(color[3] - b) < 0.01
end

tests["fenêtre: couleurs du fond et de la bordure réglables"] = function()
  local env, ns = Load()
  T.eq(ns.db.bgColor, "000000", "fond noir par défaut")
  T.eq(ns.db.borderColor, "BF9E59", "bordure dorée par défaut")
  local f = ns.GetFrame()
  T.ok(Near(f._backdropColor, 0, 0, 0))
  T.eq(f._backdropColor[4], 0.95, "la transparence reste réglée à part")
  T.ok(Near(f._borderColor, 0.75, 0.62, 0.35))

  ns.ToggleOptions()
  local bg, border = ns.ColorSwatch("bgColor"), ns.ColorSwatch("borderColor")
  T.eq(bg.label:GetText(), "Background color")
  T.eq(border.label:GetText(), "Border color")
  T.ok(Near(bg.color._color, 0, 0, 0), "l'aperçu montre la couleur")
  bg._scripts.OnEnter(bg)
  T.eq(env.WoW.TooltipText(), "Background color\nClick to choose a color. Right-click: back to the default color.")

  local picker = env.ColorPickerFrame
  env.WoW.Click(bg)
  T.eq(picker.info.hasOpacity, false)
  T.ok(Near({ picker.info.r, picker.info.g, picker.info.b }, 0, 0, 0), "le sélecteur part de la couleur actuelle")
  picker.rgb = { 0.2, 0.4, 0.6 }
  picker.info.swatchFunc()
  T.eq(ns.db.bgColor, "336699")
  T.ok(Near(f._backdropColor, 0.2, 0.4, 0.6), "la fenêtre suit pendant le choix")
  T.eq(f._backdropColor[4], 0.95)
  T.ok(Near(bg.color._color, 0.2, 0.4, 0.6))
  picker.info.cancelFunc()
  T.eq(ns.db.bgColor, "000000", "annuler remet la couleur d'avant")
  T.ok(Near(f._backdropColor, 0, 0, 0))

  env.WoW.Click(border)
  picker.rgb = { 1, 0, 0 }
  picker.info.swatchFunc()
  T.eq(ns.db.borderColor, "FF0000")
  T.ok(Near(f._borderColor, 1, 0, 0))
  env.WoW.Click(border, "RightButton")
  T.eq(ns.db.borderColor, "BF9E59", "clic droit : couleur par défaut")
  T.ok(Near(f._borderColor, 0.75, 0.62, 0.35))
end

tests["fenêtre: couleur enregistrée illisible, couleur par défaut"] = function()
  local _, ns = Load("enUS", { bgColor = "rouge", borderColor = 12 })
  local f = ns.GetFrame()
  T.ok(Near(f._backdropColor, 0, 0, 0))
  T.ok(Near(f._borderColor, 0.75, 0.62, 0.35))
end

tests["fenêtre: position par défaut en haut à droite, le haut et le bord droit restent en place"] = function()
  local env, ns = T.load("enUS", { iconSize = 24, fontSize = 12 })
  local f = ns.GetFrame()
  T.eq(ns.db.bannerPos[1], "TOPRIGHT", "en haut à droite de l'écran : point fixe en haut à droite")
  T.eq(ns.db.bannerPos[2], "BOTTOMLEFT")
  local top, right = f:GetTop(), f:GetLeft() + f:GetWidth()
  T.eq(top, 1080 - 12)
  T.eq(right, 1920 - 230, "la fenêtre n'a pas bougé")
  env.WoW.Give(19120)
  env.WoW.Give(287043)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  T.eq(f:GetTop(), top, "la liste s'allonge vers le bas")
  env.WoW.Click(ns.GetBanner().list)
  T.eq(f:GetTop(), top, "repliée : le haut ne bouge pas")
  T.eq(f:GetLeft() + f:GetWidth(), right)
  T.eq(f.grip._points.BOTTOMLEFT[2], 3, "poignée dans le coin libre, en bas à gauche")
  T.eq(f.grip.side, "LEFT", "elle tire le bord gauche")
  T.eq(f.lock._points.BOTTOMLEFT[2], 19, "le cadenas à côté d'elle")
end

tests["fenêtre: posée en bas à gauche, elle grandit vers le haut"] = function()
  local env, ns = Load("enUS", { bannerPos = { "BOTTOMLEFT", "BOTTOMLEFT", 100, 100 } })
  local f = ns.GetFrame()
  T.eq(ns.db.bannerPos[1], "BOTTOMLEFT")
  T.eq(f:GetLeft(), 100)
  T.eq(f:GetBottom(), 100)
  local top = f:GetTop()
  env.WoW.Give(19120)
  env.WoW.Give(287043)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  T.eq(f:GetBottom(), 100, "le bas reste en place")
  T.ok(f:GetTop() > top, "le haut monte")
  local b = ns.GetBanner()
  T.ok(b._points.TOPLEFT and not b._points.BOTTOMLEFT, "l'en-tête reste en haut de la fenêtre")
end

tests["fenêtre: largeur fixe quel que soit le lieu"] = function()
  local env, ns = Load()
  local f = ns.GetFrame()
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  local w1 = f:GetWidth()
  env.WoW.SetPlace("Stranglethorn Vale", "The Salty Sailor Tavern of Booty Bay and Beyond")
  T.eq(f:GetWidth(), w1)
  T.eq(w1, 220, "largeur par défaut")
end

tests["bandeau: pas d'infobulle"] = function()
  local _, ns = Load()
  T.eq(ns.GetBanner():GetScript("OnEnter"), nil)
end

tests["bandeau: le chevron replie la liste, rouage sur les options"] = function()
  local env, ns = Load()
  local items, banner = ns.GetItemsFrame(), ns.GetBanner()
  local list = banner.list
  T.ok(items:IsShown())
  T.eq(banner:GetScript("OnClick"), nil, "un clic sur le haut de la fenêtre ne replie plus rien")
  T.eq(banner.icons[1]:GetScript("OnClick"), nil, "ni sur un panneau de terrain")
  T.eq(list.tex:GetTexture(), ns.COLLAPSE_ICON)
  T.eq(list._points.TOPRIGHT[2], banner.auto, "à gauche du bouton d'équipement automatique")
  list._scripts.OnEnter(list)
  T.eq(env.WoW.TooltipText(), "Items\nClick to hide the items.")
  env.WoW.Click(list)
  T.ok(not items:IsShown())
  T.eq(ns.db.showItems, false)
  T.eq(list.tex:GetTexture(), ns.EXPAND_ICON)
  T.eq(env.WoW.TooltipText(), "Items\nClick to show the items.")
  env.WoW.Click(list)
  T.ok(items:IsShown())
  env.WoW.Click(banner.gear)
  T.ok(ns.GetOptionsFrame():IsShown())
end

tests["bandeau: bouton d'équipement automatique à côté du rouage"] = function()
  local env, ns = Load("enUS", { autoEquip = false, sets = { FOREST = { 19120 } } })
  env.WoW.Give(19120)
  local b = ns.GetBanner()
  T.eq(b.gear:GetWidth(), 20)
  T.eq(b.auto:GetWidth(), 20)
  T.eq(b.auto._point[2], b.gear, "à gauche du rouage")
  T.eq(b.auto.tex:GetTexture(), ns.AUTO_EQUIP_ICON)
  T.eq(ns.db.autoEquip, false)
  T.ok(b.auto:GetAlpha() < 1, "en pause : estompé")
  b.auto:GetScript("OnEnter")(b.auto)
  local tip = "Pauses or resumes all automatic equipment: Terrains, Enemies, Zone, Water, Mount."
  T.eq(env.WoW.TooltipText(), "Automatic equipment\nPaused\n" .. tip)
  T.eq(env.GameTooltip._anchor, "ANCHOR_TOP")
  ns.ToggleOptions()
  T.ok(ns.GetOptionsFrame().paused:IsShown(), "les options signalent la pause")
  env.WoW.Click(b.auto)
  T.eq(ns.db.autoEquip, true)
  T.ok(not ns.GetOptionsFrame().paused:IsShown(), "les options suivent le bouton")
  T.eq(b.auto:GetAlpha(), 1)
  T.eq(env.WoW.equipped[13], 19120, "l'activation équipe la liste du biome")
  T.eq(env.WoW.TooltipText(), "Automatic equipment\nOn\n" .. tip)
  env.WoW.Click(b.auto)
  T.eq(ns.db.autoEquip, false)
  T.ok(b.auto:GetAlpha() < 1)
end

tests["bandeau: les trois boutons du haut dans le même gris"] = function()
  local env, ns = Load()
  local b = ns.GetBanner()
  for _, button in ipairs({ b.list, b.auto, b.gear }) do
    T.ok(button.tex:IsDesaturated())
    T.eq(button.tex._vertex[1], 0.6, "gris moyen")
    button._scripts.OnEnter(button)
    T.eq(button.tex._vertex[1], 0.9, "plus clair au survol")
    button._scripts.OnLeave(button)
    T.eq(button.tex._vertex[1], 0.6)
  end
  T.eq(ns.GetFrame().lock.tex._vertex[1], 0.6, "le cadenas aussi")
end

tests["bandeau: noms des biomes, une ligne par biome"] = function()
  local env, ns = Load()
  env.WoW.SetPlace("Duskwood", "Darkshire")
  local b = ns.GetBanner()
  local height = b:GetHeight()
  T.ok(not b.icons[1].text:IsShown(), "par défaut : icônes seules")
  ToggleNames(env, ns)
  T.eq(ns.db.showNames, true)
  T.ok(b.icons[1].text:IsShown() and b.icons[2].text:IsShown())
  T.eq(b.icons[1].text:GetText(), "Forest and Grassland")
  T.eq(b.icons[2].text:GetText(), "Haunted")
  T.eq(b.icons[1]._point[4], b.icons[2]._point[4], "icônes alignées à gauche")
  T.ok(b.icons[2]._point[5] < b.icons[1]._point[5], "une ligne par biome")
  T.ok(b:GetHeight() > height, "le bandeau grandit")
  env.GameTooltip._lines = { "avant" }
  b.icons[2]:GetScript("OnEnter")(b.icons[2])
  T.eq(env.GameTooltip._lines[1], "avant", "pas d'infobulle avec les noms")
  T.contains(env.WoW.Texts(ns.GetFrame()), "Haunted")
  ToggleNames(env, ns)
  T.ok(not b.icons[1].text:IsShown())
  T.eq(b.icons[2]._point[3], b.icons[1]._point[3], "de nouveau sur une ligne")
  T.eq(b:GetHeight(), height)
end

tests["minicarte: bouton qui ouvre les options"] = function()
  local env, ns = Load()
  local button = ns.GetMinimapButton()
  T.ok(button and button:IsShown())
  T.eq(button:GetParent(), env.Minimap)
  T.eq(button:GetName(), "BiomeInfoMinimapButton", "nom reconnu par les collecteurs de boutons")
  T.eq(env.BiomeInfoMinimapButton, button)
  T.eq(button.icon:GetTexture(), ns.LOGO_ICON)
  env.WoW.Click(button)
  T.ok(ns.GetOptionsFrame():IsShown())
  button:GetScript("OnEnter")(button)
  T.eq(env.WoW.TooltipText(), "Biome Ahead")
  env.WoW.cursor = { 1900, 900 }
  button:GetScript("OnDragStart")(button)
  button:GetScript("OnUpdate")(button)
  button:GetScript("OnDragStop")(button)
  T.eq(ns.db.minimapAngle, 0, "glissé à droite de la minicarte")
  T.eq(button._point[4], 80)
  T.eq(button:GetScript("OnUpdate"), nil)
  env.WoW.Click(Check(ns, "minimapButton"))
  T.eq(ns.db.minimapButton, false)
  T.ok(not button:IsShown(), "masqué par l'option")
end

tests["minicarte: pas de bouton si l'option est décochée"] = function()
  local _, ns = Load("enUS", { minimapButton = false })
  T.eq(ns.GetMinimapButton(), nil)
  ns.db.minimapButton = true
  ns.RefreshMinimap()
  T.ok(ns.GetMinimapButton():IsShown())
end

tests["bandeau: Maj + clic ne fait rien de plus qu'un clic"] = function()
  local env, ns = Load("enUS", { sets = { FOREST = { 19120 } } })
  env.WoW.Give(19120)
  env.WoW.shift = true
  env.WoW.Click(ns.GetBanner().list)
  T.eq(#env.WoW.equipCalls, 0)
  T.eq(ns.db.showItems, false)
end

tests["options: plus de lignes d'aide sur Maj ni sur le coin"] = function()
  local env, ns = Load()
  ns.ToggleOptions()
  local text = env.WoW.Texts(ns.GetOptionsFrame())
  T.ok(not text:find("Shift", 1, true))
  T.ok(not text:find("corner", 1, true))
end

tests["options: messages du chat, « Équipé » masquable"] = function()
  local env, ns = Load("enUS", { sets = { FOREST = { 19120 } } })
  T.eq(ns.db.chatMessages, true, "affichés par défaut")
  ns.ToggleOptions()
  local cb = Check(ns, "chatMessages")
  T.ok(cb, "case dans Général")
  T.eq(cb.label:GetText(), "Show messages in the chat")
  T.ok(cb._point[3] < Check(ns, "minimapButton")._point[3], "sous le bouton de la minicarte")
  env.WoW.Click(cb)
  T.eq(ns.db.chatMessages, false)

  env.WoW.Give(19120)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  env.WoW.ClearChat()
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(env.WoW.equipped[13], 19120, "l'équipement se fait quand même")
  T.ok(not env.WoW.Chat():find("Equipped", 1, true), "sans message")
  env.WoW.Slash("/biome where")
  T.contains(env.WoW.Chat(), "Zone: Elwynn Forest", "les réponses aux commandes restent")

  local _, kept = Load("enUS", { chatMessages = false })
  T.eq(kept.db.chatMessages, false, "le réglage est gardé au rechargement")
end

tests["fenêtre: police, taille, échelle et transparence"] = function()
  local env, ns = Load()
  ns.ToggleOptions()
  local f, b = ns.GetOptionsFrame(), ns.GetBanner()
  T.eq(b.title:GetFont(), "Fonts\\FRIZQT__.TTF", "police du jeu par défaut")
  T.eq(select(2, b.title:GetFont()), 12)
  T.eq(select(2, b.subzone:GetFont()), 10)
  local font = f.dropdowns.font
  T.eq(font.button:GetText(), "Game font")
  T.ok(not font.menu:IsShown())
  env.WoW.Click(font.button)
  T.ok(font.menu:IsShown(), "la liste s'ouvre")
  local arial
  for _, row in ipairs(font.rows) do
    if row:IsShown() and row.text:GetText() == "Arial Narrow" then arial = row end
  end
  T.ok(arial, "Arial Narrow dans la liste")
  T.eq(arial.text:GetFont(), "Fonts\\ARIALN.TTF", "chaque nom dans sa police")
  env.WoW.Click(arial)
  T.ok(not font.menu:IsShown(), "la liste se ferme")
  T.eq(ns.db.font, "Fonts\\ARIALN.TTF")
  T.eq(font.button:GetText(), "Arial Narrow")
  T.eq(b.title:GetFont(), "Fonts\\ARIALN.TTF")
  f.sliders.fontSize:SetValue(16)
  T.eq(select(2, b.title:GetFont()), 16)
  T.eq(select(2, b.subzone:GetFont()), 14)
  local frame = ns.GetFrame()
  local top = frame:GetTop()
  f.sliders.scale:SetValue(150)
  T.eq(frame:GetScale(), 1.5)
  T.eq(f.sliders.scale.valueText:GetText(), "150%")
  T.eq(frame:GetTop() * 1.5, top, "le haut reste au même endroit à l'écran")
  f.sliders.bgTransparency:SetValue(40)
  T.eq(frame._backdropColor[4], 0.6)
end

local function FontNames(ns)
  local names = {}
  for _, choice in ipairs(ns.FontChoices()) do names[choice.text] = choice.value end
  return names
end

tests["polices: toutes celles que le jeu charge, et celles de LibSharedMedia"] = function()
  local env, ns = Load()
  local names = FontNames(ns)
  T.ok(names["Game font"] and names["Friz Quadrata"] and names["Morpheus"] and names["2002"])
  env.WoW.missingFonts = { ["Fonts\\NIM_____.ttf"] = true }
  T.eq(FontNames(ns)["Nimrod MT"], nil, "une police absente du client n'est pas proposée")
  env.LibStub = function(name)
    if name ~= "LibSharedMedia-3.0" then return nil end
    return {
      List = function() return { "Expressway", "Friz Quadrata TT" } end,
      Fetch = function(_, _, key)
        return ({ Expressway = "Interface\\AddOns\\SharedMedia\\Expressway.ttf",
                  ["Friz Quadrata TT"] = "Fonts\\FRIZQT__.TTF" })[key]
      end,
    }
  end
  names = FontNames(ns)
  T.eq(names["Expressway"], "Interface\\AddOns\\SharedMedia\\Expressway.ttf")
  T.eq(names["Friz Quadrata TT"], nil, "pas de doublon avec une police du jeu")
end

tests["polices: anciennes valeurs converties"] = function()
  local _, ns = Load("enUS", { font = "MORPHEUS" })
  T.eq(ns.db.font, "Fonts\\MORPHEUS.TTF")
  T.eq(ns.FontFile(), "Fonts\\MORPHEUS.TTF")
end

tests["liste: Tous, avec ou sans les noms"] = function()
  local env, ns = Load("enUS", { showNames = true })
  for _, id in ipairs({ 19120, 287043, 270226 }) do env.WoW.Give(id) end
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local list, frame, banner = ns.GetItemsFrame(), ns.GetFrame(), ns.GetBanner()
  local _, named = frame:GetSize()
  local function At(row) return row._points.TOPLEFT end
  T.ok(list.rows[1].text:IsShown())
  T.ok(banner.icons[1].text:IsShown(), "avec les noms : en haut aussi")
  T.ok(At(list.rows[2])[3] < At(list.rows[1])[3], "un objet par ligne")
  T.ok(list.sections.TERRAIN.label:IsShown())

  ToggleNames(env, ns)
  T.eq(ns.db.showNames, false)
  T.ok(not list.rows[1].text:IsShown(), "sans les noms")
  T.ok(not banner.icons[1].text:IsShown(), "ni en haut")
  T.ok(list.sections.TERRAIN.label:IsShown(), "les titres restent")
  T.eq(At(list.rows[3])[3], At(list.rows[1])[3], "les icônes se suivent sur une ligne")
  local _, icons = frame:GetSize()
  T.ok(icons < named, "la liste prend moins de place")
  env.WoW.Click(list.rows[1])
  T.eq(env.WoW.equipped[13], 270226, "un clic sur l'icône équipe l'objet")
end

tests["liste: la liste Objets, Aucun replie et le chevron revient au choix précédent"] = function()
  local env, ns = Load()
  env.WoW.Give(19120)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local list, chevron = ns.GetItemsFrame(), ns.GetBanner().list
  ns.ToggleOptions()
  local items = ns.GetLayoutTab().items
  local function Selected()
    for _, b in ipairs(items) do
      if b.selected then return b.value end
    end
  end
  T.eq(items.label:GetText(), "Items")
  T.eq(Selected(), "ALL")
  items[1]._scripts.OnEnter(items[1])
  T.contains(env.WoW.TooltipText(), "To change: only the better items here and the ones to put back.")
  T.eq(items[1].label:GetText(), "None")
  T.eq(items[2].label:GetText(), "To change")
  T.eq(items[3].label:GetText(), "All")
  T.ok(not items[4]:IsShown(), "trois vignettes")
  env.WoW.Click(items[2])
  T.eq(ns.db.itemView, "CHANGES")
  T.ok(not list.sections.TERRAIN.label:IsShown(), "À changer : pas de titres")
  env.WoW.Click(items[1])
  T.eq(ns.db.showItems, false)
  T.eq(ns.db.itemView, "CHANGES", "le choix précédent est gardé")
  T.ok(not list:IsShown(), "Aucun : la liste est repliée")
  T.eq(chevron.tex:GetTexture(), ns.EXPAND_ICON)
  for _, key in ipairs({ "showMonsterItems", "showFamilyItems", "showDefaultItems" }) do
    T.ok(not Check(ns, key):IsEnabled(), key .. " grisé sans objets")
  end
  env.WoW.Click(chevron)
  T.eq(ns.db.showItems, true)
  T.eq(Selected(), "CHANGES", "le chevron revient à À changer")
  T.ok(Check(ns, "showMonsterItems"):IsEnabled())
  env.WoW.Click(chevron)
  T.eq(Selected(), "NONE", "et la liste suit le chevron")
end

tests["liste: même marge à gauche avec ou sans les noms"] = function()
  local env, ns = Load("enUS", { showNames = true })
  env.WoW.Give(19120)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local row = ns.GetItemsFrame().rows[1]
  local function Left() return row._points.TOPLEFT[2] + row.border._points.LEFT[2] end
  local withNames = Left()
  T.ok(row.text:IsShown())
  ns.db.showNames = false
  ns.RefreshUI()
  T.eq(Left(), withNames, "l'icône ne bouge pas")
  T.eq(withNames, 8)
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

tests["liste à changer: les meilleurs après la flèche, ceux à remettre après le retour"] = function()
  local env, ns = Load("enUS", { itemView = "CHANGES", frameWidth = 120, autoEquip = false })
  env.WoW.Give(9999, 13)
  env.WoW.Give(9996, 14)
  env.WoW.Give(19120)
  env.WoW.Give(270226)
  env.WoW.Give(279891)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local list = ns.GetItemsFrame()
  local function At(row) return row._points.TOPLEFT end
  T.ok(not Find(list, 9999) and not Find(list, 9996), "rien de ce qui est porté")
  T.ok(not list.sections.TERRAIN.label:IsShown(), "pas de titres")
  local first, second, cloak = Find(list, 270226), Find(list, 19120), Find(list, 279891)
  T.ok(first and second and cloak)
  local arrow = ShownGlyph(list, ns.ARROW_ICON)
  T.ok(arrow, "la flèche ouvre les meilleurs objets")
  arrow._scripts.OnEnter(arrow)
  T.eq(env.WoW.TooltipText(), "Better here. Click one to put it on.")
  T.eq(arrow._points.LEFT[4], 8, "au début de la ligne")
  T.ok(At(first)[2] > arrow._points.LEFT[4])
  T.eq(At(second)[3], At(first)[3], "les bijoux côte à côte")
  T.ok(At(second)[2] > At(first)[2])
  T.ok(At(cloak)[3] < At(first)[3], "la ligne trop longue continue en dessous")
  T.eq(At(cloak)[2], At(first)[2], "alignée après la flèche")
  T.eq(first.reason:GetTexture(), ns.BIOMES.FOREST.icon, "le panneau de la forêt : pourquoi l'objet sert ici")
  T.ok(first.reason:IsShown() and not first.border:IsShown())
  T.ok(not ShownGlyph(list, ns.BACK_ICON), "rien à remettre")

  env.WoW.Click(first)
  T.eq(env.WoW.equipped[13], 270226)
  T.ok(not Find(list, 270226), "équipé : il quitte la liste")
  local back, old = ShownGlyph(list, ns.BACK_ICON), Find(list, 9999)
  T.ok(back and old, "l'ancien bijou à remettre")
  back._scripts.OnEnter(back)
  T.contains(env.WoW.TooltipText(), "To put back")
  T.eq(back._points.LEFT[4], 8)
  T.ok(At(old)[3] < At(Find(list, 279891))[3], "sur sa propre ligne, après les meilleurs")
  T.ok(At(old)[2] > back._points.LEFT[4])

  ns.db.showNames = true
  ns.RefreshUI()
  local rune, ursoc = Find(list, 19120), Find(list, 279891)
  T.ok(rune.text:IsShown())
  T.contains(rune.text:GetText(), "Rune of the Guard Captain")
  T.ok(At(ursoc)[3] < At(rune)[3], "avec les noms : un objet par ligne")
  T.eq(At(ursoc)[2], At(rune)[2])
end

tests["liste à changer: tout est en place, la partie objets est vide"] = function()
  local env, ns = Load("enUS", { itemView = "CHANGES" })
  env.WoW.Give(19120, 13)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local f, h, list = ns.GetFrame(), ns.GetBanner(), ns.GetItemsFrame()
  T.ok(not Find(list, 19120))
  T.ok(not ShownGlyph(list, ns.ARROW_ICON) and not ShownGlyph(list, ns.BACK_ICON))
  T.eq(f:GetHeight(), math.ceil(h:GetHeight()), "la fenêtre se réduit au haut")
end

tests["réglages: les anciens affichages retrouvent leur forme et leurs objets"] = function()
  local cases = {
    SECTIONS = { "WINDOW", "ALL", false },
    DETAILED = { "WINDOW", "ALL", true },
    COMPACT = { "WINDOW", "CHANGES", false },
    HORIZONTAL = { "HORIZONTAL", "CHANGES", false },
    VERTICAL = { "VERTICAL", "CHANGES", false },
  }
  for old, new in pairs(cases) do
    local _, ns = T.load("enUS", { displayMode = old })
    T.eq(ns.db.layout, new[1], old)
    T.eq(ns.db.itemView, new[2], old)
    T.eq(ns.db.showNames, new[3], old)
    T.eq(ns.db.displayMode, nil)
  end
  local _, bogus = T.load("enUS", { displayMode = "BOGUS", layout = "SIDEWAYS", itemView = "SOME" })
  T.eq(bogus.db.layout, "WINDOW", "valeurs inconnues : réglages par défaut")
  T.eq(bogus.db.itemView, "ALL")
  local _, hidden = T.load("enUS", { showZone = false, showSubzone = false })
  T.eq(hidden.db.showPlace, false, "zone et sous-zone masquées : le lieu aussi")
  T.eq(hidden.db.showZone, nil)
  T.eq(hidden.db.showSubzone, nil)
  local _, half = T.load("enUS", { showZone = false, showSubzone = true })
  T.eq(half.db.showPlace, true)
  local _, names = T.load("enUS", { itemNames = true })
  T.eq(names.db.showNames, true, "les très anciennes cases des noms aussi")
  local _, kept = T.load("enUS", { layout = "VERTICAL", itemView = "CHANGES", displayMode = "SECTIONS" })
  T.eq(kept.db.layout, "VERTICAL", "un réglage déjà migré ne bouge plus")
end


tests["fenêtre: masquée par l'option"] = function()
  local env, ns = Load()
  ns.ToggleOptions()
  env.WoW.Click(Check(ns, "showBiome"))
  T.eq(ns.db.showBiome, false)
  T.ok(not ns.GetFrame():IsShown())
  local _, ns2 = Load("enUS", { showBiome = false })
  T.ok(not ns2.GetFrame():IsShown())
end

tests["fenêtre: une seule, la liste se replie sous le bandeau"] = function()
  local env, ns = Load()
  env.WoW.Give(19120)
  env.WoW.Give(287043)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local f = ns.GetFrame()
  T.eq(ns.GetBanner():GetParent(), f)
  T.eq(ns.GetItemsFrame():GetParent(), f)
  local banner = ns.GetBanner():GetHeight()
  local _, open = f:GetSize()
  T.ok(open > banner + 2 * 20, "bandeau + deux lignes")
  env.WoW.Click(ns.GetBanner().list)
  local _, closed = f:GetSize()
  T.eq(closed, banner, "repliée : le bandeau seul")
  T.ok(f:IsShown())
end

tests["fenêtre: seule la largeur se règle, la hauteur suit le contenu"] = function()
  local env, ns = Load()
  env.WoW.Give(19120)
  env.WoW.Give(287043)
  env.WoW.Give(270226)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local f, list = ns.GetFrame(), ns.GetItemsFrame()
  local grip = f.grip
  T.ok(grip:IsShown())
  local _, content = f:GetSize()
  grip:GetScript("OnMouseDown")(grip, "LeftButton")
  T.eq(f._sizing, "RIGHT", "la poignée tire le bord droit")
  f:SetSize(260, 40)
  grip:GetScript("OnMouseUp")(grip, "LeftButton")
  T.eq(ns.db.frameWidth, 260)
  T.eq(ns.db.frameHeight, nil, "aucune hauteur enregistrée")
  local w, h = f:GetSize()
  T.eq(w, 260)
  T.eq(h, content, "la hauteur reste celle du contenu")
  T.ok(list.rows[3]:IsShown(), "tous les objets restent visibles")
  T.eq(list:GetScript("OnMouseWheel"), nil, "plus de défilement")
  grip:GetScript("OnMouseUp")(grip, "RightButton")
  T.eq(ns.db.frameWidth, 220, "largeur par défaut")
  T.eq(f:GetWidth(), 220)
end

tests["fenêtre: ancienne hauteur enregistrée effacée"] = function()
  local _, ns = Load("enUS", { frameHeight = 300 })
  T.eq(ns.db.frameHeight, nil)
  T.ok(ns.GetFrame():GetHeight() < 300)
end

tests["fenêtre: verrouillée, pas de poignée"] = function()
  local env, ns = Load()
  ns.ToggleOptions()
  env.WoW.Click(Check(ns, "locked"))
  T.ok(not ns.GetFrame().grip:IsShown())
  T.eq(ns.GetFrame().lock.tex:GetTexture(), ns.LOCK_ICON, "le cadenas suit l'option")
end

tests["fenêtre: le cadenas verrouille et déverrouille"] = function()
  local env, ns = Load()
  local f = ns.GetFrame()
  local lock, grip = f.lock, f.grip
  T.ok(not lock:IsShown(), "caché tant que la souris n'est pas sur la fenêtre")
  f._mouseOver = true
  f._scripts.OnUpdate(f, 0.2)
  T.ok(lock:IsShown(), "visible au survol")
  T.ok(lock.tex:IsDesaturated(), "gris")
  f._mouseOver = false
  f._scripts.OnUpdate(f, 0.2)
  T.ok(not lock:IsShown(), "caché quand la souris s'en va")
  T.eq(lock.tex:GetTexture(), ns.UNLOCK_ICON, "ouvert au départ")
  T.eq(lock._points.BOTTOMRIGHT[2], -19, "à gauche de la poignée")
  lock._scripts.OnEnter(lock)
  T.eq(env.WoW.TooltipText(), "Lock the window\nClick to lock: the window can no longer be moved or resized.")
  ns.ToggleOptions()
  env.WoW.Click(lock)
  T.eq(ns.db.locked, true)
  T.eq(lock.tex:GetTexture(), ns.LOCK_ICON)
  T.ok(not grip:IsShown(), "plus de poignée")
  T.eq(lock._points.BOTTOMRIGHT[2], -3, "le cadenas prend le coin")
  T.ok(Check(ns, "locked"):GetChecked(), "la case des options suit")
  T.contains(env.WoW.TooltipText(), "Click to unlock")
  f._scripts.OnDragStart(f)
  T.eq(f._moving, nil, "verrouillée : la fenêtre ne bouge pas")
  env.WoW.Click(lock)
  T.eq(ns.db.locked, false)
  T.ok(grip:IsShown())
  T.eq(lock.tex:GetTexture(), ns.UNLOCK_ICON)
  f._scripts.OnDragStart(f)
  T.eq(f._moving, true, "déverrouillée : la fenêtre se déplace")
end

tests["fenêtre: déverrouillée, on la déplace en la tirant de n'importe où"] = function()
  local env, ns = Load("enUS", { itemView = "CHANGES", autoEquip = false })
  env.WoW.Give(270226)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local f, h, list = ns.GetFrame(), ns.GetBanner(), ns.GetItemsFrame()
  local row, arrow = Find(list, 270226), ShownGlyph(list, ns.ARROW_ICON)
  local parts = { h, h.icons[1], h.monsterIcons[1], row, arrow, h.gear, h.auto, h.list }
  for i, part in ipairs(parts) do
    T.ok(part._scripts.OnDragStart and part._scripts.OnDragStop, "partie " .. i .. " : on peut tirer la fenêtre")
    f._moving = nil
    part._scripts.OnDragStart(part)
    T.eq(f._moving, true, "partie " .. i .. " : la fenêtre suit")
    part._scripts.OnDragStop(part)
  end
  ns.db.locked = true
  f._moving = nil
  row._scripts.OnDragStart(row)
  T.eq(f._moving, nil, "verrouillée : rien ne bouge, même depuis un objet")
end

tests["fenêtre: le rouage ouvre les options"] = function()
  local env, ns = Load()
  local gear = ns.GetBanner().gear
  T.eq(gear.tex:GetTexture(), ns.GEAR_ICON, "le rouage de l'addon")
  gear._scripts.OnEnter(gear)
  T.eq(env.WoW.TooltipText(), ns.title .. "\nClick to open the options.")
  env.WoW.Click(gear)
  T.ok(ns.GetOptionsFrame():IsShown())
end

tests["fenêtre: taille des icônes réglable, biomes et objets"] = function()
  local env, ns = Load()
  env.WoW.Give(19120)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local row = ns.GetItemsFrame().rows[1]
  T.eq(row.icon:GetWidth(), 24, "taille par défaut")
  ns.ToggleOptions()
  T.eq(ns.GetOptionsFrame().sliders.iconSize.label:GetText(), "Icon size")
  ns.GetOptionsFrame().sliders.iconSize:SetValue(40)
  T.eq(ns.db.iconSize, 40)
  local b = ns.GetBanner()
  T.eq(b.icons[1]:GetWidth(), 40)
  T.ok(b:GetHeight() > 40 + 7, "la ligne du biome suit la taille de l'icône")
  T.eq(row.icon:GetWidth(), 40, "l'icône de l'objet suit aussi")
  T.eq(row:GetHeight(), 44, "la ligne de l'objet aussi")
  ns.db.showNames = false
  ns.RefreshUI()
  T.eq(row:GetWidth(), 44, "en mode icônes aussi")
  ns.GetOptionsFrame().sliders.iconSize:SetValue(17)
  T.eq(ns.db.iconSize, 18, "arrondi au pas de 2")
end

tests["fenêtre: ancienne position de la liste retirée"] = function()
  local _, ns = Load("enUS", { itemsPos = { "TOPRIGHT", "TOPRIGHT", -230, -58 } })
  T.eq(ns.db.itemsPos, nil)
end

tests["liste: objets actifs des sacs et équipés"] = function()
  local env, ns = Load("enUS", { showNames = true })
  env.WoW.Give(19120)
  env.WoW.Give(12930)
  env.WoW.Give(11302)
  env.WoW.Give(287043, 11)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local f = ns.GetItemsFrame()
  T.eq(f.rows[1].item.id, 287043)
  T.ok(f.rows[1].border:IsShown(), "objet équipé : liseré doré")
  T.eq(f.rows[2].item.id, 19120)
  T.ok(not f.rows[2].border:IsShown())
  T.ok(not f.rows[3] or not f.rows[3]:IsShown())
  local text = env.WoW.Texts(f)
  T.contains(text, "Predaceous Band")
  T.contains(text, "Rune of the Guard Captain")
  T.ok(not text:find("Briarwood Reed", 1, true))
end

tests["liste: infobulle des objets selon l'option"] = function()
  local env, ns = Load()
  env.WoW.Give(19120)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local row = ns.GetItemsFrame().rows[1]
  env.GameTooltip._lines = { "avant" }
  row:GetScript("OnEnter")(row)
  T.eq(#env.GameTooltip._lines, 0, "infobulle affichée")
  ns.ToggleOptions()
  env.WoW.Click(Check(ns, "itemTooltip"))
  T.eq(ns.db.itemTooltip, false)
  env.GameTooltip._lines = { "avant" }
  row:GetScript("OnEnter")(row)
  T.eq(env.GameTooltip._lines[1], "avant", "pas d'infobulle")
end

tests["liste: suit le changement de lieu"] = function()
  local env, ns = Load("enUS", { showNames = true })
  env.WoW.Give(19120)
  env.WoW.Give(11302)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.contains(env.WoW.Texts(ns.GetItemsFrame()), "Uther's Strength")
  T.ok(not env.WoW.Texts(ns.GetItemsFrame()):find("Rune of the Guard Captain", 1, true))
end

tests["liste: aucun objet actif, pas de section Biome"] = function()
  local env, ns = Load()
  local f = ns.GetItemsFrame()
  local frame, banner = ns.GetFrame(), ns.GetBanner()
  T.ok(not f.sections.TERRAIN.label:IsShown(), "pas de titre Biome")
  T.ok(not f.sections.TERRAIN.rule:IsShown())
  T.ok(not f.rows[1] or not f.rows[1]:IsShown(), "aucune ligne")
  T.eq(env.WoW.Texts(f), "")
  T.eq(frame:GetHeight(), banner:GetHeight(), "la fenêtre se réduit au bandeau")
  env.WoW.Give(19120)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  T.ok(f.sections.TERRAIN.label:IsShown(), "un objet actif : la section revient")
  T.ok(frame:GetHeight() > banner:GetHeight())
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.ok(not f.sections.TERRAIN.label:IsShown(), "plus actif ici : la section disparaît")
  T.ok(not f.rows[1]:IsShown())
  T.eq(frame:GetHeight(), banner:GetHeight())
end

local CHAR = "Testchar-Testrealm"

local function AddSets(env)
  env.WoW.equipmentSets = {
    { id = 4, name = "Daily", items = { [13] = 9999, [14] = 9996, [11] = 9998, [12] = 9995, [15] = 279891 } },
    { id = 7, name = "Tank", items = { [13] = 9996, [14] = 9999 } },
  }
end

tests["liste: section Par défaut avec l'ensemble de la spécialisation"] = function()
  local env, ns = Load("enUS", { characters = { [CHAR] = { specs = { { set = "Daily" } } } } })
  local f = ns.GetItemsFrame()
  T.ok(not f.defaultLabel:IsShown(), "sans ensemble : pas de section")
  AddSets(env)
  env.WoW.Give(9999, 13)
  env.WoW.Give(9996)
  env.WoW.Give(9998, 11)
  env.WoW.Give(9995)
  env.WoW.Give(19120)
  local height = ns.GetFrame():GetHeight()
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  T.ok(f.defaultLabel:IsShown())
  T.eq(f.defaultLabel:GetText(), "Default")
  T.ok(f.sections.TERRAIN.label:IsShown(), "titre des objets du biome")
  T.eq(f.sections.TERRAIN.label:GetText(), "Terrain")
  local function Shown()
    local ids = {}
    for _, row in ipairs(f.defaultRows) do
      if row:IsShown() then ids[#ids + 1] = row.item.id end
    end
    return table.concat(ids, " ")
  end
  T.eq(Shown(), "9999 9996", "pas de bague de biome ici : pas de bagues de l'ensemble")
  T.ok(f.defaultRows[1].border:IsShown(), "porté : liseré doré")
  T.ok(not f.defaultRows[2].border:IsShown())
  T.eq(f.rows[1].item.id, 19120, "les objets actifs d'abord")
  T.ok(ns.GetFrame():GetHeight() > height, "la fenêtre grandit")
  T.ok(f.defaultRows[1]._points.TOPLEFT[3] < f.rows[1]._points.TOPLEFT[3], "sous les objets actifs")
  T.ok(f.rows[1]._points.TOPLEFT[3] < f.sections.TERRAIN.label._points.TOPLEFT[3], "les objets du biome sous leur titre")
  T.ok(f.defaultLabel._points.TOPLEFT[3] < f.rows[1]._points.TOPLEFT[3])
  env.WoW.Give(287043)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  T.eq(Shown(), "9999 9996 9998 9995", "une bague de biome : les bagues de l'ensemble aussi")
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.eq(Shown(), "9998 9995", "seule la bague contre les bêtes est proposée ici : les bagues, pas les bijoux")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.ok(f.defaultLabel:IsShown())
  local full = ns.GetFrame():GetHeight()
  ns.ToggleOptions()
  env.WoW.Click(Check(ns, "showDefaultItems"))
  T.eq(ns.db.showDefaultItems, false)
  T.ok(not f.defaultLabel:IsShown(), "section masquée par l'option")
  T.eq(Shown(), "")
  T.ok(ns.GetFrame():GetHeight() < full)
  T.ok(f.rows[1]:IsShown(), "les objets du biome restent")
end

tests["liste: Par défaut, bijoux et bagues toujours ceux de l'ensemble"] = function()
  local env, ns = Load("enUS", { autoEquip = false, characters = { [CHAR] = { specs = { { set = "Daily" } } } } })
  AddSets(env)
  env.WoW.Give(9993, 13)
  env.WoW.Give(9992, 11)
  env.WoW.Give(9999)
  env.WoW.Give(9996)
  env.WoW.Give(9998)
  env.WoW.Give(9995)
  env.WoW.Give(19120)
  env.WoW.Give(287043)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local f = ns.GetItemsFrame()
  local function Shown()
    local ids = {}
    for _, row in ipairs(f.defaultRows) do
      if row:IsShown() then ids[#ids + 1] = row.item.id end
    end
    return table.concat(ids, " ")
  end
  T.eq(Shown(), "9999 9996 9998 9995", "un bijou et une bague portés à la main ne remplacent pas ceux de l'ensemble")
  local trinket
  for _, row in ipairs(f.rows) do
    if row.item and row.item.id == 19120 then trinket = row end
  end
  env.WoW.Click(trinket, "LeftButton")
  T.eq(env.WoW.equipped[13], 19120)
  T.eq(ns.Character().previous[13], 9993, "la pièce d'avant est bien notée")
  T.eq(Shown(), "9999 9996 9998 9995", "mais la section montre toujours l'ensemble")
  env.WoW.Click(f.defaultRows[1], "LeftButton")
  T.eq(env.WoW.equipped[13], 9999, "un clic remet le bijou de l'ensemble")
end

tests["liste: Par défaut, seulement ce qui est remplaçable, même sans ensemble"] = function()
  local env, ns = Load("enUS", { clickMode = "BUTTONS", autoEquip = false })
  env.WoW.Give(9999, 13)
  env.WoW.Give(9998, 11)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local f = ns.GetItemsFrame()
  local function Shown()
    local ids = {}
    for _, row in ipairs(f.defaultRows) do
      if row:IsShown() then ids[#ids + 1] = row.item.id end
    end
    return table.concat(ids, " ")
  end
  T.ok(not f.defaultLabel:IsShown(), "rien de proposé : section cachée")
  T.eq(Shown(), "")

  env.WoW.Give(19120)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  T.ok(f.defaultLabel:IsShown())
  T.eq(Shown(), "9999", "un bijou de biome : le bijou porté, pas la bague")
  T.ok(f.defaultRows[1].border:IsShown(), "porté : liseré doré")

  env.WoW.Click(f.rows[1], "LeftButton")
  T.eq(env.WoW.equipped[13], 19120)
  T.eq(Shown(), "9999", "le bijou d'avant reste là pour revenir")
  T.ok(not f.defaultRows[1].border:IsShown())
end

tests["fenêtre: couche d'affichage réglable"] = function()
  local env, ns = Load()
  local frame = ns.GetFrame()
  T.eq(ns.db.frameStrata, "MEDIUM")
  T.eq(frame:GetFrameStrata(), "MEDIUM")
  ns.ToggleOptions()
  local dd = ns.GetOptionsFrame().dropdowns.frameStrata
  T.ok(dd, "liste déroulante dans Apparence")
  ns.db.frameStrata = "BACKGROUND"
  ns.RefreshUI()
  T.eq(frame:GetFrameStrata(), "BACKGROUND")
  ns.db.frameStrata = "DIALOG"
  ns.RefreshUI()
  T.eq(frame:GetFrameStrata(), "DIALOG")
end

tests["liste: clic gauche emplacement 1, clic droit emplacement 2"] = function()
  local env, ns = Load()
  env.WoW.Give(19120)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local row = ns.GetItemsFrame().rows[1]
  env.WoW.Click(row, "RightButton")
  T.eq(env.WoW.equipped[14], 19120)
  env.WoW.Click(row, "LeftButton")
  T.eq(env.WoW.equipped[13], 19120, "passe dans l'emplacement 1")
  local calls = #env.WoW.equipCalls
  env.WoW.Click(row, "LeftButton")
  T.eq(#env.WoW.equipCalls, calls, "déjà à cet emplacement")
end

tests["liste: menu des emplacements"] = function()
  local env, ns = Load("enUS", { clickMode = "MENU" })
  env.WoW.Give(9999, 13)
  env.WoW.Give(19120)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local row = ns.GetItemsFrame().rows[1]
  env.WoW.Click(row, "RightButton")
  T.eq(ns.GetSlotMenu(), nil, "clic droit : rien")
  env.WoW.Click(row, "LeftButton")
  local menu = ns.GetSlotMenu()
  T.ok(menu:IsShown())
  T.eq(#env.WoW.equipCalls, 0, "le clic n'équipe pas encore")
  local first, second = menu.buttons[1], menu.buttons[2]
  T.eq(first.text:GetText(), "Slot 1")
  T.eq(second.text:GetText(), "Slot 2")
  T.eq(first.icon:GetTexture(), 108, "l'objet porté à l'emplacement 1")
  T.contains(second.icon:GetTexture(), "Slot-Trinket", "emplacement 2 vide")
  env.WoW.Click(second)
  T.ok(not menu:IsShown())
  T.eq(env.WoW.equipped[14], 19120)
  T.eq(env.WoW.equipped[13], 9999)
  env.WoW.Click(row, "LeftButton")
  T.ok(menu:IsShown())
  env.WoW.Click(row, "LeftButton")
  T.ok(not menu:IsShown(), "recliquer l'objet ferme le menu")
end

tests["liste: une cape s'équipe d'un clic gauche"] = function()
  local env, ns = Load()
  env.WoW.Give(279891)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local row
  for _, r in ipairs(ns.GetItemsFrame().rows) do
    if r.item and r.item.id == 279891 then row = r end
  end
  T.ok(row, "la cape est active ici")
  env.WoW.Click(row, "RightButton")
  T.eq(env.WoW.equipped[15], nil)
  env.WoW.Click(row, "LeftButton")
  T.eq(env.WoW.equipped[15], 279891)
end

tests["options: une carte par spécialisation"] = function()
  local env, ns = Load()
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  local card = f.cards[1]
  local warning = "No set: the piece you wore before comes back"
  T.eq(card.title:GetText(), "Specialization 1")
  T.eq(f.cards[2].title:GetText(), "Specialization 2")
  T.eq(card.pick.text:GetText(), warning)
  T.ok(card.icon.plus:IsShown(), "sans ensemble : une case +")
  T.eq(card.card:GetBackdropBorderColor(), 1, "spécialisation active encadrée d'or")
  T.ok(f.cards[2].card:GetBackdropBorderColor() < 1)
  AddSets(env)
  env.WoW.Give(9999, 13)
  ns.RefreshOptions()
  env.WoW.Click(card.pick)
  T.ok(card.menu:IsShown())
  T.eq(card.rows[1].text:GetText(), "None")
  T.eq(card.rows[2].text:GetText(), "Daily")
  T.eq(card.rows[3].text:GetText(), "Tank")
  T.eq(card.rows[4].text:GetText(), "New set...")
  env.WoW.Click(card.rows[2])
  T.eq(ns.db.characters[CHAR].specs[1].set, "Daily")
  T.eq(card.pick.text:GetText(), "Daily")
  T.ok(not card.icon.plus:IsShown())
  local ids = {}
  for _, b in ipairs(card.squares) do ids[#ids + 1] = b:IsShown() and b.id or "-" end
  T.eq(table.concat(ids, " "), "9999 9996 9998 9995")
  T.ok(card.squares[1].border:IsShown(), "par défaut : le bijou de l'emplacement 1")
  T.ok(not card.squares[2].border:IsShown())
  env.WoW.Click(card.squares[2])
  T.eq(ns.db.characters[CHAR].specs[1].keep.TRINKET, 9996)
  T.ok(card.squares[2].border:IsShown())
  T.ok(not card.squares[1].border:IsShown())
  T.ok(card.squares[3].border:IsShown(), "les bagues gardent leur choix")
  T.ok(not f.cards[2].squares[1]:IsShown(), "spécialisation 2 sans ensemble")
  T.eq(f.cards[2].pick.text:GetText(), warning)
  env.WoW.Click(card.icon)
  T.ok(card.menu:IsShown(), "clic sur l'icône de l'ensemble : le choix s'ouvre")
  env.WoW.Click(card.rows[1])
  T.eq(ns.db.characters[CHAR].specs[1].set, nil)
  T.ok(not card.squares[1]:IsShown())
  T.eq(card.pick.text:GetText(), warning)
  ns.Character().specs[1].set = "Deleted"
  ns.RefreshOptions()
  T.eq(card.pick.text:GetText(), warning, "ensemble supprimé du jeu")
  T.eq(f.dropdowns.clickMode.button:GetText(), "Left = 1, right = 2")
end

tests["options: nouvel ensemble dans la fenêtre de Blizzard, relié à la spécialisation"] = function()
  local env, ns = Load()
  local popup = env.WoW.GearManager()
  AddSets(env)
  env.WoW.Give(9999, 13)
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  local card = f.cards[2]
  env.WoW.inCombat = true
  env.WoW.Click(card.icon)
  T.ok(not popup:IsShown(), "rien en combat")
  T.ok(f:IsShown())
  env.WoW.inCombat = false
  env.WoW.Click(card.icon)
  T.ok(popup:IsShown(), "la case + ouvre la fenêtre de Blizzard")
  T.eq(popup.mode, env.IconSelectorPopupFrameModes.New)
  T.ok(env.CharacterFrame:IsShown(), "fiche de personnage ouverte")
  T.ok(env.PaperDollFrame.EquipmentManagerPane:IsShown(), "sur le gestionnaire d'équipement")
  T.eq(env.PaperDollFrame.EquipmentManagerPane.selectedSetID, nil, "aucun ensemble sélectionné")
  T.ok(not f:IsShown(), "les options laissent la place")
  T.eq(#env.WoW.equipmentSets, 2, "rien n'est créé avant d'enregistrer")
  env.WoW.ClearChat()
  popup.Okay("Healing")
  T.eq(#env.WoW.equipmentSets, 3)
  T.eq(env.WoW.equipmentSets[3].items[13], 9999)
  T.eq(ns.Character().specs[2].set, "Healing")
  T.eq(ns.Character().specs[1].set, nil)
  T.contains(env.WoW.Chat(), "Equipment set \"Healing\" is now the default gear of specialization 2.")
  T.ok(f:IsShown(), "les options reviennent")
  T.eq(card.pick.text:GetText(), "Healing")
  T.eq(card.icon.icon:GetTexture(), 777, "icône choisie dans la fenêtre de Blizzard")
end

tests["options: fenêtre de Blizzard fermée sans enregistrer, puis rouverte depuis la liste"] = function()
  local env, ns = Load()
  local popup = env.WoW.GearManager()
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  local card = f.cards[1]
  env.WoW.Click(card.icon)
  popup:Hide()
  T.ok(f:IsShown(), "les options reviennent")
  T.eq(ns.Character().specs[1].set, nil)
  env.WoW.RunTimers()
  env.C_EquipmentSet.CreateEquipmentSet("Other")
  T.eq(ns.Character().specs[1].set, nil, "un ensemble créé plus tard n'est pas relié")
  env.WoW.Click(card.icon)
  env.WoW.Click(card.icon)
  T.ok(popup:IsShown(), "un second clic rouvre la fenêtre")
  popup.Okay("Daily")
  T.eq(ns.Character().specs[1].set, "Daily")
  env.WoW.Click(card.pick)
  T.eq(card.rows[4].text:GetText(), "New set...")
  env.WoW.Click(card.rows[4])
  T.ok(popup:IsShown(), "« New set... » dans la liste ouvre aussi la fenêtre")
  T.ok(not card.menu:IsShown())
  T.eq(ns.Character().specs[1].set, "Daily", "le choix actuel reste tant que rien n'est enregistré")
  popup.Okay("Raid")
  T.eq(ns.Character().specs[1].set, "Raid")
end

tests["options: sans la fenêtre de Blizzard, la case + crée l'ensemble Biome Ahead"] = function()
  local env, ns = Load("enUS", { autoEquip = true, sets = { FOREST = { 19120 } } })
  env.WoW.Give(9999, 13)
  env.WoW.Give(9996, 14)
  env.WoW.Give(9998, 11)
  env.WoW.Give(19120)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  local card = f.cards[1]
  env.WoW.Click(card.pick)
  T.eq(card.rows[2].text:GetText(), "New set...", "aucun ensemble au départ")
  env.WoW.Click(card.pick)
  env.WoW.inCombat = true
  env.WoW.ClearChat()
  env.WoW.Click(card.icon)
  T.eq(#env.WoW.equipmentSets, 0, "rien en combat")
  T.contains(env.WoW.Chat(), "Not possible in combat.")
  env.WoW.inCombat = false
  env.WoW.Click(card.icon)
  T.eq(#env.WoW.equipmentSets, 1)
  local set = env.WoW.equipmentSets[1]
  T.eq(set.name, "Biome Ahead 1")
  T.eq(set.items[13], 9999)
  T.eq(set.items[14], 9996)
  T.eq(set.items[11], 9998)
  T.eq(ns.db.characters[CHAR].specs[1].set, "Biome Ahead 1")
  T.contains(env.WoW.Chat(), "Equipment set \"Biome Ahead 1\" is now the default gear of specialization 1.")
  T.ok(f:IsShown(), "les options restent ouvertes")
  T.eq(card.pick.text:GetText(), "Biome Ahead 1")
  T.eq(ns.DefaultGear()[11], 9998)
  T.ok(card.squares[1]:IsShown() and card.squares[1].id == 9999)
  T.ok(not f.cards[2].squares[1]:IsShown(), "seulement pour la spécialisation choisie")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  local slot = env.WoW.equipped[13] == 19120 and 13 or 14
  T.eq(env.WoW.equipped[slot], 19120)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.eq(env.WoW.equipped[slot], slot == 13 and 9999 or 9996, "la pièce de l'ensemble revient")
  env.WoW.Give(9995, 11)
  env.WoW.Click(card.pick)
  env.WoW.Click(card.rows[3])
  T.eq(#env.WoW.equipmentSets, 1, "le même ensemble est mis à jour")
  T.eq(set.items[11], 9995)
end

tests["file d'attente: en combat, un bijou attend la fin du combat"] = function()
  local env, ns = Load()
  env.WoW.Give(19120)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local f = ns.GetItemsFrame()
  env.WoW.inCombat = true
  env.WoW.ClearChat()
  env.WoW.Click(f.rows[1])
  T.eq(#env.WoW.equipCalls, 0, "rien en combat")
  T.ok(not env.WoW.Chat():find("put on", 1, true), "pas dans le chat")
  local notice = ns.GetNoticeFrame()
  T.ok(notice:IsShown(), "un message à l'écran")
  T.contains(notice.text:GetText(), "Rune of the Guard Captain")
  T.contains(notice.text:GetText(), "will be put on after combat.")
  T.ok(f.rows[1].queued:IsShown(), "la montre sur l'icône")
  env.WoW.Click(f.rows[1])
  T.contains(notice.text:GetText(), "will not be put on after all.")
  T.ok(not f.rows[1].queued:IsShown(), "second clic : plus en attente")
  env.WoW.inCombat = false
  env.WoW.Fire("PLAYER_REGEN_ENABLED")
  T.eq(#env.WoW.equipCalls, 0, "annulé : rien à la fin du combat")

  env.WoW.inCombat = true
  env.WoW.Click(f.rows[1])
  env.WoW.inCombat = false
  env.WoW.Fire("PLAYER_REGEN_ENABLED")
  T.eq(env.WoW.equipped[13], 19120, "équipé à la fin du combat")
  T.contains(notice.text:GetText(), "Equipped: ")
  T.ok(f.rows[1].border:IsShown() and not f.rows[1].queued:IsShown())
  notice._scripts.OnUpdate(notice, 3)
  T.ok(notice:IsShown())
  notice._scripts.OnUpdate(notice, 3)
  T.ok(not notice:IsShown(), "le message s'efface")
end

tests["file d'attente: les armes se changent tout de suite en combat"] = function()
  local env, ns = Load()
  env.WoW.Give(2042)
  env.WoW.SetPlace("Westfall", "Sentinel Hill")
  local row = Find(ns.GetItemsFrame(), 2042)
  T.ok(row)
  env.WoW.inCombat = true
  env.WoW.Click(row)
  T.eq(env.WoW.equipped[16], 2042, "le bâton tout de suite")
  T.eq(ns.QueuedSlot(2042), nil, "rien en attente")
end

tests["file d'attente: mort, puis en vie ; pendant un sort, à la fin du sort"] = function()
  local env, ns = Load()
  env.WoW.Give(19120)
  env.WoW.Give(2042)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local f = ns.GetItemsFrame()
  env.WoW.dead = true
  env.WoW.Click(Find(f, 19120))
  T.contains(ns.GetNoticeFrame().text:GetText(), "will be put on once you are alive again.")
  T.eq(ns.QueuedSlot(19120), 13)
  env.WoW.dead = false
  env.WoW.Fire("PLAYER_UNGHOST")
  T.eq(env.WoW.equipped[13], 19120)

  env.WoW.SetPlace("Westfall", "Sentinel Hill")
  env.WoW.casting = "Skinning"
  local notice = ns.GetNoticeFrame()
  notice.text:SetText("avant")
  env.WoW.Click(Find(f, 2042))
  T.eq(env.WoW.equipped[16], nil, "pendant un sort, même une arme attend")
  T.eq(ns.QueuedSlot(2042), 16)
  T.eq(notice.text:GetText(), "avant", "pas de message pour un sort, il finit vite")
  env.WoW.casting = nil
  env.WoW.Fire("UNIT_SPELLCAST_STOP", "player")
  env.WoW.RunTimers()
  T.eq(env.WoW.equipped[16], 2042, "équipé à la fin du sort")
end

tests["message à l'écran: on le place depuis les options"] = function()
  local env, ns = Load()
  ns.ToggleOptions()
  local cb = Check(ns, "noticePlacing")
  T.eq(cb.label:GetText(), "Move the on-screen messages")
  T.ok(not cb:GetChecked())
  env.WoW.Click(cb)
  local notice = ns.GetNoticeFrame()
  T.ok(ns.PlacingNotice() and notice:IsShown())
  T.eq(notice.text:GetText(), "Biome Ahead messages appear here")
  notice._scripts.OnUpdate(notice, 10)
  T.ok(notice:IsShown(), "reste affiché pendant qu'on le place")
  ns.Notice("autre")
  T.eq(notice.text:GetText(), "Biome Ahead messages appear here", "l'exemple reste en place")
  notice:SetPoint("TOPLEFT", env.UIParent, "BOTTOMLEFT", 100, 500)
  notice._scripts.OnDragStop(notice)
  T.eq(ns.db.noticePos[1], "TOPLEFT")
  T.eq(ns.db.noticePos[3], 100)
  T.eq(ns.db.noticePos[4], 500)
  notice._scripts.OnMouseUp(notice, "RightButton")
  T.eq(ns.db.noticePos[1], "TOP", "clic droit : position par défaut")
  T.eq(ns.db.noticePos[4], -160)
  env.WoW.Click(cb)
  T.ok(not ns.PlacingNotice() and not notice:IsShown())
  env.WoW.Click(cb)
  ns.ToggleOptions()
  notice._scripts.OnUpdate(notice, 0.1)
  T.ok(not ns.PlacingNotice() and not notice:IsShown(), "fermer les options termine le placement")
end

tests["langues: seuls l'anglais et la langue du jeu restent en mémoire"] = function()
  local _, fr = T.load("frFR")
  T.ok(fr.LOCALES.enUS and fr.LOCALES.frFR)
  T.eq(fr.LOCALES.deDE, nil)
  T.eq(fr.LOCALES.esMX, nil)
  T.eq(fr.L.SHOW_PLACE, fr.LOCALES.frFR.SHOW_PLACE)
  local _, mx = T.load("esMX")
  T.ok(mx.LOCALES.esES and mx.LOCALES.esMX, "le mexicain s'appuie sur l'espagnol")
  T.eq(mx.L.ADD, "Agregar")
  T.eq(mx.L.SHOW_PLACE, mx.LOCALES.esES.SHOW_PLACE)
  local _, en = T.load("enGB")
  T.eq(en.L.SHOW_PLACE, en.LOCALES.enUS.SHOW_PLACE)
  T.eq(en.L.NO_SUCH_KEY, "NO_SUCH_KEY")
end

tests["noms d'objets: la fenêtre ne se refait que si un nom manquait"] = function()
  local env, ns = Load()
  env.WoW.Give(19120)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local refresh, calls = ns.RefreshUI, 0
  ns.RefreshUI = function()
    calls = calls + 1
    return refresh()
  end
  env.WoW.Fire("GET_ITEM_INFO_RECEIVED", 12345)
  env.WoW.RunTimers()
  T.eq(calls, 0, "tous les noms connus : rien à refaire")
  local info = env.WoW.items[19120]
  env.WoW.items[19120] = nil
  refresh()
  T.eq(ns.GetItemsFrame().rows[1].item.name, "Rune of the Guard Captain", "le nom des données en attendant")
  env.WoW.items[19120] = info
  env.WoW.Fire("GET_ITEM_INFO_RECEIVED", 19120)
  env.WoW.Fire("GET_ITEM_INFO_RECEIVED", 19120)
  env.WoW.RunTimers()
  T.eq(calls, 1, "un nom manquait : une seule mise à jour")
  env.WoW.Fire("GET_ITEM_INFO_RECEIVED", 19120)
  env.WoW.RunTimers()
  T.eq(calls, 1, "plus rien en attente")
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
  f._scripts.OnUpdate(f, 0.2)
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

tests["barre: boutons et cadenas au bout, au survol"] = function()
  local env, ns = Load("enUS", { layout = "HORIZONTAL", itemView = "CHANGES" })
  local f, h = ns.GetFrame(), ns.GetBanner()
  local width, height = f:GetSize()
  local left = f:GetLeft()
  local tray = { h.list, h.auto, h.gear, f.lock }
  for _, b in ipairs(tray) do T.ok(not b:IsShown(), "cachés") end
  Hover(f, true)
  for _, b in ipairs(tray) do T.ok(b:IsShown(), "visibles au survol") end
  T.ok(X(h.list) >= width - 6, "au bout de la barre")
  for i = 2, #tray do T.ok(X(tray[i]) > X(tray[i - 1])) end
  T.ok(f:GetWidth() > width, "la barre s'allonge")
  T.eq(f:GetHeight(), height)
  T.eq(f:GetLeft(), left, "le début ne bouge pas")
  Hover(f, false)
  for _, b in ipairs(tray) do T.ok(not b:IsShown(), "cachés quand la souris s'en va") end
  T.eq(f:GetWidth(), width)
  T.eq(f:GetLeft(), left)
  Hover(f, true)
  env.WoW.Click(h.list)
  T.eq(ns.db.showItems, false)
  T.ok(h.gear:IsShown(), "toujours là après un clic")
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
  T.ok(Y(h.list) < Y(item), "les boutons en bas")
  T.ok(f:GetHeight() > height, "la barre s'allonge vers le bas")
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
  T.ok(h.gear:IsShown() and h.auto:IsShown() and h.list:IsShown(), "boutons en haut, toujours visibles")
  T.eq(h.gear._points.TOPRIGHT[2], -5)
  T.ok(f.grip:IsShown(), "la poignée revient")
  T.eq(X(h.title), 8, "le nom reprend sa place en haut")
  T.ok(not h.title._points.LEFT)
  T.eq(#ShownRules(h), 0)
  T.eq(f:GetWidth(), 220)
  env.WoW.Click(shape[4])
  T.eq(ns.db.layout, "VERTICAL")
  T.ok(not names:IsEnabled())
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
  Hover(f, true)
  T.ok(math.abs((Y(h.list) - h.list:GetHeight() / 2) - (Y(biome) - biome:GetHeight() / 2)) <= 1,
    "les boutons au bout de la ligne du lieu")
  T.ok(X(h.list) > X(beast))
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

tests["barre survolée: même marge avant la première icône et après le cadenas"] = function()
  for _, case in ipairs({
    { "HORIZONTAL", "LEFT", "TOPLEFT", 2, 3 },
    { "HORIZONTAL", "RIGHT", "TOPRIGHT", 2, 3 },
    { "VERTICAL", "TOP", "TOPLEFT", 3, 2 },
    { "VERTICAL", "BOTTOM", "BOTTOMLEFT", 3, 1 },
  }) do
    local layout, side, point, axis, empty = case[1], case[2], case[3], case[4], case[5]
    local x = side == "RIGHT" and 1900 or 100
    local y = side == "BOTTOM" and 20 or 1068
    local env, ns = Load("enUS", { layout = layout, itemView = "CHANGES", autoEquip = false,
      bannerPos = { point, "BOTTOMLEFT", x, y } })
    env.WoW.Give(19120)
    env.WoW.Fire("BAG_UPDATE_DELAYED")
    local f = ns.GetFrame()
    Hover(f, true)
    local h = ns.GetBanner()
    local lock, first = f.lock, layout == "VERTICAL" and h.icons[1] or h.title
    local at = lock._points[next(lock._points)]
    local start = first._points[next(first._points)]
    local length = layout == "VERTICAL" and f:GetHeight() or f:GetWidth()
    local lead = math.abs(start[axis])
    T.eq(lead, layout == "VERTICAL" and 6 or 10, layout .. " " .. side .. " : la marge du début")
    T.eq(math.abs(at[axis]) + 14 - empty + lead, length, layout .. " " .. side .. " : la même après le cadenas")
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
