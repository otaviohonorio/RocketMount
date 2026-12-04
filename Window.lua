-- RocketMount | Window.lua
-- The window: the ranked list on the left, the card of the chosen mount on the right.
--
-- (!) REBUILT ON BLIZZARD'S OWN PARTS (23/09). The user put this window next to RocketSwap's in
-- one screenshot and asked for the same *"cara de Blizzard"*. This one was drawn by hand -- a
-- flat colour backdrop, the damage meter's header strip, a glyph for a close button, the old
-- `UIPanelScrollFrameTemplate` with its arrow buttons and self-painted rows -- and next to a
-- native frame every one of those reads as a stranger.
--
-- The reference is the game's own MOUNT JOURNAL (`Blizzard_MountCollection.xml`, 12.1.0, read
-- in the Gethe/wow-ui-source mirror), because it is the same content: a list of mounts with a
-- search, a filter and a detail pane. Every number below that is not derived is from there or
-- from RocketSwap's window, which follows the same template:
--
--   frame      `ButtonFrameTemplate` (its Inset, Esc, footer band of 26) dressed by `Style.Window` since 18/11:
--              our panel, the stone, the header with the seal and the close X (the template's own art hidden)
--   counter    our field boxes in the header's right (were `InsetFrameTemplate3` in the attic)
--   list       the template's `Inset` from y -60; the segmented tabs (`Style.Tabs`), the search
--              (SearchBoxTemplate) and the filter (`WowStyle1FilterDropdownTemplate`), dressed by Style,
--              INSIDE its top 36 px; `WowScrollBoxList` + `MinimalScrollBar` below them
--   row        `MountListButtonTemplate`'s parts: 46 high, `PetList-ButtonBackground`, select
--              and highlight atlases, 38 icon hanging in a 44 left padding, name in
--              `GameFontNormal`, the second line in `GameFontHighlightSmall` + LIGHTGRAY
--   card       on the window background, not an inset -- RocketSwap's right column: the
--              inset's marble is a LIST background
local ADDON, ns = ...
local L = ns.L

local S = ns.Skin

-- The template's anatomy (`PANEL_INSET_*`, `SharedUIPanelTemplates.lua:4-9`; RocketSwap UI.lua).
local INSET_X = 4             -- the inset's left edge
local LIST_TOP = -60          -- top of the inset: below the portrait (disc of 58 at (26, -22))
-- The band the template reserves at the bottom (26), plus the support line below it (Donate.lua,
-- `DONATE_ROW`, 27/09).
local DONATE_ROW = ns.DONATE_ROW or 0
local FOOTER = 26 + DONATE_ROW
-- (18/11) THE MODERN ROCKET IDENTITY (Style.Window; mockup/PREVIA Identidade Rocket - Rocket Mount.png, approved by the
-- user): the header (Style.HEAD) holds the seal, the name, "where to start" and, at its right, the three counters; the
-- controls' row under it (the inset's top SEARCH_H) holds the segmented tabs, the search, the filter and the tips.
local COUNTER_Y = -28         -- the counters' top, on the subtitle's line of the header
local COUNTER_H, COUNTER_PAD, COUNTER_GAP = 22, 10, 8
local CONTROLS_Y = -68        -- the tabs' row: 8 under the inset's top (LIST_TOP), inside its SEARCH_H
local EDGE = 12               -- the header's and the controls' margin from the window's sides
local SEARCH_W, SEARCH_MIN = 200, 120
local GUTTER = 20             -- between the list and the card (MountJournal, RocketSwap)
local RIGHT_MARGIN = 20       -- the card's art ends 20 from the right edge (RocketSwap)

-- The list column. The inset holds, on top, the search row (36, as in the journal) and the
-- column headers under it; the scroll box starts below both, 3 in from each side; the scroll bar
-- sits inside the inset's right side.
--
-- (!) WIDER AND WITH COLUMNS (25/09). The user: one list instead of bands, with tags, filter by
-- expansion, *"alarga a tela para incluir mais estes elementos na linha e pode engrossar um
-- pouco a linha"*. 460 -> 660 buys the Type and Expansion columns; the card keeps its 360.
-- 660 -> 840 (25/09): *"um pouco mais larga (...) para o conteudo de cada coluna caber melhor"*.
-- 840 -> 910 (21/10): the Attempts column (60 and its gap), so no other column gives up width;
-- the window is 1314, inside the 1325 a 16:9 screen at scale 1 leaves.
local LIST_W = 910
local SEARCH_H = 36
local HEADER_H = 26
local SEARCH_ROW = SEARCH_H + HEADER_H   -- where the scroll box starts inside the inset
local ATT_SUMMARY_H = 20      -- (18/11) the Attempts tab's summary line, under the controls' row
local SCROLLBAR_W = 17        -- what `AddManagedScrollBarVisibilityBehavior` gives up (RocketSwap)
local ROW_PAD = 44            -- the journal's left padding: room for the icon hanging off the row

