local ADDON_NAME, ns = ...

local LOCALES = {}

local function Add(locale, texts)
  LOCALES[locale] = LOCALES[locale] or {}
  for key, text in pairs(texts) do LOCALES[locale][key] = text end
end

Add("enUS", {
  HELP_TITLE = "Commands:",
  HELP_OPTIONS = "open the options window",
  HELP_VERSION = "show the addon version",
  UNKNOWN_COMMAND = "Unknown command: %s",
  VERSION = "Version: %s",
  SECTION_GENERAL = "General",
  CHAT_MESSAGES = "Show messages in the chat",
  CHAT_MESSAGES_TIP = "Notices from the addon. Errors and the replies to commands are always shown.",
  ADD = "Add",
  ALREADY_LISTED = "Already in the list.",
  LIST_EMPTY = "The list is empty.",
  SCROLL_HINT = "(scroll with the mouse wheel)",
})
Add("frFR", {
  HELP_TITLE = "Commandes :",
  HELP_OPTIONS = "ouvre la fenêtre d'options",
  HELP_VERSION = "affiche la version de l'addon",
  UNKNOWN_COMMAND = "Commande inconnue : %s",
  VERSION = "Version : %s",
  SECTION_GENERAL = "Général",
  CHAT_MESSAGES = "Afficher les messages dans le chat",
  CHAT_MESSAGES_TIP = "Avis de l'addon. Les erreurs et les réponses aux commandes restent toujours affichées.",
  ADD = "Ajouter",
  ALREADY_LISTED = "Déjà dans la liste.",
  LIST_EMPTY = "La liste est vide.",
  SCROLL_HINT = "(molette pour défiler)",
})
Add("deDE", {
  HELP_TITLE = "Befehle:",
  HELP_OPTIONS = "öffnet das Optionsfenster",
  HELP_VERSION = "zeigt die Version des Addons",
  UNKNOWN_COMMAND = "Unbekannter Befehl: %s",
  VERSION = "Version: %s",
  SECTION_GENERAL = "Allgemein",
  CHAT_MESSAGES = "Meldungen im Chat anzeigen",
  CHAT_MESSAGES_TIP = "Hinweise des Addons. Fehler und Antworten auf Befehle werden immer angezeigt.",
  ADD = "Hinzufügen",
  ALREADY_LISTED = "Bereits in der Liste.",
  LIST_EMPTY = "Die Liste ist leer.",
  SCROLL_HINT = "(mit dem Mausrad scrollen)",
})
Add("esES", {
  HELP_TITLE = "Comandos:",
  HELP_OPTIONS = "abre la ventana de opciones",
  HELP_VERSION = "muestra la versión del accesorio",
  UNKNOWN_COMMAND = "Comando desconocido: %s",
  VERSION = "Versión: %s",
  SECTION_GENERAL = "General",
  CHAT_MESSAGES = "Mostrar mensajes en el chat",
  CHAT_MESSAGES_TIP = "Avisos del accesorio. Los errores y las respuestas a los comandos se muestran siempre.",
  ADD = "Añadir",
  ALREADY_LISTED = "Ya está en la lista.",
  LIST_EMPTY = "La lista está vacía.",
  SCROLL_HINT = "(desplaza con la rueda del ratón)",
})
Add("itIT", {
  HELP_TITLE = "Comandi:",
  HELP_OPTIONS = "apre la finestra delle opzioni",
  HELP_VERSION = "mostra la versione dell'addon",
  UNKNOWN_COMMAND = "Comando sconosciuto: %s",
  VERSION = "Versione: %s",
  SECTION_GENERAL = "Generale",
  CHAT_MESSAGES = "Mostra i messaggi nella chat",
  CHAT_MESSAGES_TIP = "Avvisi dell'addon. Gli errori e le risposte ai comandi sono sempre mostrati.",
  ADD = "Aggiungi",
  ALREADY_LISTED = "Già nella lista.",
  LIST_EMPTY = "La lista è vuota.",
  SCROLL_HINT = "(scorri con la rotellina)",
})
Add("ptBR", {
  HELP_TITLE = "Comandos:",
  HELP_OPTIONS = "abre a janela de opções",
  HELP_VERSION = "mostra a versão do addon",
  UNKNOWN_COMMAND = "Comando desconhecido: %s",
  VERSION = "Versão: %s",
  SECTION_GENERAL = "Geral",
  CHAT_MESSAGES = "Mostrar mensagens no chat",
  CHAT_MESSAGES_TIP = "Avisos do addon. Erros e respostas aos comandos são sempre exibidos.",
  ADD = "Adicionar",
  ALREADY_LISTED = "Já está na lista.",
  LIST_EMPTY = "A lista está vazia.",
  SCROLL_HINT = "(role com a roda do mouse)",
})
Add("ruRU", {
  HELP_TITLE = "Команды:",
  HELP_OPTIONS = "открыть окно настроек",
  HELP_VERSION = "показать версию аддона",
  UNKNOWN_COMMAND = "Неизвестная команда: %s",
  VERSION = "Версия: %s",
  SECTION_GENERAL = "Общие",
  CHAT_MESSAGES = "Показывать сообщения в чате",
  CHAT_MESSAGES_TIP = "Уведомления аддона. Ошибки и ответы на команды показываются всегда.",
  ADD = "Добавить",
  ALREADY_LISTED = "Уже в списке.",
  LIST_EMPTY = "Список пуст.",
  SCROLL_HINT = "(прокрутка колесом мыши)",
})
Add("koKR", {
  HELP_TITLE = "명령어:",
  HELP_OPTIONS = "설정 창 열기",
  HELP_VERSION = "애드온 버전 표시",
  UNKNOWN_COMMAND = "알 수 없는 명령어: %s",
  VERSION = "버전: %s",
  SECTION_GENERAL = "일반",
  CHAT_MESSAGES = "채팅창에 메시지 표시",
  CHAT_MESSAGES_TIP = "애드온 알림. 오류와 명령어 응답은 항상 표시됩니다.",
  ADD = "추가",
  ALREADY_LISTED = "이미 목록에 있습니다.",
  LIST_EMPTY = "목록이 비어 있습니다.",
  SCROLL_HINT = "(마우스 휠로 스크롤)",
})
Add("zhCN", {
  HELP_TITLE = "命令：",
  HELP_OPTIONS = "打开设置窗口",
  HELP_VERSION = "显示插件版本",
  UNKNOWN_COMMAND = "未知命令：%s",
  VERSION = "版本：%s",
  SECTION_GENERAL = "常规",
  CHAT_MESSAGES = "在聊天框显示消息",
  CHAT_MESSAGES_TIP = "插件提示。错误和命令的回复始终显示。",
  ADD = "添加",
  ALREADY_LISTED = "已在列表中。",
  LIST_EMPTY = "列表为空。",
  SCROLL_HINT = "（用鼠标滚轮滚动）",
})
Add("zhTW", {
  HELP_TITLE = "指令：",
  HELP_OPTIONS = "開啟設定視窗",
  HELP_VERSION = "顯示插件版本",
  UNKNOWN_COMMAND = "未知指令：%s",
  VERSION = "版本：%s",
  SECTION_GENERAL = "一般",
  CHAT_MESSAGES = "在聊天框顯示訊息",
  CHAT_MESSAGES_TIP = "插件提示。錯誤和指令的回覆一律顯示。",
  ADD = "新增",
  ALREADY_LISTED = "已在清單中。",
  LIST_EMPTY = "清單是空的。",
  SCROLL_HINT = "（用滑鼠滾輪捲動）",
})

LOCALES.enGB = LOCALES.enUS
LOCALES.esMX = setmetatable({ ADD = "Agregar", SCROLL_HINT = "(desplaza con la rueda del mouse)" },
                            { __index = LOCALES.esES })

local current = LOCALES[GetLocale()] or LOCALES.enUS
ns.L = setmetatable({}, {
  __index = function(_, key)
    return current[key] or LOCALES.enUS[key] or key
  end,
})
ns.LOCALES = LOCALES
