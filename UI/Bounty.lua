-- Wanted PvP - who put gold on a bounty, and how each of them pays.
-- Between strangers a bounty is a promise kept on trust, so the card of a kill order with gold on it has "Details" on
-- its heading (Profile.lua). It opens two small windows in the game's frame, beside the ledger:
--   Bounty details   everyone who put gold in (the poster and each backer): how much, whether they paid their part
--                    on this order, and how they pay bounties in general ("pays 4 of 5"). A click on one opens
--   Bounties of X    every bounty of that player's we kept: on whom, how much, when, and paid or not.
-- Both close when the ledger or the profile window they were opened from closes, and with Escape.
local ADDON, GK = ...
local LIB = GK.Lib or LibStub("LibForever-1.0")

local TEXT_FONT = GK.TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local W, ROW_H, TOP = 460, 22, 92
local DETAIL_ROWS, HISTORY_ROWS = 10, 14
local GREEN = { 0.18, 0.5, 0.12 }

local details, history          -- the two windows, made the first time they are asked for
local shownOrder, shownWho      -- what they show, to fill again when the data changes

local function Who(key)
    if LIB.IsMyStoredName(key) then return "You" end
    return GK.Show(key)
end

--- "pays 4 of 5", or what stands for no record yet.
local function PaysText(who)
    local paid, owed = GK.PayRecord(who)
    if owed == 0 then return "no record yet", GK.FADED end
    local colour = paid == owed and GREEN or (paid * 2 >= owed and GK.FADED or GK.BLOOD)
    return ("pays %d of %d"):format(paid, owed), colour
end

local STATUS = { paid = { "paid", GREEN }, unpaid = { "not paid", nil }, due = { "to pay", nil },
    theirs = { "got it themselves", nil } }

--- Where a payer stands on this order: paid, partly, not yet, nothing to pay, or the order is still open.
local function OnThisOrder(o, who)
    if not (o.doneBy and (o.state == "d" or o.state == "p")) then return "order open", GK.FADED end
    local due, paid = 0, 0
    for _, h in ipairs(GK.Hunters(o)) do
        if h ~= who then
            due = due + 1
            if GK.IsPaid(o, who, h) then paid = paid + 1 end
        end
    end
    if due == 0 then return "got it themselves", GK.FADED end
    if paid >= due then return "paid", GREEN end
    if paid > 0 then return ("paid %d of %d"):format(paid, due), GK.FADED end
    return "not paid yet", GK.BLOOD
end

local function Text(parent, size, colour)
    local fs = parent:CreateFontString(nil, "ARTWORK")
    GK.Ink(fs, colour or GK.INK, TEXT_FONT, size)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
end

--- A window in the game's frame (GK.MakeFrameSheet), with a line under the title and room for rows.
local function MakeWindow(name, title, rows, clickable)
    local f = GK.MakeFrameSheet(name, W, TOP + rows * ROW_H + 40, title)
    f:SetFrameStrata("DIALOG")
    if f.SetClampedToScreen then f:SetClampedToScreen(true) end
    f.head = Text(f, 14, GK.INK)
    f.head:SetPoint("TOPLEFT", 26, -34)
    f.head:SetWidth(W - 52)
    f.sub = Text(f, 11, GK.FADED)
    f.sub:SetPoint("TOPLEFT", 26, -54)
    f.sub:SetWidth(W - 52)
    -- the columns' headings, over the rows' own three places
    f.cols = {}
    for i, x in ipairs({ 26, 160, 256 }) do
        f.cols[i] = Text(f, 10, GK.FADED)
        f.cols[i]:SetPoint("TOPLEFT", x, -(TOP - 16))
    end
    function f:Columns(a, b, c)
        self.cols[1]:SetText(a)
        self.cols[2]:SetText(b)
        self.cols[3]:SetText(c)
    end
    f.rows = {}
    for i = 1, rows do
        local r = CreateFrame(clickable and "Button" or "Frame", nil, f)
        r:SetSize(W - 40, ROW_H)
        r:SetPoint("TOPLEFT", 20, -(TOP + (i - 1) * ROW_H))
        if clickable then
            r.hl = r:CreateTexture(nil, "HIGHLIGHT")
            r.hl:SetAllPoints()
            r.hl:SetColorTexture(1, 1, 1, 0.08)
        end
        r.a = Text(r, 12, GK.INK)
        r.a:SetPoint("LEFT", 6, 0)
        r.a:SetWidth(130)
        r.b = Text(r, 12, GK.INK)
        r.b:SetPoint("LEFT", 140, 0)
        r.b:SetWidth(90)
        r.c = Text(r, 11, GK.FADED)
        r.c:SetPoint("LEFT", 236, 0)
        r.c:SetWidth(W - 40 - 236 - 6)
        f.rows[i] = r
    end
    f.more = Text(f, 11, GK.FADED)
    f.more:SetPoint("TOPLEFT", 26, -(TOP + rows * ROW_H + 6))
    f.more:SetWidth(W - 52)
    return f
end

