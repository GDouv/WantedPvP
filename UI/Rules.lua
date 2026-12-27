-- Wanted PvP - the rules, and the players you hid.
-- Rules: what a public kill order may be, how bounties are paid, and what happens to those who don't pay, so a refused
-- post has its why. Drawn in the patch notes' window (Letters.lua, GK.ShowNotes), as Grudgekeeper 1.16.0 draws its
-- public board's rules. Opened from Kill orders' Rules link (Window.lua) and from Settings, Public channel. Every number
-- is read from the rules themselves (Guild.lua, GK.RULES), so the sheet can't say what they no longer are.
-- Hidden players: everyone whose messages or kill orders you don't see - ignored, their orders hidden, or hidden by the
-- level check (Public.lua) - each with a button to show them again. A small window in the game's frame, as the bounty
-- windows are (Bounty.lua).
local ADDON, GK = ...
local LIB = GK.Lib or LibStub("LibForever-1.0")

local TEXT_FONT = GK.TEXT_FONT or "Fonts\\FRIZQT__.TTF"

local function Gold(copper) return ("%d gold"):format(math.floor((copper or 0) / 10000)) end
local function Days(s)
    local n = math.floor((s or 0) / GK.DAY + 0.5)
    return n == 1 and "a day" or ("%d days"):format(n)
end
local function Minutes(s) return ("%d minutes"):format(math.floor((s or 0) / 60)) end

--- The rules as the notes' window draws a version's parts: { { head, { { lead, text }, ... } }, ... }.
function GK.RulesParts()
    local R = GK.RULES or {}
    return {
        { "Posting", {
            { "Who can be a target", "Any enemy player." },
            { "Not too low", ("No kill order on a player more than %d levels below you. On a player above you, always.")
                :format(R.levels or 10) },
            { "One order per target", "If someone already has an order on them, your gold goes into its pot instead." },
            { "How many", ("Up to %d open at a time, and %d new ones a day."):format(R.open or 5, R.perDay or 3) },
            { "Bounty", ("Up to %s. An order runs %s."):format(Gold(R.reward), Days((R.days or 7) * GK.DAY)) },
            { "After a kill", ("Nobody can post a new order on that player for %s."):format(Days(R.rest)) },
            { "Automatic orders", ("When someone camps you or goes on a rampage, your death can post one. It runs %s, "
                .. "%d a day at most, under the same rules."):format(Days((R.autoDays or 1) * GK.DAY), R.autoPerDay or 3) },
        } },
        { "Bounties for several kills", {
            { "How many kills", ("Up to as many as the target made on one single player, and %d at most.")
                :format(GK.MAX_KILLS or 10) },
            { "Who is paid", "Each kill pays its part to whoever lands it, shared with the group members with them who run Wanted PvP." },
            { "No corpse camping", ("A hunter's kills count once every %s."):format(Minutes(GK.HIT_GAP)) },
            { "Running out", "An order that runs out with some of its kills got pays for those kills." },
        } },
        { "Paying", {
            { "On trust", "The poster and everyone who added gold pay the hunters by mail or trade. Wanted PvP never "
                .. "sends gold for you: mail or trade them, and it is marked paid by itself." },
            { "Your record", "An order's card shows how its poster has paid bounties lately, and Details shows "
                .. "everyone who put gold on it." },
            { "Unpaid bounties", ("If you owe a bounty for %s and haven't paid or answered it, you can't post kill "
                .. "orders or add gold until you do. Paying means sending the gold by mail or trade from the character "
                .. "that owes it, or the hunter saying it came. Marking it as paid isn't enough.")
                :format(Days(R.owedLock or 3 * GK.DAY)) },
            { "I won't pay", "Don't believe a kill? Say so on the order's card. It answers the debt, and it counts on "
                .. "your record and on the hunter's." },
            { "Refusing too much", ("Refuse to pay more than half of your bounties in the last %s (at least %d), and you "
                .. "can't post kill orders or add gold for a while."):format(Days(GK.REFUSE_FOR), GK.REFUSE_MIN or 3) },
            { "I wasn't paid", "As a hunter, say on the card whether the gold came. A part the hunter says never came "
                .. "counts as not paid, whatever the payer said." },
        } },
        { "Hiding", {
            { "Hide their kill orders", ("Right-click a player, or /%s hide <name>. Only for you."):format(GK.SLASH) },
            { "Ignore a player", ("/%s ignore <name> drops them and everything they shared."):format(GK.SLASH) },
            { "Levels that can't be true", "A player whose level goes down, rises faster than anyone levels, or isn't "
                .. "what you see on them is hidden by itself. So is a score their kills could never make." },
            { "Show them again", "Settings, Public channel, Hidden players." },
        } },
    }
end

--- Open the rules in the notes' window (Letters.lua, GK.ShowNotes).
function GK.OpenRules()
    if not GK.ShowNotes then return end
    return GK.ShowNotes("Wanted PvP rules", "How kill orders and bounties work. Every player's addon checks them.",
        { "", GK.RulesParts() })
end

-- ---------------------------------------------------------------------------
-- Hidden players
-- ---------------------------------------------------------------------------
local W, ROW_H, TOP, ROWS = 420, 26, 70, 12
local hidden                    -- the window, made the first time it is asked for
local page = 0                  -- which twelve it shows

local WHY_LEVEL = { down = "said a lower level than before", fast = "levelled faster than anyone can",
    seen = "said another level than you see" }

