-- RocketMount | Core.lua
-- Addon namespace: everything shared between files lives in `ns`.
local ADDON, ns = ...

-- (!) THE ADDON'S OWN ICON (06/10/2026). The three addons had the game's icons (two of them the
-- SAME one, so the list of addons showed them alike). The art is ours and ships in `Textures/`:
-- the rocket of the three addons with this addon's badge. One file serves every place: the
-- addon list (`## IconTexture`), the minimap button (masked round) and the window's portrait.
ns.LOGO = "Interface\\AddOns\\" .. ADDON .. "\\Textures\\Logo.png"
-- (19/11) the window's seal shows the round symbol (the minimap icon), not the square logo with the rocket
ns.LOGO_SEAL = "Interface\\AddOns\\" .. ADDON .. "\\Textures\\Minimap.png"
-- The minimap button is some 20 points wide: there the rocket would be a smudge, so it takes
-- the BADGE alone, large (06/10: "no icone do minimap tem que ficar apenas o redondo que fica
-- no canto sem o foguete, pq e muito pequeno pra ver qual e").
ns.LOGO_MINIMAP = "Interface\\AddOns\\" .. ADDON .. "\\Textures\\Minimap.png"

ns.defaults = {
    -- (!) `topN` WAS REMOVED in 0.10.0. It capped the list at 100 rows "because building 400
    -- frames on open is expensive", and the price was the player finding no recent-expansion
    -- mount at all: those sit at the far end of a list ordered by effort, which is exactly the
    -- part the cap removed. The right answer was not to draw what is off screen, not to hide
    -- what exists.
    -- A mount the game marks as unavailable to this character (wrong faction, wrong
    -- class) only gets in the way of a list whose subject is "what can I go after".
    hideUnavailable = true,
    -- (!) A MOUNT THAT LEFT THE GAME STAYS OUT BY DEFAULT (0.8.0).
    --
    -- Ended promotions, card game mounts and retired achievements: in a list whose
    -- subject is "where to start", a mount nobody can get any more is the worst row possible.
    -- The mark comes from `ns.MountGone`, our table of the mounts the game itself calls
    -- out of the game.
    showUnobtainable = false,
    -- The search is NOT saved between sessions on purpose: opening the window and finding the list already
    -- filtered by something typed last week is a list that looks broken.
    -- (it stays in `ns.search`, outside the database)
    -- Enabled sources. The key is the API `sourceType` (see ns.SOURCE_NAMES).
    sources = nil,   -- nil = all of them
    window = nil,    -- { point, x, y } of the last position
    minimap = { angle = 200, hide = false },
    -- The reputation ledger per character (see `Roster.lua`). It sits in the ACCOUNT's SavedVariables
    -- on purpose: the question it answers is about the other characters.
    chars = {},
    -- The faction filter: nil = everything, "mine" = only what this character can, "Horde", "Alliance".
    factionFilter = nil,
    -- The expansion filter: nil = all, or the index into `ns.Expansion.RANGES`.
    expansionFilter = nil,
    -- The warning about a creature that drops a mount. On by default, with a box to turn it off: the
    -- user was explicit that not everyone wants to get it.
    sightings = true,
    -- (21/10) the achievement-style alert when a mount is learned (Toast.lua)
    mountToast = true,
    -- (22/10) the alert before a mount's event (Events.lua): on, 5 minutes before (the game's own reminder: 300 s),
    -- every event on; `eventOff[key] = true` turns one off
    eventAlerts = true,
    eventLead = 5,
    eventLate = false,     -- (29/10) the alert held back by combat or an instance, once the event runs: off by default
    eventHow = "popup",    -- "popup": the chat and the alert on the screen; "chat": the chat only
    -- The alert's sound (01/10): on, the chime, at the middle level of five ("leve").
    sightingSound = true,
    sightingSoundKey = "chime",
    sightingVolume = 60,
    -- (13/10) the rare's place also sent to TomTom, when the player has it: on, with a box to turn it off
    tomtom = true,
    -- The size of the markers on the world map, in percent of the game's quest pin (02/10).
    mapPinScale = 100,
    minimapPinScale = 100,
    sightingPos = nil,
}

