local T = ...
local tests = {}

local MOONWOVEN, DAWNBLOOM, COLLAR, PLAIN_LEGS, GROVE_LEGS = 278203, 278545, 18205, 9991, 9990

tests["jour et nuit: la nuit va de 21:00 à 5:30, heure du serveur"] = function()
  local env, ns = T.load()
  T.eq(ns.TimeOfDay(), "DAY", "14:00")
  local calls = 0
  ns.OnStateChange(function() calls = calls + 1 end)
  env.WoW.SetTime(20, 59)
  T.eq(ns.TimeOfDay(), "DAY")
  T.eq(calls, 0)
  env.WoW.SetTime(21, 0)
  T.eq(ns.TimeOfDay(), "NIGHT")
  T.eq(calls, 1, "la tombée de la nuit est signalée")
  env.WoW.SetTime(5, 29)
  T.eq(ns.TimeOfDay(), "NIGHT")
  env.WoW.SetTime(5, 30)
  T.eq(ns.TimeOfDay(), "DAY")
  T.eq(calls, 2)
  T.eq(ns.ServerTime(), "5:30")
  env.WoW.gameTime = false
  env.WoW.Tick(0.5)
  T.eq(ns.TimeOfDay(), nil, "heure illisible : ni jour ni nuit")
  T.eq(ns.ServerTime(), nil)
end

tests["jour et nuit: bornes du jeu quand il les donne"] = function()
  local env, ns = T.load()
  env.GAMETIME_DAWN, env.GAMETIME_DUSK = 6 * 60, 20 * 60
  env.WoW.SetTime(20, 30)
  T.eq(ns.TimeOfDay(), "NIGHT")
  env.WoW.SetTime(6, 0)
  T.eq(ns.TimeOfDay(), "DAY")
end

tests["jour et nuit: la liste Nuit s'enfile à 21:00, la pièce d'avant revient au jour"] = function()
  local env, ns = T.load("enUS", { autoEquip = true, nightList = { MOONWOVEN } })
  T.eq(ns.db.autoTime, true, "cochée par défaut")
  env.WoW.Give(MOONWOVEN)
  env.WoW.Give(PLAIN_LEGS, 7)
  env.WoW.SetTime(20, 59)
  T.eq(env.WoW.equipped[7], PLAIN_LEGS)
  env.WoW.SetTime(21, 0)
  T.eq(env.WoW.equipped[7], MOONWOVEN, "la nuit tombe")
  T.eq(ns.AutoListed("NIGHT", MOONWOVEN), true)
  T.eq(ns.ActiveFor(MOONWOVEN), true)
  env.WoW.SetTime(5, 30)
  T.eq(env.WoW.equipped[7], PLAIN_LEGS, "le jour revient avec la pièce d'avant")
  T.eq(ns.ActiveFor(MOONWOVEN), false)
end

tests["jour et nuit: case décochée, rien ne bouge, /biome equip le fait quand même"] = function()
  local env, ns = T.load("enUS", { autoEquip = true, autoTime = false, nightList = { MOONWOVEN } })
  env.WoW.Give(MOONWOVEN)
  env.WoW.Give(PLAIN_LEGS, 7)
  env.WoW.SetTime(22, 0)
  T.eq(env.WoW.equipped[7], PLAIN_LEGS)
  T.eq(ns.AutoListed("NIGHT", MOONWOVEN), false)
  env.WoW.Slash("/biome equip")
  T.eq(env.WoW.equipped[7], MOONWOVEN)
end

