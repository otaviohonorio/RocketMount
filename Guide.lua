-- RocketMount | Guide.lua
-- THE GUIDE of the tracker, for mounts (04/12/2026; the family's pattern, skill wow-guia-colecao: Rocket Achievements
-- first, then the Mount, Toys and Pets). "Track" on a mount's card puts it in the tracker (Tracker.lua); the active one
-- shows on top the nearest place where it is got -- its vendor, the rare or the chest, the door of its dungeon or raid --
-- what to do there, our arrow turning toward it with the distance, and the game's map pin on it; on another continent
-- the trip, leg by leg (Travel.lua: portals, the Hearthstone, teleports). When the mount is learned, the next tracked
-- one comes by itself.
--
-- WHERE (the card's own places, ns.Places and ns.MountPlace in Window.lua):
--   a vendor            Data/MountPlaces.lua (who sells it, where)
--   a rare, a chest     the places of Data/MountPlaces.lua and the drops (coords)
--   a boss              the door of its instance, which the game tells (C_EncounterJournal)
--   an achievement      no place of its own: it goes in the game's objective tracker too, and the card opens it
-- A place in ANOTHER WORLD of the game comes last and is said so (L-143): no arrow reaches it.
local ADDON, ns = ...
local L = ns.L

local Guide = {}
ns.Guide = Guide

local skipped = {}          -- "mount:place key" skipped this session
local pointedKey            -- the step the arrow points at now (the pin is set again only when it changes)
local step                  -- the current step (Guide.Step of the current mount)

local SAME_WORLD, OTHER_WORLD = 1e6, 1e9

local function DB()
    ns.db.track = type(ns.db.track) == "table" and ns.db.track or {}
    local g = ns.db.track
    g.order = type(g.order) == "table" and g.order or {}
    return g
end

--------------------------------------------------------------------------------
-- Where (the same functions as Rocket Achievements' Guide.lua; Travel.lua asks for Here and World)
--------------------------------------------------------------------------------
local function MapName(m)
    if not (m and C_Map and C_Map.GetMapInfo) then return nil end
    local ok, info = pcall(C_Map.GetMapInfo, m)
    return ok and type(info) == "table" and ns.Plain(info.name) or nil
end

---Where the player is: map and position (percent), or nil (in an instance the game gives none).
local function Here()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return nil end
    local okM, m = pcall(C_Map.GetBestMapForUnit, "player")
    m = okM and ns.Plain(m)
    if type(m) ~= "number" then return nil end
    local okP, pos = pcall(C_Map.GetPlayerMapPosition, m, "player")
    if not (okP and type(pos) == "table" and pos.GetXY) then return { m = m } end
    local x, y = pos:GetXY()
    x, y = ns.Plain(x), ns.Plain(y)
    if type(x) ~= "number" or type(y) ~= "number" then return { m = m } end
    return { m = m, x = x * 100, y = y * 100 }
end
Guide.Here = Here

---A place in the world: the continent (the game's "world") and the position in yards (C_Map.GetWorldPosFromMapPos).
local function World(m, x, y)
    if not (m and x and y and C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return nil end
    local ok, cont, pos = pcall(C_Map.GetWorldPosFromMapPos, m, CreateVector2D(x / 100, y / 100))
    if not (ok and type(cont) == "number" and type(pos) == "table" and pos.GetXY) then return nil end
    local wx, wy = pos:GetXY()
    if type(wx) ~= "number" or type(wy) ~= "number" then return nil end
    return { c = cont, x = wx, y = wy }
end
Guide.World = World

local function HereWorld(here)
    here = here or Here()
    return here and here.x and World(here.m, here.x, here.y) or nil
end

---Whether a place is in the player's world: false in ANOTHER one (the old Eversong Woods is on 530, the new on 0).
function Guide.Reachable(place, hw)
    if not place then return nil end
    hw = hw or HereWorld()
    local pw = World(place.m, place.x, place.y)
    if not (hw and pw) then return nil end
    return hw.c == pw.c
end

---The place's line: "Stormwind City  52.6, 64.5" (with who or what is there).
function Guide.PlaceText(p)
    if not p then return nil end
    local where = MapName(p.m) or p.zone or ""
    if p.name and p.name ~= "" then where = p.name .. " — " .. where end
    return ("%s  %.1f, %.1f"):format(where, p.x, p.y)
end

--------------------------------------------------------------------------------
-- The places of one mount, and what to do at each
--------------------------------------------------------------------------------
---Every place of the mount with a position: { m, x, y, name, kind, key }. kind: "vendor", "spot" (a rare, a chest,
---a creature, a landmark: Data/MountPlaces.lua and the drops), "door" (its instance's entrance).
function Guide.Places(entry)
    local out, seen = {}, {}
    local function Add(kind, name, m, x, y)
        if not (m and x and y) then return end
        local key = ("%d:%d:%d"):format(m, math.floor(x * 10 + 0.5), math.floor(y * 10 + 0.5))
        if seen[key] then return end
        seen[key] = true
        out[#out + 1] = { m = m, x = x, y = y, name = name, kind = kind, key = key }
    end
    for _, v in ipairs(entry.vendors or {}) do Add("vendor", v.npc, v.m, v.x, v.y) end
    for _, wp in ipairs(entry.coords or {}) do
        local name = wp.n
        if name and ns.LocalizedCreature then name = ns.LocalizedCreature(name) end
        Add("spot", name, wp.m, wp.x, wp.y)
    end
    if #out == 0 and ns.MountPlace then
        local d = ns.MountPlace(entry)
        if d and d.door then Add("door", entry.instanceName, d.m, d.x, d.y) end
    end
    return out
end

---What to do at a place: the sentence on top of the tracker.
local function DoText(entry, p)
    if p.kind == "vendor" then
        return L["Buy it from %s."]:format(p.name or "?")
    elseif p.kind == "door" then
        if entry.bossName and entry.bossName ~= "" then
            return L["Defeat %s in %s."]:format(entry.bossName, entry.instanceName or p.name or "?")
        end
        return L["Go into %s."]:format(entry.instanceName or p.name or "?")
    end
    if entry.dropCreatures or entry.dropName or entry.worldBoss then
        return L["Defeat %s."]:format(p.name or entry.dropName or "?")
    end
    return L["Go to %s."]:format(p.name or MapName(p.m) or "?")
end

---The mount still missing's next step: the nearest place, what to do there, the game's words of where it comes from,
---and the trip when it is far. nil when the mount is collected or unknown.
function Guide.Step(id)
    local entry = ns.EntryOf and ns.EntryOf(id)
    if not entry or entry.collected then return nil end
    local here = Here()
    local hw = HereWorld(here)
    local places = Guide.Places(entry)
    local best, bestRank, left = nil, nil, 0
    for i, p in ipairs(places) do
        if not skipped[id .. ":" .. p.key] then
            left = left + 1
            local reach = Guide.Reachable(p, hw)
            local rank
            if here and here.m == p.m and here.x and reach ~= false then
                rank = (p.x - here.x) ^ 2 + (p.y - here.y) ^ 2
            elseif reach == false then
                rank = OTHER_WORLD + i
            else
                local pw = hw and World(p.m, p.x, p.y)
                rank = SAME_WORLD + (pw and math.sqrt((pw.x - hw.x) ^ 2 + (pw.y - hw.y) ^ 2) or i)
            end
            if not bestRank or rank < bestRank then best, bestRank = { p = p, reach = reach }, rank end
        end
    end
    local s = { id = id, root = id, name = entry.name, icon = entry.icon, entry = entry, missing = left, have = 0, need = 0 }
    local ach = ns.MountAchievement and ns.MountAchievement(entry)
    if best then
        local p = best.p
        s.place = { m = p.m, x = p.x, y = p.y, name = p.name }
        s.reachable = best.reach
        s.kind = p.kind
        s.text = DoText(entry, p)
        s.index = p.key
    elseif ach then
        local ok, _, achName = pcall(GetAchievementInfo, ach)
        s.text = L["Earn the achievement %s."]:format(ok and ns.Plain(achName) or "?")
        s.help = L["Its steps are in the game's objective tracker; the card opens it."]
        s.ach = ach
        s.noPlace = true
    else
        s.text = entry.headline and entry.headline ~= "—" and entry.headline or entry.name
        s.noPlace = true
    end
    -- HOW IT IS GOT, in the game's own words (the Mount Journal's source text), and whose reputation it asks
    local src = type(entry.sourceText) == "string" and entry.sourceText ~= "" and entry.sourceText or nil
    if src then s.desc = src end
    if type(entry.rep) == "table" and type(entry.rep.label) == "string" and entry.rep.label ~= "" then
        s.help = (s.help and (s.help .. "|n") or "") .. entry.rep.label
    end
    if ach and best then s.ach = ach end
    -- THE WAY THERE (Travel.lua): far away, the first leg of the trip is the step on top (the arrow at the portal)
    if s.place and ns.Travel then
        local plan = ns.Travel.For(s.place)
        if plan then
            local leg = plan.legs[1]
            s.travel = { n = #plan.legs, legs = plan.legs, seconds = plan.seconds, text = ns.Travel.LegText(leg),
                         after = plan.legs[2] and ns.Travel.LegText(plan.legs[2]) or nil }
            s.target = s.place
            s.place = leg.place and { m = leg.place.m, x = leg.place.x, y = leg.place.y } or nil
            s.reachable = leg.place and true or nil
        end
    end
    return s
end

function Guide.StepText(s) return s and s.text or "" end

--------------------------------------------------------------------------------
-- What is tracked: one list, in the order the player tracked them; the active one is guided
--------------------------------------------------------------------------------
Guide.TRACK_ZONE_MAX = 20

local function Collected(id)
    if not (C_MountJournal and C_MountJournal.GetMountInfoByID) then return false end
    local ok, name, _, _, _, _, _, _, _, _, _, isCollected = pcall(C_MountJournal.GetMountInfoByID, id)
    return ok and name ~= nil and ns.Plain(isCollected) == true
end

---The tracked mounts still missing, in the player's order.
local function Tracked()
    local g = DB()
    local out, seen = {}, {}
    for _, id in ipairs(g.order) do
        if type(id) == "number" and not seen[id] and not Collected(id) then
            seen[id] = true
            out[#out + 1] = id
        end
    end
    return out
end
Guide.Tracked = Tracked

function Guide.IsTracked(id)
    for _, t in ipairs(DB().order) do if t == id then return true end end
    return false
end

---The active mount: the one chosen, while it is tracked; else the first tracked.
function Guide.Current()
    local g = DB()
    local list = Tracked()
    for _, id in ipairs(list) do if id == g.current then return id end end
    g.current = list[1]
    return g.current
end

function Guide.SetActive(id)
    DB().current = id
    pointedKey = nil
    Guide.Refresh()
end

---THE ONE BUTTON: tracks the mount (on) or stops tracking it. The one just tracked becomes the active one. A mount
---that comes from an achievement puts that achievement in the game's objective tracker too (its steps are there).
function Guide.Track(id, on, quiet)
    local g = DB()
    for i = #g.order, 1, -1 do if g.order[i] == id then table.remove(g.order, i) end end
    if on then
        g.order[#g.order + 1] = id
        if not quiet or not g.current then g.current = id pointedKey = nil end
        if ns.Tracker then ns.Tracker.hidden = false end
        local entry = ns.EntryOf and ns.EntryOf(id)
        local ach = entry and ns.MountAchievement and ns.MountAchievement(entry)
        if ach and ns.IsTrackingAchievement and not ns.IsTrackingAchievement(ach) and ns.ToggleTrackAchievement then
            ns.ToggleTrackAchievement(ach)
        end
    elseif g.current == id then
        g.current = nil
        pointedKey = nil
    end
    if not quiet then Guide.Refresh() end
end

function Guide.Next()
    local list = Tracked()
    if #list == 0 then return end
    local g, at = DB(), 0
    for i, id in ipairs(list) do if id == g.current then at = i end end
    g.current = list[at % #list + 1]
    pointedKey = nil
    Guide.Refresh()
end

---Skips the place on top (for this session): the next nearest place of the same mount comes.
function Guide.Skip()
    if step and step.index then skipped[step.id .. ":" .. step.index] = true end
    pointedKey = nil
    Guide.Refresh()
end

---For the harness: the skipped places forgotten.
function Guide.__resetSkipped() skipped = {} end

---Tracks the mounts still missing with a place on the map the player is on (up to TRACK_ZONE_MAX), the list's order
---(the easiest first). The first becomes the active one. Returns how many.
function Guide.TrackZone(entries)
    local here = Here()
    if not (here and type(entries) == "table") then return 0 end
    local n = 0
    for _, e in ipairs(entries) do
        if n >= Guide.TRACK_ZONE_MAX then break end
        if not e.collected and e.mountID then
            for _, p in ipairs(Guide.Places(e)) do
                if p.m == here.m then
                    n = n + 1
                    Guide.Track(e.mountID, true, true)
                    if n == 1 then DB().current = e.mountID end
                    break
                end
            end
        end
    end
    pointedKey = nil
    Guide.Refresh()
    return n
end

function Guide.UntrackAll()
    local g = DB()
    g.order, g.current = {}, nil
    pointedKey = nil
    Guide.Refresh()
end

--------------------------------------------------------------------------------
-- The arrow: the game's map pin, and our own arrow in the tracker
--------------------------------------------------------------------------------
---Sets the game's map pin on the step's place (never in another world). True when the pin was set.
function Guide.Point(s, say)
    local p = s and s.place
    if not p or s.reachable == false then return false end
    if not (C_Map and C_Map.CanSetUserWaypointOnMap and C_Map.SetUserWaypoint and UiMapPoint) then return false end
    local ok, can = pcall(C_Map.CanSetUserWaypointOnMap, p.m)
    if not (ok and can) then return false end
    local set = pcall(function()
        C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(p.m, p.x / 100, p.y / 100))
        if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then C_SuperTrack.SetSuperTrackedUserWaypoint(true) end
    end)
    if set and say then
        local link
        if C_Map.GetUserWaypointHyperlink then
            local okL, l = pcall(C_Map.GetUserWaypointHyperlink)
            if okL and type(l) == "string" and l ~= "" then link = l end
        end
        ns.Print(L["Map pin on %s."]:format(s.name or "?") .. (link and ("  " .. link) or ""))
    end
    return set
end

---OUR ARROW: the rotation toward the step's place from where the player looks, and the yards. nil in an instance (no
---position), in another world, or when the game does not say.
function Guide.Arrow(s)
    s = s or step
    if not (s and s.place and s.reachable ~= false) then return nil end
    local hw = HereWorld()
    if not hw then return nil end
    local tw = World(s.place.m, s.place.x, s.place.y)
    if not (tw and tw.c == hw.c) then return nil end
    local okF, facing = pcall(rawget(_G, "GetPlayerFacing") or function() end)
    facing = okF and ns.Plain(facing)
    if type(facing) ~= "number" then return nil end
    local dx, dy = tw.x - hw.x, tw.y - hw.y
    return math.atan2(dy, dx) - facing, math.sqrt(dx * dx + dy * dy)
end

function Guide.CurrentStep() return step end

-- REPLANNING while the player moves: after 50 yards with a plan older than 30 s, at once on arriving; never per frame
Guide.REPLAN_YARDS, Guide.REPLAN_AGE, Guide.ARRIVE_YARDS = 50, 30, 8
local plannedAt, plannedFrom = 0, nil

function Guide.ShouldReplan()
    if not step then return false end
    local hw = HereWorld()
    if not hw then return false end
    if not plannedFrom or plannedFrom.c ~= hw.c then return true end
    local moved = math.sqrt((hw.x - plannedFrom.x) ^ 2 + (hw.y - plannedFrom.y) ^ 2)
    local p = step.place
    local pw = p and World(p.m, p.x, p.y)
    if pw and pw.c == hw.c and moved > 1 and math.sqrt((pw.x - hw.x) ^ 2 + (pw.y - hw.y) ^ 2) <= Guide.ARRIVE_YARDS then
        return true
    end
    return moved >= Guide.REPLAN_YARDS and (GetTime() - plannedAt) >= Guide.REPLAN_AGE
end

-- "WHILE YOU'RE HERE": another tracked mount whose place is this close is worth getting on the way
Guide.NEAR_YARDS = 300

function Guide.Near(id)
    local s = Guide.Step(id)
    if not (s and s.place) or s.travel then return nil end
    local hw = HereWorld()
    local pw = World(s.place.m, s.place.x, s.place.y)
    if not (hw and pw and hw.c == pw.c) then return nil end
    local d = math.sqrt((pw.x - hw.x) ^ 2 + (pw.y - hw.y) ^ 2)
    return d <= Guide.NEAR_YARDS and d or nil
end

function Guide.Refresh()
    if not ns.db then return end
    local id = Guide.Current()
    step = id and Guide.Step(id) or nil
    plannedAt, plannedFrom = GetTime(), HereWorld()
    if step and ns.db.guideArrow ~= false and step.place then
        local p = step.place
        local key = step.id .. ":" .. tostring(step.index) .. ":" .. math.floor(p.x * 10) .. ":" .. math.floor(p.y * 10)
        if key ~= pointedKey then
            pointedKey = key
            Guide.Point(step, false)
        end
    end
    if ns.Tracker then ns.Tracker.Refresh() end
end

--------------------------------------------------------------------------------
-- By itself: the mount learned, the zone changed, the player moved
--------------------------------------------------------------------------------
local pending = false
local function Soon()
    if pending then return end
    pending = true
    C_Timer.After(0.5, function() pending = false Guide.Refresh() end)
end
Guide.Soon = Soon

ns.On("PLAYER_LOGIN", function()
    ns.On("ZONE_CHANGED_NEW_AREA", Soon)
    ns.On("QUEST_ACCEPTED", Soon)
    ns.On("PLAYER_CONTROL_GAINED", Soon)
    ns.On("PLAYER_ENTERING_WORLD", Soon)
    ns.On("HEARTHSTONE_BOUND", function() C_Timer.After(1, Guide.Refresh) end)
    ns.On("NEW_MOUNT_ADDED", function(mountID)
        local g = DB()
        if g.current and g.current == mountID then
            ns.Print(L["%s learned: the next tracked one comes."]:format(step and step.name or "?"))
            g.current = nil
            pointedKey = nil
        end
        Soon()
    end)
    -- moving: a light look every 2 s, only while something is tracked
    C_Timer.NewTicker(2, function()
        if step and Guide.ShouldReplan() then Soon() end
    end)
    C_Timer.After(ns.START_DELAY and (ns.START_DELAY + 2) or 5, Guide.Refresh)
end)