-- THE DIARY IS A DEVELOPMENT TOOL, NEVER SHIPPED. The user's rule (23/09): *"quando forem
-- publicados não devem gerar os logs, por que vai ficar consumindo espaço e disco do usuário,
-- apenas aqui para desenvolvimento"*. `Log.lua` and `RocketMountLogDB` sit inside `#@debug@` in
-- the .toc, which the packager strips from every build (alpha included); `.pkgmeta` also keeps
-- the file out of the zip.
--
-- This stand-in is what a player gets: every call answers nothing, so the code that writes to
-- the diary never needs a guard, and forgetting one cannot break a release. `Log.lua`, loaded
-- after this file in development, replaces it with the real one.
ns.Log = setmetatable({ enabled = false }, {
    __index = function() return function() end end,
})

-- the name on screen, the same in every Rocket addon (the minimap tooltip, 13/10)
ns.TITLE = "|cffff6a00Rocket|r Mount"

-- (!) THE FOREVER (30/11/2026): the same code runs on WoW Forever (RocketMount_Camelot.toc, Data/Forever/). The few
-- places that differ ask this, never the build number (the client says which game it is).
ns.FOREVER = WOW_PROJECT_ID ~= nil and WOW_PROJECT_ID == rawget(_G, "WOW_PROJECT_CAMELOT")

function ns.Print(...)
    print(ns.TITLE .. ":", ...)
end