tests["priorité: Jour et nuit avant Terrain, réglable par les flèches"] = function()
  local env, ns = T.load("enUS", { autoEquip = true, nightList = { MOONWOVEN }, sets = { FOREST = { GROVE_LEGS } } })
  T.eq(table.concat(ns.Priority(), ","), "MOUNT,WATER,ZONE,ENEMY,TIME,TERRAIN")
  env.WoW.Give(MOONWOVEN)
  env.WoW.Give(GROVE_LEGS)
  env.WoW.Give(PLAIN_LEGS, 7)
  env.WoW.SetTime(22, 0)
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(env.WoW.equipped[7], MOONWOVEN, "par défaut, la nuit passe devant le terrain")
  ns.ToggleOptions()
  ns.SelectOptionsTab(3)
  local f = ns.GetOptionsFrame()
  local rows = f.priorityRows
  T.eq(rows[5].key, "TIME")
  env.WoW.Click(rows[5].down)
  T.eq(table.concat(ns.Priority(), ","), "MOUNT,WATER,ZONE,ENEMY,TERRAIN,TIME")
  T.eq(env.WoW.equipped[7], GROVE_LEGS, "après la flèche, le terrain passe devant")
  T.eq(rows[6].key, "TIME", "la ligne Jour et nuit est descendue")
  T.eq(rows[6].name:GetText(), "Day and night")
  env.WoW.Click(rows[6].down)
  T.eq(ns.Priority()[6], "TIME", "déjà en dernier : rien ne bouge")
  env.WoW.Click(rows[6].up)
  T.eq(ns.Priority()[5], "TIME")
  T.eq(env.WoW.equipped[7], MOONWOVEN)
  rows[5].up._scripts.OnEnter(rows[5].up)
  T.eq(env.WoW.TooltipText(), "Give Day and night more priority")
end

