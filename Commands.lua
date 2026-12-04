-- RocketMounts | Commands.lua
local _, ns = ...
local L = ns.L

-- (!) THE COMMAND NAMES ARE IN ENGLISH, and only in English (the user's rule, 02/11/2026:
-- "sempre use inglês na nomenclatura dos comandos", for every addon). The Portuguese aliases
-- this addon shipped with are gone; an unknown word shows the help, which lists the real names.
local commands = {}

commands[""] = function()
    ns.ToggleWindow()
end

commands["config"] = function()
    if ns.OpenSettings then
        ns.OpenSettings()
    else
        ns.Print(L["the options panel has not registered yet."])
    end
end

-- `/rmt top` went away with the row cap: the list shows everything now. The command stays
-- here only to say so to whoever still types it, instead of answering "unknown command".
commands["top"] = function()
    ns.Print(L["the list shows every missing mount — the row cap was removed in 0.10.0."])
end

commands["minimap"] = function()
    ns.SetMinimapHidden(not ns.db.minimap.hide)
    ns.Print(ns.db.minimap.hide and L["minimap button hidden."] or L["minimap button shown."])
end

-- (01/12) only where the game has expansions: the Forever has none (Expansion.ANY)
if ns.Expansion and ns.Expansion.ANY then commands["expansion"] = function(rest)
    local arg = (ns.Fold and ns.Fold(rest or "") or (rest or ""):lower()):gsub("^%s+", ""):gsub("%s+$", "")
    if arg == "" then
        ns.db.expFilter = nil
        ns.Print(L["expansion: all."])
        ns.Invalidate()
        return
    end
    for _, r in ipairs(ns.Expansion.RANGES) do
        -- Matched against BOTH the English name and the translation: the table has the names
        -- in English, and whoever plays in another language will type what the interface
        -- shows them.
        if ns.Fold(r.name):find(arg, 1, true) or ns.Fold(L[r.name]):find(arg, 1, true) then
            -- The same filter as the window's Expansion column.
            ns.db.expFilter = { [r.id] = true }
            ns.Print(string.format(L["expansion: %s"], L[r.name]))
            ns.Invalidate()
            return
        end
    end
    ns.Print(L["expansion not recognized. These exist:"])
    for _, r in ipairs(ns.Expansion.Menu()) do print("    " .. L[r.name]) end
end end

