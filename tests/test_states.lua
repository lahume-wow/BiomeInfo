local T = ...
local tests = {}

local function Cell(grid, id)
  for _, cell in ipairs(grid.cells) do
    if cell:IsShown() and cell.id == id then return cell end
  end
end

local function Mount(env, value)
  env.WoW.mounted = value
  env.WoW.Fire("PLAYER_MOUNT_DISPLAY_CHANGED")
end

tests["états: monture détectée par l'événement, eau après 1,5 s stable"] = function()
  local env, ns = T.load()
  T.eq(ns.Mounted(), false)
  Mount(env, true)
  T.eq(ns.Mounted(), true)
  env.WoW.swimming = true
  env.WoW.Tick(1)
  T.eq(ns.InWater(), false, "pas encore : le bord de l'eau bascule vite")
  env.WoW.swimming = false
  env.WoW.Tick(1)
  env.WoW.swimming = true
  env.WoW.Tick(1)
  T.eq(ns.InWater(), false, "le compte repart à chaque bascule")
  env.WoW.Tick(1)
  T.eq(ns.InWater(), true)
  env.WoW.swimming = false
  env.WoW.Tick(2)
  T.eq(ns.InWater(), false)
end

tests["monture: pas d'automatisme en donjon ni en raid, sauf si on le veut"] = function()
  local env, ns = T.load("enUS", { mountList = { 11122 } })
  T.eq(ns.db.mountNoInstance, true, "coché par défaut")
  env.WoW.Give(9999, 13)
  env.WoW.Give(11122)
  env.WoW.SetPlace("The Deadmines", nil, "The Deadmines", 36)
  Mount(env, true)
  T.eq(env.WoW.equipped[13], 9999, "en donjon : la carotte n'est pas mise")
  T.eq(ns.AutoListed("MOUNT", 11122), false, "pas de badge auto en donjon")
  env.WoW.Slash("/biome equip")
  T.eq(env.WoW.equipped[13], 11122, "/biome equip la met quand même")
  Mount(env, false)

  local env2, ns2 = T.load("enUS", { mountList = { 11122 }, mountNoInstance = false })
  env2.WoW.Give(9999, 13)
  env2.WoW.Give(11122)
  env2.WoW.SetPlace("The Deadmines", nil, "The Deadmines", 36)
  Mount(env2, true)
  T.eq(env2.WoW.equipped[13], 11122, "option décochée : la carotte en donjon")

  local env3 = T.load("enUS", { mountList = { 11122 } })
  env3.WoW.Give(9999, 13)
  env3.WoW.Give(11122)
  Mount(env3, true)
  T.eq(env3.WoW.equipped[13], 11122, "dehors : la carotte")
  ns2.ToggleOptions()
  ns2.SelectOptionsTab(2)
  local f = ns2.GetOptionsFrame()
  T.ok(not f.mountNoInstance:IsShown(), "seulement dans l'onglet Monture")
  env2.WoW.Click(f.categories[5])
  T.ok(f.mountNoInstance:IsShown())
  T.eq(f.mountNoInstance.label:GetText(), "Not in dungeons and raids")
  T.eq(f.mountNoInstance:GetChecked(), false)
  env2.WoW.Click(f.mountNoInstance)
  T.eq(ns2.db.mountNoInstance, true)
end

tests["monture: pas d'objet de monture en taxi"] = function()
  local env, ns = T.load("enUS", { mountList = { 11122 } })
  env.WoW.Give(9999, 13)
  env.WoW.Give(11122)
  env.WoW.onTaxi = true
  env.WoW.mounted = true
  env.WoW.Fire("PLAYER_CONTROL_LOST")
  T.eq(ns.Mounted(), false, "en taxi, on n'est pas à cheval")
  T.eq(env.WoW.equipped[13], 9999, "la carotte n'est pas mise")
  env.WoW.onTaxi = false
  env.WoW.mounted = false
  env.WoW.Fire("PLAYER_CONTROL_GAINED")
  Mount(env, true)
  T.eq(env.WoW.equipped[13], 11122, "sur sa monture : la carotte")
  env.WoW.onTaxi = true
  env.WoW.Tick(0.5)
  T.eq(ns.Mounted(), false)
  T.eq(env.WoW.equipped[13], 9999, "en prenant le taxi : le bijou d'avant revient")
