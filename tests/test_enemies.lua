local T = ...
local tests = {}

local SEAL, MARK, TIGERBANE = 13209, 23206, 1465

local function Cell(grid, id)
  for _, cell in ipairs(grid.cells) do
    if cell:IsShown() and cell.id == id then return cell end
  end
end

tests["options: onglet Ennemis, une liste par type"] = function()
  local env, ns = T.load("enUS", { autoEquip = false, gridShowMissing = false })
  env.WoW.Give(SEAL)
  env.WoW.Give(MARK)
  env.WoW.Give(TIGERBANE)
  ns.ToggleOptions()
  ns.SelectOptionsTab(2)
  local f = ns.GetOptionsFrame()
  T.ok(not f.enemyButtons[1]:IsShown(), "seulement dans l'onglet Ennemis")
  env.WoW.Click(f.categories[2])
  T.ok(f.categories[2].line:IsShown())
  T.ok(not f.setButtons[1]:IsShown(), "pas d'icônes de terrain")
  T.eq(#f.enemyButtons, 8)
  T.eq(f.enemyButtons[6].icon:GetTexture(), ns.CREATURES.UNDEAD.icon)
  T.ok(f.categoryAuto:IsShown())
  T.eq(f.categoryAuto.label:GetText(), "Equip items against enemies automatically")
  T.eq(f.categoryAuto:GetChecked(), false, "décochée par défaut")
  local function Top(w) return w._point[5] or w._point[3] end
  T.ok(Top(f.enemyButtons[1]) < Top(f.categoryAuto), "les types sous la case")
  T.eq(f.setLabel:GetText(), "List: Beast")
  T.ok(Cell(f.grid, TIGERBANE) and not Cell(f.grid, SEAL))

  env.WoW.Click(f.enemyButtons[6])
  T.eq(f.setLabel:GetText(), "List: Undead")
  T.ok(f.enemyButtons[6].border:IsShown() and not f.enemyButtons[1].border:IsShown())
  T.ok(Cell(f.grid, SEAL) and Cell(f.grid, MARK) and not Cell(f.grid, TIGERBANE))
  env.WoW.Click(Cell(f.grid, SEAL))
  T.eq(ns.db.sets.UNDEAD[1], SEAL)
  T.eq(Cell(f.grid, SEAL).rank:GetText(), "1")

  env.WoW.Click(f.enemyButtons[3])
  T.ok(Cell(f.grid, MARK), "Mark of the Champion aussi contre les démons")
  env.WoW.Click(f.enemyButtons[8])
  T.contains(f.grid.counter:GetText(), "You have none of the items against this type.")
  ns.db.gridShowMissing = true
  ns.RefreshOptions()
  T.ok(f.grid.cells[1]:IsShown(), "objets manquants affichés")
  T.ok(f.grid.cells[1].icon._desaturated, "manquant : grisé")
end

tests["équipement: liste Ennemis, automatique si la case est cochée"] = function()
  local env, ns = T.load("enUS", { sets = { UNDEAD = { SEAL } } })
  T.eq(ns.db.autoEnemy, false)
  env.WoW.Give(9999, 13)
  env.WoW.Give(SEAL)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  T.eq(env.WoW.equipped[13], 9999, "case décochée : rien")
  env.WoW.Slash("/biome equip")
  T.ok(env.WoW.equipped[13] == SEAL or env.WoW.equipped[14] == SEAL, "/biome equip met la liste")

  local env2, ns2 = T.load("enUS", { autoEnemy = true, sets = { UNDEAD = { SEAL } } })
  env2.WoW.Give(SEAL)
  env2.WoW.SetPlace("Mulgore", "")
  T.eq(env2.WoW.equipped[13], nil, "pas de morts-vivants ici")
  env2.WoW.SetPlace("Duskwood", "Darkshire")
  T.eq(env2.WoW.equipped[13], SEAL)
  T.eq(ns2.Character().override[13], nil, "pas une dérogation")

  local env3 = T.load("enUS", { autoEnemy = true, sets = { UNDEAD = { SEAL } } })
  env3.WoW.Give(SEAL)
  env3.WoW.SetPlace("Mulgore", "")
  env3.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(env3.WoW.equipped[13], SEAL, "un type peu présent suffit")
end

tests["équipement: Ennemis passe devant les terrains"] = function()
  local env = T.load("enUS", {
    autoEnemy = true,
    sets = { UNDEAD = { SEAL }, FOREST = { 19120, 270226 } },
  })
  env.WoW.Give(19120)
  env.WoW.Give(270226)
  env.WoW.Give(SEAL)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  local worn = { env.WoW.equipped[13], env.WoW.equipped[14] }
  table.sort(worn)
  T.eq(table.concat(worn, " "), SEAL .. " 19120")
  env.WoW.SetPlace("Teldrassil", "")
  worn = { env.WoW.equipped[13], env.WoW.equipped[14] }
  table.sort(worn)
  T.eq(table.concat(worn, " "), "19120 270226", "plus de morts-vivants : la Forêt reprend l'emplacement")
end

return tests
