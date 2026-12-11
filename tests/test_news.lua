local T = ...
local tests = {}

local function Settings()
  return { iconSize = 24, fontSize = 12 }
end

local function Open(ns)
  ns.ToggleOptions()
  return ns.GetOptionsFrame(), ns.GetNewsTab()
end

tests["nouveautés: diaporama, une diapositive à la fois"] = function()
  local env, ns = T.load("enUS", Settings())
  local f, news = Open(ns)
  local slides = ns.NEWS.slides
  T.ok(#slides >= 2)
  T.eq(news.header:GetText(), "What's new in " .. ns.NEWS.version)
  T.eq(news.title:GetText(), slides[1].title)
  T.eq(news.text:GetText(), slides[1].text)
  T.eq(news.counter:GetText(), "1 of " .. #slides)
  T.ok(news.stages[1]:IsShown() and not news.stages[2]:IsShown(), "une scène à la fois")
  env.WoW.Click(news.next)
  T.eq(news.state.index, 2)
  T.eq(news.title:GetText(), slides[2].title)
  T.eq(news.counter:GetText(), "2 of " .. #slides)
  T.eq(news.card:GetAlpha(), 0, "la diapositive arrive en glissant")
  T.eq(news.card._points.TOP[4], 40)
  news.root._scripts.OnUpdate(news.root, 0.3)
  T.eq(news.card:GetAlpha(), 1)
  T.eq(news.card._points.TOP[4], 0)
  env.WoW.Click(news.prev)
  env.WoW.Click(news.prev)
  T.eq(news.state.index, #slides, "avant la première : la dernière")
  T.eq(news.card._points.TOP[4], -40, "elle arrive de l'autre côté")
  local r, g = news.dots[#slides]:GetVertexColor()
  T.eq(g, 0.82, "le point de la diapositive affichée en doré")
  T.eq(f.tabs[4].page, news.root:GetParent())
end

tests["nouveautés: chaque scène s'anime sans erreur"] = function()
  local _, ns = T.load("enUS", Settings())
  local _, news = Open(ns)
  for i = 1, #ns.NEWS.slides do
    news.Show(i, 1)
    for _ = 1, 40 do news.root._scripts.OnUpdate(news.root, 0.17) end
    T.ok(news.stages[i]:IsShown())
  end
end

tests["nouveautés: Essayer ouvre le bon onglet et fait clignoter le réglage"] = function()
  local env, ns = T.load("enUS", Settings())
  local f, news = Open(ns)
  local index
  for i, slide in ipairs(ns.NEWS.slides) do
    if slide.tab == "DISPLAY" and slide.focus == "grow" then index = i end
  end
  T.ok(index, "la diapositive de la disposition")
  news.Show(index)
  T.ok(news.try:IsShown())
  T.eq(news.try:GetText(), "Try it")
  env.WoW.Click(news.try)
  T.ok(f.tabs[2].page:IsShown(), "l'onglet Affichage est ouvert")
  local row = ns.GetLayoutTab().grow
  local flasher
  for _, frame in ipairs(env.WoW.frames) do
    if frame._scripts.OnUpdate and frame.targets then flasher = frame end
  end
  T.ok(flasher and flasher:IsShown())
  flasher._scripts.OnUpdate(flasher, 0.25)
  T.ok(row.label:GetAlpha() < 1, "le réglage clignote")
  flasher._scripts.OnUpdate(flasher, 2)
  T.eq(row.label:GetAlpha(), 1, "puis redevient normal")
  for i, slide in ipairs(ns.NEWS.slides) do
    if slide.focus then
      local targets = 0
      news.Show(i)
      env.WoW.Click(news.try)
      for _, widget in ipairs(flasher.targets) do if widget then targets = targets + 1 end end
      T.ok(targets > 0, "la diapositive " .. slide.id .. " montre un réglage qui existe")
    end
  end
  ns.db.layout = "WINDOW"
  ns.RefreshOptions()
  local reading = ns.GetLayoutTab().reading[1]
  T.ok(reading:GetAlpha() < 1)
  flasher.targets = { reading }
  flasher.t = 0
  flasher:Show()
  flasher._scripts.OnUpdate(flasher, 2)
  T.ok(reading:GetAlpha() < 1, "une vignette grisée le reste après le clignotement")
  for i, slide in ipairs(ns.NEWS.slides) do
    if not slide.tab then
      news.Show(i)
      T.ok(not news.try:IsShown(), "pas de bouton sans réglage à montrer")
    end
  end
end

local function SlideIndex(ns, id)
  for i, slide in ipairs(ns.NEWS.slides) do
    if slide.id == id then return i end
  end
end

local function Slide(ns, slide)
  local index = SlideIndex(ns, slide.id)
  if index then return index end
  ns.NEWS.slides[#ns.NEWS.slides + 1] = slide
  return #ns.NEWS.slides
end

tests["nouveautés: le raccourci en un bouton ouvre les raccourcis du jeu"] = function()
  local env, ns = T.load("enUS", Settings())
  local index = Slide(ns, { id = "BINDINGS", scene = "swap", tab = "KEYBINDINGS", title = "Keys", text = "One key" })
  local f, news = Open(ns)
  news.Show(index)
  T.ok(not news.try:IsShown(), "sans le menu des raccourcis, pas de bouton")
  local opened
  env.Settings = { KEYBINDINGS_CATEGORY_ID = 42, OpenToCategory = function(id) opened = id end }
  news.Show(index)
  T.ok(news.try:IsShown(), "avec lui, Essayer")
  env.WoW.Click(news.try)
  T.eq(opened, 42, "les raccourcis du jeu s'ouvrent")
  T.ok(not f:IsShown(), "les options s'effacent pour laisser la place")
end

tests["nouveautés: les couleurs font clignoter la couleur du fond"] = function()
  local env, ns = T.load("enUS", Settings())
  local index = Slide(ns, { id = "COLORS", scene = "colors", tab = "DISPLAY", focus = "bgColor", title = "Colors",
    text = "Colors" })
  local f, news = Open(ns)
  news.Show(index)
  env.WoW.Click(news.try)
  T.ok(f.tabs[2].page:IsShown(), "l'onglet Affichage")
  local swatch = ns.ColorSwatch("bgColor")
  local flasher
  for _, frame in ipairs(env.WoW.frames) do
    if frame._scripts.OnUpdate and frame.targets then flasher = frame end
  end
  flasher._scripts.OnUpdate(flasher, 0.25)
  T.ok(swatch:GetAlpha() < 1 and swatch.label:GetAlpha() < 1, "la couleur du fond clignote")
end

tests["nouveautés: l'onglet scintille jusqu'à la première visite"] = function()
  local env, ns = T.load("enUS", Settings())
  local f, news = Open(ns)
  T.ok(news.glow and news.glow:IsShown(), "l'onglet brille")
  T.ok(news.glow:GetParent() == f.tabs[4].button)
  news.glow._scripts.OnUpdate(news.glow, 0.4)
  env.WoW.Click(f.tabs[4].button)
  T.eq(ns.db.newsSeen, ns.NEWS.version)
  T.ok(not news.glow:IsShown(), "vu : il s'éteint")
  local _, seen = T.load("enUS", { newsSeen = ns.NEWS.version })
  local _, seenNews = Open(seen)
  T.ok(not seenNews.glow:IsShown(), "déjà vu pour cette version : pas de scintillement")
  local _, older = T.load("enUS", { newsSeen = "0.1.0" })
  local _, olderNews = Open(older)
  T.ok(olderNews.glow:IsShown(), "nouvelle version : il brille de nouveau")
end

tests["nouveautés: un message à l'écran une fois après la mise à jour"] = function()
  local env, ns = T.load("enUS", Settings())
  env.WoW.RunTimers()
  local notice = ns.GetNoticeFrame()
  T.ok(notice and notice:IsShown())
  T.eq(notice.text:GetText(), ("Biome Ahead %s: %d new things to discover in the options."):format(ns.NEWS.version,
    #ns.NEWS.slides))
  T.eq(ns.db.newsAnnounced, ns.NEWS.version)
  T.ok(not env.WoW.Chat():find("new things", 1, true), "pas dans le chat")
  local fresh, freshNs = T.load("enUS")
  fresh.WoW.RunTimers()
  T.ok(not freshNs.GetNoticeFrame(), "première installation : pas de message")
  T.eq(freshNs.db.newsAnnounced, freshNs.NEWS.version)
  local again, againNs = T.load("enUS", { iconSize = 24, newsAnnounced = ns.NEWS.version })
  again.WoW.RunTimers()
  T.ok(not againNs.GetNoticeFrame(), "déjà annoncé : une seule fois")
end

return tests