tests["options: liste Ordre de priorité, dans la colonne de droite"] = function()
  local env, ns = T.load("enUS")
  ns.ToggleOptions()
  ns.SelectOptionsTab(3)
  local f = ns.GetOptionsFrame()
  T.contains(env.WoW.Texts(f.tabs[3].page), "Priority order")
  T.contains(env.WoW.Texts(f.tabs[3].page), "When two categories want the same slot, the higher one wins.")
  local rows = f.priorityRows
  T.eq(#rows, 6)
  local names = {}
  for i, row in ipairs(rows) do
    names[i] = row.name:GetText()
    T.eq(row.rank:GetText(), tostring(i))
    T.eq(row.sign:GetTexture(), ns.CATEGORY_ICONS[row.key], row.key .. " : son panneau")
  end
  T.eq(table.concat(names, ", "), "Mount, Water, Zone, Enemies, Day and night, Terrains")
  T.ok(select(4, rows[1]:GetPoint(1)) > 380, "à droite")
  T.ok(rows[6].highlight:IsShown() and not rows[1].highlight:IsShown(), "Terrains, ouvert, est surligné")
  T.eq(rows[1].up:IsEnabled(), false, "pas plus haut que le premier")
  T.eq(rows[6].down:IsEnabled(), false, "pas plus bas que le dernier")
  T.eq(rows[3].up:IsEnabled(), true)
  env.WoW.Click(rows[2])
  T.ok(f.categories[4].line:IsShown(), "un clic sur Eau ouvre l'onglet Eau")
  T.ok(rows[2].highlight:IsShown())
  env.WoW.Click(rows[2].up)
  T.eq(rows[1].name:GetText(), "Water", "Eau monte en tête")
  T.eq(rows[2].name:GetText(), "Mount")
  T.ok(rows[1].highlight:IsShown(), "la surbrillance suit Eau")
end

tests["priorité: un ordre abîmé est remis en état"] = function()
  local _, ns = T.load("enUS", { priority = { "TERRAIN", "BOGUS", "TERRAIN", "MOUNT" } })
  T.eq(table.concat(ns.Priority(), ","), "TERRAIN,MOUNT,WATER,ZONE,ENEMY,TIME")
  local _, ns2 = T.load("enUS", { priority = "nope" })
  T.eq(table.concat(ns2.Priority(), ","), "MOUNT,WATER,ZONE,ENEMY,TIME,TERRAIN")
end

tests["options: rubrique Jour et nuit, deux panneaux, heure du serveur"] = function()
  local env, ns = T.load("enUS", { gridShowMissing = true })
  env.WoW.Give(MOONWOVEN)
  env.WoW.SetTime(22, 14)
  ns.ToggleOptions()
  ns.SelectOptionsTab(3)
  local f = ns.GetOptionsFrame()
  env.WoW.Click(f.categories[6])
  T.ok(f.categories[6].line:IsShown())
  T.eq(f.categoryAuto.label:GetText(), "Equip automatically by time of day")
  T.eq(f.categoryAuto:GetChecked(), true)
  T.ok(f.timeHint:IsShown())
  T.eq(f.timeHint:GetText(), "Server time: 22:14 · night from 21:00 to 5:30")
  T.ok(f.timeButtons[1]:IsShown() and f.timeButtons[2]:IsShown())
  T.ok(not f.setButtons[1]:IsShown())
  T.eq(f.timeButtons[2].border:IsShown(), true, "la nuit choisie d'office la nuit")
  T.eq(f.setLabel:GetText(), "List: Night")
  local ids = {}
  for _, cell in ipairs(f.grid.cells) do
    if cell:IsShown() then
      ids[cell.id] = true
      T.ok(ns.NIGHT_ITEMS[cell.id], tostring(cell.id) .. " : un objet de nuit")
    end
  end
  T.ok(ids[MOONWOVEN] and ids[COLLAR])
  T.eq(f.grid.cells[1].id, MOONWOVEN, "l'objet possédé d'abord")
  env.WoW.Click(f.grid.cells[1])
  T.eq(ns.db.nightList[1], MOONWOVEN)
  env.WoW.Click(f.timeButtons[1])
  T.eq(f.setLabel:GetText(), "List: Day")
  T.ok(f.timeButtons[1].border:IsShown())
  local shown = {}
  for _, cell in ipairs(f.grid.cells) do
    if cell:IsShown() then shown[cell.id] = true end
  end
  T.ok(shown[DAWNBLOOM] and not shown[MOONWOVEN], "la liste du jour")
  env.WoW.Click(f.categories[1])
  T.ok(not f.timeHint:IsShown() and not f.timeButtons[1]:IsShown(), "rien de tout ça ailleurs")
end

tests["fenêtre: panneau Jour ou Nuit seulement avec un objet concerné"] = function()
  local env, ns = T.load("enUS", { showNames = false })
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  env.WoW.SetTime(22, 0)
  local b = ns.GetBanner()
  T.ok(not b.icons[2]:IsShown(), "aucun objet de jour ou de nuit : pas de panneau")
  env.WoW.Give(MOONWOVEN)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  env.WoW.RunTimers()
  T.ok(b.icons[2]:IsShown())
  T.eq(b.icons[2].tex:GetTexture(), ns.STATES.NIGHT.icon)
  T.eq(b.icons[2].label, "Night")
  b.icons[2]._scripts.OnEnter(b.icons[2])
  T.eq(env.WoW.TooltipText(), "Night\nServer time 22:00, day at 5:30")
  env.WoW.SetTime(9, 5)
  T.eq(b.icons[2].tex:GetTexture(), ns.STATES.DAY.icon)
  b.icons[2]._scripts.OnEnter(b.icons[2])
  T.eq(env.WoW.TooltipText(), "Day\nServer time 9:05, night at 21:00")
end

tests["fenêtre: section Nuit avec ses objets, la nuit seulement"] = function()
  local env, ns = T.load("enUS", { showNames = true, nightList = { COLLAR } })
  env.WoW.Give(MOONWOVEN)
  env.WoW.Give(COLLAR)
  env.WoW.Give(DAWNBLOOM)
  env.WoW.SetTime(23, 0)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  env.WoW.RunTimers()
  local s = ns.GetItemsFrame().sections
  T.ok(s.NIGHT.label:IsShown())
  T.eq(s.NIGHT.label:GetText(), "Night")
  T.ok(not s.DAY.label:IsShown(), "pas de section Jour la nuit")
  local ids = {}
  for _, row in ipairs(s.NIGHT.rows) do
    if row:IsShown() then ids[row.item.id] = row end
  end
  T.ok(ids[MOONWOVEN] and ids[COLLAR] and not ids[DAWNBLOOM])
  T.eq(ids[COLLAR].badge:IsShown(), true, "objet de la liste : badge auto")
  env.WoW.SetTime(12, 0)
  T.ok(s.DAY.label:IsShown() and not s.NIGHT.label:IsShown())
end

tests["infobulle: objet de nuit et ensemble d'Eskhandar"] = function()
  local env = T.load()
  env.WoW.SetTime(12, 0)
  T.eq(env.WoW.ItemTooltip(MOONWOVEN), "Inactive here (Night)")
  T.eq(env.WoW.ItemTooltip(COLLAR), "Inactive here (Night)\nEffect with 3 pieces of the set")
  env.WoW.SetTime(23, 30)
  T.eq(env.WoW.ItemTooltip(MOONWOVEN), "Active here (Night)")
  T.eq(env.WoW.ItemTooltip(DAWNBLOOM), "Inactive here (Day)")
end

tests["données: objets de jour et de nuit"] = function()
  local _, ns = T.load()
  local day, night = 0, 0
  for _ in pairs(ns.DAY_ITEMS) do day = day + 1 end
  for _ in pairs(ns.NIGHT_ITEMS) do night = night + 1 end
  T.eq(day, 1)
  T.eq(night, 7)
  for _, id in ipairs({ 18202, 18203, 18204, 18205 }) do T.eq(ns.NIGHT_ITEMS[id].set, 3) end
  T.eq(ns.STATES.DAY.name, "Day")
  T.eq(ns.STATES.NIGHT.name, "Night")
  T.ok(ns.IsAddonItem(DAWNBLOOM) and ns.IsAddonItem(MOONWOVEN))
end

tests["nouveautés: Jour et nuit, priorité réglable, puis les nouveaux raids"] = function()
  local env, ns = T.load("enUS", { iconSize = 24, fontSize = 12 })
  T.eq(ns.NEWS.version, "1.5.0")
  local ids = {}
  for i, slide in ipairs(ns.NEWS.slides) do ids[i] = slide.id end
  T.eq(table.concat(ids, ","), "DAYNIGHT,PRIORITY,RAIDS,BARS,LAYOUT", "puis deux diapositives de la 1.4")
  ns.ToggleOptions()
  local f, news = ns.GetOptionsFrame(), ns.GetNewsTab()
  news.Show(1)
  T.ok(news.try:IsShown())
  env.WoW.Click(news.try)
  T.ok(f.tabs[3].page:IsShown(), "l'onglet Équipement")
  T.ok(f.categories[6].line:IsShown(), "sur la rubrique Jour et nuit")
  news.Show(2)
  T.eq(news.title:GetText(), "Your priority order")
  T.eq(news.text:GetText(), "Two categories want the same slot? Move them up or down in the Priority order list.")
  env.WoW.Click(f.tabs[1].button)
  env.WoW.Click(news.try)
  T.ok(f.tabs[3].page:IsShown(), "Essayer ouvre l'onglet Équipement")
  local flasher
  for _, frame in ipairs(env.WoW.frames) do
    if frame._scripts.OnUpdate and frame.targets then flasher = frame end
  end
  T.eq(flasher.targets[1], f.priorityRows[1], "la liste de priorité clignote")
  T.eq(#flasher.targets, 18, "ses six lignes et leurs flèches")
  flasher._scripts.OnUpdate(flasher, 0.25)
  T.ok(f.priorityRows[1]:GetAlpha() < 1)
  flasher._scripts.OnUpdate(flasher, 2)
  T.eq(f.priorityRows[1]:GetAlpha(), 1)
  news.Show(3)
  T.ok(not news.try:IsShown(), "les raids : pas de bouton")
end

return tests