-- (04/12/2026) THE GUIDE'S HELPERS, the same as Rocket Achievements' (the tracker and the travel planner are the
-- family's: Guide.lua, Tracker.lua, Travel.lua): many listeners per event for the modules, a value blocked by
-- Blizzard read as nil, and a word the game already has in the player's language.
local moduleListeners, moduleFrame = {}, CreateFrame("Frame")
function ns.On(event, fn)
    if not moduleListeners[event] then
        moduleListeners[event] = {}
        pcall(moduleFrame.RegisterEvent, moduleFrame, event)
    end
    table.insert(moduleListeners[event], fn)
end
moduleFrame:SetScript("OnEvent", function(_, event, ...)
    local list = moduleListeners[event]
    for i = 1, #list do list[i](...) end
end)

function ns.Plain(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end

function ns.G(name, en)
    local v = rawget(_G, name)
    return type(v) == "string" and v ~= "" and v or en
end

--------------------------------------------------------------------------------
-- Events: a dispatch table (O(1)) instead of an if/elseif chain.
--------------------------------------------------------------------------------
local handlers = {}

function handlers:ADDON_LOADED(addon)
    -- The world map can load after us; its pins wait for it.
    if addon == "Blizzard_WorldMap" and ns.MapPins then
        ns.MapPins.Enable()
        if ns.MapButton then ns.MapButton.Enable() end
        return
    end
    if addon ~= ADDON then return end

    -- SavedVariables only exist from here on.
    RocketMountDB = RocketMountDB or {}
    for k, v in pairs(ns.defaults) do
        if RocketMountDB[k] == nil then
            RocketMountDB[k] = v
        end
    end
    ns.db = RocketMountDB
    -- The window's filters became columns (25/09): a saved single expansion becomes the
    -- Expansion column's choice, and the old source filter -- no longer on screen -- is dropped
    -- rather than left hiding mounts invisibly.
    if ns.db.expansionFilter ~= nil then
        ns.db.expFilter = { [ns.db.expansionFilter] = true }
        ns.db.expansionFilter = nil
    end
    ns.db.sources = nil
    ns.Log.Init()

    if ns.SetupOptions then
        ns.SetupOptions()
    end
end

-- (!) THE OPENING OF THE GAME IS NOT THE ADDON'S TO SPEND (02/10). Everything used to happen
-- inside PLAYER_LOGIN, in the one frame the game is busiest: the ledger, the calendar, the
-- Trading Post, the first list. Now only what costs nothing is done there (the button, the
-- modules that listen); the rest waits START_DELAY seconds for the world to be on screen and
-- then goes one step per frame, each step of the heavy ones sliced in turn (the list in
-- Score.lua, the achievements in Achievements.lua, the items in Tooltip.lua).
local START_DELAY = 3
ns.START_DELAY = START_DELAY

function handlers:PLAYER_LOGIN()
    ns.CreateMinimapButton()
    if ns.Sighting then ns.Sighting.Enable() end
    if ns.Events then ns.Events.Enable() end
    if ns.MapPins then ns.MapPins.Enable() end
    if ns.MinimapPins then ns.MinimapPins.Enable() end
    if ns.MapButton then ns.MapButton.Enable() end

    local passos = {
        -- The ledger is written on entering, which is when the API speaks of this character.
        function() if ns.Roster then ns.Roster.Record() end end,
        -- The calendar of events is asked of the server (no window opens): the vendors of an
        -- event count only while the calendar says the event is on (Sources.lua, `ns.EventOn`).
        function() if C_Calendar and C_Calendar.OpenCalendar then pcall(C_Calendar.OpenCalendar) end end,
        -- And the Trading Post is asked what is on offer, in case the game already knows.
        function() if ns.ReadPerks then pcall(ns.ReadPerks) end end,
        function() ns.Start() end,
    }
    local function Proximo(i)
        local passo = passos[i]
        if not passo then return end
        pcall(passo)
        if passos[i + 1] then
            if C_Timer and C_Timer.After then C_Timer.After(0, function() Proximo(i + 1) end) else Proximo(i + 1) end
        end
    end
    if C_Timer and C_Timer.After then C_Timer.After(START_DELAY, function() Proximo(1) end) else Proximo(1) end
end

function handlers:COMPANION_LEARNED()
    ns.Invalidate()
end

function handlers:NEW_MOUNT_ADDED()
    ns.Invalidate()
    if ns.MapPins and ns.MapPins.ForgetCollected then ns.MapPins.ForgetCollected() end
end

-- (!) THE LEDGER IS WRITTEN A LITTLE LATER, ONCE (02/10). Reputation moves at every kill, and
-- each event read some sixty factions again. Five seconds later, once for however many came.
local ledgerSoon, ledgerAt = false, 0
local function RecordSoon()
    if not ns.Roster then return end
    local agora = GetTime and GetTime() or 0
    -- (A wait that never came back -- a timer lost -- does not hold the ledger for ever.)
    if ledgerSoon and (agora - ledgerAt) < 30 then return end
    ledgerSoon, ledgerAt = true, agora
    local function Agora()
        ledgerSoon = false
        if ns.Roster then ns.Roster.Record() end
    end
    if C_Timer and C_Timer.After then C_Timer.After(5, Agora) else Agora() end
end

function handlers:UPDATE_FACTION()
    RecordSoon()
    ns.Invalidate(true)
end

-- (!) EVERYTHING THE LIST READS ABOUT THE CHARACTER HAS ITS EVENT (01/10). The user: *"o addon
-- precisa fazer isso de forma rotineira, para ir atualizando os dados conforme os jogadores vão
-- mudando de char"*. Changing character is a new login, and the login reads everything again;
-- what was missing is what changes DURING the session and had no event here: renown (a
-- faction's and a covenant's), the covenant itself, an achievement earned, a quest handed in,
-- gold. Until one of the events above happened to fire, the list and the map kept the number
-- of before. The names are the client's (MajorFactionsDocumentation, CovenantSanctum-,
-- CovenantsDocumentation, 12.1.0). Each only marks the list dirty: it is built again when
-- something asks for it.
local function CharacterChanged()
    RecordSoon()
    ns.Invalidate(true)
end
handlers.MAJOR_FACTION_RENOWN_LEVEL_CHANGED = CharacterChanged
handlers.MAJOR_FACTION_UNLOCKED = CharacterChanged
handlers.COVENANT_SANCTUM_RENOWN_LEVEL_CHANGED = CharacterChanged
handlers.COVENANT_CHOSEN = CharacterChanged
handlers.ACHIEVEMENT_EARNED = CharacterChanged
handlers.QUEST_TURNED_IN = CharacterChanged
handlers.PLAYER_MONEY = CharacterChanged
-- The item's own red lines ("Requires Level 40", "Requires Leatherworking") and which faction's
-- mounts are this character's.
handlers.PLAYER_LEVEL_UP = CharacterChanged
handlers.SKILL_LINES_CHANGED = CharacterChanged
handlers.NEUTRAL_FACTION_SELECT_RESULT = CharacterChanged

-- (!) THE BAGS AND THE CRITERIA OF AN ACHIEVEMENT CHANGE ALL THE TIME (every loot, every kill
-- that counts), and both are read by the list: a price in ITEMS ("3 x Coin"), an achievement
-- "40% done". Building 1,600 rows at each would be waste, so these two wait a second and
-- answer once for however many arrived.
local soon = false
local function ChangedOften()
    if soon then return end
    soon = true
    local function Now()
        soon = false
        ns.Invalidate(true)
    end
    if C_Timer and C_Timer.After then C_Timer.After(1, Now) else Now() end
end
handlers.BAG_UPDATE_DELAYED = ChangedOften
handlers.CRITERIA_UPDATE = ChangedOften

-- THE VENDOR, the moment it opens and every time its list refreshes (items load late).
function handlers:MERCHANT_SHOW()
    if ns.ScanMerchant and ns.ScanMerchant() then ns.Invalidate() end
end

function handlers:MERCHANT_UPDATE()
    if ns.ScanMerchant and ns.ScanMerchant() then ns.Invalidate() end
end

function handlers:CURRENCY_DISPLAY_UPDATE()
    ns.Invalidate(true)
end

-- The game's list of events changed (a holiday started, the calendar arrived from the server):
-- the vendors of an event are asked again.
-- The Trading Post told what is on offer (its window opened, its data arrived): kept, and the
-- list built again when the offer is another.
function handlers:PERKS_PROGRAM_DATA_REFRESH()
    if ns.ReadPerks and ns.ReadPerks() then ns.Invalidate() end
end

function handlers:PERKS_PROGRAM_OPEN()
    if ns.ReadPerks and ns.ReadPerks() then ns.Invalidate() end
end

function handlers:CALENDAR_UPDATE_EVENT_LIST()
    if ns.CalendarChanged and ns.CalendarChanged() then ns.Invalidate() end
end

local frame = CreateFrame("Frame", ADDON .. "EventFrame")
for event in pairs(handlers) do
    -- An event this client does not know brings the whole RegisterEvent down.
    pcall(frame.RegisterEvent, frame, event)
end
frame:SetScript("OnEvent", function(self, event, ...)
    local h = handlers[event]
    if h then h(self, ...) end
end)

ns.frame = frame

--------------------------------------------------------------------------------
-- List cache. Recomputing 400 mounts on every reputation event would be waste; we only
-- mark it dirty and recompute when the window asks.
--
-- (!) "WHEN SOMETHING ASKS" WAS EVERY TWO SECONDS (02/10). The user: *"quando abro o jogo ele
-- sobe bem o uso de CPU do addon e a memória também"*. The diary of that morning had the
-- answer: in 1 h 44 of play the whole list (658 mounts, each with its tooltip, reputation,
-- achievements and price read from the game) was built 265 times -- up to 24 times in one
-- minute, one every 2 seconds on the median. Two things met: the events that mark the list
-- dirty are constant while playing (gold, bags, reputation, currency, criteria), and the rare
-- alert asks for the list at every nameplate, mouseover and vignette. Each build is CPU, and
-- every table it makes is garbage for the collector.
--
-- So the dirt has two kinds:
--   URGENT  the SET of mounts changed, or the player asked for something (a mount learned, an
--           option, a vendor read): the next one to ask gets a new list;
--   LAZY    only numbers changed (gold, a reputation point, a criterion): whoever works in
--           the background -- the rare alert, the map, the minimap -- goes on with the list it
--           has, and a new one is made at most every LAZY_INTERVAL seconds. The addon's own
--           window always shows a fresh list, at most once a second.
--------------------------------------------------------------------------------
local LAZY_INTERVAL = 20
local dirty, urgent, builtAt = true, true, 0
local refreshSoon = false
ns.LAZY_INTERVAL = LAZY_INTERVAL

local function Clock() return GetTime and GetTime() or 0 end

local serial = 0
---A number that changes at every Invalidate: a sliced build compares it at its end to know
---whether something changed while it worked.
function ns.DirtySerial() return serial end

---@param lazy boolean|nil true when only numbers changed (see above)
function ns.Invalidate(lazy)
    dirty = true
    serial = serial + 1
    if not lazy then urgent = true end
    if not (ns.window and ns.window:IsShown()) then return end
    if not lazy then
        ns.RefreshWindow()
    elseif not refreshSoon then
        -- The open window follows the numbers, once a second however many events arrive.
        refreshSoon = true
        local function Agora()
            refreshSoon = false
            if ns.window and ns.window:IsShown() then ns.RefreshWindow() end
        end
        if C_Timer and C_Timer.After then C_Timer.After(1, Agora) else Agora() end
    end
end

function ns.IsDirty()
    return dirty
end

---Is a new list due? `fresh` is the addon's own window: it does not live with old numbers.
function ns.NeedsRebuild(fresh)
    if not dirty then return false end
    if urgent or fresh then return true end
    return (Clock() - builtAt) >= LAZY_INTERVAL
end

function ns.MarkClean()
    dirty, urgent, builtAt = false, false, Clock()
    -- The creature index lives off the list: it is rebuilt with it, and not at every rare that shows up.
    -- (!) ON THE NEXT FRAMES (14/10): this runs in the list's last slice, and the index and the map pins
    -- done in that same frame went over the game's time limit ("script ran too long", Sources.lua's Fold).
    -- The index takes the next frame and the pins the one after; until then the old index answers.
    local function Pinos() if ns.MapPins then ns.MapPins.Refresh() end end
    local function Indice()
        if ns.Sighting then ns.Sighting.Rebuild() end
        if C_Timer and C_Timer.After then C_Timer.After(0, Pinos) else Pinos() end
    end
    if C_Timer and C_Timer.After then C_Timer.After(0, Indice) else Indice() end