-- Reading measure: the card is prose (Blizzard's "how to get it", the check-the-vendor note),
-- and running text wants 45 to 75 characters a line. At the game's 12pt, 360px is ~60.
local DETAIL_W = 360

local COL_X = INSET_X + LIST_W + GUTTER
-- (04/11) THE RIGHT COLUMN LEFT THE WINDOW. The user: *"era para abrir a linha para por os dados de texto e reduzir a
-- largura da janela"*. The mount's text opens under its row in the List tab (the drawer, below), and in the
-- Collection and Attempts tabs it goes to the docked window under the 3D (the user's choice, 04/11). The window ends
-- where the list's inset ends, plus the template's right border (the inset's right edge sits 6 in).
local WINDOW_W = INSET_X + LIST_W + 6
local WINDOW_H = 660 + DONATE_ROW   -- 580 -> 660 with the width; + the support line, same list

-- The row and its columns. Every x is derived from the one before it, so a column that grows
-- pushes the next instead of sitting on it -- the geometry test checks every gap.
-- (!) THE ROW IS A CARD (06/10). The user: *"a imagem da montaria ta muito grudada no canto
-- esquerdo, tu acha que fazer a linha sendo um card mais bonito fica melhor?"*. The row copied
-- the journal's, whose icon HANGS OFF the plate: on a list this wide it sat two points outside
-- the list's left edge, alone. Now the plate runs from edge to edge with the icon INSIDE it, in
-- the frame the game's collections use, and there is air between one row and the next. The
-- columns did not move: only the name starts after the icon. Seen first in a preview made out
-- of the game with the client's art (`.release/previa_lista.py`); the little progress bar of
-- that preview was dropped at the user's word.
-- (!) THE CARD HAS A BEVEL (03/11). With the Journeys' card (Journey.lua) the row's art has an edge of EDGE (15) on
-- each side and the stone inside it starts at INNER (11): everything of the row stays INSIDE that, or it spills over
-- the bevel -- the user's screenshot of 03/11 marked the ring over the top, bottom and left edges, the second line of
-- the description over the bottom edge and the number's bar on the right edge (*"coisa vazando pra fora, com
-- espaçamento ruim, não ficando ajustado de lugar conforme o fundo"*). The harness checks every piece against the
-- card's inner area (lesson L-054).
local ROW_H = 70              -- 46 in the journal; 54 until 06/10; 58 until 03/11 (the bevel)
local ROW_ICON = 36           -- 40 until 03/11: the ring (48) fits the card's inside (70 - 2 x 11)
local ROW_GAP = 4             -- between one card and the next
local ICON_INSET = 24         -- from the card's left edge to the icon: the ring clears the bevel (15) by 3
local ICON_FRAME = math.floor(56 * ROW_ICON / 42 + 0.5)   -- the game's frame is 56 around an icon of 42
local ROW_W = LIST_W - 3 - 3 - SCROLLBAR_W - ROW_PAD
local COL_GAP = 10
-- The name starts 14 after the icon; the icon ends at ICON_INSET + ROW_ICON of the plate, and the
-- plate starts ROW_PAD to the left of the row's own frame.
local NAME_X = ICON_INSET + ROW_ICON + 14 - ROW_PAD
-- (01/12) THE FOREVER HAS NO EXPANSIONS (Expansion.ANY): no Expansion column, and its width goes to the name and the
-- line under it, which carries what is missing (level, riding, price).
local HAS_EXP = ns.Expansion and ns.Expansion.ANY
local EXP_FULL = 124
local NAME_W = 302 - NAME_X + (HAS_EXP and 0 or EXP_FULL + COL_GAP)   -- the type column at 312 (with expansions)
local TAG_X, TAG_W = NAME_X + NAME_W + COL_GAP, 210   -- three tags
local EXP_X, EXP_W = TAG_X + TAG_W + COL_GAP, HAS_EXP and EXP_FULL or 0
local PCT_W, PCT_INSET = 56, 20   -- 64 x 8 until 03/11: the number and its bar inside the right bevel (15)
local PCT_X = ROW_W - PCT_INSET - PCT_W
-- The map pin of the row (02/10): its own column between the expansion and the number. The
-- name gave 24 and the expansion 6 for it.
local PIN_W = 22
local PIN_X = HAS_EXP and EXP_X + EXP_W + COL_GAP or EXP_X
-- (21/10) THE ATTEMPTS COLUMN, beside the number it goes with (a drop's chance). The user: *"o
-- numero de tentativas podia virar colunas para os que é possível contar mesmo lendo a API ou
-- contando desde o addon instalado"*. 60: "Tentativas" is 50 in the header's font (frizqt, 10).
local ATT_W = 60
local ATT_X = PIN_X + PIN_W + COL_GAP
local ATT_DONE = 14   -- (22/10) the check mark of a source done in this lockout, inside the cell

ns.Geometry = {
    windowW = WINDOW_W, windowH = WINDOW_H,
    insetX = INSET_X, listW = LIST_W, gutter = GUTTER, colX = COL_X,
    detailW = DETAIL_W, rightMargin = RIGHT_MARGIN, listTopY = LIST_TOP,
    scrollbarW = SCROLLBAR_W, rowPad = ROW_PAD, rowGap = ROW_GAP, iconInset = ICON_INSET,
    rowIcon = ROW_ICON, iconFrame = ICON_FRAME, attDone = ATT_DONE, pctW = PCT_W, pctInset = PCT_INSET,
    nameTop = 13, whyGap = 4, headlineUp = 6, barGap = 4, barH = 9,
    rowW = ROW_W, rowH = ROW_H, listTop = LIST_TOP, footer = FOOTER, donateRow = DONATE_ROW,
    cols = {
        { name = "name", x = NAME_X, w = NAME_W }, { name = "tag", x = TAG_X, w = TAG_W },
        { name = "exp", x = EXP_X, w = EXP_W }, { name = "pin", x = PIN_X, w = PIN_W },
        { name = "att", x = ATT_X, w = ATT_W }, { name = "pct", x = PCT_X, w = PCT_W },
    },
}
-- no Expansion column (the Forever): out of the list, so the geometry checks the columns that are drawn
if not HAS_EXP then table.remove(ns.Geometry.cols, 3) end

local window, list, detail
local selected           -- the entry on the card, matched by mountID across rebuilds
local activeTab = "list" -- "list", "collection", "attempts" or "settings" (see ns.SetWindowTab)
-- Which recycled frames were already built. A field on the frame (`row.built`) would do in the
-- game, but the harness answers every unknown field with a function -- truthy -- and the row
-- was never built there. A table of our own means the same thing in both.
local built = setmetatable({}, { __mode = "k" })

local function Text(parent, fontObject, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", fontObject)
    fs:SetJustifyH(justify or "LEFT")
    return fs
end

local function Same(a, b)
    return a ~= nil and b ~= nil and (a == b or (a.mountID ~= nil and a.mountID == b.mountID))
end

--------------------------------------------------------------------------------
-- The card (right column)
--
-- (!) A DESCRIPTION, NOT A RECORD (27/09). The user asked for the mount's flavour line, who
-- sells it and where, and how to get what it costs: *"com uma boa descrição tanto na popup
-- quanto na janela do addon"*.
--
-- What is said, in the player's language, is what the game itself says:
--
--   the mount's flavour text                    `GetMountInfoExtraByID`
--   how it is obtained                          the journal's own source text
--   what the currency or item it costs IS       `GetCurrencyInfo().description`, the item's
--                                               flavour text (where it comes from, who takes it)
--   what the achievement asks, and what is left `GetAchievementInfo`, the criteria not yet done
--   on which difficulty it drops                `GetDifficultyInfo`
--
-- plus what this addon already knew: every place, each requirement met or not, the chance, how
-- often the loot comes back. `ns.DetailBlocks` builds it once; the card draws it and the map
-- tooltip quotes it (MapPins.Tooltip), so the two cannot say different things.
--------------------------------------------------------------------------------

-- How many of an achievement's missing criteria are listed before "and N more".
local MAX_CRITERIA = 6
-- And how many places.
local MAX_PLACES = 4
-- The scroll bar of the card sits in the window's right margin: 6 of air, then the bar, which
-- is 8 wide (`MinimalScrollBar.xml`).
local CARD_BAR_GAP = 6
local CARD_BAR_W = 8
local CARD_H = WINDOW_H + LIST_TOP - FOOTER - 6
ns.Geometry.cardBarGap, ns.Geometry.cardBarW, ns.Geometry.cardH = CARD_BAR_GAP, CARD_BAR_W, CARD_H

-- (!) THE MOUNT IN 3D, ON TOP OF THE CARD (06/10). The user: *"queria ter o 3d/4d da montaria
-- quando seleciona ela"*. It is the scene of the game's own Mount Journal, built the way
-- `MountJournal_UpdateMountDisplay` builds it (Blizzard_MountCollection.lua, 12.1.0): the scene
-- the game names for that mount, the actor tagged "unwrapped" with the mount's display, the
-- player on its back when the journal's own switch says so, the journal's backdrop and shadow,
-- and the game's rotate/zoom/reset buttons on mouse-over. (The scene template became the
-- PANNING one the same day: see `FrameMount`.) It stays FIXED above the text: the
-- scene takes the mouse wheel to zoom, and inside the scrolling card it would steal the scroll.
local MODEL_H = 210
local MODEL_GAP = 10
ns.Geometry.modelH, ns.Geometry.modelGap = MODEL_H, MODEL_GAP

-- (!) THE 3D IN A WINDOW OF ITS OWN, DOCKED TO THE MAIN ONE (04/11). The user, with the game's Dressing Room beside
-- the window: *"ela pode abrir mostrando as informações de texto dela, e um quadro adicional ao lado sem empurrar
-- linhas e nem nada a imagem 3d da montaria"*, *"janela fixa sem deslocar nada (...) essa janela ao lado abrindo,
-- podendo só ela ser fechada, mas colada na janela"*. Until then (03/11) the clicked row opened 230 taller with the
-- scene in it: the rows moved, and the card's stone stretched with the row (*"parece uma gambiarra o fundo dentro do
-- card com ele abrindo e fechando"*). Now the rows never change height; a click puts the mount on the card on the
-- right (as before) and in this window, the game's `ButtonFrameTemplate` (portrait = the mount's icon, the title with
-- the game's own word for the Dressing Room, `DRESSUP_FRAME`), the same height as the main window, its inset on the
-- same lines. Its close button closes only it; the next click on a row opens it again. Out of the scrolling list,
-- the scene takes the mouse wheel again (zoom), like the journal's.
local PREVIEW_W = 400   -- with the main window (920) inside the 16:9 screen at scale 1 (1365), with room
local PREVIEW_GAP = 0     -- docked: edge to edge
local PREVIEW_SPLIT_H = 300   -- the 3D's height when the text is under it (Collection, Attempts)
local PREVIEW_TEXT_PAD = 10
ns.Geometry.previewW = PREVIEW_W
-- (04/11) THE DRAWER: the mount's text opens under its card. The card never changes (the user: *"não muda a linha do
-- card ao abrir, só abre o quadrado mesmo com as informações"*). On the user's own mark (two red lines on the preview:
-- *"faz abrir quadrado ali nas linhas retas vermelhas"*) it is a frame only -- *"pode ficar sem fundo por enquanto
-- para não espichar o fundo do card"* --: its sides go straight down from where the card's bottom chamfers end, its
-- bottom is the card's with its chamfered corners, the inside is the list's own dark. Two pieces of the card's art
-- (tools/arte_cartao_adaptar.py: Drawer = the side bands, DrawerBottom); preview mockup/PREVIA Rocket Mount - gaveta
-- colada no cartao.png. The text column starts under the mount's name; the buttons make a column on the right. The
-- scene stays in the docked window.
local DRAWER_GAP = -3         -- the drawer climbs over the card's bottom shadow: its sides start at the card's line
local DRAWER_X = 5.84         -- from the card box's left: where the card's bottom chamfer ends (minus the file's shadow)
local DRAWER_W = 875.32       -- the drawer file's width (the card's straight bottom line plus the shadow on each side)
local DRAWER_BOTTOM_H = 35    -- (until 04/11: the bottom piece; kept for the geometry table)
-- (04/11) THE BUTTON CARD: the drawer is closed by a card like the clickable one (the user: "no fim da gaveta ter outro
-- card igual do clicavel mas só com os botões wowhead e etc"), the same art (Card.png) at the row's size -- not
-- stretched --, aligned with the card above; the buttons side by side on its right, centred on its height. The sides
-- end into its top line (it climbs FOOT_OVER over them). Preview: mockup/PREVIA Rocket Mount - gaveta com cartao de
-- botoes.png.
local FOOT_H = ROW_H
local FOOT_OVER = 3
local FOOT_GAP = 8            -- between the buttons
local FOOT_RIGHT = 34         -- from the card's right edge to the last button (the percentage's own margin)
local DRAWER_SIDE = 5.5       -- each side band of the drawer (11 px of its file): the stone runs between them
local DRAWER_PAD = 12         -- from the card's line to the text, and from the text to the bottom line
local DRAWER_TEXT_X = ICON_INSET + ROW_ICON + 14 - DRAWER_X   -- under the name (NAME_X, from the card's left)
local DRAWER_TEXT_W = 480
local DRAWER_BTN_W = 160
local DRAWER_BTN_X = ROW_W + ROW_PAD - DRAWER_X - 34 - DRAWER_BTN_W
local DRAWER_TEXT_TOP = -DRAWER_GAP + DRAWER_PAD   -- the text starts this far from the drawer's top
local DRAWER_FILE_W, DRAWER_BODY_FILE_H, DRAWER_PIECE_FILE_H = 2048, 1024, 128
local DRAWER_ART_W = 1751     -- the pieces' width in their files (DRAWER_W at 2 per point)
ns.Geometry.drawer = { gap = DRAWER_GAP, pad = DRAWER_PAD, x = DRAWER_X, w = DRAWER_W, textX = DRAWER_TEXT_X,
    textW = DRAWER_TEXT_W, btnX = DRAWER_BTN_X, btnW = DRAWER_BTN_W, bottomH = DRAWER_BOTTOM_H, footH = FOOT_H,
    footOver = FOOT_OVER, footGap = FOOT_GAP, footRight = FOOT_RIGHT, side = DRAWER_SIDE,
    textTop = DRAWER_TEXT_TOP, artW = DRAWER_ART_W }
local drawer, rowView, sideView   -- the drawer (one, moved to the open row), the two views of the text
local expanded                    -- the mountID of the open row, or nil

-- The journal's backdrop (`MountJournal-BG`, 512 x 512, the art is the left 402 x 512) CUT to the scene's shape,
-- never stretched (the user, 03/11: *"tu pegou e esticou e ficou todo deformado"*): the whole width of the art and a
-- band of the height in the same proportion as the scene, from the middle.
local BG_W, BG_H, BG_FILE = 402, 512, 512
function ns.ModelBackdropCoords(w, h)
    if not (w and h and w > 0 and h > 0) then return 0, BG_W / BG_FILE, 0, 1 end
    if w / h >= BG_W / BG_H then
        local band = BG_W * h / w
        local v0 = (BG_H - band) / 2 / BG_FILE
        return 0, BG_W / BG_FILE, v0, v0 + band / BG_FILE
    end
    local band = BG_H * w / h
    local u0 = (BG_W - band) / 2 / BG_FILE
    return u0, u0 + band / BG_FILE, 0, BG_H / BG_FILE
end

-- (!) THE WHOLE MOUNT IN THE FRAME, AND A WAY TO MOVE IT (06/10, the user's screenshot of the
-- first version: *"No 3d não consigo subir a montaria para ver melhor, por que ela não tá bem
-- centralizada"* -- Anu'shalla with its feet cut off by the bottom of the frame).
-- Measured in the game's own tables (`UiModelSceneCamera`, `UiModelSceneActor`): the scene of
-- 1,403 of the mounts (id 4) aims the camera 2.2 ABOVE the mount's feet, from 14 away, in a
-- range of 8 to 18. That is framed for the journal's display, which is TALL (about 407 x 514);
-- ours is wide and short, and at 14 the bottom of the frame cut the feet. So the scene opens
-- at the far end of the game's own range, where the whole mount fits, and the scroll wheel
-- comes closer from there. And the scene is the game's PANNING one: the right button drags
-- the mount up, down and sideways (`PanningModelSceneMixin`), the left one turns it.
local function FrameMount(scene)
    local cam = scene.GetActiveCamera and scene:GetActiveCamera()
    if not (cam and cam.GetMaxZoomDistance and cam.SetZoomDistance) then return nil end
    local longe = cam:GetMaxZoomDistance()
    if type(longe) ~= "number" then return nil end
    cam:SetZoomDistance(longe)
    if cam.SnapAllInterpolatedValues then cam:SnapAllInterpolatedValues() end
    return longe
end

local function BuildModel(parent)
    local m = CreateFrame("Frame", nil, parent)
    m.home = parent
    m:SetSize(DETAIL_W, MODEL_H)
    m.bg = m:CreateTexture(nil, "BACKGROUND")
    m.bg:SetAllPoints()
    m.bg:SetTexture("Interface\\PetBattles\\MountJournal-BG")
    m.bg:SetTexCoord(ns.ModelBackdropCoords(DETAIL_W, MODEL_H))
    m.shadow = CreateFrame("Frame", nil, m, "ShadowOverlayTemplate")
    m.shadow:SetAllPoints()
    m.scene = CreateFrame("ModelScene", nil, m, "PanningModelSceneMixinTemplate")
    m.scene:SetAllPoints()
    -- The game's reset button goes back to the scene's own distance: ours again after it.
    m.scene.resetCallback = function(scene) pcall(FrameMount, scene) end
    -- `ModelSceneMixin:OnEnter` shows `self.ControlFrame`, and `OnLeave` hides it.
    local c = CreateFrame("Frame", nil, m.scene, "ModelSceneControlFrameTemplate")
    c:SetPoint("BOTTOM", 0, 10)
    if c.SetModelScene then c:SetModelScene(m.scene) end
    m.scene.ControlFrame = c
    m:Hide()
    return m
end

---Puts a mount in the scene. Returns whether there is something to see; whatever the game
---refuses goes to the diary, and the card stays as it was before the scene existed.
local function ShowModel(m, entry)
    local id = type(entry) == "table" and entry.mountID or nil
    if not (m and id and C_MountJournal and C_MountJournal.GetMountInfoExtraByID) then return false end
    if m.mountID == id then return m.ok == true end
    m.mountID, m.ok = id, false
    local nota = { mount = id }
    local ok, erro = pcall(function()
        local display, _, _, isSelfMount, _, sceneID, animID, kitID, noPlayer = C_MountJournal.GetMountInfoExtraByID(id)
        if not display and C_MountJournal.GetMountAllCreatureDisplayInfoByID then
            local todos = C_MountJournal.GetMountAllCreatureDisplayInfoByID(id)
            display = todos and todos[1] and todos[1].creatureDisplayID
        end
        nota.display, nota.scene = display, sceneID
        if not (display and display ~= 0 and sceneID) then return end
        local scene = m.scene
        scene:TransitionToModelSceneID(sceneID, CAMERA_TRANSITION_TYPE_IMMEDIATE, CAMERA_MODIFICATION_TYPE_DISCARD, true)
        nota.zoom = FrameMount(scene)
        local actor = scene:GetActorByTag("unwrapped")
        nota.actor = actor ~= nil
        if not actor then return end
        actor:Hide()
        actor:SetOnModelLoadedCallback(function() actor:Show() end)
        actor:SetModelByCreatureDisplayID(display, true)
        if isSelfMount then
            actor:SetAnimationBlendOperation(Enum.ModelBlendOperation.None)
            actor:SetAnimation(618)   -- MountSelfIdle
        else
            actor:SetAnimationBlendOperation(Enum.ModelBlendOperation.Anim)
            actor:SetAnimation(0)
        end
        -- The player on its back follows the journal's own switch.
        if not noPlayer and not (GetCVarBool and GetCVarBool("mountJournalShowPlayer")) then noPlayer = true end
        local nativa = PlayerUtil and PlayerUtil.ShouldUseNativeFormInModelScene and PlayerUtil.ShouldUseNativeFormInModelScene()
        scene:AttachPlayerToMount(actor, animID, isSelfMount, noPlayer, kitID, nativa)
        m.ok = true
    end)
    if not ok then nota.error = tostring(erro) end
    nota.shown = m.ok
    ns.Log.Add("model", nota)
    return m.ok
end
ns.__showModel = ShowModel

---(04/11) A view of the mount's text, `width` wide. Two of them: the drawer of the open row (no scroll: the list
---scrolls) and the docked window's (scroll = true: the game's scroll box and bar). Both filled by `FillDetail`.
local function BuildDetailView(parent, width, scroll)
    local d
    if scroll then
        -- (!) THE CARD SCROLLS. It used to have six slots and drop the rest: "Where" was the ninth
        -- block of a vendor mount behind a reputation and never reached the screen. The game's own
        -- scroll box and bar (the list beside it uses the same pair).
        local box = CreateFrame("Frame", nil, parent, "WowScrollBox")
        box:SetSize(width, CARD_H)
        local bar = CreateFrame("EventFrame", nil, parent, "MinimalScrollBar")
        bar:SetPoint("TOPLEFT", box, "TOPRIGHT", CARD_BAR_GAP, 0)
        bar:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", CARD_BAR_GAP, 0)
        d = CreateFrame("Frame", nil, box)
        d.scrollable = true
        d.box, d.bar = box, bar
        if ScrollUtil and ScrollUtil.InitScrollBoxWithScrollBar and CreateScrollBoxLinearView then
            ScrollUtil.InitScrollBoxWithScrollBar(box, bar, CreateScrollBoxLinearView())
            if ScrollUtil.AddManagedScrollBarVisibilityBehavior then
                ScrollUtil.AddManagedScrollBarVisibilityBehavior(box, bar)
            end
        end
    else
        d = CreateFrame("Frame", nil, parent)
    end
    d.textW = width
    d:SetSize(width, 1)
    -- what each view has, said outright (false, never left unset): the drawer has no scroll box, and only the docked
    -- window's view starts with the line of what the mount is; the caller sets the button column of the drawer
    if not scroll then d.box, d.bar = false, false end
    d.withTier, d.buttonsAt, d.footButtons = false, false, false

    -- (04/11) the name and the icon are where the view is (the row's card, the docked window's attic): the view
    -- begins with the line of what the mount is (only in the docked window: the row's columns already say it)
    d.top = d:CreateTexture(nil, "ARTWORK")
    d.top:SetPoint("TOPLEFT", 0, 1)
    d.top:SetSize(1, 1)
    d.top:SetAlpha(0)

    d.tier = Text(d, "GameFontHighlightSmall2") -- 11, one point over the small one
    d.tier:SetPoint("TOPLEFT", 0, 0)
    d.tier:SetWidth(width)

    d.rule = d:CreateTexture(nil, "ARTWORK")
    ns.Style.Divider(d.rule)   -- (03/11) the design system's divider (Style.lua)
    d.rule:SetPoint("TOPLEFT", d.tier, "BOTTOMLEFT", 0, -8)
    d.rule:SetSize(width, 1)

    -- A stack of "label above, text below" blocks, made as they are needed. Stacking is right
    -- here: this is free text the full width of the column, not a form field.
    d.blocks = {}

    -- (18/11) the game's buttons in our bronze (Style.SkinButton): the template keeps its behaviour and FitToText
    d.waypoint = ns.Style.SkinButton(CreateFrame("Button", nil, d, "UIPanelButtonTemplate"))
    d.waypoint:SetSize(160, 22)
    d.waypoint:SetText(L["Track"])
    d.waypoint:Hide()
    -- "Wowhead" (02/10), for every mount: the address in the game's copy box.
    d.wowhead = ns.Style.SkinButton(CreateFrame("Button", nil, d, "UIPanelButtonTemplate"))
    d.wowhead:SetSize(110, 22)
    d.wowhead:SetText("Wowhead")
    d.wowhead:Hide()
    -- And the two of the achievement (02/10), on a line of their own.
    d.achOpen = ns.Style.SkinButton(CreateFrame("Button", nil, d, "UIPanelButtonTemplate"))
    d.achOpen:SetSize(160, 22)
    d.achOpen:SetText(L["Open the achievement"])
    d.achOpen:Hide()
    d.achTrack = ns.Style.SkinButton(CreateFrame("Button", nil, d, "UIPanelButtonTemplate"))
    d.achTrack:SetSize(160, 22)
    d.achTrack:Hide()

    -- The "no longer exists" buttons, made as they are needed (`ForgetButton`).
    d.forget = {}

    d.empty = Text(d, "GameFontHighlight")
    d.empty:SetTextColor(LIGHTGRAY_FONT_COLOR:GetRGB())
    d.empty:SetPoint("TOPLEFT", 0, -6)
    d.empty:SetWidth(width)
    d.empty:SetText(L["Pick a mount in the list to see how it is obtained."])

    return d
end

local function Block(d, i)
    local b = d.blocks[i]
    if b then return b end
    b = {}
    -- (!) ONE POINT LARGER (02/10). The user: *"pode aumentar um pouco só o texto do lado
    -- direito? (…) pouca coisa"*. The game's own next step: `GameFontNormalMed1` is 13 where
    -- `GameFontNormal` is 12. The game has no white object at 13 (its next white one is 14),
    -- so the value takes the same object, painted with the game's highlight colour.
    b.label = Text(d, "GameFontNormalMed1")
    b.label:SetWidth(d.textW)
    b.label:SetJustifyV("TOP")
    b.value = Text(d, "GameFontNormalMed1")
    b.value:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
    b.value:SetWidth(d.textW)
    b.value:SetJustifyV("TOP")
    b.value:SetSpacing(2)
    d.blocks[i] = b
    return b
end

---Every place the mount is known to come from: who, in which zone, where on its map.
---@return table list of `{ name, zone, m, x, y, instance, text }`
function ns.Places(entry)
    local out, vistos = {}, {}
    local function Add(nome, m, x, y, zonaEscrita, entrada)
        if not (m or zonaEscrita or nome) then return end
        local chave = tostring(m) .. ":" .. (x and math.floor(x + 0.5) or "?") .. ":"
            .. (y and math.floor(y + 0.5) or "?") .. ":" .. (m and "" or tostring(nome))
        if vistos[chave] then return end
        vistos[chave] = true
        local zona
        if m and C_Map and C_Map.GetMapInfo then
            local ok, info = pcall(C_Map.GetMapInfo, m)
            zona = ok and type(info) == "table" and info.name or nil
        end
        zona = zona or zonaEscrita
        if zona == "" then zona = nil end
        local texto = zona or ""
        if x and y then texto = string.format("%s  %.1f, %.1f", texto, x, y) end
        if nome and nome ~= "" then
            texto = texto ~= "" and (nome .. " — " .. texto) or nome
        end
        if texto == "" then return end
        out[#out + 1] = { name = nome, zone = zona, m = m, x = x, y = y, instance = entrada, text = texto }
    end
    for _, v in ipairs(entry.vendors or {}) do
        Add(v.npc, v.m, v.x, v.y, v.zone)
    end
    for _, wp in ipairs(entry.coords or {}) do
        local nome = wp.n
        if nome and ns.LocalizedCreature then nome = ns.LocalizedCreature(nome) end
        Add(nome, wp.m, wp.x, wp.y, nil, wp.i)
    end
    return out
end

--------------------------------------------------------------------------------
-- WHERE THE MOUNT IS, AS ONE PLACE TO GO TO (02/10)
--
-- The user: *"na lista das montarias, gostaria que pudesse marcar onde é a montaria, seja como
-- vendedor, reputação, raid, DG, não importa, marcar onde é e se tiver um botão que abra o mapa
-- do local, seria melhor ainda"*. The card had a "Set map pin" button at its very end, and only
-- for a mount with a coordinate of its own: a raid or a dungeon mount had none.
--
-- So a mount has ONE place to go to, whatever it is: the vendor, the quest giver, the rare, the
-- chest -- or, for a mount that drops inside an instance, the DOOR of the instance. The door is
-- where the game says (`C_EncounterJournal.GetDungeonEntrancesForMap`, the call its own map
-- icons are made of): no coordinate of an entrance is kept by the addon. Every row has the
-- game's map pin; a click marks the place (and the chat line carries the game's link to it).
--------------------------------------------------------------------------------
local entrances     -- [journalInstanceID] = { m, x, y, name }, built once, on the first question

---Where the door of each instance is, from the game. Zones first: the door on the zone's map
---is where the player walks to; a continent only answers for what no zone has.
---(02/12) THE FOREVER'S DOORS ARE OURS. Its `GetDungeonEntrancesForMap` answers an empty list (read in the game,
---Eastern Plaguelands, 02/12/2026), so the door of each drop instance is a coordinate of ours with its source
---(tools/forever/mount_nossos.json, `door` = { uiMap, x, y } 0-100), keyed by the dungeon's map like the boss's
---instance there (Sources.OwnBoss). The name is the game's: GetRealZoneText of that map.
---@return table `{ [instance map] = { m, x, y (0-100), name } }`
function ns.ForeverDoors()
    local out = {}
    if not ns.FOREVER then return out end
    for _, b in pairs(type(ns.MountBosses) == "table" and ns.MountBosses or {}) do
        local d = type(b) == "table" and b.door
        if type(b.map) == "number" and type(d) == "table" and type(d[1]) == "number" and type(d[2]) == "number"
                and type(d[3]) == "number" and not out[b.map] then
            local ok, nome = pcall(_G.GetRealZoneText or function() end, b.map)
            if not ok or type(nome) ~= "string" or nome == "" or (issecretvalue and issecretvalue(nome)) then
                nome = b.zone
            end
            out[b.map] = { m = d[1], x = d[2], y = d[3], name = nome }
        end
    end
    return out
end

local function Entrances()
    if entrances then return entrances end
    if ns.FOREVER then entrances = ns.ForeverDoors(); return entrances end
    entrances = {}
    if not (C_Map and C_Map.GetMapChildrenInfo and C_EncounterJournal
            and C_EncounterJournal.GetDungeonEntrancesForMap) then return entrances end
    local T = Enum and Enum.UIMapType or {}
    local ok, mapas = pcall(C_Map.GetMapChildrenInfo, 946, nil, true)
    if not ok or type(mapas) ~= "table" then return entrances end
    for _, tipo in ipairs({ T.Zone, T.Continent }) do
        for _, info in ipairs(mapas) do
            if type(info) == "table" and info.mapID and info.mapType == tipo then
                local okE, lista = pcall(C_EncounterJournal.GetDungeonEntrancesForMap, info.mapID)
                for _, d in ipairs(okE and type(lista) == "table" and lista or {}) do
                    local id = type(d) == "table" and d.journalInstanceID
                    if type(id) == "number" and not entrances[id] and type(d.position) == "table" and d.position.GetXY then
                        local x, y = d.position:GetXY()
                        if type(x) == "number" and type(y) == "number" and x >= 0 and x <= 1 and y >= 0 and y <= 1 then
                            entrances[id] = { m = info.mapID, x = x * 100, y = y * 100, name = d.name }
                        end
                    end
                end
            end
        end
    end
    return entrances
end

---For the harness: the doors are asked of the game again.
function ns.__resetEntrances() entrances = nil end

---The one place to go to for a mount, or nil when no place is known.
---@return table|nil `{ m, x, y (0-100), text, door }`
function ns.MountPlace(entry)
    if type(entry) ~= "table" then return nil end
    for _, p in ipairs(ns.Places(entry)) do
        if p.m and p.x and p.y then
            return { m = p.m, x = p.x, y = p.y, text = p.text }
        end
    end
    if entry.instanceID then
        local porta = Entrances()[entry.instanceID]
        if porta then
            local zona
            if C_Map and C_Map.GetMapInfo then
                local ok, info = pcall(C_Map.GetMapInfo, porta.m)
                zona = ok and type(info) == "table" and info.name or nil
            end
            local nome = porta.name or entry.instanceName or ""
            local texto = string.format("%s%s  %.1f, %.1f", nome ~= "" and (nome .. " — ") or "", zona or "", porta.x, porta.y)
            return { m = porta.m, x = porta.x, y = porta.y, text = texto, door = true }
        end
    end
    return nil
end

---(!) THE ADDON NEVER OPENS OR CHANGES THE WORLD MAP ITSELF (02/10, a bug report with the
---0.24.x in the field). The first version of this called `OpenWorldMap(mapID)`. A player then
---got, hovering one of the GAME'S event icons on that map: *"Blizzard_UIWidgetTemplateTextWithState
---.lua:35: attempt to perform arithmetic on local 'textHeight' (a secret number value, while
---execution tainted by 'RocketMount')"*. `OpenWorldMap` ends in `MapCanvasMixin:SetMapID`, which
---writes the map's id and asks EVERY data provider to draw again -- the game's own included --
---and all of that runs marked by the addon that called it. The game's icons made in that pass
---carry the mark, and in Midnight marked code reading a widget's text gets a secret value: the
---icon's tooltip breaks. The same error with the same stack is recorded on the development
---machine against two other addons that open the map from a click.
---
---So this only does what an addon can do cleanly: the game's map pin (`C_Map.SetUserWaypoint`,
---an API, not the map's Lua) and the arrow to it. Opening the map is left to the player --
---with the game's own link of the pin in the chat line, whose click is handled by the GAME,
---unmarked, and opens the map on the pin.
---@return boolean pinned
function ns.GoToPlace(place, entry)
    if type(place) ~= "table" or not place.m then return false end
    local pinned = false
    if C_Map and C_Map.CanSetUserWaypointOnMap and C_Map.SetUserWaypoint and UiMapPoint then
        local ok, can = pcall(C_Map.CanSetUserWaypointOnMap, place.m)
        if ok and can then
            local okP = pcall(function()
                C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(place.m, place.x / 100, place.y / 100))
                if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
                    C_SuperTrack.SetSuperTrackedUserWaypoint(true)
                end
            end)
            pinned = okP
        end
    end
    local nome = (entry and entry.name) or L["the mount"]
    -- (!) WHOSE REPUTATION IT IS, IN THE CHAT TOO (06/10). The user, on another character: *"na
    -- janela mostrou quem tem a reputacao, mas no chat nao, so que ele nao tem essa reputacao"*.
    -- The number of a legacy reputation is the BEST character's, and the window says whose; the
    -- chat line sent this character to a vendor that will not sell to it, without a word. The
    -- sentence is the same one the window shows.
    local deQuem = ""
    if type(entry) == "table" and type(entry.rep) == "table" and entry.rep.char
        and type(entry.rep.label) == "string" and entry.rep.label ~= "" then
        deQuem = "  " .. entry.rep.label .. "."
    end
    if pinned then
        -- The game's own link of the pin just set: a click on it opens the map there.
        local link
        if C_Map.GetUserWaypointHyperlink then
            local ok, l = pcall(C_Map.GetUserWaypointHyperlink)
            if ok and type(l) == "string" and l ~= "" then link = l end
        end
        ns.Print(string.format(L["arrow pointed at %s."], nome)
            .. (link and ("  " .. link .. "  " .. L["(click the link to open the map)"]) or "") .. deQuem)
    else
        ns.Print(string.format(L["%s: %s (this map takes no pin)"], nome, place.text or "?") .. deQuem)
    end
    return pinned
end

--------------------------------------------------------------------------------
-- THE ACHIEVEMENT OF A MOUNT: OPEN IT, TRACK IT (02/10)
--
-- The user, after the map pin of the list: *"fizemos na lista a opção de abrir o mapa, mas tem
-- montarias que são de conquistas, aí podem abrir a conquista e até rastrear ela"*. A mount
-- that comes from an achievement has no place to go to -- it has a list of things to do, and
-- the game already has the window for that list and a tracker for it. So the row of such a
-- mount carries the game's achievement shield where the others carry the map pin, and the
-- card has the two actions as buttons.
--
-- Both are the game's own doing: `ShowAchievementFrameForAchievement` (what a click on an
-- achievement link ends in) and `C_ContentTracking` (what the checkbox of the achievement
-- window calls, with the game's own limit and its own error messages).
--------------------------------------------------------------------------------
---The achievement this mount still asks for, or nil: the one it is the reward of, else the one
---its vendor demands. One already done is no longer something to open.
function ns.MountAchievement(entry)
    if type(entry) ~= "table" then return nil end
    for _, chave in ipairs({ "achievementReward", "achievement" }) do
        local a = entry[chave]
        if type(a) == "table" and type(a.achID) == "number" and (a.pct or 0) < 1 then return a.achID end
    end
    return nil
end

---Opens the game's achievement window on the achievement.
---@return boolean opened
function ns.OpenAchievement(achID)
    if type(achID) ~= "number" then return false end
    if ShowAchievementFrameForAchievement then
        return (pcall(ShowAchievementFrameForAchievement, achID))
    end
    return false
end

---Is the achievement in the game's tracker?
function ns.IsTrackingAchievement(achID)
    local tipo = Enum and Enum.ContentTrackingType and Enum.ContentTrackingType.Achievement
    if not (tipo and C_ContentTracking and C_ContentTracking.IsTracking) or type(achID) ~= "number" then return false end
    local ok, sim = pcall(C_ContentTracking.IsTracking, tipo, achID)
    return ok and sim == true
end

---Puts the achievement in the game's tracker, or takes it out when it is there.
---@return string|nil "tracked", "untracked", "full" (the game's limit), or nil when it could not
function ns.ToggleTrackAchievement(achID)
    local tipo = Enum and Enum.ContentTrackingType and Enum.ContentTrackingType.Achievement
    if not (tipo and C_ContentTracking and C_ContentTracking.StartTracking) or type(achID) ~= "number" then return nil end
    if ns.IsTrackingAchievement(achID) then
        local como = Enum.ContentTrackingStopType and Enum.ContentTrackingStopType.Manual
        local ok = pcall(C_ContentTracking.StopTracking, tipo, achID, como)
        return ok and "untracked" or nil
    end
    -- The game's own limit, said in the game's own words (as its achievement window does).
    local max = Constants and Constants.ContentTrackingConsts and Constants.ContentTrackingConsts.MaxTrackedAchievements
    if max and C_ContentTracking.GetTrackedIDs then
        local okN, ids = pcall(C_ContentTracking.GetTrackedIDs, tipo)
        if okN and type(ids) == "table" and #ids >= max then
            if UIErrorsFrame and ACHIEVEMENT_WATCH_TOO_MANY then
                pcall(UIErrorsFrame.AddMessage, UIErrorsFrame, string.format(ACHIEVEMENT_WATCH_TOO_MANY, max), 1.0, 0.1, 0.1, 1.0)
            end
            return "full"
        end
    end
    local ok, erro = pcall(C_ContentTracking.StartTracking, tipo, achID)
    if not ok then return nil end
    if erro ~= nil then
        if ContentTrackingUtil and ContentTrackingUtil.DisplayTrackingError then
            pcall(ContentTrackingUtil.DisplayTrackingError, erro)
        end
        return nil
    end
    return "tracked"
end

---What an achievement asks and what is still missing of it, in the game's words.
---@return string|nil name, string|nil text
local function AchievementDetail(achID)
    if not (achID and GetAchievementInfo) then return nil end
    local ok, _, nome, _, completo, _, _, _, descricao = pcall(GetAchievementInfo, achID)
    if not ok or type(nome) ~= "string" or completo then return nil end
    local linhas = {}
    if type(descricao) == "string" and descricao ~= "" then linhas[#linhas + 1] = descricao end
    local faltam = {}
    if GetAchievementNumCriteria and GetAchievementCriteriaInfo then
        local okN, num = pcall(GetAchievementNumCriteria, achID)
        for i = 1, (okN and type(num) == "number" and num or 0) do
            local okC, texto, _, feito, qty, req = pcall(GetAchievementCriteriaInfo, achID, i)
            if okC and not feito and type(texto) == "string" and texto ~= "" then
                if type(qty) == "number" and type(req) == "number" and req > 1 then
                    texto = string.format("%s (%s/%s)", texto, BreakUpLargeNumbers(qty),
                        BreakUpLargeNumbers(req))
                end
                faltam[#faltam + 1] = texto
            end
        end
    end
    for i = 1, math.min(#faltam, MAX_CRITERIA) do
        linhas[#linhas + 1] = "|cffff5a52x|r  " .. faltam[i]
    end
    if #faltam > MAX_CRITERIA then
        linhas[#linhas + 1] = string.format(L["and %d more"], #faltam - MAX_CRITERIA)
    end
    if #linhas == 0 then return nil end
    return nome, table.concat(linhas, string.char(10))
end

---The difficulties a mount drops on, by the names the game gives them.
-- (13/10) the count of tries and, under it, how it was made: the game's statistics (from before
-- the addon) or the addon since it was installed -- the user: *"podemos contar apartir do addon
-- instalado e explicar"*
-- (22/10) and under that the same lines as the Attempts tab: how lucky the count is, the time
-- spent, today and this week (Attempts.DetailLines, one source for both).
local function AttemptsText(mountID, entry)
    local n = ns.Attempts.Text(mountID)
    if not n then return nil end
    local how = ns.Attempts.Source(mountID)
    local color = LIGHTGRAY_FONT_COLOR
    local linhas = { n }
    for _, l in ipairs(ns.Attempts.DetailLines(mountID, entry)) do linhas[#linhas + 1] = l end
    linhas[#linhas + 1] = color and color:WrapTextInColorCode(how) or how
    return table.concat(linhas, string.char(10))
end

-- (22/10) Is the source done in this lockout -- for this character and for the others of the
-- ledger (Lockouts.lua): "Done this week — back in 3 d 4 h", then who did it and who can still go,
-- then, quiet, who the ledger cannot name.
local function LockoutText(mountID)
    local Lk = ns.Lockouts
    if not Lk then return nil end
    local linhas = {}
    local st = Lk.State(mountID)
    if st then linhas[#linhas + 1] = Lk.Sentence(st) end
    local quem, nota = Lk.CharactersText(mountID)
    if quem then linhas[#linhas + 1] = quem end
    if quem and nota then
        local color = LIGHTGRAY_FONT_COLOR
        linhas[#linhas + 1] = color and color:WrapTextInColorCode(nota) or nota
    end
    if #linhas == 0 then return nil end
    return table.concat(linhas, string.char(10))
end
ns.LockoutText = LockoutText

local function Difficulties(ids)
    if type(ids) ~= "table" or not GetDifficultyInfo then return nil end
    local nomes, vistos = {}, {}
    for _, id in ipairs(ids) do
        local ok, nome = pcall(GetDifficultyInfo, id)
        if ok and type(nome) == "string" and nome ~= "" and not vistos[nome] then
            vistos[nome] = true
            nomes[#nomes + 1] = nome
        end
    end
    if #nomes == 0 then return nil end
    return table.concat(nomes, ", ")
end

---What each difficulty gave, for the card: a line for each difficulty the game names, the best
---first, and ONE line for the chests whose difficulty could not be told.
---@param rows table|nil what `ns.OwnChances` gives
---@return table|nil lines
function ns.ChanceByDifficulty(rows)
    if type(rows) ~= "table" or #rows < 2 then return nil end
    local linhas, soltas = {}, {}
    for _, r in ipairs(rows) do
        local nome
        if r.d and GetDifficultyInfo then
            local ok, n = pcall(GetDifficultyInfo, r.d)
            if ok and type(n) == "string" and n ~= "" then nome = n end
        end
        local taxa = ns.FormatChance(1 / r.rate)
        if nome and taxa then
            linhas[#linhas + 1] = string.format("%s: %s", nome, taxa)
        elseif taxa then
            -- The game does not name it, or it could not be told: not a difficulty to choose.
            soltas[#soltas + 1] = r.rate
        end
    end
    if #linhas == 0 then return nil end
    if #soltas > 0 then
        table.sort(soltas)
        local menor, maior = ns.FormatChance(1 / soltas[1]), ns.FormatChance(1 / soltas[#soltas])
        linhas[#linhas + 1] = string.format(L["Chests of a difficulty not identified: %s"],
            menor == maior and maior or string.format(L["%s to %s"], menor, maior))
    end
    table.insert(linhas, 1, L["By difficulty, as players measured it:"])
    linhas[#linhas + 1] = "|cff808080" .. L["The number of the list is of all the difficulties together."] .. "|r"
    return linhas
end

-- (!) THE CARD'S CONTENT IS BUILT OUTSIDE THE DRAWING.
--
-- The rule lived inside the code that paints widgets, and so the harness had no way to
-- look at it. That is how the same information came to show three times on the card
-- without any test complaining. Separated, this is a pure function: the mount goes in, the
-- list of blocks comes out, and the test reads the list.
--- @return table blocks `{ { key, label, value }, ... }`, in the card's order; the one with `key = "flavor"`
--- has no label
--- @return table|nil wp the map point, for the arrow button
function ns.DetailBlocks(entry)
    local blocks = {}
    local function Add(key, label, value)
        if not value or value == "" then return end
        blocks[#blocks + 1] = { key = key, label = label, value = value }
        return blocks[#blocks]
    end

    -- THE FLAVOUR LINE, in quotes, the way the game writes one on an item.
    if type(entry.description) == "string" and entry.description ~= "" then
        Add("flavor", nil, '"' .. entry.description .. '"')
    end

    -- Blizzard's own text. It is the best "how to get it" there is, and it comes already translated.
    Add("howto", L["How to get it"], entry.sourceText and entry.sourceText ~= "" and entry.sourceText
        or ns.SOURCE_NAMES[entry.sourceType])

    -- WHERE, right under how: every place, not the first one. A vendor mount the catalogue
    -- knows only by its vendor has no `coords` at all, and its card said nothing about where.
    local lugares = ns.Places(entry)
    local wp
    for _, p in ipairs(lugares) do
        if p.m and p.x and p.y then wp = wp or p end
    end
    if #lugares > 0 then
        local linhas = {}
        for i = 1, math.min(#lugares, MAX_PLACES) do linhas[#linhas + 1] = lugares[i].text end
        if #lugares > MAX_PLACES then
            linhas[#linhas + 1] = string.format(L["and %d more"], #lugares - MAX_PLACES)
        end
        Add("where", L["Where"], table.concat(linhas, string.char(10)))
    end

    -- (!) A MOUNT THE PLAYER ALREADY HAS (the Collection tab, 02/10). The user: *"tentei abrir as
    -- que já possuo e fica vazio (…) pode trazer a descrição da montaria e link do wowhead só"*.
    -- Its card says what the mount IS and how it was got; chance, requirements and warnings are
    -- about getting it, and there is nothing left to get.
    if entry.collected then
        if entry.expansionName then Add("expansion", L["Expansion"], entry.expansionName) end
        if entry.factionOnly then
            Add("faction", L["Faction"], entry.factionOnly == "Horde" and L["Horde only"] or L["Alliance only"])
        end
        if ns.Tips then
            local dica, nota = ns.Tips.For(entry.mountID)
            if dica then
                Add("tip", L["Players' tip"], dica .. string.char(10) .. "|cff808080" .. nota .. "|r")
            end
        end
        -- (13/10) the try it came on, when the addon counted them (Attempts.lua)
        Add("attempts", L["Attempts"], ns.Attempts and AttemptsText(entry.mountID, entry))
        return blocks, wp
    end

    if entry.chance and entry.chance > 0 then
        -- (Era "1 em %d" em portugues fixo no codigo: saia em portugues para quem joga em ingles.)
        local linhas = { ns.FormatChance(entry.chance) }
        if entry.bossName then
            linhas[#linhas + 1] = ns.LocalizedCreature and ns.LocalizedCreature(entry.bossName)
                or entry.bossName
        end
        local dificuldades = Difficulties(entry.difficulties)
        if dificuldades then linhas[#linhas + 1] = dificuldades end
        for _, l in ipairs(ns.ChanceByDifficulty(entry.chanceBy) or {}) do
            linhas[#linhas + 1] = l
        end
        -- How often the loot comes back, only when it IS known: "not known yet" belongs to the
        -- map's creature, not to a card about the mount.
        local npc = entry.bossName and ns.CreatureId and ns.CreatureId(entry.bossName)
        if npc and ns.Sighting and ns.Sighting.LootFrequency(npc) then
            linhas[#linhas + 1] = ns.Sighting.FrequencyText(npc)
        end
        -- The rare that comes on a clock: when it comes next (30/09).
        local janela = npc and ns.Sighting and ns.Sighting.WindowText and ns.Sighting.WindowText(npc)
        if janela then linhas[#linhas + 1] = janela end
        Add("chance", L["Chance"], table.concat(linhas, string.char(10)))
        -- (13/10) how many times this account tried, and each character's share (Attempts.lua)
        Add("attempts", L["Attempts"], ns.Attempts and AttemptsText(entry.mountID, entry))
        -- (22/10) done or open in this lockout, for each character (Lockouts.lua)
        Add("lockout", L["Status"], LockoutText(entry.mountID))
    end

    -- Requirement and acquisition are separate blocks on purpose: mixing the two is what
    -- made the list announce "100%" on a mount that still depends on luck.
    -- THE EXPANSION, at the top of the card: it is the first thing that places the mount, and without it the
    -- player reads "Vendor in Valdrakken" without knowing what era that is from.
    if entry.expansionName then
        Add("expansion", L["Expansion"], entry.expansionName)
    end

    if entry.factionOnly then
        -- FACTION IS INFORMATION, and before it only served to hide the mount. Whoever plans the
        -- other side needs to know it exists and whose it is.
        Add("faction", L["Faction"], entry.factionOnly == "Horde" and L["Horde only"] or L["Alliance only"])
    end

    -- (!) THE CARD LISTS ALL THE REQUIREMENTS, one per line, with each one's state.
    --
    -- It once showed only the most behind, and the user ran straight into the result of that:
    -- *"falta cristal de ressonancia mas que tambem falta reputacao"*. A mount with two
    -- requirements that announces only one of them sends the player halfway down the road.
    local p = entry.requirementFrom and entry[entry.requirementFrom]
    local exigido
    if entry.requisitos and #entry.requisitos > 0 then
        local linhas = {}
        for _, r in ipairs(entry.requisitos) do
            linhas[#linhas + 1] = (r.cumprido and "|cff55dd66+|r  " or "|cffff5a52x|r  ")
                .. (r.label or "?")
        end
        exigido = Add("requirements", entry.faltando > 0
            and string.format(L["Requirements — %d of %d missing"], entry.faltando, #entry.requisitos)
            or L["Requirements — all met"],
            table.concat(linhas, string.char(10)))
    end

    -- WHAT IT COSTS, IN THE GAME'S WORDS. One block per currency or item of the price, under its
    -- own name: what it is, where it comes from, who takes it. Gold needs no introduction.
    local nomes = {}
    for _, parte in ipairs(entry.cost and entry.cost.parts or {}) do
        local sobre = parte.about
        if (not sobre or sobre == "") and parte.type == "item" and ns.Tooltip and ns.Tooltip.Flavor then
            sobre = ns.Tooltip.Flavor(parte.id)
        end
        if type(sobre) == "string" and sobre ~= "" and parte.name and not nomes[parte.name] then
            nomes[parte.name] = true
            local icone = parte.icon and string.format("|T%s:14:14:0:0|t ", tostring(parte.icon)) or ""
            Add("about", icone .. parte.name, sobre)
        end
    end

    -- (01/12) THE FOREVER'S TWO PRICE NOTES: the first basic mount of your race comes with Apprentice Riding, and
    -- Honored with your race's city takes 10% off (the price above already has it).
    if entry.firstFree then
        Add("firstfree", L["Your first mount"],
            L["The first one is free: when you learn to ride at level 40, the riding trainer's quest lets you pick one basic mount of your race at this vendor."])
    end
    local honrado = ns.RaceDiscount and ns.RaceDiscount(entry.mountID)
    if honrado then
        -- the standing's name is the game's (FACTION_STANDING_LABEL6, "Honored")
        local nivel = rawget(_G, "FACTION_STANDING_LABEL6") or "Honored"
        Add("discount", L["Discount"], string.format(L["Price with 10%% off: you are %s with %s."], nivel, honrado))
    end

    -- WHAT THE ACHIEVEMENT ASKS, and what is left of it. The requirement line above says how far
    -- along it is; this says what to go and do.
    local conquistas = {}
    for _, chave in ipairs({ "achievement", "achievementReward" }) do
        local a = entry[chave]
        if a and a.achID and (a.pct or 0) < 1 and not conquistas[a.achID] then
            conquistas[a.achID] = true
            local nome, texto = AchievementDetail(a.achID)
            if nome then Add("achievement", string.format(L["Achievement: %s"], nome), texto) end
        end
    end

    -- WHAT PLAYERS FOUND OUT, in our words (Data/MountTips.lua). After everything the game says,
    -- and signed: it was true when somebody wrote it down, and the line under it says when.
    if ns.Tips then
        local dica, nota = ns.Tips.For(entry.mountID)
        if dica then
            Add("tip", L["Players' tip"], dica .. string.char(10) .. "|cff808080" .. nota .. "|r")
        end
    end

    -- WHICH CHARACTER HAS IT. The API only speaks of the connected one; this list comes from the ledger, which is
    -- written when each character logs in. That is why it says "from what was noted" -- an
    -- old note passing for a live reading would be worse than no note at all.
    local anotados
    if p and p.unreadable and entry.rep and entry.rep.factionId ~= nil and ns.Roster then
        local quem = ns.Roster.WhoHas(entry.rep.factionId)
        if #quem > 0 then
            local linhas, nomeados = {}, {}
            for i = 1, math.min(#quem, 5) do
                local c = quem[i]
                linhas[#linhas + 1] = string.format("%s — %s", c.name,
                    _G["FACTION_STANDING_LABEL" .. c.reaction] or "?")
                nomeados[#nomeados + 1] = { key = c.key, name = c.name, seen = c.seen }
            end
            anotados = Add("who", L["Who has it, from what was recorded"],
                table.concat(linhas, string.char(10)))
            if anotados then anotados.chars = nomeados end
        end
    end

    -- (!) WHERE A CHARACTER IS NAMED, THE PLAYER CAN SAY IT IS GONE (28/09). The user: *"talvez
    -- onde está escrito quem é o personagem, ter algum botão ali para avisar que o personagem
    -- foi excluído"*. The block says which characters it names (`chars`), and the card puts a
    -- button under it for each. One button per character: when the list of who has it is on the
    -- card, the character of the requirement line is in it, and its button is there.
    local nomeado = entry.rep and entry.rep.named
    if exigido and not anotados and nomeado and nomeado.key then
        exigido.chars = { nomeado }
    end

    -- (!) THE PRICE HAS NO BLOCK OF ITS OWN, and that is a fix, not an oversight.
    --
    -- It had one: "Requirements" listed the price, and right below came "Price" and "Missing" saying the
    -- same thing again. The user saw it running: *"tem o Requisitos, tem o preço e o
    -- Falta, às vezes tem as mesmas informações"*. Three lines for one fact.
    --
    -- Price IS a requirement, and its place is the list with the others -- with the same
    -- met sign, and counted in the "N of M missing". The old demand still holds inside the
    -- line: what it costs first, what is missing after, never the two numbers stuck together
    -- (`CostProgress` builds that text, and that is where it lives).

    if entry.gated and not entry.deterministic then
        Add("headsup", L["Heads up"],
            L["The requirement above only UNLOCKS the attempt. Once met, the mount still depends on luck."])
    end

    -- ⛑ THE WARNING THAT WAS MISSING. The addon only sees reputation, renown, achievement, currency and gold.
    -- Guild achievement, guild level, PvP rating and profession skill it does NOT
    -- read -- and it was by keeping quiet about that that the Black Phoenix showed as "just go get it".
    if entry.tier == ns.TIER.CHECK then
        local texto
        if entry.vendorGuilda then
            -- SPECIFIC when it can be: every guild vendor mount demands
            -- reputation with the guild plus a guild achievement.
            texto = L["Guild vendor. These ask for reputation with your guild AND an achievement OF THE GUILD — and the achievement is the part I cannot read. The price shown in the requirements is only part of what it costs."]
        else
            texto = L["Of what I can read, only the price shows up on this mount — and price is almost never what blocks. There may be an achievement, a guild level or a rating in the way, and those I do not read."]
            if entry.vendorVago then
                texto = texto .. L[" And where its vendor is, I do not know."]
            end
        end
        Add("why", L["Why check"], texto)
    end

    return blocks, wp
end

---A FontString's height once its text is set. In the game it is a number; the harness answers
---every unknown method with a table, and a rough count of the lines stands in for it there.
local function Altura(fs, texto, porLinha)
    local h = fs.GetStringHeight and fs:GetStringHeight()
    if type(h) == "number" and h > 0 then return h end
    local _, quebras = tostring(texto or ""):gsub(string.char(10), "")
    return (quebras + 1) * (porLinha or 14)
end

--------------------------------------------------------------------------------
-- "No longer exists": the button under the block that names a character
--------------------------------------------------------------------------------
-- The game does not tell an addon that a character was deleted: the ledger goes on naming it
-- until the player says so. `/rmt forget Name` does it from the chat; this does it from where
-- the name is read. The dialog is the game's own, and asks before anything is taken out: what
-- goes cannot be read again from a character that is gone.
local FORGET_POPUP = "ROCKETMOUNT_FORGET"
-- 6 from the text that names the character; 2 between buttons, which makes 24 from the middle of
-- one to the middle of the next.
local FORGET_GAP, FORGET_STEP, FORGET_H = 6, 2, 22
ns.Geometry.forgetGap, ns.Geometry.forgetStep, ns.Geometry.forgetH = FORGET_GAP, FORGET_STEP, FORGET_H

---Takes a character out of the records and says so. The list and the card are redone by
---`Roster.Forget` itself.
function ns.ForgetCharacter(key)
    if not (ns.Roster and ns.Roster.Forget(key)) then return false end
    ns.Print(string.format(L["%s is out of the records: reputations, rares looted and what the vendors said."], key))
    return true
end

---Asks whether the character is to be taken out of the records. (18/11) In the family's question box (Style.Ask), never
---the game's dialog (Style.lua has why).
function ns.AskForget(key)
    if not key then return end
    ns.Style.Ask(FORGET_POPUP, {
        text = L["Take %s out of the records of Rocket Mount?|n|nFor a character that was deleted, renamed or moved. One that still exists is recorded again the next time it logs in."]:format(key),
        data = key,
        buttons = {
            { text = YES, onClick = function(chave) ns.ForgetCharacter(chave) end },
            { text = NO },
        },
    })
end

---What the button's tooltip says: the character with its realm, the day it was last seen, and
---what the click does.
---@return string title, table lines
function ns.ForgetTooltip(key, seen)
    local linhas = {}
    seen = tonumber(seen)
    if seen and seen > 0 and date then
        linhas[#linhas + 1] = string.format(L["Last seen on %s"], date(L["%m/%d/%Y"], seen))
    end
    linhas[#linhas + 1] = L["The game does not tell an addon that a character was deleted, renamed or moved. Click to take it out of what Rocket Mount recorded."]
    return key, linhas
end

local function ForgetButton(d, i)
    local b = d.forget[i]
    if b then return b end
    b = ns.Style.SkinButton(CreateFrame("Button", nil, d, "UIPanelButtonTemplate"))
    b:SetHeight(FORGET_H)
    b:SetScript("OnClick", function(self)
        if type(self.charKey) == "string" then ns.AskForget(self.charKey) end
    end)
    b:SetScript("OnEnter", function(self)
        if type(self.charKey) ~= "string" then return end
        local titulo, linhas = ns.ForgetTooltip(self.charKey, self.charSeen)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if GameTooltip_SetTitle then
            GameTooltip_SetTitle(GameTooltip, titulo)
        else
            GameTooltip_SetTitle(GameTooltip, titulo)
        end
        for _, linha in ipairs(linhas) do
            if GameTooltip_AddNormalLine then
                GameTooltip_AddNormalLine(GameTooltip, linha, true)
            else
                GameTooltip_AddNormalLine(GameTooltip, linha, true)
            end
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    d.forget[i] = b
    return b
end

---Fills a view (`BuildDetailView`) with a mount's text; nil empties it.
local function FillDetail(d, entry)
    if not d then return end
    for _, b in ipairs(d.blocks) do
        b.label:Hide()
        b.value:Hide()
    end
    for _, b in ipairs(d.forget) do
        b.charKey, b.charSeen = nil, nil
        b:Hide()
    end
    d.waypoint:Hide()
    d.wowhead:Hide()
    d.achOpen:Hide()
    d.achTrack:Hide()

    d.entry = entry
    if not entry then
        d.tier:Hide(); d.rule:Hide()
        d.empty:Show()
        d.contentHeight = 40
        d:SetHeight(d.box and CARD_H or 40)
        if d.box and d.box.FullUpdate then d.box:FullUpdate(ScrollBoxConstants and ScrollBoxConstants.UpdateImmediately) end
        return
    end
    d.empty:Hide()
    d.tier:SetShown(d.withTier == true)
    d.rule:SetShown(d.withTier == true)

    -- What the mount is (the row's tags) and its expansion, instead of a band name the list no
    -- longer shows.
    local _, tags = ns.Tags(entry)
    local nomes = {}
    for _, k in ipairs(tags) do nomes[#nomes + 1] = ns.TAG_NAME[k] end
    local linha = table.concat(nomes, " · ")
    local exp = entry.expansion and ns.ExpansionLabel(entry.expansion, entry.expansionName)
    if exp then linha = (linha ~= "" and (linha .. "  —  ") or "") .. exp end
    -- A mount already collected (the card of the Collection tab) says so first, in the game's word.
    if entry.collected then
        linha = (COLLECTED or L["Collected"]) .. (linha ~= "" and ("  ·  " .. linha) or "")
    end
    d.tier:SetText(linha)
    d.tier:SetTextColor(S.dim[1], S.dim[2], S.dim[3])

    local blocks, wp = ns.DetailBlocks(entry)

    -- Stacked: 2 inside (label -> its text), 10 outside. The 5x ratio Blizzard uses in its one
    -- stacked form (`CommunitiesSettings.xml`). The flavour line has no label: it is the one
    -- piece of the card that is not an answer to a question.
    -- (04/11) the docked window's view starts with the line of what the mount is; the row's drawer with the text
    local anchor, y, total
    if d.withTier then
        anchor, y = d.rule, -10
        total = Altura(d.tier, linha, 13) + 8 + 1
    else
        anchor, y = d.top, -1
        total = 0
    end
    local botoes = 0
    for i, bloco in ipairs(blocks) do
        local b = Block(d, i)
        b.label:ClearAllPoints()
        b.value:ClearAllPoints()
        if bloco.label then
            b.label:SetText(bloco.label)
            b.label:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, y)
            b.label:Show()
            b.value:SetText(bloco.value)
            b.value:SetPoint("TOPLEFT", b.label, "BOTTOMLEFT", 0, -2)
            b.value:Show()
            total = total - y + Altura(b.label, bloco.label, 15) + 2 + Altura(b.value, bloco.value, 15)
            anchor, y = b.value, -10
            -- Under the text that names them, one button for each character named.
            for n, c in ipairs(bloco.chars or {}) do
                botoes = botoes + 1
                local botao = ForgetButton(d, botoes)
                botao.charKey, botao.charSeen = c.key, c.seen
                botao:SetText(string.format(L["%s no longer exists"], c.name))
                -- As wide as its text plus 40, which is the template's own rule
                -- (`UIButtonFitToTextBehaviorMixin`). After the text, never before it.
                botao:FitToText()
                local vao = n == 1 and FORGET_GAP or FORGET_STEP
                botao:ClearAllPoints()
                botao:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -vao)
                botao:Show()
                total = total + vao + FORGET_H
                anchor = botao
            end
        else
            -- In the label's font: the game writes flavour text in its gold.
            b.label:SetText(bloco.value)
            b.label:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, y)
            b.label:Show()
            total = total - y + Altura(b.label, bloco.value, 15)
            anchor, y = b.label, -10
        end
    end

    -- (04/11) in the row's drawer the buttons make a column of their own on the right (`d.buttonsAt`, a frame
    -- where the column starts), level with the text's top; elsewhere they follow the text
    local textTotal = total
    if d.buttonsAt then anchor, total = d.buttonsAt, 0 end

    -- (04/12/2026) TRACK, the family's one button (skill wow-guia-colecao; "Set map pin" before): the mount goes to the
    -- tracker (Tracker.lua), which guides to its nearest place with our arrow, the map pin and the way there. Any mount
    -- still missing with a place (its own, or the door of its instance) or an achievement to earn.
    wp = not entry.collected and ns.Guide and entry.mountID
        and (ns.MountPlace(entry) or (ns.MountAchievement and ns.MountAchievement(entry))) and true or nil
    if wp then
        local function Label()
            d.waypoint:SetText(ns.Guide.IsTracked(entry.mountID) and L["Stop tracking"] or L["Track"])
        end
        Label()
        d.waypoint:ClearAllPoints()
        d.waypoint:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, d.buttonsAt and 0 or -14)
        d.waypoint:SetScript("OnClick", function()
            ns.Guide.Track(entry.mountID, not ns.Guide.IsTracked(entry.mountID))
            Label()
        end)
        d.waypoint:Show()
    end
    -- Wowhead, for every mount: beside "Set map pin" when there is one, else in its place.
    local endereco = ns.WowheadURL and ns.WowheadURL(entry)
    if endereco then
        d.wowhead:ClearAllPoints()
        if wp and not d.buttonsAt then
            d.wowhead:SetPoint("LEFT", d.waypoint, "RIGHT", 8, 0)
        elseif wp then
            d.wowhead:SetPoint("TOPLEFT", d.waypoint, "BOTTOMLEFT", 0, -6)
        else
            d.wowhead:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, d.buttonsAt and 0 or -14)
        end
        d.wowhead:SetScript("OnClick", function() ns.ShowLink(entry.name, endereco) end)
        d.wowhead:Show()
    end
    if wp or endereco then
        if d.buttonsAt then
            total = total + ((wp and endereco) and (22 + 6 + 22) or 22)
            anchor = endereco and d.wowhead or d.waypoint
        else
            total = total + 14 + 22
            anchor = wp and d.waypoint or d.wowhead
        end
    end

    -- The achievement the mount still asks for: open it, and track it (`ns.MountAchievement`).
    local conquista = not entry.collected and ns.MountAchievement(entry)
    if conquista then
        local vao = (wp or endereco) and 6 or (d.buttonsAt and 0 or 14)
        d.achOpen:ClearAllPoints()
        d.achOpen:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -vao)
        d.achOpen:SetScript("OnClick", function() ns.OpenAchievement(conquista) end)
        d.achOpen:Show()
        -- (04/12/2026) its own "Track" left: the mount's Track (above) puts the achievement in the game's tracker too
        total = total + vao + 22
    end

    -- The view is as tall as what it says, and the scroll box is told: a short card has no bar. In the drawer the
    -- text and the button column stand side by side: the taller one sets the height.
    if d.footButtons then
        total = textTotal                                   -- the buttons are on the button card (LayFoot)
    elseif d.buttonsAt then
        total = math.max(textTotal, total)
    end
    d.contentHeight = total + (d.box and 10 or 0)
    d:SetHeight(d.box and math.max(d.box:GetHeight() or 0, d.contentHeight) or d.contentHeight)
    if d.box and d.box.FullUpdate then
        d.box:FullUpdate(ScrollBoxConstants and ScrollBoxConstants.UpdateImmediately)
        if d.box.ScrollToBegin then d.box:ScrollToBegin() end
    end
end

--------------------------------------------------------------------------------
-- The list: one kind of row, with columns
--------------------------------------------------------------------------------

---A mount row, built once. The scroll box recycles frames, so everything that depends on the
---mount goes in `FillRow`, never here.
local cardSeed = 0
local function BuildRow(row)
    if built[row] then return end
    built[row] = true
    row:SetSize(ROW_W, ROW_H)
    -- (03/11) the row's own line: everything of the row hangs from this ROW_H strip at the top (since 04/11 the row
    -- never grows: the 3D is in the docked window)
    row.top = CreateFrame("Frame", nil, row)
    row.top:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    row.top:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, 0)
    row.top:SetHeight(ROW_H)

    -- The plate, the selection and the highlight cover the icon's side too: the row's own frame
    -- starts ROW_PAD in (the columns are measured from there), the card starts at the list's edge.
    local function Plate(t)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", row, "TOPLEFT", -ROW_PAD, 0)
        t:SetPoint("BOTTOMRIGHT", row.top, "BOTTOMRIGHT", 0, 0)
    end
    -- (03/11) THE CARD (Journey.lua). (04/11) It hangs from the row's TOP STRIP, ROW_H tall: anchored to the row's
    -- bottom, the open row stretched it over the drawer (the user's print: the name crossed by the frame, the art
    -- deformed -- "virou um pesadelo"). The drawer is another piece, under it.
    row.cardBox = CreateFrame("Frame", nil, row)
    row.cardBox:SetPoint("TOPLEFT", row.top, "TOPLEFT", -ROW_PAD, 0)
    row.cardBox:SetPoint("BOTTOMRIGHT", row.top, "BOTTOMRIGHT", 0, 0)
    cardSeed = cardSeed + 1
    row.card = ns.Journey.Card(row, row.cardBox, ROW_H, cardSeed)

    row.icon = row:CreateTexture(nil, "BORDER")
    row.icon:SetSize(ROW_ICON, ROW_ICON)
    row.icon:SetPoint("LEFT", row.top, "LEFT", ICON_INSET - ROW_PAD, 0)
    -- (03/11) round, in the Journeys' renown ring (was the collections' square frame)
    row.iconFrame = ns.Journey.Ring(row, row.icon, ICON_FRAME)

    -- The selection is the card's "selected" state (gold edge); this texture only says which row it is.
    row.selectedTexture = row:CreateTexture(nil, "OVERLAY")
    Plate(row.selectedTexture)
    row.selectedTexture:Hide()
    -- And a click on the icon is a click on the row.
    if row.SetHitRectInsets then row:SetHitRectInsets(-ROW_PAD, 0, 0, 0) end

    row.name = Text(row, "GameFontNormal")
    row.name:SetPoint("TOPLEFT", NAME_X, -13)
    row.name:SetWidth(NAME_W)
    row.name:SetWordWrap(false)

    -- (03/11) secondary text in the visual identity's grey (0.6 on the white object), never the disabled 0.5
    row.why = Text(row, "GameFontHighlightSmall")
    -- (04/11) WHITE on the stone card (the user: "o texto cinza na coluna expansão e na descrição abaixo do nome da
    -- montaria tá ruim, pode deixar de branco"): the identity's grey 0.6 is for the flat panels; over this art it read
    -- poorly. HIGHLIGHT_FONT_COLOR, the object's own white.
    row.why:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
    row.why:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -4)
    row.why:SetWidth(NAME_W)
    -- (25/10) TWO LINES, never a "...": the line ran up to 571 px in 280 and the game cut it (the user: *"esse '...'
    -- no lugar do nome, não pode, é inaceitável"*). Two lines of 10 fit under the name in the row's 58; what does not
    -- fit in two is left out from its end (FitWhy) and the whole sentence is in the row's tooltip
    row.why:SetWordWrap(true)
    row.why:SetMaxLines(2)

    -- The TAGS, in the column the header filters. Two lines at most: a mount rarely is more than
    -- "Raid · Drop" or "Reputation · Vendor", and a third tag is in the card.
    row.tags = Text(row, "GameFontHighlightSmall")
    row.tags:SetPoint("LEFT", row.top, "LEFT", TAG_X, 0)
    row.tags:SetWidth(TAG_W)
    row.tags:SetJustifyV("MIDDLE")

    row.exp = Text(row, "GameFontHighlightSmall")
    row.exp:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())   -- (04/11) white, as the line under the name
    row.exp:SetPoint("LEFT", row.top, "LEFT", EXP_X, 0)
    row.exp:SetWidth(EXP_W)
    row.exp:SetWordWrap(false)
    if not HAS_EXP then row.exp:Hide() end   -- width 0 would mean "as wide as the text" to the game

    row.headline = Text(row, "GameFontHighlight", "RIGHT")
    row.headline:SetPoint("RIGHT", row.top, "RIGHT", -PCT_INSET, 6)   -- G.headlineUp
    row.headline:SetWidth(PCT_W)
    -- (03/11) the number on the Journeys' renown bar, under it
    row.bar = ns.Journey.Bar(row, PCT_W, 9)
    row.bar:SetPoint("TOPRIGHT", row.headline, "BOTTOMRIGHT", 0, -4)

    -- THE ATTEMPTS (21/10): the account's tries so far, only for a mount the addon counts (the
    -- game's statistics or its own count since installed); blank for the rest. Over it, the same
    -- words the card has: each character's share and how the count is made. A click on it is a
    -- click on the row.
    row.att = CreateFrame("Button", nil, row)
    row.att:SetSize(ATT_W, ROW_H - 16)
    row.att:SetPoint("LEFT", row.top, "LEFT", ATT_X, 0)
    row.att.text = Text(row.att, "GameFontHighlight", "RIGHT")
    row.att.text:SetAllPoints()
    -- (22/10) DONE IN THIS LOCKOUT, for this character: the game's check mark at the left of the
    -- cell, no column of its own (the widest number, "12.345", is 43 of the 60: 14 + 2 + 43 fit).
    row.att.done = row.att:CreateTexture(nil, "ARTWORK")
    row.att.done:SetAtlas("common-icon-checkmark")
    row.att.done:SetSize(ATT_DONE, ATT_DONE)
    row.att.done:SetPoint("LEFT", row.att, "LEFT", 0, 0)
    row.att.done:Hide()
    row.att:SetScript("OnClick", function(self)
        local r = self:GetParent()
        local click = r:GetScript("OnClick")
        if click then click(r) end
    end)
    row.att:SetScript("OnEnter", function(self)
        local e = self:GetParent().entry
        local id = e and e.mountID
        if not (id and ns.Attempts and ns.Attempts.Countable(id)) then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip_SetTitle(GameTooltip, L["Attempts"])
        GameTooltip_AddHighlightLine(GameTooltip, ns.Attempts.Text(id) or L["None yet"], true)
        for _, l in ipairs(ns.Attempts.DetailLines(id, e)) do GameTooltip_AddHighlightLine(GameTooltip, l, true) end
        GameTooltip_AddNormalLine(GameTooltip, ns.Attempts.Source(id), true)
        -- (22/10) done or open in this lockout, this character and the others
        local Lk = ns.Lockouts
        if Lk then
            local st = Lk.State(id)
            local quem, nota = Lk.CharactersText(id)
            if st or quem then GameTooltip_AddBlankLineToTooltip(GameTooltip) end
            if st then GameTooltip_AddHighlightLine(GameTooltip, Lk.Sentence(st), true) end
            if quem then GameTooltip_AddNormalLine(GameTooltip, quem, true) end
            if quem and nota then GameTooltip_AddColoredLine(GameTooltip, nota, LIGHTGRAY_FONT_COLOR, true) end
        end
        GameTooltip:Show()
    end)
    row.att:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- THE MAP PIN (02/10): the game's own waypoint diamond; a row with no known place has no pin.
    -- (04/12/2026) IT IS "TRACK" NOW, the same as the card's button (one meaning for "track" in the whole addon): the
    -- game's two arts of the diamond say the state -- Waypoint-MapPin-Untracked, Waypoint-MapPin-Tracked (the one Rocket
    -- Achievements puts on a tracked row) -- and a click tracks the mount or stops tracking it. The bare map pin is the
    -- tracker's pin button.
    row.pin = CreateFrame("Button", nil, row)
    row.pin:SetSize(PIN_W, PIN_W)
    row.pin:SetPoint("LEFT", row.top, "LEFT", PIN_X, 0)
    row.pin:SetNormalAtlas("Waypoint-MapPin-Untracked")
    row.pin:SetHighlightAtlas("Waypoint-MapPin-Highlight")
    row.pin:SetScript("OnClick", function(self)
        local e = self:GetParent().entry
        if not (e and e.mountID and ns.Guide) then return end
        ns.Guide.Track(e.mountID, not ns.Guide.IsTracked(e.mountID))
        ns.PinState(self, e)
        if GameTooltip:IsOwned(self) then self:GetScript("OnEnter")(self) end
    end)
    row.pin:SetScript("OnEnter", function(self)
        local e = self:GetParent().entry
        local lugar = ns.MountPlace(e)
        if not lugar then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip_SetTitle(GameTooltip, lugar.door and L["The way in"] or L["Where"])
        GameTooltip_AddNormalLine(GameTooltip, lugar.text, true)
        GameTooltip_AddBlankLineToTooltip(GameTooltip)
        GameTooltip_AddInstructionLine(GameTooltip, (ns.Guide and e and ns.Guide.IsTracked(e.mountID))
            and L["Click: stop tracking it"] or L["Click: track it"], true)
        GameTooltip:Show()
    end)
    row.pin:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- THE ACHIEVEMENT SHIELD (02/10), in the same column, for the mount with no place to go to
    -- and an achievement to do: a click opens it in the game's window, the right button puts
    -- it in the game's tracker (or takes it out).
    row.ach = CreateFrame("Button", nil, row)
    row.ach:SetSize(PIN_W, PIN_W)
    row.ach:SetPoint("LEFT", row.top, "LEFT", PIN_X, 0)
    row.ach:SetNormalAtlas("ui-achievement-shield-nopoints")
    row.ach:SetHighlightAtlas("ui-achievement-shield-nopoints")
    row.ach:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.ach:SetScript("OnClick", function(self, button)
        local e = self:GetParent().entry
        local id = ns.MountAchievement(e)
        if not id then return end
        if button == "RightButton" then
            -- (04/12/2026) the mount's Track (Guide.lua): the tracker, and the achievement in the game's tracker too
            if ns.Guide and e.mountID then
                ns.Guide.Track(e.mountID, not ns.Guide.IsTracked(e.mountID))
            else
                ns.ToggleTrackAchievement(id)
            end
            if GameTooltip:IsOwned(self) then self:GetScript("OnEnter")(self) end
        else
            ns.OpenAchievement(id)
        end
    end)
    row.ach:SetScript("OnEnter", function(self)
        local id = ns.MountAchievement(self:GetParent().entry)
        if not id then return end
        local ok, _, nome = pcall(GetAchievementInfo, id)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip_SetTitle(GameTooltip, L["Achievement"])
        if ok and type(nome) == "string" then GameTooltip_AddNormalLine(GameTooltip, nome, true) end
        GameTooltip_AddBlankLineToTooltip(GameTooltip)
        GameTooltip_AddInstructionLine(GameTooltip, L["Click: open the achievement"], true)
        local e = self:GetParent().entry
        local tracked = (ns.Guide and e and e.mountID) and ns.Guide.IsTracked(e.mountID) or ns.IsTrackingAchievement(id)
        GameTooltip_AddInstructionLine(GameTooltip, tracked
            and L["Right-click: stop tracking it"] or L["Right-click: track it"], true)
        GameTooltip:Show()
    end)
    row.ach:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- (25/10) the tooltip in the game's helpers (the visual identity's list): the name as the title, the WHOLE line
    -- under the name (two lines on the row may leave its end out), then the game's own description
    row:SetScript("OnEnter", function(self)
        local e = self.entry
        if not e then return end
        if not Same(e, selected) then self.card:SetState("hover") end
        local why = self.whyFull or ""
        local desc = e.description or ""
        if why == "" and desc == "" then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip_SetTitle(GameTooltip, e.name)
        if why ~= "" then GameTooltip_AddHighlightLine(GameTooltip, why, true) end
        if desc ~= "" then GameTooltip_AddNormalLine(GameTooltip, desc, true) end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function(self)
        GameTooltip:Hide()
        self.card:SetState(Same(self.entry, selected) and "selected" or "normal")
    end)
    row:SetScript("OnClick", function(self)
        ns.ClickRow(self.entry)
    end)
end

-- (!) THE NUMBER IS ANOTHER CHARACTER'S (25/09). The user: *"tem que estar 80% sim, mas com
-- alguma coisa que indique que é em outro char"*. Two signals: that character's class circle
-- beside the number -- the game's own art (`UI-Classes-Circles` + `CLASS_ICON_TCOORDS`), which names a character without inventing a colour -- and "on <name>" at
-- the head of the line under the name, for whoever does not read the icon.
local CLASS_CIRCLES = "Interface\\TargetingFrame\\UI-Classes-Circles"

---The inline class circle of the character the row's number belongs to, or "".
function ns.AltMark(e)
    local r = e and e.rep
    if not (r and r.char) then return "" end
    -- Only when the number shown IS that reputation: a drop shows its chance, and a requirement
    -- further behind is somebody else's number.
    local luck = not e.deterministic and e.chance and e.chance > 0
    if luck or e.requirementFrom ~= "rep" then return "" end
    local c = r.charClass and _G.CLASS_ICON_TCOORDS and _G.CLASS_ICON_TCOORDS[r.charClass]
    if not c then return "" end
    return string.format("|T%s:14:14:0:0:256:256:%d:%d:%d:%d|t ", CLASS_CIRCLES,
        c[1] * 256, c[2] * 256, c[3] * 256, c[4] * 256)
end

---Writes the richest of `text`'s versions that fits in two lines of `fs` (its parts are " · "-joined: the last ones
---go first) and returns what was left out ("" when nothing). Measured with the game's own width of the text.
local WHY_LINES = 2
local SEP = "  ·  "
local function FitWhy(fs, text)
    local parts = {}
    for part in (text .. SEP):gmatch("(.-)" .. SEP:gsub("%p", "%%%0")) do parts[#parts + 1] = part end
    local width = fs.GetUnboundedStringWidth or fs.GetStringWidth
    -- a wrapped line loses the end of its last word to the next: 90% of two lines is what two lines hold
    local room = NAME_W * WHY_LINES * 0.9
    for n = #parts, 1, -1 do
        local shown = table.concat(parts, SEP, 1, n)
        fs:SetText(shown)
        -- the game says itself whether it cut the text (FontString:IsTruncated); the width is the fallback
        local okT, cut = pcall(function() return fs:IsTruncated() end)
        local ok, w = pcall(width, fs)
        local fits = (okT and cut == false) or ((not okT or cut == nil) and ok and type(w) == "number" and w <= room)
        if n == 1 or fits then
            return n < #parts and table.concat(parts, SEP, n + 1) or ""
        end
    end
    return ""
end

---The line under the name, led by the character when the reputation is another one's.
function ns.RowWhy(e)
    local why = e.why or ""
    local char = e.rep and e.rep.char
    if char and not why:find(char, 1, true) then
        why = string.format(L["on %s"], char) .. "  ·  " .. why
    end
    return why
end

---The drawer's whole height: from its top (over the card's shadow) to its bottom line, the text and its margins.
function ns.DrawerHeight()
    -- the text and its margins, then the button card (which climbs FOOT_OVER over the sides' end)
    local h = DRAWER_TEXT_TOP + (rowView and rowView.contentHeight or 0) + DRAWER_PAD + FOOT_H - FOOT_OVER
    return math.max(h, FOOT_H)
end

---Lays the drawer's three pieces for a height: the top, the body cut to what shows (never stretched), the bottom.
local DRAWER_STONE = 1024       -- DrawerStone.png's size: one pixel per point

local function LayDrawer(h)
    local u1 = DRAWER_ART_W / DRAWER_FILE_W
    -- the sides from the top down into the button card's top line; the stone between them, the same height
    local bodyH = math.max(h - FOOT_H + FOOT_OVER, 0.01)
    drawer.body:SetHeight(bodyH)
    drawer.body:SetTexCoord(0, u1, 0, math.min(1, bodyH * 2 / DRAWER_BODY_FILE_H))
    local stoneW = DRAWER_W - 2 * (DRAWER_SIDE - 1)
    drawer.bg:SetHeight(bodyH)
    drawer.bg:SetTexCoord(0, math.min(1, stoneW / DRAWER_STONE), 0, math.min(1, bodyH / DRAWER_STONE))
end

---The action buttons side by side on the button card, from its right, centred on its height (only the shown ones).
local function LayFoot()
    if not (drawer and drawer.foot) then return end
    local x = -FOOT_RIGHT
    local ordem = { rowView.achTrack, rowView.achOpen, rowView.wowhead, rowView.waypoint }   -- from the right
    for _, b in ipairs(ordem) do
        if b:IsShown() then
            b:ClearAllPoints()
            b:SetPoint("RIGHT", drawer.foot, "RIGHT", x, 0)
            x = x - (b:GetWidth() or 0) - FOOT_GAP
        end
    end
end
ns.LayFoot = LayFoot

---(04/11) The drawer in the open row, or out of a row that is no longer the open one. One drawer for the whole list:
---the scroll box recycles rows, and `owner` says which row has it now.
local function OpenRow(row, aberta)
    if not drawer then return end
    if aberta then
        if drawer.owner ~= row then
            drawer:SetParent(row)
            drawer:ClearAllPoints()
            drawer:SetPoint("TOPLEFT", row.top, "BOTTOMLEFT", -ROW_PAD + DRAWER_X, -DRAWER_GAP)
            drawer.owner = row
        end
        local h = ns.DrawerHeight()
        drawer:SetSize(DRAWER_W, h)
        LayDrawer(h)
        drawer:Show()
        -- the text's height is known for sure only once the game has laid it out: measured again on the next frame,
        -- and the row redrawn if it was off (the user's print: the last line ran over the box's bottom)
        if C_Timer and C_Timer.After and not drawer.measuring then
            drawer.measuring = true
            C_Timer.After(0, function()
                drawer.measuring = nil
                local medido = ns.MeasureDrawer and ns.MeasureDrawer()
                if medido and rowView.contentHeight and math.abs(medido - rowView.contentHeight) > 1 then
                    rowView.contentHeight = medido
                    if ns.RedrawRows then ns.RedrawRows() end
                end
            end)
        end
    elseif drawer.owner == row then
        drawer:Hide()
        drawer.owner = nil
    end
end

local function FillRow(row, data)
    BuildRow(row)
    local e = data.entry
    row.entry = e
    row.icon:SetTexture(e.icon)
    row.name:SetText(e.name)
    row.whyFull = ns.RowWhy(e)
    row.whyLeft = FitWhy(row.why, row.whyFull)

    local _, tags = ns.Tags(e)
    local nomes = {}
    for i = 1, math.min(#tags, 3) do nomes[#nomes + 1] = ns.TAG_NAME[tags[i]] end
    row.tags:SetText(table.concat(nomes, " · "))
    row.exp:SetText(e.expansion and ns.ExpansionLabel(e.expansion, e.expansionName) or "")

    row.headline:SetText(ns.AltMark(e) .. ns.RowPercentText(e))
    -- White for a number, green for "ready", grey for "cannot be measured": no band colours, the
    -- list has no bands any more.
    if e.tier == ns.TIER.READY then
        row.headline:SetTextColor(0.30, 0.85, 0.40)
    elseif ns.RowPercent(e) == nil then
        row.headline:SetTextColor(S.dim[1], S.dim[2], S.dim[3])
    else
        row.headline:SetTextColor(1, 1, 1)
    end
    local tries = ns.Attempts and ns.Attempts.Number(e.mountID)
    row.att.text:SetText(tries and BreakUpLargeNumbers(tries) or "")
    row.att:SetShown(tries ~= nil)
    local feito = false
    if tries ~= nil and ns.Lockouts then
        local ok, st = pcall(ns.Lockouts.State, e.mountID)
        feito = ok and type(st) == "table" and st.status == "done"
    end
    row.att.done:SetShown(feito)
    row.selectedTexture:SetShown(Same(e, selected))
    row.card:SetState(Same(e, selected) and "selected" or "normal")
    local v = ns.RowPercent(e)
    row.bar:SetShown(v ~= nil)
    row.bar:SetValue(v or 0)
    local temLugar = ns.MountPlace(e) ~= nil
    row.pin:SetShown(temLugar)
    ns.PinState(row.pin, e)
    -- One thing in the column: the place when there is one, else the achievement.
    row.ach:SetShown(not temLugar and ns.MountAchievement(e) ~= nil)
    local aberta = expanded ~= nil and e.mountID == expanded
    row:SetHeight(aberta and ns.RowExtent(nil, data) or ROW_H)
    -- the card's size said at once (the anchors give the same; OnSizeChanged may come a frame later); the card is
    -- always ROW_H: the drawer is under it, not inside it
    row.cardBox:SetSize(ROW_W + ROW_PAD, ROW_H)
    row.card:Layout()
    OpenRow(row, aberta)
end

---How tall each element of the list is: the open row has its drawer under the card.
function ns.RowExtent(_, data)
    local e = type(data) == "table" and data.entry
    if expanded ~= nil and e and e.mountID == expanded and rowView then
        return ROW_H + DRAWER_GAP + ns.DrawerHeight()
    end
    return ROW_H
end

---The mount of the open row (nil when none), for the tests and the diary.
function ns.ExpandedMount() return expanded end

---(04/11) The view where the text is now: the open row's drawer in the List, the docked window's elsewhere.
function ns.DetailView()
    if activeTab == "list" then return rowView end
    return detail and detail.side
end

local lastItems
---Draws the rows again with the same elements, keeping the scroll: the heights changed, the list did not.
local function RedrawRows()
    if list and lastItems then
        list:SetDataProvider(CreateDataProvider(lastItems), ScrollBoxConstants and ScrollBoxConstants.RetainScrollPosition)
    end
end
ns.RedrawRows = RedrawRows

---(04/11) The drawer's text measured where the game drew it: from the view's top to the lowest thing shown in it
---(text, the "no longer exists" buttons, the button column). nil when the game has not placed it yet.
function ns.MeasureDrawer()
    local v = rowView
    if not (v and v.GetTop) then return nil end
    local top = v:GetTop()
    if type(top) ~= "number" then return nil end
    local low
    local function Ver(r)
        if r and r.IsShown and r:IsShown() and r.GetBottom then
            local b = r:GetBottom()
            if type(b) == "number" and (not low or b < low) then low = b end
        end
    end
    for _, b in ipairs(v.blocks) do Ver(b.label); Ver(b.value) end
    for _, b in ipairs(v.forget) do Ver(b) end
    if not v.footButtons then Ver(v.waypoint); Ver(v.wowhead); Ver(v.achOpen); Ver(v.achTrack) end
    if not low then return nil end
    return top - low
end

---The docked window with the scene: built once, beside the main window (PREVIEW_W x WINDOW_H, edge to edge).
local function BuildPreview()
    local p = CreateFrame("Frame", ADDON .. "Preview", window, "ButtonFrameTemplate")
    p:SetSize(PREVIEW_W, WINDOW_H)
    p:SetPoint("TOPLEFT", window, "TOPRIGHT", PREVIEW_GAP, 0)
    p:EnableMouse(true)
    -- (18/11) the modern identity (Style.Window): the header with the game's word for the Dressing Room as the title, the
    -- mount's icon in the seal's ring (where the template's portrait showed it) and its name as the subtitle; the
    -- close X closes only this window
    p.head = ns.Style.Window(p, { title = ns.TITLE .. " — " .. (DRESSUP_FRAME or "") })
    -- the subtitle goes nearer the right edge than Style's 40: the close X sits on the title's line, above it
    p.head.subtitle:SetPoint("RIGHT", p.head, "RIGHT", -EDGE, 0)
    local NAME_W = PREVIEW_W - 62 - EDGE
    -- The name: gold 16 (the subtitle's) when it fits on one line; the longest names do not (444 px at 16 in ptBR:
    -- "Serpe de Guerra Sedenta de Sangue do Senhor da Batalha", measured on Mount.ptBR with the game's font, 04/11),
    -- and those step down the game's gold objects (12: 334 px, 10: ~278) until one fits. Never cut.
    local NAME_FONTS = { "GameFontNormalLarge", "GameFontNormal", "GameFontNormalSmall" }
    p.name = p.head.subtitle
    function p.SetName(text)
        for _, f in ipairs(NAME_FONTS) do
            p.name:SetFontObject(f)
            p.name:SetText(text)
            if (tonumber(p.name:GetStringWidth()) or 0) <= NAME_W then return f end
        end
        return NAME_FONTS[#NAME_FONTS]
    end
    ---The mount's icon in the seal (the family's logo when there is none).
    function p.SetIcon(icon)
        p.__icon = icon
        if p.head.logo then p.head.logo:SetTexture(icon or ns.LOGO) end
    end
    -- the inset on the main window's lines (top LIST_TOP, bottom FOOTER): the two read as one piece
    if type(p.Inset) == "table" then
        p.Inset:ClearAllPoints()
        p.Inset:SetPoint("TOPLEFT", p, "TOPLEFT", INSET_X, LIST_TOP)
        p.Inset:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -6, FOOTER)
    end
    local host = type(p.Inset) == "table" and p.Inset or p
    local m = detail.model
    m:SetParent(host)
    m.home = p
    local w = PREVIEW_W - INSET_X - 6 - 6
    local h = WINDOW_H + LIST_TOP - FOOTER - 6
    -- (04/11) the text of the Collection and Attempts tabs, under the scene (the user's choice): the same view as the
    -- row's drawer, here in the game's scroll box
    local textW = w - 2 * PREVIEW_TEXT_PAD - CARD_BAR_GAP - CARD_BAR_W
    local v = BuildDetailView(host, textW, true)
    v.withTier = true
    v.box:SetPoint("TOPLEFT", m, "BOTTOMLEFT", PREVIEW_TEXT_PAD, -PREVIEW_TEXT_PAD)
    p.view = v
    ---"scene" (the 3D fills the window: the List tab), "split" (the 3D on top, the text under it) or "text" (a mount
    ---with no scene in the game: the text alone).
    function p.SetMode(mode)
        p.mode = mode
        m:ClearAllPoints()
        m:SetPoint("TOPLEFT", host, "TOPLEFT", 3, -3)
        m:SetPoint("TOPRIGHT", host, "TOPRIGHT", -3, -3)
        local mh = mode == "scene" and h or (mode == "split" and PREVIEW_SPLIT_H or 0.001)
        m:SetHeight(mh)
        m:SetShown(mode ~= "text")
        if mode ~= "text" then m.bg:SetTexCoord(ns.ModelBackdropCoords(w, mh)) end
        p.sceneW, p.sceneH = w, mh
        v.box:SetShown(mode ~= "scene")
        v.bar:SetShown(mode ~= "scene")
        v.box:SetHeight(h - (mode == "text" and 0 or mh) - 2 * PREVIEW_TEXT_PAD)
    end
    p.SetMode("scene")
    p:Hide()
    tinsert(UISpecialFrames, p:GetName())   -- Esc closes
    return p
end

---Shows `entry` in the docked window, in the mode of the tab (List: the 3D alone; the others: 3D + text). A mount the
---game has no scene for: closed in the List tab (its text is in the row), the text alone in the others.
local function ShowInPreview(entry, withText)
    local p = detail and detail.preview
    if not (p and entry) then return false end
    local tem = ShowModel(detail.model, entry)
    if not tem and not withText then
        p:Hide()
        return false
    end
    if withText then FillDetail(p.view, entry) end
    p.SetMode(withText and (tem and "split" or "text") or "scene")
    p.SetName(entry.name)
    if entry.icon then p.SetIcon(entry.icon) end
    p:Show()
    return tem
end

---The mount in the docked window (nil when it is closed), for the tests and the diary.
function ns.PreviewMount()
    local p = detail and detail.preview
    return (p and p:IsShown() and detail.model.mountID) or nil
end

---(04/11) A click on a row of the List: the row OPENS with the mount's text in its drawer, and the docked window shows
---it in 3D (opening again if the player closed it); a second click on the open row closes it; another row moves the
---drawer there.
function ns.ClickRow(entry)
    if not entry then return end
    local mesma = expanded ~= nil and expanded == entry.mountID
    selected = entry
    if mesma then
        expanded = nil
    else
        expanded = entry.mountID
        FillDetail(rowView, entry)
        LayFoot()
    end
    local tem = ShowInPreview(entry, false)
    ns.Log.Add("row", { mount = entry.mountID, open = expanded ~= nil, preview = tem })
    ns.SelectEntry(entry)
    RedrawRows()
    -- (04/11) development only (DevShots.lua, out of the package): a print of the opened row for the assistant to check
    if ns.DevShot and expanded then ns.DevShot("row") end
end

---What the scroll box shows: one element per mount, in the window's order.
function ns.ListElements(entries)
    local items = {}
    for _, e in ipairs(entries) do items[#items + 1] = { entry = e } end
    return items
end

--------------------------------------------------------------------------------
-- Drawing
--------------------------------------------------------------------------------

-- (!) THE 100-ROW CEILING IS GONE (0.10.0), and it was the cause of *"tá faltando MUITA
-- montaria nessa lista"*: the list is sorted by effort, recent-expansion mounts are almost always
-- far down, and the cut removed exactly what the player wanted to check. The ceiling existed for
-- performance; the right answer was not to build what is not on screen -- which is what the
-- scroll box does.
--------------------------------------------------------------------------------
-- The loading bar, while the validation runs (Core.lua)
--------------------------------------------------------------------------------
local loading

local function BuildLoading(host)
    loading = CreateFrame("Frame", nil, host)
    loading:SetPoint("TOPLEFT", host, "TOPLEFT", 20, -SEARCH_ROW - 40)
    loading:SetPoint("TOPRIGHT", host, "TOPRIGHT", -20, -SEARCH_ROW - 40)
    loading:SetHeight(60)

    loading.text = Text(loading, "GameFontNormal", "CENTER")
    loading.text:SetPoint("TOP")
    loading.text:SetPoint("LEFT")
    loading.text:SetPoint("RIGHT")
    loading.text:SetText(L["Checking every mount for this character…"])

    loading.bar = CreateFrame("StatusBar", nil, loading)
    loading.bar:SetPoint("TOPLEFT", loading.text, "BOTTOMLEFT", 20, -12)
    loading.bar:SetPoint("TOPRIGHT", loading.text, "BOTTOMRIGHT", -20, -12)
    loading.bar:SetHeight(14)
    loading.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    loading.bar:SetStatusBarColor(1, 0.82, 0)
    loading.bar:SetMinMaxValues(0, 1)
    loading.bar.bg = loading.bar:CreateTexture(nil, "BACKGROUND")
    loading.bar.bg:SetAllPoints()
    loading.bar.bg:SetColorTexture(0, 0, 0, 0.5)

    loading.detail = Text(loading, "GameFontHighlightSmall", "CENTER")
    loading.detail:SetPoint("TOP", loading.bar, "BOTTOM", 0, -6)
end

---Shows the bar while validating, the list once done. Called by the validation as it goes.
function ns.UpdateLoading()
    if not (window and loading) then return end
    local pronto = ns.ValidationDone and ns.ValidationDone()
    loading:SetShown(not pronto)
    list:SetShown(pronto)
    if pronto then return end
    local v = ns.validation or {}
    local feitos, total = v.done or 0, v.total or 0
    loading.bar:SetValue(total > 0 and feitos / total or 0)
    loading.detail:SetText(total > 0
        and string.format(L["%d of %d items loaded"], feitos, total)
        or L["waiting for the collection data"])
end

---(18/11) The header's counters, right to left from the window's right margin, each the size of what it says (the
---label and the value each held by one anchor: they grow, never cut).
local function LayCounters()
    local right
    for _, c in ipairs({ window.achievement, window.collected, window.countBox }) do
        -- the achievement's box only when there is an achievement (UpdateCollectionBoxes hides it otherwise)
        if c and (c ~= window.achievement or rawget(c, "data") ~= nil) then
            local lw = tonumber(c.label:GetStringWidth()) or 0
            local vw = tonumber(c.value:GetStringWidth()) or 0
            c:SetWidth(math.ceil(COUNTER_PAD + lw + 16 + vw + COUNTER_PAD))
            c:ClearAllPoints()
            if right then
                c:SetPoint("TOPRIGHT", right, "TOPLEFT", -COUNTER_GAP, 0)
            else
                c:SetPoint("TOPRIGHT", window, "TOPRIGHT", -EDGE, COUNTER_Y)
            end
            right = c
        end
    end
end

---The two collection boxes beside "Not collected".
function ns.UpdateCollectionBoxes()
    if not window or not window.collected then return end
    local n = ns.CollectedMountCount()
    window.collected.value:SetText(n and tostring(n) or "?")
    local a = ns.MountCountAchievement()
    window.achievement.data = a
    window.achievement:SetShown(a ~= nil)
    if a then
        window.achievement.label:SetText(a.name)
        window.achievement.value:SetText(a.done and string.format("%d/%d  |cff33ff99%s|r", a.req, a.req, L["done"])
            or string.format("%d/%d", a.qty or 0, a.req or 0))
    end
    LayCounters()
end

local function Redraw()
    -- The Settings tab only shows the saved values (OptionsTab.lua).
    if activeTab == "settings" and ns.OptionsTab then
        if loading then loading:Hide() end
        ns.OptionsTab.Refresh()
        return
    end
    -- The Attempts tab draws itself too (AttemptsTab.lua).
    if activeTab == "attempts" and ns.AttemptsTab then
        if loading then loading:Hide() end
        ns.AttemptsTab.Refresh()
        ns.UpdateCollectionBoxes()
        if window.tips then window.tips:Update() end
        return
    end
    -- The Collection tab draws itself (Collection.lua); the counters at the top are of both.
    if activeTab == "collection" and ns.Collection then
        if loading then loading:Hide() end
        ns.Collection.Refresh()
        ns.UpdateCollectionBoxes()
        if window.tips then window.tips:Update() end
        return
    end
    ns.UpdateLoading()
    if ns.ValidationDone and not ns.ValidationDone() then return end
    local entries, total = ns.GetFiltered()
    ns.SortForWindow(entries, ns.db.sortBy or "pct")
    if ns.UpdateHeaders then ns.UpdateHeaders() end
    lastItems = ns.ListElements(entries)
    local provider = CreateDataProvider(lastItems)
    local keep = ScrollBoxConstants and ScrollBoxConstants.RetainScrollPosition
    list:SetDataProvider(provider, keep)

    window.count:SetText(tostring(#entries))
    ns.UpdateCollectionBoxes()

    -- WHOSE LIST THIS IS. Reputation, currency and achievements are read from the character
    -- logged in, and the player cannot tell that by looking -- the second defect reported on
    -- 21/09: *"qual char tem essa reputação?"*. The name stays in sight the whole time.
    local footer = string.format(L["%d mounts missing"], #entries)
    if #entries ~= total then
        footer = footer .. string.format(L[" (filtered from %d)"], total)
    end
    -- A SEARCH WITH NO RESULT HAS TO SAY SO. An empty list with no explanation looks like a
    -- broken addon.
    if ns.search and ns.search ~= "" and #entries == 0 then
        footer = string.format(L['nothing found for "%s"'], ns.search)
    end
    footer = (UnitName("player") or "?") .. "  ·  " .. footer
    window.footer:SetText(footer)
    if window.tips then window.tips:Update() end
end

---The entry of the same mount in the list as it is NOW, or nil when the mount left it.
local function Fresh(entry)
    if not (entry and entry.mountID) then return entry end
    for _, e in ipairs(ns.GetRanked()) do
        if e.mountID == entry.mountID then return e end
    end
    -- A mount put on the card from the Collection tab may not be in the list at all (it is
    -- collected, or the list's options leave it out): its entry is built again for it alone.
    if (entry.collected or activeTab ~= "list") and ns.EntryOf then return ns.EntryOf(entry.mountID) end
    return nil
end

local TAB_INDEX = { list = 1, collection = 2, attempts = 3, settings = 4 }

---Which tab is on: "list", "collection" or "attempts".
function ns.SetWindowTab(tab)
    if not window then return end
    if tab == "collection" and ns.Collection then
        activeTab = "collection"
    elseif tab == "attempts" and ns.AttemptsTab then
        activeTab = "attempts"
    elseif tab == "settings" and ns.OptionsTab then
        activeTab = "settings"
    else
        activeTab = "list"
    end
    local lista = activeTab == "list"
    for _, h in pairs(window.headers or {}) do h:SetShown(lista) end
    if window.pctHelp then window.pctHelp:SetShown(lista) end
    if window.listBar then window.listBar:SetShown(lista) end
    if window.listFilter then window.listFilter:SetShown(lista) end
    list:SetShown(lista)
    if not lista and loading then loading:Hide() end
    if ns.Collection then ns.Collection.Show(activeTab == "collection") end
    if ns.AttemptsTab then ns.AttemptsTab.Show(activeTab == "attempts") end
    -- (03/11) the settings live in the window: the search box has nothing to search there
    if ns.OptionsTab then ns.OptionsTab.Show(activeTab == "settings") end
    if window.search then window.search:SetShown(activeTab ~= "settings") end
    -- (18/11) the segmented tabs on top (Style.Tabs) in place of the game's tabs under the window
    window.selectedTab = TAB_INDEX[activeTab]
    if window.tabRow then window.tabRow:Select(window.selectedTab) end
    ns.RefreshWindow()
end

---The footer of the Attempts tab: whose it is and how many mounts it lists.
function ns.AttemptsFooter(n)
    if not window then return end
    window.footer:SetText((UnitName("player") or "?") .. "  ·  " .. (n == 1 and L["1 mount with attempts"]
        or L["%d mounts with attempts"]:format(n)))
end

---The lockouts changed (the game answered RequestRaidInfo): what shows them is drawn again.
function ns.RefreshAttemptsViews()
    if window and window:IsShown() then ns.RefreshWindow() end
end

function ns.WindowTab() return activeTab end

---The footer of the Collection tab: whose it is, how many collected, and how many are shown
---when the filter hides some.
function ns.CollectionFooter(modelo)
    if not (window and modelo) then return end
    local texto = string.format(L["%d of %d collected (%d%%)"], modelo.have, modelo.total,
        modelo.total > 0 and math.floor(modelo.have / modelo.total * 100 + 0.5) or 0)
    if modelo.shown ~= modelo.total then
        texto = texto .. string.format(L["  ·  showing %d"], modelo.shown)
    end
    window.footer:SetText((UnitName("player") or "?") .. "  ·  " .. texto)
end

---Puts a mount of the list on the card (a click on its row, or on its slot of the Collection).
function ns.SelectEntry(entry)
    if not (window and entry) then return end
    selected = entry
    -- (04/11) out of the List (Collection, Attempts), the text goes to the docked window under the 3D
    if activeTab ~= "list" then ShowInPreview(entry, true) end
    if list and list.ForEachFrame then
        list:ForEachFrame(function(f)
            if type(f.selectedTexture) == "table" then f.selectedTexture:SetShown(Same(f.entry, selected)) end
            if type(f.card) == "table" then f.card:SetState(Same(f.entry, selected) and "selected" or "normal") end
        end)
    end
end

function ns.RefreshWindow()
    if window and window:IsShown() then
        Redraw()
        if selected then
            -- (!) THE CARD FOLLOWS THE LIST (28/09). A rebuilt list is made of NEW entries, and
            -- the card was filled again from the OLD one: with the character taken out of the
            -- records, the row named the next one and the card went on naming the one that was
            -- gone.
            selected = Fresh(selected)
            ns.RefreshViews()
        end
    end
end

---(04/11) The text where it is shown: the open row's drawer (List) or the docked window (the other tabs). The row is
---filled again and the rows drawn again (the drawer's height comes from the text).
function ns.RefreshViews()
    if activeTab == "list" then
        if expanded and selected and selected.mountID == expanded then
            FillDetail(rowView, selected)
            LayFoot()
        elseif expanded then
            expanded = nil
        end
        local p = detail and detail.preview
        if p and p:IsShown() and p.mode ~= "scene" then
            if selected then ShowInPreview(selected, false) else p:Hide() end
        end
        RedrawRows()
    elseif selected then
        ShowInPreview(selected, true)
    end
end

--------------------------------------------------------------------------------
-- The column headers: sort by clicking, filter from the menu -- no grid, no table look
--------------------------------------------------------------------------------
local headers = {}

local function Menu(owner, gerar)
    if MenuUtil and MenuUtil.CreateContextMenu then
        MenuUtil.CreateContextMenu(owner, gerar)
    end
end

local function Contagem(t)
    local n = 0
    for _ in pairs(t or {}) do n = n + 1 end
    return n
end

---The header's text: the column's name, "(n)" when filtered, and the sort arrow when it leads.
function ns.UpdateHeaders()
    local by = ns.db.sortBy or "pct"
    for chave, h in pairs(headers) do
        local nome = h.label
        local n = chave == "tag" and Contagem(ns.db.tagFilter) or chave == "expansion" and Contagem(ns.db.expFilter) or 0
        if n > 0 then nome = nome .. string.format(" (%d)", n) end
        h.text:SetText(nome)
        h.arrow:SetShown(by == chave)
        -- (21/10) A RIGHT-ALIGNED TITLE KEEPS ITS ARROW BY THE WORD, not at the column's left edge:
        -- the "%" arrow and its "?" sat on "Attempts" when that column came in beside it.
        if h.justify == "RIGHT" then
            local ok, sw = pcall(h.text.GetStringWidth, h.text)
            sw = ok and tonumber(sw) or 0
            h.arrow:ClearAllPoints()
            h.arrow:SetPoint("RIGHT", h, "RIGHT", -(math.min(sw, h.w) + 2), 0)
        end
    end
    if headers.pct then headers.pct.arrow:SetShown(true) end   -- the number always orders, at least second
end

local function TagMenu(owner)
    Menu(owner, function(_, root)
        root:CreateRadio(L["Group by type, then %"], function() return ns.db.sortBy == "tag" end,
            function() ns.db.sortBy = "tag"; ns.RefreshWindow() end)
        root:CreateDivider()
        root:CreateTitle(L["Show"])
        for _, k in ipairs(ns.TagsInUse()) do
            root:CreateCheckbox(ns.TAG_NAME[k],
                function() return ns.db.tagFilter and ns.db.tagFilter[k] end,
                function()
                    ns.db.tagFilter = ns.db.tagFilter or {}
                    ns.db.tagFilter[k] = not ns.db.tagFilter[k] or nil
                    ns.RefreshWindow()
                end)
        end
        root:CreateButton(L["Show all"], function() ns.db.tagFilter = nil; ns.RefreshWindow() end)
    end)
end

local function ExpMenu(owner)
    Menu(owner, function(_, root)
        root:CreateRadio(L["Group by expansion, then %"], function() return ns.db.sortBy == "expansion" end,
            function() ns.db.sortBy = "expansion"; ns.RefreshWindow() end)
        root:CreateDivider()
        root:CreateTitle(L["Show"])
        local faixas = ns.Expansion and ns.Expansion.RANGES or {}
        for i = #faixas, 1, -1 do
            local id = faixas[i].id
            root:CreateCheckbox(ns.ExpansionLabel(id, faixas[i].name),
                function() return ns.db.expFilter and ns.db.expFilter[id] end,
                function()
                    ns.db.expFilter = ns.db.expFilter or {}
                    ns.db.expFilter[id] = not ns.db.expFilter[id] or nil
                    ns.RefreshWindow()
                end)
        end
        root:CreateButton(L["Show all"], function() ns.db.expFilter = nil; ns.RefreshWindow() end)
    end)
end

local function Header(host, chave, label, x, w, onClick, justify)
    local h = CreateFrame("Button", nil, host)
    h:SetSize(w, HEADER_H - 4)
    h:SetPoint("TOPLEFT", host, "TOPLEFT", 3 + ROW_PAD + x, -SEARCH_H)
    h.label = label
    h.justify, h.w = justify, w
    h.text = Text(h, "GameFontNormalSmall", justify or "LEFT")
    h.text:SetAllPoints()
    -- The game's own sort arrow (guild roster, who list).
    h.arrow = h:CreateTexture(nil, "ARTWORK")
    h.arrow:SetTexture("Interface\\Buttons\\UI-SortArrow")
    h.arrow:SetSize(9, 8)
    if justify == "RIGHT" then
        h.arrow:SetPoint("RIGHT", h.text, "LEFT", -2, 0)
    else
        h.arrow:SetPoint("LEFT", h, "RIGHT", -8, 0)
    end
    h.arrow:Hide()
    h:SetHighlightTexture("Interface\\PaperDollInfoFrame\\UI-Character-Tab-Highlight", "ADD")
    h:SetScript("OnClick", function(self) onClick(self) end)
    headers[chave] = h
    return h
end

-- The "?" beside the % header: what the number is, in one place (the user asked for the
-- explanation to stay once the two readings became one).
local function PctHelp(host, pctHeader)
    local ajuda = CreateFrame("Button", nil, host)
    ajuda:SetSize(16, 16)
    -- beside the sort arrow, which sits by the "%" itself (UpdateHeaders)
    ajuda:SetPoint("RIGHT", pctHeader.arrow, "LEFT", -4, 0)
    ajuda.tex = ajuda:CreateTexture(nil, "ARTWORK")
    ajuda.tex:SetAllPoints()
    ajuda.tex:SetTexture("Interface\\Common\\help-i")
    ajuda:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip_SetTitle(GameTooltip, L["What the percentage means"])
        GameTooltip_AddNormalLine(GameTooltip, L["It is what the mount depends on, and the list is ordered by it."], true)
        GameTooltip_AddBlankLineToTooltip(GameTooltip)
        GameTooltip_AddColoredDoubleLine(GameTooltip, L["Drop"], L["the chance of each attempt"], HIGHLIGHT_FONT_COLOR, NORMAL_FONT_COLOR)
        GameTooltip_AddColoredDoubleLine(GameTooltip, L["Achievement"], L["how much of it is done"], HIGHLIGHT_FONT_COLOR, NORMAL_FONT_COLOR)
        GameTooltip_AddColoredDoubleLine(GameTooltip, L["Reputation"], L["how far to the standing asked for"], HIGHLIGHT_FONT_COLOR, NORMAL_FONT_COLOR)
        GameTooltip_AddColoredDoubleLine(GameTooltip, L["Renown"], L["how far to the renown level asked for"], HIGHLIGHT_FONT_COLOR, NORMAL_FONT_COLOR)
        GameTooltip_AddBlankLineToTooltip(GameTooltip)
        GameTooltip_AddNormalLine(GameTooltip, L["\"?\" means it cannot be measured yet: open the vendor, or there is no data."], true)
        GameTooltip:Show()
    end)
    ajuda:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return ajuda
end

--------------------------------------------------------------------------------
-- HOW TO FEED THE LIST (01/10)
--
-- The user: *"precisamos colocar na janela essa dica ou recomendação de acessar todos os chars,
-- o que fazer para melhorar e alimentar melhor esta lista"*. The list reads the game for the
-- character that is logged in, and a few things it only learns when the player DOES something:
-- enter with each character, open a vendor, open the Trading Post, loot a rare. None of that
-- was said anywhere. It is one button in the attic, at the right of the counters, with how
-- many characters were read so far; the tips are its tooltip, in the game's own tooltip
-- colours (title white, text gold, the hint green).
--------------------------------------------------------------------------------
local TIPS = {
    { "Enter the game with each of your characters",
      "The addon reads only the character that is logged in. Each one you enter with is written down, and from then on the list says which of them already has the reputation a mount asks for." },
    { "Open the vendors that sell mounts",
      "The vendor is who knows the real price and whether it sells to this character. A mount with \"?\" is waiting for that." },
    { "Open the Trading Post every month",
      "Its mounts only enter the list after the game shows what is on offer." },
    { "Loot the rares you kill",
      "The addon learns how often each rare can drop again, and stops calling you to one that has nothing for you today." },
    { "A character that no longer exists",
      "Deleted, renamed or moved to another realm: click this button and pick it in the list to take it out." },
}

---The lines of the tips, as `{ title, text }` in the player's language: for the tooltip and for
---the harness.
-- (01/12) A tip about something this game does not have is left out: the Forever has no Trading Post and no rare that
-- drops a mount.
local function TipFits(t)
    if t[1] == "Open the Trading Post every month" then
        return not ns.FOREVER
    end
    if t[1] == "Loot the rares you kill" then return type(ns.MobDrops) == "table" and next(ns.MobDrops) ~= nil end
    return true
end

function ns.FeedTips()
    local out = {}
    for _, t in ipairs(TIPS) do
        if TipFits(t) then out[#out + 1] = { L[t[1]], L[t[2]] } end
    end
    return out
end

local function TipsLabel()
    local n = ns.Roster and ns.Roster.Count and ns.Roster.Count() or 0
    return string.format(n == 1 and L["Tips  ·  %d character read"] or L["Tips  ·  %d characters read"], n)
end

-- (!) A BUTTON, AND THE CHARACTERS UNDER IT (01/10). It was a line of text with the names in
-- the tooltip. The user: *"faz esse dicas ser um botão e abrir a lista dos chars abaixo e poder
-- remover os que não existem mais"*. The button is the game's (`UIPanelButtonTemplate`), the
-- list is the game's menu, and taking a character out goes through the same dialog the card's
-- "no longer exists" button uses (`ns.AskForget`): nothing is removed without a yes. The
-- character that is logged in is listed and cannot be removed -- it would be written again.

---The characters as the menu lists them: `{ key, text, me, seen }`, last seen first.
function ns.TipsCharacters()
    local out = {}
    for _, c in ipairs(ns.Roster and ns.Roster.List and ns.Roster.List() or {}) do
        if type(c) == "table" and type(c.key) == "string" then
            local texto = c.key
            if c.me then
                texto = texto .. "  ·  " .. L["this character"]
            elseif c.seen and c.seen > 0 and date then
                texto = texto .. "  ·  " .. date(L["%m/%d/%Y"], c.seen)
            end
            out[#out + 1] = { key = c.key, text = texto, me = c.me and true or false, seen = c.seen }
        end
    end
    return out
end

local function TipsMenu(owner)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle(L["Click a character that no longer exists to take it out"])
        for _, c in ipairs(ns.TipsCharacters()) do
            local item = root:CreateButton(c.text, function() ns.AskForget(c.key) end)
            if type(item) == "table" then
                if c.me and item.SetEnabled then item:SetEnabled(false) end
                if not c.me and item.SetTooltip then
                    item:SetTooltip(function(tooltip)
                        local titulo, linhas = ns.ForgetTooltip(c.key, c.seen)
                        GameTooltip_SetTitle(tooltip, titulo)
                        for _, linha in ipairs(linhas) do GameTooltip_AddNormalLine(tooltip, linha, true) end
                    end)
                end
            end
        end
    end)
end

---(18/11) The controls' row: the search takes what the tabs, the filter and the tips leave (SEARCH_W at most).
local function LayControls()
    -- by rawget: the controls are made one after the other, and the tips' first Update runs before the rest exist
    if not (window and rawget(window, "tabRow") and rawget(window, "search") and rawget(window, "tips")) then return end
    local left = EDGE + (tonumber(window.tabRow:GetWidth()) or 0) + 14
    local right = WINDOW_W - EDGE - (tonumber(window.tips:GetWidth()) or 0) - 14
    local filtro = rawget(window, "listFilter")
    local filterW = tonumber(filtro and filtro:GetWidth()) or 100
    window.search:SetWidth(math.max(SEARCH_MIN, math.min(SEARCH_W, right - left - 8 - filterW)))
end

local function TipsButton(parent)
    local b = ns.Style.SkinButton(CreateFrame("Button", nil, parent, "UIPanelButtonTemplate"))
    b:SetHeight(22)
    function b:Update()
        self:SetText(TipsLabel())
        local w = self.GetTextWidth and tonumber(self:GetTextWidth()) or 0
        self:SetWidth((w > 0 and w or 170) + 30)
        LayControls()
    end
    b:SetScript("OnClick", function(self)
        GameTooltip:Hide()
        TipsMenu(self)
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
        GameTooltip_SetTitle(GameTooltip, L["How to feed the list"])
        GameTooltip_AddNormalLine(GameTooltip, L["The list reads the game for the character you are on. What follows is what only you can show it."], true)
        for _, t in ipairs(ns.FeedTips()) do
            GameTooltip_AddBlankLineToTooltip(GameTooltip)
            GameTooltip_AddHighlightLine(GameTooltip, t[1], true)
            GameTooltip_AddNormalLine(GameTooltip, t[2], true)
        end
        GameTooltip_AddBlankLineToTooltip(GameTooltip)
        GameTooltip_AddInstructionLine(GameTooltip, L["Click: the characters read, to take out one that no longer exists"], true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:Update()
    return b
end

--------------------------------------------------------------------------------
-- The window
--------------------------------------------------------------------------------

local function Build()
    window = CreateFrame("Frame", ADDON .. "Window", UIParent, "ButtonFrameTemplate")
    window:SetSize(WINDOW_W, WINDOW_H)
    window:SetFrameStrata("HIGH")
    -- IN FRONT WHEN OPENED OR CLICKED (27/09). Every Rocket window shares the HIGH strata, and
    -- inside a strata the order is the frame LEVEL: without this, the rows of a window opened
    -- earlier (deeper children, higher levels) drew over the background of the one opened on
    -- top -- the user's print had RocketMount's list showing through RocketSwap. `toplevel`
    -- raises on click; `Raise` on show.
    window:SetToplevel(true)
    window:HookScript("OnShow", function(self) self:Raise() end)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:SetClampedToScreen(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, _, x, y = self:GetPoint()
        ns.db.window = { point = point, x = x, y = y }
    end)

    local pos = ns.db.window
    if pos then
        window:SetPoint(pos.point or "CENTER", UIParent, pos.point or "CENTER", pos.x or 0, pos.y or 0)
    else
        window:SetPoint("CENTER")
    end

    -- (18/11) THE MODERN ROCKET IDENTITY: our panel, the body stone, the header (the seal, ns.TITLE, "where to start" on
    -- the tracker's band) and the close X (Style.Window). The template stays for its Inset, Esc and behaviour.
    window.head = ns.Style.Window(window, { subtitle = L["where to start"] })

    -- THE COUNTERS, in the header's right (they were in the attic between the title and the inset, right of the
    -- portrait, in the journal's InsetFrameTemplate3): our field box, the label in gold at the left, the value in
    -- white at the right, each box the size of what it says (LayCounters).
    -- COLLECTED, and the "Obtain N mounts" achievement (26/09): two more boxes in the same row. The achievement box
    -- explains, on hover, why its number is not the collected one.
    local function Caixa(rotulo)
        local c = CreateFrame("Frame", nil, window.head)
        c:SetSize(130, COUNTER_H)
        c.bg = ns.Style.Slice(c, "RocketField.png", 8, 0, "BACKGROUND", -7)
        c.value = Text(c, "GameFontHighlightSmall", "RIGHT")
        c.value:SetPoint("RIGHT", -COUNTER_PAD, 0)
        c.label = Text(c, "GameFontNormalSmall")
        c.label:SetPoint("LEFT", COUNTER_PAD, 0)
        if rotulo then c.label:SetText(rotulo) end
        return c
    end
    window.countBox = Caixa(L["Not collected"])
    window.count = window.countBox.value
    window.collected = Caixa(L["Collected"])
    window.achievement = Caixa()
    window.achievement:EnableMouse(true)
    window.achievement:SetScript("OnEnter", function(self)
        local a = self.data
        if not a then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip_SetTitle(GameTooltip, a.name)
        GameTooltip_AddHighlightLine(GameTooltip, string.format(L["%d of %d mounts"], a.qty or 0, a.req or 0))
        GameTooltip_AddNormalLine(GameTooltip, L["Only mounts this character can use count toward it."], true)
        GameTooltip:Show()
    end)
    window.achievement:SetScript("OnLeave", function() GameTooltip:Hide() end)
    LayCounters()

    -- THE TABS (18/11: the segmented row of Style on top, in place of the game's tabs under the window). "List" is
    -- what the window always was; "Collection" (02/10) every mount of the game by expansion and kind (Collection.lua);
    -- "Attempts" (22/10, AttemptsTab.lua); the settings (03/11, out of the game's Options > AddOns, OptionsTab.lua),
    -- with the game's word.
    local abas = { { "list", L["List"] } }
    if ns.Collection then abas[#abas + 1] = { "collection", L["Collection"] } end
    if ns.AttemptsTab then abas[#abas + 1] = { "attempts", L["Attempts"] } end
    if ns.OptionsTab then abas[#abas + 1] = { "settings", SETTINGS } end
    local rotulos = {}
    for i, tab in ipairs(abas) do rotulos[i] = tab[2] end
    window.tabRow = ns.Style.Tabs(window, EDGE, CONTROLS_Y, rotulos, function(i) ns.SetWindowTab(abas[i][1]) end)
    window.tabs = window.tabRow.tabs
    window.numTabs = #window.tabs
    window.selectedTab = 1
    window.tabRow:Select(1)

    -- The tips, at the right end of the controls' row (see "HOW TO FEED THE LIST").
    window.tips = TipsButton(window)
    window.tips:SetPoint("TOPRIGHT", window, "TOPRIGHT", -EDGE, CONTROLS_Y - 1)

    -- The inset covers the list column only; the card sits on the window background.
    local host = window
    if type(window.Inset) == "table" then
        window.Inset:ClearAllPoints()
        window.Inset:SetPoint("TOPLEFT", window, "TOPLEFT", INSET_X, LIST_TOP)
        window.Inset:SetPoint("BOTTOMRIGHT", window, "BOTTOMLEFT", INSET_X + LIST_W, FOOTER)
        host = window.Inset
    end

    -- Search and filter inside the top of the inset, where the journal has them; since 18/11 on the tabs' row, after
    -- them, in our field (the game's magnifier and clear button kept: Style.SkinField).
    local busca = CreateFrame("EditBox", nil, host, "SearchBoxTemplate")
    busca:SetSize(SEARCH_W, COUNTER_H)
    busca:SetPoint("LEFT", window.tabRow, "RIGHT", 14, 0)
    busca:SetAutoFocus(false)
    ns.Style.SkinField(busca)
    -- `if busca.Instructions then` IS NOT ENOUGH: in the harness any unknown field answers a
    -- function, which is truthy. Guarding by TYPE works on both sides.
    if type(busca.Instructions) == "table" and busca.Instructions.SetText then
        busca.Instructions:SetText(L["name, boss, zone, vendor"])
    end
    -- FILTERS ON EVERY KEY, not only on Enter: a list answering while you type is what lets
    -- you search by trial.
    -- (!) THE GAME'S OWN PART FIRST (05/10). The user: *"o placeholder de busca no mount nao sai
    -- quando digita, entao fica os textos sobrepostos"*. `SetScript` REPLACES the template's
    -- `OnTextChanged`, and the template's is what hides the instructions and shows the clear
    -- button (`SearchBoxTemplate_OnTextChanged`, InputBoxTemplates.lua). The game's own boxes
    -- that listen to the text call it first (`ToyBox_OnSearchTextChanged`): the same here.
    -- And the list follows the TEXT, not who typed it: the clear button empties the box by
    -- code, and the list has to come back whole.
    busca:SetScript("OnTextChanged", function(self)
        if SearchBoxTemplate_OnTextChanged then SearchBoxTemplate_OnTextChanged(self) end
        local texto = self:GetText() or ""
        if texto == (ns.search or "") then return end
        ns.search = texto
        ns.RefreshWindow()
    end)
    busca:SetScript("OnEscapePressed", function(self)
        self:SetText("")
        self:ClearFocus()
        ns.search = ""
        ns.RefreshWindow()
    end)
    window.search = busca

    -- (!) THE FILTER BUTTON, BESIDE THE SEARCH BOX (06/10). The user: *"ao lado do campo de busca,
    -- coloca um icone para os filtros, nao tem nessa tela"*. The filters existed, hidden in the
    -- column headers (a click on "Type" or "Expansion"); the Collection tab has the game's
    -- "Filter" button and this tab had none. The same button (`WowStyle1FilterDropdownTemplate`,
    -- the one of the game's journals), with everything that filters this list in one menu.
    do
        local filtro = CreateFrame("DropdownButton", nil, host, "WowStyle1FilterDropdownTemplate")
        filtro:SetPoint("LEFT", busca, "RIGHT", 8, 0)
        ns.Style.SkinDropdown(filtro)
        -- the value in white, like every dropdown of ours: the filter template puts its own font back on enable
        -- (WowStyle1FilterDropdownMixin:OnEnable -> baseFontObject, captured gold at its OnLoad)
        if rawget(filtro, "baseFontObject") ~= nil and rawget(_G, "GameFontHighlight") then
            filtro.baseFontObject = GameFontHighlight
        end
        if filtro.SetupMenu then
            filtro:SetupMenu(function(_, root)
                root:CreateTitle(L["Type"])
                for _, k in ipairs(ns.TagsInUse()) do
                    root:CreateCheckbox(ns.TAG_NAME[k],
                        function() return ns.db.tagFilter and ns.db.tagFilter[k] end,
                        function()
                            ns.db.tagFilter = ns.db.tagFilter or {}
                            ns.db.tagFilter[k] = not ns.db.tagFilter[k] or nil
                            ns.RefreshWindow()
                        end)
                end
                local exp
                if ns.Expansion.ANY then
                    root:CreateDivider()
                    exp = root:CreateButton(L["Expansion"])
                end
                local faixas = exp and ns.Expansion.RANGES or {}
                for i = #faixas, 1, -1 do
                    local id = faixas[i].id
                    exp:CreateCheckbox(ns.ExpansionLabel(id, faixas[i].name),
                        function() return ns.db.expFilter and ns.db.expFilter[id] end,
                        function()
                            ns.db.expFilter = ns.db.expFilter or {}
                            ns.db.expFilter[id] = not ns.db.expFilter[id] or nil
                            ns.RefreshWindow()
                        end)
                end
                root:CreateDivider()
                -- The two switches of the options panel that decide WHICH mounts are listed.
                root:CreateCheckbox(L["Only what I can get"],
                    function() return ns.db.hideUnavailable end,
                    function() ns.db.hideUnavailable = not ns.db.hideUnavailable; ns.Invalidate(); ns.RefreshWindow() end)
                root:CreateCheckbox(L["Removed mounts"],
                    function() return ns.db.showUnobtainable end,
                    function() ns.db.showUnobtainable = not ns.db.showUnobtainable; ns.Invalidate(); ns.RefreshWindow() end)
                root:CreateDivider()
                root:CreateButton(L["Show all"], function()
                    ns.db.tagFilter, ns.db.expFilter = nil, nil
                    ns.RefreshWindow()
                end)
            end)
        end
        window.listFilter = filtro
    end

    -- The column headers, aligned with the row's columns.
    Header(host, "name", L["Mount"], NAME_X, NAME_W,
        function() ns.db.sortBy = "name"; ns.RefreshWindow() end)
    Header(host, "tag", L["Type"], TAG_X, TAG_W, TagMenu)
    if ns.Expansion.ANY then Header(host, "expansion", L["Expansion"], EXP_X, EXP_W, ExpMenu) end
    Header(host, "attempts", L["Attempts"], ATT_X, ATT_W,
        function() ns.db.sortBy = "attempts"; ns.RefreshWindow() end, "RIGHT")
    local pctHeader = Header(host, "pct", "%", PCT_X, PCT_W,
        function() ns.db.sortBy = "pct"; ns.RefreshWindow() end, "RIGHT")
    window.pctHelp = PctHelp(host, pctHeader)
    window.headers = headers

    list = CreateFrame("Frame", nil, host, "WowScrollBoxList")
    local bar = CreateFrame("EventFrame", nil, host, "MinimalScrollBar")
    bar:SetPoint("TOPRIGHT", host, "TOPRIGHT", -3, -SEARCH_ROW)
    bar:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -3, 3)

    local view = CreateScrollBoxListLinearView()
    view:SetPadding(0, 0, ROW_PAD, 0, ROW_GAP)
    view:SetElementExtentCalculator(ns.RowExtent)
    view:SetElementFactory(function(factory) factory("Button", FillRow) end)
    ScrollUtil.InitScrollBoxListWithScrollBar(list, bar, view)
    ScrollUtil.AddManagedScrollBarVisibilityBehavior(list, bar,
        { CreateAnchor("TOPLEFT", host, "TOPLEFT", 3, -SEARCH_ROW),
          CreateAnchor("BOTTOMRIGHT", host, "BOTTOMRIGHT", -3 - SCROLLBAR_W, 3) },
        { CreateAnchor("TOPLEFT", host, "TOPLEFT", 3, -SEARCH_ROW),
          CreateAnchor("BOTTOMRIGHT", host, "BOTTOMRIGHT", -3, 3) })
    window.list = list
    window.listBar = bar
    BuildLoading(host)

    -- The pages of the other tabs (the tabs themselves are on top, built with the header). The search box, the
    -- counters and the docked window serve them all.
    -- (22/10) "Attempts" (AttemptsTab.lua): every mount tried for, the luck of it, the time it took, today and this
    -- week, and whether the source is open now. Its summary line was on the search row, where the list's filter
    -- button is; since 18/11 the tabs and the tips share that row, and the summary has a line of its own under it.
    if ns.AttemptsTab then
        ns.AttemptsTab.Build(host, SEARCH_H + ATT_SUMMARY_H, 15, SEARCH_H + ATT_SUMMARY_H / 2 - 2)
    end
    if ns.Collection then
        ns.Collection.Build(host, SEARCH_H + 2, LIST_W - 6 - SCROLLBAR_W)
        -- its "Filter" button where the list's is, after the search (it was at the row's right, now the tips')
        local cp = ns.Collection.__page and ns.Collection.__page()
        if cp and cp.filter then
            cp.filter:ClearAllPoints()
            cp.filter:SetPoint("LEFT", busca, "RIGHT", 8, 0)
        end
    end
    -- (03/11) the settings, out of the game's Options > AddOns panel (OptionsTab.lua), under the controls' row
    if ns.OptionsTab then ns.OptionsTab.Build(host, LIST_W, SEARCH_H + 6) end
    LayControls()

    -- (04/11) the scene (one, in the docked window), the drawer of the open row and the docked window
    detail = { model = BuildModel(window) }
    drawer = CreateFrame("Frame", nil, list)
    local function Peca(arquivo, sub)
        local t = drawer:CreateTexture(nil, "BACKGROUND", nil, sub)
        t:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Textures\\" .. arquivo)
        return t
    end
    local u1 = DRAWER_ART_W / DRAWER_FILE_W
    -- (04/11) THE BACKGROUND: a stone texture the user generated for it (Gemini, from our prompt: a material, flat,
    -- even light, seamless), made seamless by tools/arte_textura_gaveta.py (DrawerStone.png, 1024 x 1024). It came after
    -- the game's marble (the user: "aquele fundo cinza com textura que tinha antes"). One texture pixel per point, CUT
    -- to the drawer's size (LayDrawer): the file is wider than the drawer and taller than any, so nothing is stretched
    -- and no tiling is needed. Cut to the frame's inside by our mask (DrawerMask.png: straight sides, chamfered
    -- bottom), which hangs from the drawer's bottom at its own size (2 px per point).
    -- (04/11) between the two side bands, from the top down to the button card: a plain rectangle, so the mask of the
    -- chamfered bottom (DrawerMask.png) is no longer needed
    drawer.bg = drawer:CreateTexture(nil, "BACKGROUND", nil, -8)
    drawer.bg:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Textures\\DrawerStone.png")
    drawer.bg:SetPoint("TOPLEFT", drawer, "TOPLEFT", DRAWER_SIDE - 1, 0)
    drawer.bg:SetPoint("TOPRIGHT", drawer, "TOPRIGHT", -(DRAWER_SIDE - 1), 0)
    drawer.body = Peca("Drawer.png", -6)
    drawer.body:SetPoint("TOPLEFT")
    drawer.body:SetPoint("TOPRIGHT")
    -- the button card: a frame (the buttons are children of the view; this only places them) with the card's art
    drawer.foot = CreateFrame("Frame", nil, drawer)
    drawer.foot:SetPoint("BOTTOMLEFT", drawer, "BOTTOMLEFT", -DRAWER_X, 0)
    drawer.foot:SetSize(ROW_W + ROW_PAD, FOOT_H)
    drawer.foot.art = drawer.foot:CreateTexture(nil, "BACKGROUND", nil, -5)
    drawer.foot.art:SetAllPoints(drawer.foot)
    drawer.foot.art:SetTexture(ns.Journey.CARD_FILE)
    local A = ns.Journey.CARD_ART
    drawer.foot.art:SetTexCoord(0, A[1] / A[3], 0, A[2] / A[4])
    drawer:Hide()
    rowView = BuildDetailView(drawer, DRAWER_TEXT_W, false)
    rowView:SetPoint("TOPLEFT", drawer, "TOPLEFT", DRAWER_TEXT_X, -DRAWER_TEXT_TOP)
    rowView.buttonsAt = drawer:CreateTexture(nil, "ARTWORK")
    rowView.buttonsAt:SetPoint("TOPLEFT", drawer, "TOPLEFT", DRAWER_BTN_X, -DRAWER_TEXT_TOP + 1)
    rowView.buttonsAt:SetSize(1, 1)
    rowView.buttonsAt:SetAlpha(0)
    rowView.footButtons = true      -- the buttons go on the button card (LayFoot), not in a column beside the text
    detail.drawer, detail.row = drawer, rowView
    detail.preview = BuildPreview()
    detail.side = detail.preview.view
    window.detail = detail
    window.preview = detail.preview

    -- The footer band the template reserves.
    -- "Support the project" (27/09): a line of its own at the very bottom (Donate.lua).
    window.donate = ns.DonateFooter(window)

    -- (!) "STILL BEING IMPROVED, SUGGESTIONS WELCOME" (02/10). The user: *"seria bom avisar na
    -- janela do addon, não sei onde fica melhor para a experiência do usuário, que esta lista de
    -- montarias assim como a descrição delas ainda estão em evolução e melhoria e que aceitamos
    -- sugestões"*. Where: the footer line -- always in sight and never in the way. It was at
    -- the right of that line; the user: *"deixa essa frase acima de onde tem apoiar projeto e
    -- relatar um problema"*. So it is CENTRED, right over that pair, which is where a
    -- suggestion goes. It is quiet (the game's grey small font), lights up under the pointer,
    -- and a click opens that same menu: saying "we take suggestions" with no way to send one
    -- would be half a sentence.
    -- (18/11) THE MODERN IDENTITY'S FOOT (the approved mockup): a bronze line closes the list; under it, on one line,
    -- the character and the count at the left and this note at the right; "Report a problem" centred under them.
    window.footRule = window:CreateTexture(nil, "ARTWORK")
    ns.Style.Divider(window.footRule)
    window.footRule:SetHeight(1)
    window.footRule:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 10, FOOTER - 2)
    window.footRule:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -10, FOOTER - 2)
    local nota = ns.EvolvingNote(window, L["A mount in the wrong place of the list, a place that is missing, a description that is wrong or could say more: tell us. Every report is read, and the next version has it."], -EDGE, 6 + DONATE_ROW)
    window.evolving = nota

    window.footer = Text(window, "GameFontHighlightSmall")
    window.footer:SetPoint("BOTTOMLEFT", EDGE, 8 + DONATE_ROW)
    -- up to the note, and not under it
    window.footer:SetPoint("RIGHT", nota, "LEFT", -12, 0)
    window.footer:SetWordWrap(false)

    tinsert(UISpecialFrames, window:GetName())   -- Esc closes
    window:Hide()
    ns.window = window
end

---Opens the window on its Settings tab (minimap right-click, `/rmt config`, the game's Options > AddOns).
function ns.OpenSettings()
    if not (window and window:IsShown()) then ns.ToggleWindow() end
    if window then
        ns.SetWindowTab("settings")
        window:Raise()
    end
end

---(04/12/2026) The row's diamond in the game's art of its state: tracked or not (Guide.lua).
function ns.PinState(pin, e)
    local on = ns.Guide and e and e.mountID and ns.Guide.IsTracked(e.mountID)
    pin:SetNormalAtlas(on and "Waypoint-MapPin-Tracked" or "Waypoint-MapPin-Untracked")
end

---(04/12/2026) The card's Track button and the rows' diamonds follow what the tracker has (a mount untracked from
---the tracker's own menu shows so on the list at once).
function ns.RefreshDetail()
    if window and window:IsShown() then Redraw() end
end

---(04/12/2026) The tracker's "show it in the list": the window open on the List, with the mount on the card.
function ns.ShowMount(entry)
    if not entry then return end
    if not (window and window:IsShown()) then ns.ToggleWindow() end
    if not window then return end
    if ns.SetWindowTab and activeTab ~= "list" then ns.SetWindowTab("list") end
    ns.SelectEntry(entry)
    window:Raise()
end

function ns.ToggleWindow()
    if not window then Build() end
    if window:IsShown() then
        window:Hide()
        return
    end
    window:Show()
    Redraw()
    ns.RefreshViews()
end
