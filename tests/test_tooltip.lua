local T = ...
local tests = {}

tests["infobulle: actif ou inactif selon le biome"] = function()
  local env = T.load()
  env.WoW.SetPlace("Duskwood", "Darkshire")
  T.eq(env.WoW.ItemTooltip(11302), "Active here (Haunted)")
  T.eq(env.WoW.ItemTooltip(12930), "Inactive here")
  T.eq(env.WoW.ItemTooltip(6948), "", "objet hors table : pas de ligne")
end

tests["infobulle: couleurs"] = function()
  local env = T.load()
  env.WoW.SetPlace("Duskwood", "Darkshire")
  env.WoW.ItemTooltip(11302)
  T.contains(env.GameTooltip._lines[2], "|cff40c040")
  env.WoW.ItemTooltip(12930)
  T.contains(env.GameTooltip._lines[2], "|cff808080")
end

tests["infobulle: objet lié à des zones"] = function()
  local env = T.load()
  env.WoW.SetPlace("Westfall", "Sentinel Hill")
  T.eq(env.WoW.ItemTooltip(2042), "Active here (Westfall)")
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.eq(env.WoW.ItemTooltip(2042), "Inactive here")
end

tests["infobulle: client français"] = function()
  local env = T.load("frFR")
  env.WoW.SetPlace("Forêt d'Elwynn", "Comté-de-l'Or")
  T.eq(env.WoW.ItemTooltip(19120), "Actif ici (Forêt et prairie)")
end

tests["infobulle: toujours affichée, plus d'option"] = function()
  local env, ns = T.load("enUS", { tooltip = false })
  T.eq(ns.db.tooltip, nil, "ancien réglage effacé")
  T.eq(env.WoW.ItemTooltip(19120), "Active here (Forest and Grassland)")
  ns.ToggleOptions()
  for _, cb in ipairs(ns.GetOptionsFrame().checks) do
    T.ok(cb.key ~= "tooltip", "plus de case pour la ligne d'infobulle")
  end
  T.ok(not env.WoW.Texts(ns.GetOptionsFrame()):find("General", 1, true), "plus de section Général")
end

tests["infobulle: identifiant secret, pas de ligne"] = function()
  local env = T.load()
  env.WoW.secrets[19120] = true
  T.eq(env.WoW.ItemTooltip(19120), "")
end

return tests