end

--------------------------------------------------------------------------------
-- The first list of the session. Nothing to wait for: every table the list reads is the addon's
-- own, and it is already loaded.
--------------------------------------------------------------------------------
function ns.Start()
    ns.Invalidate()
    -- The first list, in slices; and only once it exists, the achievement scan (it matches the
    -- reward text against the mounts that are MISSING) and the validation of the items.
    ns.WhenBuilt(function()
        if ns.Achievements then ns.Achievements.Scan() end
        ns.StartValidation()
    end)
end

--------------------------------------------------------------------------------
-- THE VALIDATION, before the list is shown.
--
-- (!) The user (23/09), after reaching an NPC that would not sell: *"cada vez que um char logar,
-- tem que validar (...) faça todas as validações antes de mostrar essa tela, mesmo que demore
-- para carregar, coloca uma barra de loading"*. Per character, at every login: wait for the
-- achievement scan, then have the server send every missing mount's item, so each tooltip is
-- read with its content and not empty. Until then the window shows the bar, not a list that
-- would be half-checked.
--------------------------------------------------------------------------------
ns.validation = { state = "idle", done = 0, total = 0 }

local ESPERA_CONQUISTAS = 30   -- seconds; the scan runs in slices of 40 per frame

function ns.ValidationDone()
    return ns.validation.state == "done"