end

tests["eau: ignorée complètement si l'option est cochée"] = function()
  local env, ns = T.load("enUS", { autoWater = true, waterList = { 9996 } })
  env.WoW.Give(9999, 13)
  env.WoW.Give(9996)
  env.WoW.swimming = true
  env.WoW.Tick(2)
  T.eq(ns.InWater(), true)
  T.eq(env.WoW.equipped[13], 9996)
  ns.db.ignoreWater = true
  ns.CheckState(0)
  T.eq(ns.InWater(), false, "plus dans l'eau dès que l'option est cochée")
  T.eq(env.WoW.equipped[13], 9999)
  env.WoW.Tick(5)
  T.eq(ns.InWater(), false, "la nage n'est plus regardée")
  T.ok(not ns.GetBanner().icons[2]:IsShown(), "pas d'icône Eau")
end

tests["eau: délai de détection réglable"] = function()
  local env, ns = T.load("enUS", { waterDelay = 0 })
  env.WoW.swimming = true
  env.WoW.Tick(0.5)
  T.eq(ns.InWater(), true, "délai nul : dès le premier contrôle")
  env.WoW.swimming = false
  env.WoW.Tick(0.5)
  ns.db.waterDelay = 3
  env.WoW.swimming = true
  env.WoW.Tick(3)
  T.eq(ns.InWater(), false)
  env.WoW.Tick(0.5)
  T.eq(ns.InWater(), true, "3 s après le premier contrôle dans l'eau")
end

tests["options: réglages de l'eau et valeurs par défaut"] = function()
  local env, ns = T.load("enUS", { autoEquip = false })
  ns.ToggleOptions()
  ns.SelectOptionsTab(2)
  local f = ns.GetOptionsFrame()
  local water = f.water
  T.ok(not water.ignore:IsShown(), "seulement dans la catégorie Eau")
  local height = f:GetHeight()
  env.WoW.Click(f.categories[4])
  T.ok(water.ignore:IsShown() and water.delay:IsShown() and water.reset:IsShown())
  T.eq(water.ignore.label:GetText(), "Ignore water")
  T.eq(water.label:GetText(), "Water detection delay")
  T.eq(water.delay.valueText:GetText(), "1.5 s")
  T.eq(water.reset:GetText(), "Restore defaults")
  local function Top(w) return w._point[5] or w._point[3] end
  T.ok(Top(f.grid.box) <= Top(water.reset) - 22, "la grille passe sous les réglages de l'eau")
  T.ok(height > 0)
  env.WoW.Click(water.ignore)
  T.eq(ns.db.ignoreWater, true)
  water.delay:SetValue(3.2)
  T.eq(ns.db.waterDelay, 3, "arrondi au pas de 0,5 s")
  T.eq(water.delay.valueText:GetText(), "3.0 s")
  env.WoW.Click(f.categoryAuto)
  T.eq(ns.db.autoWater, true)
  env.WoW.Click(water.reset)
  T.eq(ns.db.ignoreWater, false)
  T.eq(ns.db.waterDelay, 1.5)
  T.eq(ns.db.autoWater, false)
  T.eq(water.ignore:GetChecked(), false, "les cases suivent")
  T.eq(f.categoryAuto:GetChecked(), false)
  T.eq(water.delay.valueText:GetText(), "1.5 s")
  env.WoW.Click(f.categories[5])
  T.ok(not water.ignore:IsShown())
end