--- Beside the window it was opened from: the ledger or the profile, else the screen's middle.
local function Place(f, beside)
    f:ClearAllPoints()
    if beside and beside:IsShown() then
        f:SetPoint("TOPLEFT", beside, "TOPRIGHT", 6, 0)
    else
        f:SetPoint("CENTER")
    end
end

-- ---------------------------------------------------------------------------
-- Bounties of one player
-- ---------------------------------------------------------------------------
local function FillHistory()
    local f, who = history, shownWho
    if not (f and who) then return end
    local paid, owed, list = GK.PayRecord(who)
    f.head:SetText(("Bounties of %s"):format(Who(who)))
    f.sub:SetText(owed > 0 and ("Paid %d of the %d bounties they owed, lately."):format(paid, owed)
        or "No bounty owed yet, as far as the Sheriff kept.")
    f:Columns("ON WHOM", "GOLD", "PAID?")
    for i, r in ipairs(f.rows) do
        local e = list[i]
        r:SetShown(e ~= nil)
        if e then
            r.a:SetText(GK.Show(e.o.n))
            r.b:SetText(GK.Coins(e.amount))
            local st = STATUS[e.status] or { e.status }
            local when = e.o.doneAt and GK.Ago(e.o.doneAt) or ""
            r.c:SetText(("%s, %s"):format(st[1], when))
            local colour = st[2] or (e.status == "unpaid" and GK.BLOOD or GK.FADED)
            r.c:SetTextColor(colour[1], colour[2], colour[3])
        end
    end
    f.more:SetText(#list > #f.rows and ("and %d older"):format(#list - #f.rows)
        or (#list == 0 and "Nothing kept: closed kill orders stay two to four weeks." or ""))
end

--- The window of every bounty a player put gold on, paid or not.
function GK.ShowPayHistory(who, beside)
    if type(who) ~= "string" then return end
    if not history then history = MakeWindow("WantedPvPPayHistory", "Bounties", HISTORY_ROWS, false) end
    shownWho = who
    Place(history, beside or details)
    FillHistory()
    history:Show()
end

-- ---------------------------------------------------------------------------
-- Who put gold on one order
-- ---------------------------------------------------------------------------
local function Givers(o)
    local list = {}
    if (o.reward or 0) > 0 then list[1] = { who = o.by, copper = o.reward, poster = true } end
    for who, copper in pairs(o.pot or {}) do
        if (copper or 0) > 0 then list[#list + 1] = { who = who, copper = copper } end
    end
    table.sort(list, function(a, b)
        if a.copper ~= b.copper then return a.copper > b.copper end
        return a.who < b.who
    end)
    return list
end

local function FillDetails()
    local f, o = details, shownOrder
    if not (f and o) then return end
    local total = GK.Pot(o)
    f.head:SetText(("Bounty on %s: %s"):format(GK.Show(o.n), GK.MoneyText(total)))
    f.sub:SetText("A promise between players, paid by mail. Click a player for every bounty of theirs.")
    f:Columns("WHO", "GOLD", "THIS ORDER  -  ALL THEIR BOUNTIES")
    local list = Givers(o)
    for i, r in ipairs(f.rows) do
        local g = list[i]
        r:SetShown(g ~= nil)
        if g then
            r.a:SetText(Who(g.who) .. (g.poster and " (poster)" or ""))
            r.b:SetText(GK.Coins(g.copper))
            local here, hc = OnThisOrder(o, g.who)
            local pays = PaysText(g.who)
            r.c:SetText(("%s  -  %s"):format(here, pays))
            r.c:SetTextColor(hc[1], hc[2], hc[3])
            r:SetScript("OnClick", function() GK.ShowPayHistory(g.who, details) end)
        end
    end
    f.more:SetText(#list > #f.rows and ("and %d more"):format(#list - #f.rows) or "")
end

--- The window of who put gold on an order, opened from its card ("Details" on its heading).
function GK.ShowBountyDetails(o, beside)
    if type(o) ~= "table" then return end
    if not details then details = MakeWindow("WantedPvPBounty", "Bounty details", DETAIL_ROWS, true) end
    GK.HookBountyClose()
    shownOrder = o
    Place(details, beside)
    FillDetails()
    details:Show()
end

-- ---------------------------------------------------------------------------
-- Kept up to date, and closed with the window they came from
-- ---------------------------------------------------------------------------
function GK.CloseBountyWindows()
    if history then history:Hide() end
    if details then details:Hide() end
end

LIB.Listen("WANTEDPVP_CHANGED", function()
    if details and details:IsShown() then FillDetails() end
    if history and history:IsShown() then FillHistory() end
end)

-- the ledger and the profile window are made when first opened: hook them as they come
local hooked = {}
local function Hook(name)
    local f = _G[name]
    if f and not hooked[f] and f.HookScript then
        hooked[f] = true
        f:HookScript("OnHide", GK.CloseBountyWindows)
    end
end
function GK.HookBountyClose()
    Hook("WantedPvPFrame")
    Hook("WantedPvPProfile")
end
