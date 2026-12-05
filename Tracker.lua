-- RocketMount | Tracker.lua
-- THE TRACKER (04/12/2026): the family's one panel for what is tracked (Rocket Achievements' Tracker.lua, skill
-- wow-guia-colecao). On top the ACTIVE mount (Guide.lua): the nearest place where it is got, what to do there, our arrow
-- turning toward it with the distance (the game's own quest arrow, minimap-questarrow, and the game's "%s yds"), the
-- trip when it is far, the game's words of where it comes from, and the buttons; under it, every other mount tracked,
-- with what it is and "Near you" when its place is close. A click on one makes it the active one; Shift + click stops
-- tracking it; right click opens the menu; the game's collapse button folds it. It moves by dragging its title.
local ADDON, ns = ...
local L = ns.L

local Tracker = {}
ns.Tracker = Tracker

-- 340: the three buttons of the active block in every language (tools/rmt_textos.py)
local WIDTH, ROW_H, MAX_ROWS, PAD = 340, 36, 8, 12
local ARROW = 40
local panel
local rows = {}

local KIND = { vendor = "vendor", spot = "spot", door = "door" }

local function Text(parent, font, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", font)
    fs:SetJustifyH(justify or "LEFT")
    return fs
end

local function Height(fs)
    local ok, h = pcall(fs.GetStringHeight, fs)
    return (ok and tonumber(h)) or 14
end

---What a tracked mount's place is, in a word (its row's second line).
local function KindText(kind)
    if kind == KIND.vendor then return ns.G("BATTLE_PET_SOURCE_3", "Vendor") end
    if kind == KIND.door then return ns.G("INSTANCE", "Instance") end
    if kind == KIND.spot then return ns.G("WORLD", "World") end
    return nil
end

---The mount's tooltip in the tracker: its name, how it is got (the game's words) and the clicks.
local function ShowTip(owner, id, isActive)
    local entry = ns.EntryOf and ns.EntryOf(id)
    if not entry then return end
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    GameTooltip_SetTitle(GameTooltip, entry.name or "?")
    if type(entry.sourceText) == "string" and entry.sourceText ~= "" then
        GameTooltip_AddHighlightLine(GameTooltip, entry.sourceText, true)
    end
    GameTooltip_AddBlankLineToTooltip(GameTooltip)
    GameTooltip_AddInstructionLine(GameTooltip, isActive and L["Click: show it in the list"] or L["Click: guide this one"])
    GameTooltip_AddInstructionLine(GameTooltip, L["Shift + click: stop tracking"])
    GameTooltip_AddInstructionLine(GameTooltip, L["Right click: more options"])
    GameTooltip:Show()
end

local function Row(i)
    if rows[i] then return rows[i] end
    local r = CreateFrame("Button", nil, panel)
    r:SetSize(WIDTH - PAD * 2, ROW_H)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(28, 28)
    r.icon:SetPoint("TOPLEFT", 0, -2)
    r.name = Text(r, "GameFontNormal")
    r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 6, 0)
    r.name:SetPoint("RIGHT", r, "RIGHT", 0, 0)
    r.name:SetWordWrap(false)
    r.state = Text(r, "GameFontHighlightSmall")
    r.state:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -2)
    r.state:SetPoint("RIGHT", r, "RIGHT", 0, 0)
    r.state:SetWordWrap(false)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", function(self, button) Tracker.Click(self.id, button, self, false) end)
    r:SetScript("OnEnter", function(self) if self.id then ShowTip(self, self.id, false) end end)
    r:SetScript("OnLeave", GameTooltip_Hide)
    rows[i] = r
    return r
end