end

function ns.OnValidationProgress()
    if ns.Tooltip then
        ns.validation.done, ns.validation.total = ns.Tooltip.Progress()
    end
    if ns.UpdateLoading then ns.UpdateLoading() end
end

function ns.StartValidation()
    if ns.validation.state ~= "idle" then return end
    ns.validation.state = "running"
    ns.Log.Add("validate", { phase = "start" })

    local espera = 0
    local function Itens()
        local ids = {}
        -- The list that is there: the opening just built it, and the scan's end marked it
        -- due again -- the items are the same either way.
        local ok, lista = pcall(ns.GetRanked)
        local vistos = {}
        for _, e in ipairs(ok and lista or {}) do
            if e.itemID then ids[#ids + 1] = e.itemID end
            -- The items a mount COSTS, too: the card quotes what the game says about them.
            for _, p in ipairs(e.cost and e.cost.parts or {}) do
                if p.type == "item" and p.id and not vistos[p.id] then
                    vistos[p.id] = true
                    ids[#ids + 1] = p.id
                end
            end
        end
        ns.Log.Add("validate", { phase = "items", items = #ids })
        ns.Tooltip.Preload(ids, function()
            ns.validation.state = "done"
            local feitos, total = ns.Tooltip.Progress()
            ns.Log.Add("validate", { phase = "done", loaded = feitos, requested = total })
            ns.Invalidate()
            -- After the Invalidate: the notice waits for the list made with the items validated.
            if ns.ClosestHereNotice then ns.ClosestHereNotice() end
            ns.OnValidationProgress()
            if ns.RefreshWindow then ns.RefreshWindow() end
        end)
        ns.OnValidationProgress()
    end
    local function Conquistas()
        local pronto = not ns.Achievements or ns.Achievements.IsDone()
        if pronto or espera >= ESPERA_CONQUISTAS then return Itens() end
        espera = espera + 0.5
        C_Timer.After(0.5, Conquistas)
    end
    Conquistas()
end

function RocketMount_OnCompartmentClick()
    ns.ToggleWindow()
end