tests["monture: le bijou de monture prend la place, l'ancien revient en descendant"] = function()
  local env, ns = T.load("enUS", { sets = { FOREST = { 19120 } }, mountList = { 9996 } })
  env.WoW.Give(19120, 13)
  env.WoW.Give(9999, 14)
  env.WoW.Give(9996)
  Mount(env, true)
  T.eq(env.WoW.equipped[13], 19120, "le bijou du terrain reste")
  T.eq(env.WoW.equipped[14], 9996, "le bijou de monture remplace le bijou ordinaire")
  T.eq(ns.Character().before[14], 9999)
  Mount(env, false)
  T.eq(env.WoW.equipped[14], 9999, "ce que je portais avant revient")
  T.eq(env.WoW.equipped[13], 19120)
  T.eq(ns.Character().before[14], nil, "oublié une fois remis")
end

tests["monture: descendre en dépeçant, l'ancien bijou revient à la fin de l'incantation"] = function()
  local env, ns = T.load("enUS", { sets = { FOREST = { 19120 } }, mountList = { 9996 } })
  env.WoW.Give(19120, 13)
  env.WoW.Give(9999, 14)
  env.WoW.Give(9996)
  Mount(env, true)
  T.eq(env.WoW.equipped[14], 9996)
  local calls = #env.WoW.equipCalls
  env.WoW.casting = "Skinning"
  Mount(env, false)
  T.eq(#env.WoW.equipCalls, calls, "pendant l'incantation, le jeu refuserait le changement : il attend")
  env.WoW.Fire("UNIT_SPELLCAST_STOP", "target")
  env.WoW.RunTimers()
  T.eq(env.WoW.equipped[14], 9996, "l'incantation d'un autre ne compte pas")
  env.WoW.casting = nil
  env.WoW.Fire("UNIT_SPELLCAST_STOP", "player")
  env.WoW.RunTimers()
  T.eq(env.WoW.equipped[14], 9999, "incantation finie : ce que je portais avant revient")
  T.eq(ns.Character().before[14], nil)
end

tests["monture: une incantation interrompue ou canalisée relance aussi l'échange"] = function()
  local env = T.load("enUS", { sets = { FOREST = { 19120 } }, mountList = { 9996 } })
  env.WoW.Give(19120, 13)
  env.WoW.Give(9999, 14)
  env.WoW.Give(9996)
  Mount(env, true)
  T.eq(env.WoW.equipped[14], 9996)
  env.WoW.channeling = "Herb Gathering"
  Mount(env, false)
  T.eq(env.WoW.equipped[14], 9996)
  env.WoW.channeling = nil
  env.WoW.Fire("UNIT_SPELLCAST_CHANNEL_STOP", "player")
  env.WoW.RunTimers()
  T.eq(env.WoW.equipped[14], 9999)

  Mount(env, true)
  env.WoW.casting = "Mining"
  Mount(env, false)
  env.WoW.casting = nil
  env.WoW.Fire("UNIT_SPELLCAST_INTERRUPTED", "player")
  env.WoW.RunTimers()
  T.eq(env.WoW.equipped[14], 9999)
end

tests["monture: priorité sur le terrain quand les deux veulent les deux emplacements"] = function()
  local env = T.load("enUS", { sets = { FOREST = { 19120, 270226 } }, mountList = { 9996, 9999 } })
  env.WoW.Give(19120, 13)
  env.WoW.Give(270226, 14)
  env.WoW.Give(9996)
  env.WoW.Give(9999)
  Mount(env, true)
  local worn = { [env.WoW.equipped[13]] = true, [env.WoW.equipped[14]] = true }
  T.ok(worn[9996] and worn[9999], "les deux bijoux de monture")
  Mount(env, false)
  worn = { [env.WoW.equipped[13]] = true, [env.WoW.equipped[14]] = true }
  T.ok(worn[19120] and worn[270226], "les bijoux du terrain reviennent")
end

tests["monture: case décochée, rien ne change ; /biome equip l'applique"] = function()
  local env = T.load("enUS", { autoMount = false, mountList = { 9996 } })
  env.WoW.Give(9999, 13)
  env.WoW.Give(9996)
  Mount(env, true)
  T.eq(env.WoW.equipped[13], 9999)
  env.WoW.Slash("/biome equip")
  T.eq(env.WoW.equipped[13], 9996)
end

tests["eau: décochée par défaut, puis équipée après 1,5 s dans l'eau"] = function()
  local env, ns = T.load("enUS", { waterList = { 9996 } })
  T.eq(ns.db.autoWater, false)
  env.WoW.Give(9999, 13)
  env.WoW.Give(9996)
  env.WoW.swimming = true
  env.WoW.Tick(2)
  T.eq(env.WoW.equipped[13], 9999, "automatisation de l'eau désactivée")
  ns.db.autoWater = true
  env.WoW.swimming = false
  env.WoW.Tick(2)
  env.WoW.swimming = true
  env.WoW.Tick(1)
  T.eq(env.WoW.equipped[13], 9999, "pas avant 1,5 s")
  env.WoW.Tick(1)
  T.eq(env.WoW.equipped[13], 9996)
  env.WoW.swimming = false
  env.WoW.Tick(2)
  T.eq(env.WoW.equipped[13], 9999, "en sortant de l'eau, l'ancien bijou revient")
end

tests["eau: en combat, l'échange attend la fin du combat"] = function()
  local env = T.load("enUS", { autoWater = true, waterList = { 9996 } })
  env.WoW.Give(9999, 13)
  env.WoW.Give(9996)
  env.WoW.inCombat = true
  env.WoW.swimming = true
  env.WoW.Tick(2)
  T.eq(env.WoW.equipped[13], 9999)
  env.WoW.inCombat = false
  env.WoW.Fire("PLAYER_REGEN_ENABLED")
  T.eq(env.WoW.equipped[13], 9996)
end

tests["zone: décochée par défaut ; cochée, le bâton s'équipe dans sa zone"] = function()
  local env, ns = T.load("enUS", { zoneList = { 2042 } })
  T.eq(ns.db.autoZone, false)
  env.WoW.Give(9994, 16)
  env.WoW.Give(2042)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(env.WoW.equipped[16], 9994, "automatisation de la zone désactivée")
  ns.db.autoZone = true
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.eq(env.WoW.equipped[16], 9994, "pas hors de ses zones")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(env.WoW.equipped[16], 2042)
end

tests["monture: un objet lié à un lieu ne s'équipe que là"] = function()
  local env = T.load("enUS", { mountList = { 274648, 11122 } })
  env.WoW.Give(9999, 13)
  env.WoW.Give(9996, 14)
  env.WoW.Give(274648)
  env.WoW.Give(11122)
  Mount(env, true)
  local function Worn(id) return env.WoW.equipped[13] == id or env.WoW.equipped[14] == id end
  T.ok(Worn(11122), "la carotte partout")
  T.ok(not Worn(274648), "la Rose du désert hors du désert : non")
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.ok(Worn(274648) and Worn(11122), "dans le désert : les deux")
end

tests["infobulle: objet de monture actif en monture"] = function()
  local env = T.load()
  T.eq(env.WoW.ItemTooltip(11122), "Inactive here (Mount)")
  T.eq(env.WoW.ItemTooltip(274648), "Inactive here (Mount, Desert)", "la condition est dite")
  Mount(env, true)
  T.eq(env.WoW.ItemTooltip(11122), "Active here (Mount)")
  T.eq(env.WoW.ItemTooltip(274648), "Inactive here (Mount, Desert)", "en monture hors du désert")
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.eq(env.WoW.ItemTooltip(274648), "Active here (Mount, Desert)")
  T.eq(env.WoW.ItemTooltip(284266), "Inactive here (Mount, Winterspring)", "condition de zone")
  T.eq(env.WoW.ItemTooltip(19120), "Inactive here", "objet de terrain : inchangé")
end

tests["migration: objet de monture rangé dans une liste de terrain"] = function()
  local _, ns = T.load("enUS", { sets = { DESERT = { 274648, 277844 }, FOREST = { 7052 } }, mountList = { 11122 } })
  T.eq(#ns.db.sets.DESERT, 1, "la Rose du désert quitte la liste Désert")
  T.eq(ns.db.sets.DESERT[1], 277844, "les vrais objets de terrain restent")
  T.eq(table.concat(ns.db.mountList, " "), "11122 274648", "elle rejoint la liste Monture")
  T.eq(#ns.db.sets.FOREST, 0)
  T.eq(ns.db.waterList[1], 7052, "un objet d'eau rejoint la liste Eau")
end

tests["migration: rien à déplacer pour une nouvelle installation"] = function()
  local _, ns = T.load()
  T.eq(#ns.db.mountList, 0)
  T.eq(#ns.db.waterList, 0)
end

tests["options: objets connus d'eau et de monture en tête de grille"] = function()
  local env, ns = T.load("enUS", { autoEquip = false })
  env.WoW.Give(9999)
  env.WoW.Give(11122)
  ns.ToggleOptions()
  ns.SelectOptionsTab(2)
  local f = ns.GetOptionsFrame()
  env.WoW.Click(f.categories[4])
  T.eq(f.grid.cells[1].id, 7052, "objets d'eau connus d'abord")
  T.eq(f.grid.cells[1].icon:IsDesaturated(), true, "pas possédé : grisé")
  local shown = {}
  for _, cell in ipairs(f.grid.cells) do
    if cell:IsShown() then shown[cell.id] = true end
  end
  T.ok(not shown[9999] and not shown[11122], "rien d'autre que les objets d'eau")
  env.WoW.Click(f.categories[5])
  T.eq(f.grid.cells[1].id, 11122, "objet de monture possédé en premier")
  T.eq(f.grid.cells[1].icon:IsDesaturated(), false)
  for _, cell in ipairs(f.grid.cells) do
    if cell:IsShown() then T.ok(ns.MOUNT_ITEMS[cell.id], tostring(cell.id) .. " : pas un objet de monture") end
  end
  ns.db.mountList = { 9999 }
  ns.RefreshOptions()
  T.ok(Cell(f.grid, 9999), "une entrée déjà dans la liste reste visible pour pouvoir la retirer")
end

tests["fenêtre: icônes Eau et Monture, sections dans l'ordre"] = function()
  local env, ns = T.load("enUS", { displayMode = "DETAILED", waterList = { 9996 }, mountList = { 9999 } })
  env.WoW.Give(19120)
  env.WoW.Give(2042)
  env.WoW.Give(9996)
  env.WoW.Give(9999)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local b, list = ns.GetBanner(), ns.GetItemsFrame()
  local s = list.sections
  T.ok(s.TERRAIN.label:IsShown() and s.ZONE.label:IsShown())
  T.ok(not s.WATER.label:IsShown() and not s.MOUNT.label:IsShown(), "pas dans l'eau ni en monture")
  T.eq(s.TERRAIN.rows[1].item.id, 19120)
  T.eq(s.ZONE.rows[1].item.id, 2042, "le bâton dans la section Zone")
  T.ok(not s.TERRAIN.rows[2] or not s.TERRAIN.rows[2]:IsShown(), "plus mêlé aux objets de terrain")
  T.ok(not b.icons[2]:IsShown())

  Mount(env, true)
  env.WoW.swimming = true
  env.WoW.Tick(2)
  T.eq(b.icons[2].tex:GetTexture(), ns.STATES.WATER.icon)
  T.eq(b.icons[2].label, "Water")
  T.eq(b.icons[3].tex:GetTexture(), ns.STATES.MOUNT.icon)
  T.eq(b.icons[3].label, "Mount")
  T.ok(s.WATER.label:IsShown() and s.MOUNT.label:IsShown())
  T.eq(s.WATER.label:GetText(), "Water")
  T.eq(s.MOUNT.label:GetText(), "Mount")
  local function Top(section) return section.label._points.TOPLEFT[3] end
  T.ok(Top(s.TERRAIN) > Top(s.ZONE) and Top(s.ZONE) > Top(s.WATER) and Top(s.WATER) > Top(s.MOUNT),
    "Terrain, Zone, Eau, Monture")

  Mount(env, false)
  env.WoW.swimming = false
  env.WoW.Tick(2)
  T.ok(not b.icons[2]:IsShown())
  T.ok(not s.WATER.label:IsShown() and not s.MOUNT.label:IsShown())
end

return tests