--- Everyone hidden, by name: { { key, why, show = fn } }, a player hidden two ways once for each.
function GK.HiddenList()
    local list = {}
    for key in pairs(GK.db and GK.db.publicIgnore or {}) do
        list[#list + 1] = { key = key, why = "ignored: nothing of theirs is heard",
            show = function() GK.Ignore(key, false) end }
    end
    for key in pairs(GK.db and type(GK.db.hiddenTargets) == "table" and GK.db.hiddenTargets or {}) do
        list[#list + 1] = { key = key, why = "kill orders on them hidden",
            show = function() GK.HideTarget(key, false) end }
    end
    for _, e in ipairs(GK.LevelFlags and GK.LevelFlags() or {}) do
        local key = e.key
        list[#list + 1] = { key = key, why = ("level check: %s (%s)"):format(WHY_LEVEL[e.why] or "a level that "
            .. "can't be true", e.l or "?"), show = function() GK.UnflagLevel(key) end }
    end
    table.sort(list, function(a, b)
        if a.key ~= b.key then return a.key < b.key end
        return a.why < b.why
    end)
    return list
end

local function Text(parent, size, colour)
    local fs = parent:CreateFontString(nil, "ARTWORK")
    GK.Ink(fs, colour or GK.INK, TEXT_FONT, size)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
end

local Fill

local function Build()
    local f = GK.MakeFrameSheet("WantedPvPHidden", W, TOP + ROWS * ROW_H + 70, "Hidden players")
    f:SetFrameStrata("DIALOG")
    if f.SetClampedToScreen then f:SetClampedToScreen(true) end
    f.sub = Text(f, 11, GK.FADED)
    f.sub:SetPoint("TOPLEFT", 24, -36)
    f.sub:SetWidth(W - 48)
    f.sub:SetWordWrap(true)
    f.rows = {}
    for i = 1, ROWS do
        local r = CreateFrame("Frame", nil, f)
        r:SetSize(W - 40, ROW_H)
        r:SetPoint("TOPLEFT", 20, -(TOP + (i - 1) * ROW_H))
        r.name = Text(r, 12, GK.INK)
        r.name:SetPoint("TOPLEFT", 4, -1)
        r.name:SetWidth(W - 40 - 110)
        r.why = Text(r, 10, GK.FADED)
        r.why:SetPoint("TOPLEFT", 4, -14)
        r.why:SetWidth(W - 40 - 110)
        r.show = GK.MakeButton(r, 96, 20)
        r.show:SetPoint("RIGHT", -2, 0)
        r.show:SetText("Show again")
        f.rows[i] = r
    end
    f.empty = Text(f, 12, GK.FADED)
    f.empty:SetPoint("TOPLEFT", 24, -(TOP + 4))
    f.empty:SetWidth(W - 48)
    f.empty:SetWordWrap(true)
    f.prev = GK.MakeButton(f, 60, 20)
    f.prev:SetText("<")
    f.prev:SetPoint("BOTTOMLEFT", 20, 40)
    f.prev:SetScript("OnClick", function()
        page = math.max(0, page - 1)
        Fill()
    end)
    f.next = GK.MakeButton(f, 60, 20)
    f.next:SetText(">")
    f.next:SetPoint("LEFT", f.prev, "RIGHT", 6, 0)
    f.next:SetScript("OnClick", function()
        page = page + 1
        Fill()
    end)
    f.count = Text(f, 11, GK.FADED)
    f.count:SetPoint("LEFT", f.next, "RIGHT", 10, 0)
    f.note = Text(f, 10, GK.FADED)
    f.note:SetPoint("BOTTOMLEFT", 24, 18)
    f.note:SetWidth(W - 48)
    f.note:SetText(("Hide a player's kill orders: right-click them, or /%s hide <name>. /%s ignore <name> drops "
        .. "everything they share."):format(GK.SLASH, GK.SLASH))
    f.note:SetWordWrap(true)
    return f
end

Fill = function()
    local f = hidden
    if not (f and f:IsShown()) then return end
    local list = GK.HiddenList()
    local pages = math.max(1, math.ceil(#list / ROWS))
    page = math.min(page, pages - 1)
    f.sub:SetText("Players you don't see: you chose it, or the level check did. Only on your computer.")
    for i, r in ipairs(f.rows) do
        local e = list[page * ROWS + i]
        r:SetShown(e ~= nil)
        if e then
            r.name:SetText(GK.Show(e.key))
            r.why:SetText(e.why)
            r.show:SetScript("OnClick", function()
                e.show()
                if GK.Changed then GK.Changed() end
                Fill()
            end)
        end
    end
    f.empty:SetShown(#list == 0)
    f.empty:SetText("Nobody hidden.")
    f.prev:SetShown(pages > 1)
    f.next:SetShown(pages > 1)
    f.count:SetShown(pages > 1)
    if pages > 1 then
        f.prev:SetEnabled(page > 0)
        f.next:SetEnabled(page < pages - 1)
        f.count:SetText(("%d-%d of %d"):format(page * ROWS + 1, math.min(#list, (page + 1) * ROWS), #list))
    end
end

--- The window of every hidden player, each to show again (Settings, Public channel).
function GK.OpenHiddenPlayers()
    if not hidden then hidden = Build() end
    page = 0
    hidden:ClearAllPoints()
    hidden:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    hidden:Show()
    hidden:Raise()
    Fill()
end

LIB.Listen("WANTEDPVP_CHANGED", function() Fill() end)