---The active mount's block: its name, the step, our arrow, where, how it is got, and the buttons.
local function BuildActive(p)
    local a = CreateFrame("Frame", nil, p)
    a:SetWidth(WIDTH - PAD * 2)
    a.head = CreateFrame("Button", nil, a)
    a.head:SetPoint("TOPLEFT")
    a.head:SetPoint("TOPRIGHT")
    a.icon = a.head:CreateTexture(nil, "ARTWORK")
    a.icon:SetSize(28, 28)
    a.icon:SetPoint("TOPLEFT", 0, -2)
    a.name = Text(a.head, "GameFontNormal")
    a.name:SetPoint("TOPLEFT", a.icon, "TOPRIGHT", 6, 0)
    a.name:SetWidth(WIDTH - PAD * 2 - 34)
    a.name:SetWordWrap(true)         -- two lines, never the game's "..."
    a.name:SetMaxLines(2)
    a.head:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    a.head:SetScript("OnClick", function(self, button)
        local s = ns.Guide.CurrentStep()
        if s then Tracker.Click(s.root, button, self, true) end
    end)
    a.head:SetScript("OnEnter", function(self)
        local s = ns.Guide.CurrentStep()
        if s then ShowTip(self, s.root, true) end
    end)
    a.head:SetScript("OnLeave", GameTooltip_Hide)
    -- our arrow: the game's quest arrow (the one of the minimap), turned toward the place
    a.arrow = a:CreateTexture(nil, "ARTWORK")
    a.arrow:SetAtlas("minimap-questarrow")
    a.arrow:SetSize(ARROW, ARROW)
    a.dist = Text(a, "GameFontHighlightSmall", "CENTER")
    a.dist:SetWidth(ARROW + 20)
    a.dist:SetPoint("TOP", a.arrow, "BOTTOM", 0, -2)
    a.step = Text(a, "GameFontHighlight")
    a.step:SetWidth(WIDTH - PAD * 2 - ARROW - 14)
    a.step:SetWordWrap(true)
    a.step:SetMaxLines(3)
    a.where = Text(a, "GameFontHighlightSmall")
    a.where:SetWidth(WIDTH - PAD * 2 - ARROW - 14)
    a.where:SetTextColor(LIGHTGRAY_FONT_COLOR:GetRGB())
    a.note = Text(a, "GameFontHighlightSmall")
    a.note:SetWidth(WIDTH - PAD * 2 - ARROW - 14)
    a.note:SetTextColor(ORANGE_FONT_COLOR:GetRGB())
    a.help = Text(a, "GameFontHighlightSmall")
    a.help:SetWidth(WIDTH - PAD * 2)
    a.help:SetWordWrap(true)
    a.desc = Text(a, "GameFontHighlightSmall")
    a.desc:SetWidth(WIDTH - PAD * 2)
    a.desc:SetWordWrap(true)
    a.desc:SetTextColor(LIGHTGRAY_FONT_COLOR:GetRGB())
    local function B(label, w, click)
        local b = ns.Style.NewButton(a, label, w, 22)
        b:SetScript("OnClick", click)
        return b
    end
    -- the map pin: a square button with the game's pin, its name in the tooltip
    a.pin = B("", 30, function() local s = ns.Guide.CurrentStep() if s then ns.Guide.Point(s, true) end end)
    a.pin:SetWidth(30)
    a.pin.icon = a.pin:CreateTexture(nil, "OVERLAY")
    a.pin.icon:SetAtlas("Waypoint-MapPin-Tracked")
    a.pin.icon:SetSize(18, 18)
    a.pin.icon:SetPoint("CENTER")
    a.pin:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip_SetTitle(GameTooltip, ns.G("MAP_PIN", "Map Pin"))
        GameTooltip_AddInstructionLine(GameTooltip, L["Click: put the map pin on the place"])
        GameTooltip:Show()
    end)
    a.pin:SetScript("OnLeave", GameTooltip_Hide)
    a.pin:SetMotionScriptsWhileDisabled(true)
    a.skip = B(L["Skip"], 80, function() ns.Guide.Skip() end)
    a.nextB = B(L["Next"], 80, function() ns.Guide.Next() end)
    -- (05/12, a tester: "pode por um botao de parar de rastrear") the buttons say what they do: "Next" read as "the
    -- next objective" beside Skip; and stopping was only Shift + click or the menu. Stop: a square button with the
    -- game's red X, the game's words in its tooltip.
    local function Tip(b, title, line, instr)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip_SetTitle(GameTooltip, title)
            if line then GameTooltip_AddHighlightLine(GameTooltip, line, true) end
            if instr then GameTooltip_AddInstructionLine(GameTooltip, instr) end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        b:SetMotionScriptsWhileDisabled(true)
    end
    Tip(a.skip, L["Skip"], L["Skip this place: the next one of this mount comes."])
    Tip(a.nextB, L["Next"], L["Guide the next mount you track."])
    a.stop = B("", 30, function()
        local s = ns.Guide.CurrentStep()
        if s and s.root then
            ns.Guide.Track(s.root, false)
            if ns.RefreshWindow then ns.RefreshWindow() end
        end
    end)
    a.stop:SetWidth(30)
    a.stop.icon = a.stop:CreateTexture(nil, "OVERLAY")
    a.stop.icon:SetAtlas("common-icon-redx")
    a.stop.icon:SetSize(14, 14)
    a.stop.icon:SetPoint("CENTER")
    Tip(a.stop, ns.G("OBJECTIVES_STOP_TRACKING", "Stop Tracking"), nil, L["Click: stop tracking it"])
    a.rule = a:CreateTexture(nil, "ARTWORK")
    ns.Style.Divider(a.rule)
    a.rule:SetHeight(1)
    return a