commands["search"] = function(rest)
    ns.search = (rest or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if ns.search == "" then
        ns.Print(L["search cleared."])
    else
        ns.Print(string.format(L['searching for "%s".'], ns.search))
    end
    ns.Invalidate()
end

commands["warn"] = function()
    ns.db.sightings = not (ns.db.sightings ~= false)
    ns.Print(ns.db.sightings
        and L["mount sighting alert on."]
        or L["mount sighting alert off."])
end

-- Turns the ones that left the game on and off: a collector usually wants to SEE what they
-- missed -- just not in the middle of a list about where to start.
commands["gone"] = function()
    ns.db.showUnobtainable = not ns.db.showUnobtainable
    ns.Print(ns.db.showUnobtainable
        and L["also showing the ones that left the game."]
        or L["hiding the ones that left the game."])
    ns.Invalidate()
end

commands["faction"] = function(rest)
    local arg = (rest or ""):lower():gsub("%s", "")
    local mapa = {
        mine = "mine", horde = "Horde", alliance = "Alliance",
    }
    ns.db.factionFilter = mapa[arg]
    local nomes = { mine = L["only what this character can get"],
                    Horde = L["Horde only"], Alliance = L["Alliance only"] }
    ns.Print(string.format(L["faction: %s"], nomes[ns.db.factionFilter] or L["all"]))
    ns.RefreshWindow()
end

commands["who"] = function(rest)
    -- (!) THE LEDGER IN ONE LINE. Without this, the only way to know whether it holds anything
    -- is to open one mount's card -- and an empty ledger (a single character) cannot answer
    -- "which of mine has it", and has to say so.
    local n = ns.Roster and ns.Roster.Count() or 0
    ns.Print(string.format(L["%d character(s) recorded. The ledger is written as each one logs in — log in with your alts once so they show up here."], n))
    -- The one seen last first, each with the day it was seen: a character that was deleted is
    -- the one that stopped being seen.
    for _, c in ipairs(ns.Roster and ns.Roster.List() or {}) do
        local quando = c.seen and c.seen > 0 and date and date(L["%m/%d/%Y"], c.seen) or "?"
        print(string.format(L["    %s%s  —  %d reputation(s) recorded, seen on %s"],
            c.key, c.faction and (" (" .. c.faction .. ")") or "", c.reps, quando))
    end
    if n > 1 then
        print("    " .. L["A character that no longer exists: /rmt forget Name"])
    end
end

-- A character that was deleted, renamed or moved goes on in the ledger until the player says
-- so: the game does not tell.
commands["forget"] = function(rest)
    local chave, porque = ns.Roster.Find(rest)
    if not chave then
        if porque == "several" then
            ns.Print(string.format(L["more than one character is called %s: write it with the realm, Name-Realm."], rest))
        else
            ns.Print(L["which character? /rmt who lists them; then /rmt forget Name"])
        end
        return
    end
    if ns.Roster.Forget(chave) then
        ns.Print(string.format(L["%s is out of the records: reputations, rares looted and what the vendors said."], chave))
        ns.RefreshWindow()
    else
        ns.Print(string.format(L["%s is the character you are playing: it would be recorded again right away."], chave))
    end
end

commands["sources"] = function()
    -- The source filter is the window's Type column now.
    ns.db.tagFilter = nil
    ns.Print(L["source filter cleared: every source is back."])
    ns.RefreshWindow()
end

-- The labels the game hands us, and whether this client actually has them. Same command as
-- the other two addons, and it is the only way to find out from inside the game that a
-- global went missing after a patch.
commands["i18n"] = function()
    local report = ns.CheckGameStrings()
    ns.Print(string.format(L["locale %s, %d game label(s):"], GetLocale(), #report))

    local broken = 0
    for _, row in ipairs(report) do
        if row.text then
            print(string.format("  |cff33ff99ok|r    %-24s %s", row.tag, row.text))
        else
            broken = broken + 1
            print(string.format("  |cffff5555--|r    %-24s %s  (%s)", row.tag, row.key, row.why))
        end
    end

    if broken > 0 then
        ns.Print(string.format(L["%d game label(s) are not usable here."], broken))
    end
end

-- Answers in chat what the addon managed to read. It exists so nobody has to guess why a
-- mount landed in "no estimate".
commands["debug"] = function(rest)
    -- (!) `/rmt debug <name>` DUMPS EVERYTHING THE ADDON KNOWS ABOUT ONE MOUNT.
    --
    -- It exists because a defect came back: *"ainda aparece Fênix Negra e etc o erro que passei
    -- anteriormente"*. Without this, the only way to know which band it fell into and why is me
    -- guessing -- and the workspace rules already say guessing spends the user's time to find out
    -- what one diagnostic line would answer.
    --
    -- The field labels below stay in English and out of `L` on purpose: they name internal
    -- fields whose VALUES are English too (`tier` numbers, `true`/`false`, the source id), and
    -- this dump gets copied into a conversation with me, not read as interface.
    local alvo = (rest or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if alvo ~= "" then
        local achou = 0
        for _, e in ipairs(ns.GetRanked(true)) do
            if (e.name or ""):lower():find(alvo, 1, true) then
                achou = achou + 1
                ns.Print("|cffffff00" .. (e.name or "?") .. "|r")
                print("    band: " .. (ns.TIER_NAME[e.tier] or "?") .. "  (" .. tostring(e.tier) .. ")")
                print("    headline: " .. tostring(e.headline))
                print("    deterministic: " .. tostring(e.deterministic)
                    .. "   source: " .. ns.SOURCE_NAMES[e.sourceType] .. " (" .. tostring(e.sourceType) .. ")")
                print("    access: " .. tostring(e.access) .. "   price: " .. tostring(e.price)
                    .. "   chance: " .. tostring(e.chance) .. "   from: " .. tostring(e.chanceFrom)
                    .. (e.chanceRough and " (rough)" or "") .. (e.sureDrop and " (sure drop)" or "")
                    .. "   creature: " .. tostring(e.dropName) .. " of " .. tostring(e.dropCreatures))
                print("    rep: " .. tostring(e.rep and e.rep.label))
                print("    achievement: " .. tostring(e.achievementReward and e.achievementReward.label))
                print("    boss: " .. tostring(e.bossName) .. "   instance: " .. tostring(e.instanceName)
                    .. " (" .. tostring(e.instanceID) .. ")   world boss: " .. tostring(e.worldBoss))
                print("    cost: " .. tostring(e.cost and e.cost.price)
                    .. "   gap: " .. tostring(e.cost and e.cost.gap)
                    .. "   from: " .. tostring(e.cost and e.cost.from)
                    .. (e.cost and e.cost.partial and " (partial)" or ""))
                print("    places from: " .. tostring(e.placesFrom)
                    .. "   vendors: " .. tostring(e.vendors and #e.vendors) .. "   points: " .. tostring(e.coords and #e.coords))
                print("    vendor: " .. tostring(e.vendor and e.vendor.npc)
                    .. "   guild vendor: " .. tostring(e.vendorGuilda))
                print("    game text: " .. tostring(e.sourceText))
                print("    percent: " .. ns.RowPercentText(e)
                    .. "   tooltip gate: " .. tostring(e.tooltipGate and e.tooltipGate.label))
                print("    item: " .. tostring(e.itemID) .. "   tooltip: " .. tostring(e.tooltipState))
                for _, linha in ipairs(e.itemID and ns.Tooltip.Dump(e.itemID) or {}) do
                    print("      " .. linha)
                end
            end
        end
        if achou == 0 then
            ns.Print(string.format(L['no missing mount has "%s" in its name.'], alvo))
        end
        return
    end

    local list = ns.GetRanked(true)
    local byTier = {}
    for _, e in ipairs(list) do
        byTier[e.tier] = (byTier[e.tier] or 0) + 1
    end
    ns.Print(string.format(L["%d mounts missing on this character:"], #list))
    for t = 1, 6 do
        if byTier[t] then
            print(string.format("    %s: %d", ns.TIER_NAME[t], byTier[t]))
        end
    end
end

-- (!) "SÓ AVISAR" (25/09): on login, once the list is checked, the mounts that are REALLY close on
-- THIS character -- or nothing at all.
--
-- The first version listed every mount where this character had more of the reputation than any
-- alt, and printed the row's number beside it. The user: *"o que tiver 0% de pegar não é o mais
-- perto, é nada isso (...) ou diz nada ou mostra o que realmente tá proximo de pegar"*. Having
-- more reputation than the alts is not being close: the row's number is the requirement furthest
-- behind, and a mount with the reputation half-way and an achievement at 0% is at 0%.
--
-- So a mount is named only when:
--   * the row's OWN number (the one the list shows) is at the list's "close" line or above --
--     a drop at 33% per attempt stays out, a nearly sure one would come in, same as in the list;
--   * and this character is the one ahead on its reputation (otherwise another character is
--     where to go, and the row already says so).
local CLOSE = 0.75           -- the list's own "close" line (Score.lua, the CLOSE tier)
local avisado = false

-- (!) IT WAITS FOR THE SLICED LIST (03/11). It asked for `GetRanked(true)`: all 618 mounts in one
-- frame at login (the diary: `how=forced`, 114-127 ms every time), and the game cut it with
-- "script ran too long" (the game's error report, 0.36.2). Nobody is looking at a window here, so it is a
-- background build like the map's.
local function Notice(list)
    local achados = {}
    for _, e in ipairs(list or {}) do
        local r = e.rep
        local v = ns.RowPercent(e)
        if r and not r.char and r.scope == "personagem" and r.altPct ~= nil and r.pct > r.altPct
            and v and v >= CLOSE then
            achados[#achados + 1] = { e = e, v = v }
        end
    end
    if #achados == 0 then return end          -- nothing close: say nothing
    table.sort(achados, function(a, b)
        if a.v ~= b.v then return a.v > b.v end
        return (a.e.name or "") < (b.e.name or "")
    end)
    ns.Print(string.format(L["on this character, little is left for %d mount(s):"], #achados))
    for i = 1, math.min(#achados, 5) do
        local e = achados[i].e
        print(string.format("    %s  —  %s", e.name or "?", ns.RowPercentText(e)))
    end
end

function ns.ClosestHereNotice(force)
    if avisado and not force then return end
    avisado = true
    ns.WhenBuilt(Notice)
end

-- WHAT THE MAP DREW. For four days the map showed a part of its pins and nothing said so: the
-- failure was inside Blizzard's `AcquirePin`, and "a rare is missing" looked like missing data.
-- With the world map open on a zone, this answers how many places were asked for, how many
-- became a pin, of which kinds, and the first failure if there was one.
commands["pins"] = function()
    local u = ns.MapPins and ns.MapPins.LastDraw()
    if not (u and u.map) then
        ns.Print(L["open the world map on a zone first."])
        return
    end
    local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(u.map)
    ns.Print(string.format(L["map %s (%d): %d place(s) asked for, %d drawn, %d failed."],
        info and info.name or "?", u.map, u.asked, u.drawn, u.failed))
    local tipos = {}
    for kind, n in pairs(u.kinds or {}) do
        local k = ns.MapPins.KIND[kind]
        tipos[#tipos + 1] = string.format("%s %d", k and k.label or kind, n)
    end
    table.sort(tipos)
    if #tipos > 0 then print("    " .. table.concat(tipos, "  ·  ")) end
    if (u.routes or 0) > 0 then
        print("    " .. string.format(L["%d route(s), drawn with %d dash(es)"], u.routes, u.dashes or 0))
    end
    if u.err then print(string.format(L["    first failure: %s"], u.err)) end
    -- The vendors of this map that are there only sometimes, and what the game says now.
    for _, v in ipairs(ns.ConditionalVendors and ns.ConditionalVendors(u.map) or {}) do
        local nome = ns.MapPins.NpcName and ns.MapPins.NpcName(v.npcId, v.name) or v.name
        if v.event then
            print("    " .. string.format(v.on and L["%s: of the event %s, which is ON"]
                or L["%s: of the event %s, which is not on (no marker)"], nome, v.title or v.event))
        end
        if v.perks then
            print("    " .. string.format(L["%s: Trading Post; the game's landmark is %s, mounts on offer known: %d"],
                nome, v.landmark and L["on the map"] or L["NOT on the map"], v.offers or 0))
        end
    end
end

-- THE DIARY, in chat. Only in development: the packaged addon has no `Log.lua` (see Core.lua).
commands["log"] = function(rest)
    if not ns.Log.enabled then
        ns.Print(L["the log only exists in development builds."])
        return
    end
    rest = (rest or ""):lower()
    if rest == "pins" and ns.Log.PinSnapshot then
        ns.Log.PinSnapshot()    -- (05/11) development only: where each marker is, on the map and on the minimap
    elseif rest == "clear" then
        ns.Log.Clear()
        ns.Print(L["log cleared."])
    elseif rest == "on" or rest == "off" then
        ns.db.logLive = rest == "on"
        ns.Print(ns.db.logLive and L["log: every line is also printed in chat."]
            or L["log: chat echo off."])
    else
        ns.Print(string.format(L["alert %s; last lines of the log:"],
            ns.db.sightings == false and L["OFF"] or L["on"]))
        for _, linha in ipairs(ns.Log.Tail(15)) do print("  " .. linha) end
        ns.Log.PrintErrors()
    end
end

-- (22/10) the events that lead to a mount: when each starts and whether it alerts (Events.lua)
commands["events"] = function()
    if ns.Events then ns.Events.Report() end
end

-- (21/10) the achievement-style alert of a new mount, shown now with a mount the player has
commands["toast"] = function()
    local id = ns.Toast and ns.Toast.AnyCollected()
    if not (id and ns.Toast.Show(id, true)) then ns.Print(L["no mount to show the alert with."]) end
end

-- (04/12/2026) the tracker of the mounts tracked (Tracker.lua): shown or collapsed
commands["tracker"] = function()
    if ns.Tracker then ns.Tracker.Toggle() end
end

commands["help"] = function()
    ns.Print(L["commands:"])
    print("    |cffffff00/rmt|r                  " .. L["opens and closes the list"])
    print("    |cffffff00/rmt sources|r          " .. L["clears the source filter"])
    -- `||` is a literal pipe: a single `|h` in the middle of "mine|horde" is the hyperlink
    -- escape, and the game would eat the rest of the line. The Portuguese version had the
    -- same bug with "minha|horda".
    print("    |cffffff00/rmt faction [mine||horde||alliance]|r  " .. L["filters by faction"])
    print("    |cffffff00/rmt gone|r             " .. L["shows or hides the ones that left the game"])
    print("    |cffffff00/rmt warn|r             " .. L["turns the mount sighting alert on or off"])
    print("    |cffffff00/rmt search <text>|r    " .. L["searches by name, boss, zone or vendor"])
    if commands["expansion"] then print("    |cffffff00/rmt expansion [name]|r " .. L["filters by expansion"]) end
    print("    |cffffff00/rmt who|r              " .. L["the characters recorded and how many reputations each one has"])
    print("    |cffffff00/rmt forget <name>|r    " .. L["takes a character that no longer exists out of the records"])
    print("    |cffffff00/rmt minimap|r          " .. L["shows or hides the minimap button"])
    print("    |cffffff00/rmt tracker|r          " .. L["shows or collapses the tracker"])
    print("    |cffffff00/rmt config|r           " .. L["options"])
    print("    |cffffff00/rmt i18n|r             " .. L["checks the labels taken from the game"])
    print("    |cffffff00/rmt debug|r            " .. L["what the addon managed to read"])
    print("    |cffffff00/rmt debug <name>|r     " .. L["everything it knows about one mount"])
    print("    |cffffff00/rmt pins|r             " .. L["what the world map drew, and what failed"])
    print("    |cffffff00/rmt toast|r            " .. L["shows the alert of a new mount, to see how it looks"])
    print("    |cffffff00/rmt events|r           " .. L["the events with a mount, when they start and whether they alert"])
    if ns.Log.enabled then
        print("    |cffffff00/rmt log [on||off||clear]|r " .. L["the development log"])
    end
end

SLASH_ROCKETMOUNT1 = "/rmt"
SLASH_ROCKETMOUNT2 = "/rocketmount"

SlashCmdList["ROCKETMOUNT"] = function(msg)
    local cmd, rest = (msg or ""):match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()
    -- An unknown word falls through to help; only the empty one toggles the window.
    local handler = commands[cmd]
    if handler then
        handler(rest)
    else
        commands["help"]()
    end
end
