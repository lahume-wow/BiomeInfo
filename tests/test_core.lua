local T = ...
local tests = {}
local SLASH = "/" .. T.ADDON:lower()

tests["core: version 'dev' depuis le dépôt"] = function()
  local env, ns = T.load()
  T.eq(ns.VERSION, "dev")
  env.WoW.ClearChat()
  env.WoW.Slash(SLASH .. " version")
  T.contains(env.WoW.Chat(), "Version: dev")
end

tests["core: aide et commande inconnue"] = function()
  local env = T.load()
  env.WoW.ClearChat()
  env.WoW.Slash(SLASH .. " nimportequoi")
  local chat = env.WoW.Chat()
  T.contains(chat, "Unknown command: nimportequoi")
  T.contains(chat, SLASH .. " options")
end

tests["core: réglages par défaut et réglages existants conservés"] = function()
  local _, ns = T.load()
  T.eq(ns.db.chatMessages, true)
  local keys = {}
  for k, v in pairs(ns.DEFAULTS) do
    if v == true and k ~= "chatMessages" then keys[#keys + 1] = k end
  end
  table.sort(keys)
  local key = keys[1] or "chatMessages"
  local _, ns2 = T.load("enUS", { [key] = false })
  T.eq(ns2.db[key], false, "un réglage du joueur ne doit pas être écrasé")
end

tests["core: Log masqué si l'option est décochée, Print toujours affiché"] = function()
  local env, ns = T.load()
  ns.db.chatMessages = false
  env.WoW.ClearChat()
  ns.Log("courant")
  ns.Print("important")
  local chat = env.WoW.Chat()
  T.ok(not chat:find("courant", 1, true), "Log aurait dû être masqué")
  T.contains(chat, "important")
end

tests["core: une erreur dans un événement est signalée sans tout casser"] = function()
  local env, ns = T.load()
  ns.On("TEST_EVENT", function() error("boum") end)
  local called = false
  ns.On("TEST_EVENT", function() called = true end)
  env.WoW.ClearChat()
  env.WoW.Fire("TEST_EVENT")
  T.contains(env.WoW.Chat(), "boum")
  T.ok(called, "le gestionnaire suivant doit quand même être appelé")
end

tests["options: ouverture, case liée au réglage"] = function()
  local env, ns = T.load()
  env.WoW.Slash(SLASH .. " options")
  local f = ns.GetOptionsFrame()
  T.ok(f and f:IsShown(), "la fenêtre doit être ouverte")
  T.contains(f.title:GetText(), "dev")
  local cb = f.checks[1]
  local before = ns.db[cb.key] and true or false
  T.eq(cb:GetChecked(), before)
  env.WoW.Click(cb)
  T.eq(ns.db[cb.key], not before)
  for _, check in ipairs(f.checks) do
    if check:IsVisible() then
      local y = select(5, check:GetPoint(1))
      T.ok(f:GetHeight() >= -y + 24, "la hauteur doit suivre le contenu")
    end
  end
end

tests["options: curseur lié au réglage, clé des cases"] = function()
  local _, ns = T.load()
  local changed
  ns.DefineOptions(function(o)
    o:Checkbox("chatMessages", "x")
    o:Slider("size", "Size", 10, 20, 2, { onChange = function(v) changed = v end })
    o:Hint("hint")
  end)
  ns.db.size = 12
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  T.eq(f.checks[1].key, "chatMessages")
  local slider = f.sliders.size
  T.eq(slider:GetValue(), 12)
  slider:SetValue(15)
  T.eq(ns.db.size, 16, "arrondi au pas")
  T.eq(changed, 16)
  T.eq(slider.valueText:GetText(), "16")
end

tests["options: sélecteur à flèches et format du curseur"] = function()
  local env, ns = T.load()
  local changed
  ns.DefineOptions(function(o)
    o:Choice("mode", "Mode", { { value = "a", text = "A" }, { value = "b", text = "B" } },
      { onChange = function(v) changed = v end })
    o:Slider("size", "Size", 50, 200, 5, { format = function(v) return v .. "%" end })
  end)
  ns.db.mode, ns.db.size = "a", 100
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  local choice = f.choices.mode
  T.eq(choice.value:GetText(), "A")
  env.WoW.Click(choice.next)
  T.eq(ns.db.mode, "b")
  T.eq(changed, "b")
  T.eq(choice.value:GetText(), "B")
  env.WoW.Click(choice.next)
  T.eq(ns.db.mode, "a", "retour au début")
  env.WoW.Click(choice.prev)
  T.eq(ns.db.mode, "b", "en arrière, va à la fin")
  T.eq(f.sliders.size.valueText:GetText(), "100%")
end

tests["options: une option grisée dit pourquoi, au survol de la case ou du libellé"] = function()
  local env, ns = T.load()
  local function On() return ns.db.chatMessages end
  ns.DefineOptions(function(o)
    o:Checkbox("chatMessages", "Messages")
    o:Checkbox("extra", "Extra", "Some help", { enabled = On, disabledTip = "Turn on Messages first." })
    o:Slider("size", "Size", 10, 20, 2, { enabled = On, disabledTip = function() return "Needs messages." end })
  end)
  ns.db.chatMessages, ns.db.size = false, 12
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  local box = f.checks[2]
  T.ok(not box:IsEnabled())
  T.eq(box._motionWhileDisabled, true, "le survol marche même grisée")
  box._scripts.OnEnter(box)
  T.contains(env.WoW.TooltipText(), "Some help")
  T.contains(env.WoW.TooltipText(), "Turn on Messages first.")
  box.labelHover._scripts.OnEnter(box.labelHover)
  T.contains(env.WoW.TooltipText(), "Turn on Messages first.")
  local slider = f.sliders.size
  slider.labelHover._scripts.OnEnter(slider.labelHover)
  T.contains(env.WoW.TooltipText(), "Needs messages.")
  env.WoW.Click(f.checks[1])
  box._scripts.OnEnter(box)
  T.ok(not env.WoW.TooltipText():find("Turn on", 1, true), "active : plus de raison")
  T.eq(f.checks[1].labelHover, nil, "sans infobulle, rien à survoler")
end

tests["options: curseur grisé tant que sa case est décochée"] = function()
  local env, ns = T.load()
  ns.DefineOptions(function(o)
    o:Checkbox("chatMessages", "x")
    o:Slider("size", "Size", 10, 20, 2, { enabled = function() return ns.db.chatMessages end })
  end)
  ns.db.chatMessages, ns.db.size = false, 12
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  local slider = f.sliders.size
  T.ok(not slider:IsEnabled(), "curseur inactif")
  T.eq(select(1, slider.label:GetTextColor()), 0.5, "libellé gris")
  env.WoW.Click(f.checks[1])
  T.ok(slider:IsEnabled(), "la case cochée le réactive")
  T.eq(select(1, slider.label:GetTextColor()), 1)
end

tests["options: liste déroulante"] = function()
  local env, ns = T.load()
  local changed, previewed = nil, 0
  local choices = {}
  for i = 1, 12 do choices[i] = { value = "v" .. i, text = "Choice " .. i } end
  ns.DefineOptions(function(o)
    o:Dropdown("pick", "Pick", function() return choices end, {
      rows = 5,
      onChange = function(v) changed = v end,
      preview = function() previewed = previewed + 1 end,
    })
  end)
  ns.db.pick = "v8"
  ns.ToggleOptions()
  local dropdown = ns.GetOptionsFrame().dropdowns.pick
  T.eq(dropdown.button:GetText(), "Choice 8")
  env.WoW.Click(dropdown.button)
  T.ok(dropdown.menu:IsShown())
  T.eq(dropdown.rows[1].text:GetText(), "Choice 8", "la liste s'ouvre sur le choix actuel")
  T.ok(dropdown.rows[1].check:IsShown())
  T.ok(previewed > 0, "aperçu de chaque ligne")
  dropdown.menu:GetScript("OnMouseWheel")(dropdown.menu, -5)
  T.eq(dropdown.rows[1].text:GetText(), "Choice 8", "pas plus loin que la fin")
  dropdown.menu:GetScript("OnMouseWheel")(dropdown.menu, 2)
  T.eq(dropdown.rows[1].text:GetText(), "Choice 6")
  env.WoW.Click(dropdown.rows[2])
  T.eq(ns.db.pick, "v7")
  T.eq(changed, "v7")
  T.ok(not dropdown.menu:IsShown())
  T.eq(dropdown.button:GetText(), "Choice 7")
end

tests["options: liste déroulante liée par get et set"] = function()
  local env, ns = T.load()
  local stored = { pick = "b" }
  ns.DefineOptions(function(o)
    o:Dropdown("other", "Other", { { value = "a", text = "A" }, { value = "b", text = "B" } }, {
      get = function() return stored.pick end,
      set = function(v) stored.pick = v end,
    })
  end)
  ns.ToggleOptions()
  local dropdown = ns.GetOptionsFrame().dropdowns.other
  T.eq(dropdown.button:GetText(), "B")
  env.WoW.Click(dropdown.button)
  T.ok(dropdown.rows[2].check:IsShown())
  env.WoW.Click(dropdown.rows[1])
  T.eq(stored.pick, "a")
  T.eq(ns.db.other, nil, "rien dans les réglages communs")
  T.eq(dropdown.button:GetText(), "A")
end

tests["options: menu accroché à un bouton libre"] = function()
  local env, ns = T.load()
  local stored, changed = "b", nil
  local button, menu
  ns.DefineOptions(function(o)
    o:Custom(30, function(page, y, x)
      button = env.CreateFrame("Button", nil, page)
      button:SetPoint("TOPLEFT", x, y)
      menu = ns.AttachMenu(button, function() return { { value = "a", text = "A" }, { value = "b", text = "B" } } end, {
        get = function() return stored end,
        set = function(v) stored = v end,
        onChange = function(v) changed = v end,
      })
    end)
  end)
  ns.ToggleOptions()
  T.eq(menu.Selected().text, "B")
  T.eq(menu.menu:GetParent(), button:GetParent(), "le menu vit avec le bouton")
  env.WoW.Click(button)
  T.ok(menu.menu:IsShown())
  T.ok(menu.rows[2].check:IsShown())
  env.WoW.Click(menu.rows[1])
  T.eq(stored, "a")
  T.eq(changed, "a")
  T.ok(not menu.menu:IsShown())
  T.eq(menu.Selected().text, "A")
  menu.Open()
  T.ok(menu.menu:IsShown())
  menu.Open()
  T.ok(not menu.menu:IsShown(), "un second appel referme")
end

tests["options: élément libre de hauteur variable"] = function()
  local _, ns = T.load()
  local height = 100
  ns.DefineOptions(function(o)
    o:Checkbox("a", "A")
    o:Custom(100, function() return function() return height end end)
    o:Checkbox("b", "B")
    o:Column()
    o:Checkbox("c", "C")
  end)
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  local a, b, c = f.checks[1], f.checks[2], f.checks[3]
  local function Y(w) return select(5, w:GetPoint(1)) end
  local ya, yb, yc, full = Y(a), Y(b), Y(c), f:GetHeight()
  height = 40
  ns.RefreshOptions()
  T.eq(Y(b), yb + 60, "les éléments suivants remontent")
  T.eq(Y(a), ya, "ceux d'avant restent")
  T.eq(Y(c), yc, "l'autre colonne ne bouge pas")
  T.eq(f:GetHeight(), full - 60, "la fenêtre suit")
  height = 120
  ns.RefreshOptions()
  T.eq(Y(b), yb - 20)
  T.eq(f:GetHeight(), full + 20)
end

tests["options: colonnes"] = function()
  local _, ns = T.load()
  local customX
  ns.DefineOptions(function(o)
    o:Checkbox("a", "A")
    o:Checkbox("b", "B")
    o:Column()
    o:Checkbox("c", "C")
    o:Custom(10, function(_, _, x) customX = x end)
  end, { columnWidth = 200 })
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  T.eq(f:GetWidth(), 400, "deux colonnes de 200")
  T.eq(f.checks[3]._point[2], 216, "la case suit la colonne")
  T.eq(f.checks[3]._point[3], f.checks[1]._point[3], "en haut de la colonne")
  T.eq(customX, 200)
  T.eq(f:GetHeight(), 30 + 48 + 16, "hauteur de la plus longue colonne")
end

tests["options: onglets"] = function()
  local env, ns = T.load()
  ns.DefineOptions(function(o)
    o:Tab("First")
    o:Checkbox("a", "A")
    o:Column()
    o:Checkbox("b", "B")
    o:Tab("Second")
    o:Checkbox("c", "C")
    o:Checkbox("d", "D")
    o:Checkbox("e", "E")
  end, { columnWidth = 200 })
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  T.eq(#f.tabs, 2)
  T.eq(f.tabs[1].button.text:GetText(), "First")
  T.eq(f.tabs[2].button.text:GetText(), "Second")
  local a, c = f.checks[1], f.checks[3]
  T.eq(a:GetParent(), f.tabs[1].page)
  T.eq(c:GetParent(), f.tabs[2].page)
  T.ok(a:IsVisible() and not c:IsVisible(), "seule la première page est affichée")
  T.eq(f:GetWidth(), 400, "largeur de la page la plus large")
  T.eq(select(5, a:GetPoint(1)), -30 - 28, "sous la rangée d'onglets")
  local first = f:GetHeight()
  env.WoW.Click(f.tabs[2].button)
  T.ok(c:IsVisible() and not a:IsVisible())
  T.eq(f:GetHeight(), first + 48, "hauteur de la page affichée")
  ns.SelectOptionsTab(1)
  T.ok(a:IsVisible())
  T.eq(f:GetHeight(), first)
end

tests["options: sans onglet, pas de rangée d'onglets"] = function()
  local _, ns = T.load()
  ns.DefineOptions(function(o) o:Checkbox("a", "A") end)
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  T.eq(f.tabs, nil)
  T.eq(select(5, f.checks[1]:GetPoint(1)), -30)
end

tests["options: élément libre et liste choisie par get"] = function()
  local env, ns = T.load()
  local lists, current, refreshed, page, customY = { a = {}, b = {} }, "a", 0, nil, nil
  ns.DefineOptions(function(o)
    o:Custom(30, function(parent, y)
      page, customY = parent, y
      return function() refreshed = refreshed + 1 end
    end)
    o:List("pick", nil, { get = function() return lists[current] end })
  end)
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  T.ok(refreshed > 0, "l'élément libre est rafraîchi à l'ouverture")
  T.eq(customY, -30)
  T.eq(page:GetParent(), f, "créé dans la page de la fenêtre")
  local list = f.lists.pick
  env.WoW.Type(list.input, "x")
  current = "b"
  list.ResetScroll()
  list.Refresh()
  T.ok(not list.lines[1]:IsShown(), "la liste b est vide")
  env.WoW.Type(list.input, "y")
  T.eq(lists.a[1], "x")
  T.eq(lists.b[1], "y")
  T.eq(#lists.a, 1)
end

return tests