end

---Opens the window on the mount (its row in the list, its card).
local function ShowInList(id)
    local entry = ns.EntryOf and ns.EntryOf(id)
    if not entry then return end
    if ns.ShowMount then ns.ShowMount(entry) return end
    if ns.ToggleWindow and not (ns.Window and ns.Window() and ns.Window():IsShown()) then ns.ToggleWindow() end
    if ns.SelectEntry then ns.SelectEntry(entry) end
end

---THE CLICKS of a mount in the tracker, as the game's own objective tracker does them: Shift + click links it in the
---chat when the chat box is open, else STOPS TRACKING it; right click opens the menu; a click makes it the active one
---(on the active one: shows it in the window).
function Tracker.Click(id, button, owner, isActive)
    if not id then return end
    local chatOpen = ChatFrameUtil and ChatFrameUtil.GetActiveWindow and ChatFrameUtil.GetActiveWindow()
    if button == "RightButton" then
        return Tracker.Menu(owner, id, isActive)
    end
    if IsModifiedClick("CHATLINK") and chatOpen then
        local entry = ns.EntryOf and ns.EntryOf(id)
        local link = entry and entry.spellID and C_Spell and C_Spell.GetSpellLink and C_Spell.GetSpellLink(entry.spellID)
        if link and ChatFrameUtil and ChatFrameUtil.InsertLink then ChatFrameUtil.InsertLink(link) end
    elseif IsModifiedClick("QUESTWATCHTOGGLE") and ns.Guide.IsTracked(id) then
        ns.Guide.Track(id, false)
        if ns.RefreshWindow then ns.RefreshWindow() end
    elseif not isActive and ns.Guide.IsTracked(id) then
        ns.Guide.SetActive(id)
    else
        ShowInList(id)
    end
end

---The menu of a mount in the tracker, in the game's words where it has them (MAP_PIN, OBJECTIVES_STOP_TRACKING,
---QUEST_LOG_UNTRACK_ALL), on the game's menu (MenuUtil).
function Tracker.Menu(owner, id, isActive)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
    local entry = ns.EntryOf and ns.EntryOf(id)
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle(entry and entry.name or "?")
        if not isActive and ns.Guide.IsTracked(id) then
            root:CreateButton(L["Guide this one"], function() ns.Guide.SetActive(id) end)
        end
        if isActive then
            local s = ns.Guide.CurrentStep()
            if s and s.place and s.reachable ~= false then
                root:CreateButton(ns.G("MAP_PIN", "Map Pin"), function() ns.Guide.Point(s, true) end)
            end
            if s and (s.missing or 0) > 1 then root:CreateButton(L["Skip"], function() ns.Guide.Skip() end) end
            if s and s.ach then
                root:CreateButton(ns.G("OBJECTIVES_VIEW_ACHIEVEMENT", "Open Achievement"), function() ns.OpenAchievement(s.ach) end)
            end
        end
        root:CreateButton(L["Show in the list"], function() ShowInList(id) end)
        if ns.Guide.IsTracked(id) then
            root:CreateButton(ns.G("OBJECTIVES_STOP_TRACKING", "Stop Tracking"), function()
                ns.Guide.Track(id, false)
                if ns.RefreshWindow then ns.RefreshWindow() end
            end)
        end
        root:CreateDivider()
        root:CreateButton(ns.G("QUEST_LOG_UNTRACK_ALL", "Untrack All"), function()
            ns.Guide.UntrackAll()
            if ns.RefreshWindow then ns.RefreshWindow() end
        end)
    end)
end

---COLLAPSED (the game's objective tracker has no close, it has a minimize button): only the header stays, with how
---many are tracked. Kept in the settings.
function Tracker.SetCollapsed(on)
    ns.db.trackerCollapsed = on and true or false
    Tracker.hidden = false
    Tracker.Refresh()
end

function Tracker.IsCollapsed() return ns.db and ns.db.trackerCollapsed and true or false end

local function Build()
    if panel then return panel end
    panel = CreateFrame("Frame", ADDON .. "Tracker", UIParent)
    panel:SetSize(WIDTH, 80)
    panel:SetFrameStrata("MEDIUM")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        ns.db.trackerPos = { p, rp, x, y }
    end)
    local pos = ns.db.trackerPos
    if type(pos) == "table" and pos[1] then
        panel:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    else
        panel:SetPoint("RIGHT", UIParent, "RIGHT", -60, -120)
    end
    panel.head = ns.Style.Window(panel, { seal = false, subtitle = "", noClose = true })
    panel.head.title:SetText(ns.TITLE)
    panel.collapse = CreateFrame("Button", nil, panel)
    panel.collapse:SetSize(18, 19)
    panel.collapse:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -8, -8)
    panel.collapse:SetScript("OnClick", function() Tracker.SetCollapsed(not Tracker.IsCollapsed()) end)
    panel.collapse:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip_SetTitle(GameTooltip, ns.TITLE)
        GameTooltip_AddInstructionLine(GameTooltip, Tracker.IsCollapsed() and L["Click: show the tracker"] or L["Click: collapse the tracker"])
        GameTooltip:Show()
    end)
    panel.collapse:SetScript("OnLeave", GameTooltip_Hide)
    panel.count = Text(panel, "GameFontHighlightSmall", "RIGHT")
    panel.count:SetPoint("RIGHT", panel.collapse, "LEFT", -6, 0)
    panel.count:SetTextColor(LIGHTGRAY_FONT_COLOR:GetRGB())
    panel.active = BuildActive(panel)
    panel.more = Text(panel, "GameFontHighlightSmall")
    panel.more:SetTextColor(LIGHTGRAY_FONT_COLOR:GetRGB())
    -- the arrow turns as the player turns and walks: a look every 0.05 s while the panel shows
    local acc = 0
    panel:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + (elapsed or 0)
        if acc < 0.05 then return end
        acc = 0
        Tracker.UpdateArrow()
    end)
    panel:Hide()
    return panel
end

---Turns our arrow toward the active place and writes the distance (dim where the game gives no position).
function Tracker.UpdateArrow()
    if not (panel and panel.active:IsShown()) then return end
    local a = panel.active
    local angle, yards = ns.Guide.Arrow()
    if angle then
        a.arrow:SetRotation(angle)
        a.arrow:SetDesaturated(false)
        a.arrow:SetAlpha(1)
        a.dist:SetText(ns.G("IN_GAME_NAVIGATION_RANGE", "%s yds"):format(BreakUpLargeNumbers(math.floor(yards + 0.5))))
    else
        a.arrow:SetRotation(0)
        a.arrow:SetDesaturated(true)
        a.arrow:SetAlpha(0.35)
        a.dist:SetText("")
    end
end

---Draws the active block from `y` down; returns the y under it.
local function DrawActive(s, y)
    local a = panel.active
    a:ClearAllPoints()
    a:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -y)
    local ay = 0
    a.icon:SetTexture(s.icon or 134400)
    a.name:SetText(s.name or "?")
    local headH = math.max(32, math.max(Height(a.name), 14) + 4)
    a.head:SetHeight(headH)
    ay = ay + headH + 6
    a.arrow:ClearAllPoints()
    a.arrow:SetPoint("TOPLEFT", a, "TOPLEFT", 0, -ay)
    local tx = ARROW + 14
    a.step:ClearAllPoints()
    a.step:SetPoint("TOPLEFT", a, "TOPLEFT", tx, -ay)
    a.step:SetText(ns.Guide.StepText(s))
    local ty = ay + Height(a.step) + 4
    a.where:ClearAllPoints()
    a.where:SetPoint("TOPLEFT", a, "TOPLEFT", tx, -ty)
    local where
    if s.travel then
        -- the trip, leg by leg (Travel.lua): what to do now, where, then the next one and the whole way's time
        local goal = s.target and ns.Guide.PlaceText(s.target)
        where = L["Way there (%d to go)"]:format(s.travel.n) .. ": " .. s.travel.text
            .. (s.place and ("|n" .. ns.Guide.PlaceText(s.place)) or "")
            .. (s.travel.after and ("|n" .. L["Then: %s"]:format(s.travel.after)) or "")
            .. "|n" .. L["The whole way: about %s."]:format(ns.Travel.Clock(s.travel.seconds))
            .. (goal and ("|n" .. goal) or "")
    else
        where = ns.Guide.PlaceText(s.place)
    end
    a.where:SetText(where or "")
    a.where:SetShown(where ~= nil)
    if where then ty = ty + Height(a.where) + 2 end
    a.note:ClearAllPoints()
    if s.reachable == false and not s.travel then
        a.note:SetText(L["Go to your faction's capital: its portal room takes you there."])
        a.note:SetPoint("TOPLEFT", a, "TOPLEFT", tx, -ty)
        a.note:Show()
        ty = ty + Height(a.note) + 2
    else
        a.note:Hide()
    end
    ay = math.max(ty, ay + ARROW + 16) + 6
    a.help:ClearAllPoints()
    if s.help then
        a.help:SetText(s.help)
        a.help:SetPoint("TOPLEFT", a, "TOPLEFT", 0, -ay)
        a.help:Show()
        ay = ay + Height(a.help) + 4
    else
        a.help:Hide()
    end
    a.desc:ClearAllPoints()
    if s.desc and s.desc ~= "" then
        a.desc:SetText(s.desc)
        a.desc:SetPoint("TOPLEFT", a, "TOPLEFT", 0, -ay)
        a.desc:Show()
        ay = ay + Height(a.desc) + 4
    else
        a.desc:Hide()
    end
    ay = ay + 4
    a.pin:ClearAllPoints()
    a.pin:SetPoint("TOPLEFT", a, "TOPLEFT", 0, -ay)
    a.pin:SetEnabled(s.place ~= nil and s.reachable ~= false)
    a.pin.icon:SetDesaturated(not (s.place ~= nil and s.reachable ~= false))
    a.skip:ClearAllPoints()
    a.skip:SetPoint("LEFT", a.pin, "RIGHT", 6, 0)
    a.skip:SetEnabled((s.missing or 0) > 1)
    a.nextB:ClearAllPoints()
    a.nextB:SetPoint("LEFT", a.skip, "RIGHT", 6, 0)
    a.nextB:SetEnabled(#ns.Guide.Tracked() > 1)
    a.stop:ClearAllPoints()
    a.stop:SetPoint("LEFT", a.nextB, "RIGHT", 6, 0)
    ay = ay + 22 + 10
    a.rule:ClearAllPoints()
    a.rule:SetPoint("TOPLEFT", a, "TOPLEFT", 0, -ay)
    a.rule:SetPoint("TOPRIGHT", a, "TOPRIGHT", 0, -ay)
    ay = ay + 8
    a:SetHeight(ay)
    a:Show()
    Tracker.UpdateArrow()
    return y + ay
end

function Tracker.Refresh()
    if not ns.db then return end
    -- the card's button and the rows' diamonds say the same as the tracker (a mount untracked from here)
    if ns.RefreshDetail and Tracker.lastCount ~= #ns.Guide.Tracked() then
        Tracker.lastCount = #ns.Guide.Tracked()
        ns.RefreshDetail()
    end
    local list = ns.Guide.Tracked()
    local s = ns.Guide.CurrentStep()
    if ns.db.tracker == false or (#list == 0 and not s) or Tracker.hidden then
        if panel then panel:Hide() end
        return
    end
    Build()
    local collapsed = Tracker.IsCollapsed()
    panel.collapse:SetNormalAtlas(collapsed and "ui-questtrackerbutton-expand-all" or "ui-questtrackerbutton-collapse-all")
    panel.collapse:SetPushedAtlas(collapsed and "ui-questtrackerbutton-expand-all-pressed" or "ui-questtrackerbutton-collapse-all-pressed")
    panel.count:SetText(L["%d tracked"]:format(#list))
    if collapsed then
        panel.active:Hide()
        for _, r in ipairs(rows) do r:Hide() end
        panel.more:SetText("")
        panel:SetHeight(36)
        panel:Show()
        return
    end
    local y = 40
    if s then
        y = DrawActive(s, y)
    else
        panel.active:Hide()
    end
    local shown, others = 0, 0
    for _, id in ipairs(list) do
        if not (s and id == s.root) then
            others = others + 1
            if shown < MAX_ROWS then
                shown = shown + 1
                local r = Row(shown)
                local entry = ns.EntryOf and ns.EntryOf(id)
                r.id = id
                r:ClearAllPoints()
                r:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -(y + (shown - 1) * ROW_H))
                r.icon:SetTexture(entry and entry.icon or 134400)
                r.name:SetText(entry and entry.name or "?")
                local text, c = "", LIGHTGRAY_FONT_COLOR
                local near = ns.Guide.Near(id)
                if near then
                    -- while you're here: its place is close, worth getting on the way
                    text = L["Near you: %s"]:format(ns.G("IN_GAME_NAVIGATION_RANGE", "%s yds"):format(
                        BreakUpLargeNumbers(math.floor(near + 0.5))))
                    c = GREEN_FONT_COLOR
                else
                    local rs = ns.Guide.Step(id)
                    text = rs and ((rs.place and ns.Guide.PlaceText(rs.target or rs.place)) or KindText(rs.kind) or rs.text) or ""
                end
                r.state:SetText(text)
                r.state:SetTextColor(c:GetRGB())
                r:Show()
            end
        end
    end
    for i = shown + 1, #rows do rows[i]:Hide() end
    local extra = others - shown
    panel.more:ClearAllPoints()
    panel.more:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -(y + shown * ROW_H))
    panel.more:SetText(extra > 0 and L["and %d more"]:format(extra) or "")
    panel:SetHeight(y + shown * ROW_H + (extra > 0 and 18 or 0) + PAD)
    panel:Show()
end

function Tracker.Hide()
    Tracker.hidden = true
    if panel then panel:Hide() end
end

function Tracker.Show()
    Tracker.hidden = false
    if ns.db then ns.db.trackerCollapsed = false end
    Tracker.Refresh()
end

---Shown and open: collapse it; collapsed: open it (/rmt tracker).
function Tracker.Toggle()
    if panel and panel:IsShown() and not Tracker.IsCollapsed() then
        Tracker.SetCollapsed(true)
    else
        Tracker.Show()
    end
end

function Tracker.Panel() return panel end
