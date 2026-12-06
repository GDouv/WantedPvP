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
-- Four columns (2026-12-01: in three, "Hanns Bockwurst (poster)" and "order open - no record yet" were cut short)
local W, ROW_H, TOP = 560, 22, 100
local COLS = { 6, 186, 266, 396 }         -- who, gold, this order, all their bounties: from the row's left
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
    local paid, owed, _, refused = GK.PayRecord(who)
    if owed == 0 then return "no record yet", GK.FADED end
    local colour = paid == owed and GREEN or (paid * 2 >= owed and GK.FADED or GK.BLOOD)
    return ("pays %d of %d"):format(paid, owed) .. ((refused or 0) > 0 and (", refused %d"):format(refused) or ""),
        colour
end

local STATUS = { paid = { "paid", GREEN }, unpaid = { "not paid", nil }, due = { "to pay", nil },
    theirs = { "got it themselves", nil }, refused = { "refused to pay", nil } }

--- Where a payer stands on this order: paid, partly, not yet, nothing to pay, or the order is still open.
local function OnThisOrder(o, who)
    if not (o.doneBy and (o.state == "d" or o.state == "p")) then return "order open", GK.FADED end
    local due, paid, refused = 0, 0, false
    for _, h in ipairs(GK.Hunters(o)) do
        if h ~= who then
            due = due + 1
            if GK.PartPaid(o, who, h) then paid = paid + 1
            elseif GK.Refused(o, who, h) then refused = true end
        end
    end
    if due == 0 then return "got it themselves", GK.FADED end
    if paid >= due then return "paid", GREEN end
    if refused and paid == 0 then return "refused to pay", GK.BLOOD end         -- "I won't pay" (GK.RefusePay)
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

--- A window in the game's frame (GK.MakeFrameSheet), with a line under the title and room for rows. Its height
--- follows the rows shown (Fit), so two givers don't stand in a window made for ten.
local function MakeWindow(name, title, rows, clickable)
    local f = GK.MakeFrameSheet(name, W, TOP + rows * ROW_H + 44, title)
    f:SetFrameStrata("DIALOG")
    if f.SetClampedToScreen then f:SetClampedToScreen(true) end
    f.head = Text(f, 14, GK.INK)
    f.head:SetPoint("TOPLEFT", 26, -34)
    f.head:SetWidth(W - 52)
    f.sub = Text(f, 11, GK.FADED)
    f.sub:SetPoint("TOPLEFT", 26, -54)
    f.sub:SetWidth(W - 52)
    f.sub:SetWordWrap(true)                 -- two lines where it needs them
    if f.sub.SetMaxLines then f.sub:SetMaxLines(2) end
    -- the columns' headings, over the rows' own places
    f.cols = {}
    for i, x in ipairs(COLS) do
        f.cols[i] = Text(f, 10, GK.FADED)
        f.cols[i]:SetPoint("TOPLEFT", 20 + x, -(TOP - 16))
    end
    function f:Columns(...)
        for i, fs in ipairs(self.cols) do fs:SetText((select(i, ...)) or "") end
    end
    f.rows = {}
    for i = 1, rows do
        local r = CreateFrame(clickable and "Button" or "Frame", nil, f)
        r:SetSize(W - 40, ROW_H)
        r:SetPoint("TOPLEFT", 20, -(TOP + (i - 1) * ROW_H))
        if clickable then
            r.hl = r:CreateTexture(nil, "HIGHLIGHT")
            r.hl:SetAllPoints()
            r.hl:SetColorTexture(1, 1, 1, 0.1)
        end
        r.cells = {}
        for c, x in ipairs(COLS) do
            local cell = Text(r, c <= 2 and 12 or 11, c <= 2 and GK.INK or GK.FADED)
            cell:SetPoint("LEFT", x, 0)
            cell:SetWidth((COLS[c + 1] or (W - 40)) - x - 6)
            r.cells[c] = cell
        end
        r.a, r.b = r.cells[1], r.cells[2]
        f.rows[i] = r
    end
    f.more = Text(f, 11, GK.FADED)
    f.more:SetWidth(W - 52)
    --- The window as tall as n rows (at least two), and the line under them.
    function f:Fit(n)
        n = math.max(2, math.min(n, #self.rows))
        self:SetHeight(TOP + n * ROW_H + 44)
        self.more:ClearAllPoints()
        self.more:SetPoint("TOPLEFT", 26, -(TOP + n * ROW_H + 6))
    end
    return f
end

--- A cell in a colour of its own: the skin's ink, faded or blood, or green for paid.
local function Paint(cell, text, colour)
    cell:SetText(text or "")
    colour = colour or GK.FADED
    cell:SetTextColor(colour[1], colour[2], colour[3])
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
    f:Columns("ON WHOM", "GOLD", "PAID?", "WHEN")
    f:Fit(#list)
    for i, r in ipairs(f.rows) do
        local e = list[i]
        r:SetShown(e ~= nil)
        if e then
            r.a:SetText(GK.Show(e.o.n))
            r.b:SetText(GK.Coins(e.amount))
            local st = STATUS[e.status] or { e.status }
            Paint(r.cells[3], st[1], st[2] or ((e.status == "unpaid" or e.status == "refused") and GK.BLOOD or GK.FADED))
            Paint(r.cells[4], GK.KilledAt(e.o) and ("fulfilled " .. GK.Ago(GK.KilledAt(e.o))) or "", GK.FADED)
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
    local need = GK.KillsFor(o)
    f.head:SetText(("Bounty on %s: %s"):format(GK.Show(o.n), GK.MoneyText(total))
        .. (need > 1 and (" for %d kills, %d got"):format(need, (GK.KillsGot(o))) or ""))
    f.sub:SetText("A bounty is a promise between players, paid by mail when the order is fulfilled. "
        .. "Click a player to see every bounty of theirs, paid or not.")
    f:Columns("WHO", "GOLD", "THIS ORDER", "ALL THEIR BOUNTIES")
    local list = Givers(o)
    f:Fit(#list)
    for i, r in ipairs(f.rows) do
        local g = list[i]
        r:SetShown(g ~= nil)
        if g then
            r.a:SetText(Who(g.who) .. (g.poster and " (poster)" or ""))
            r.b:SetText(GK.Coins(g.copper))
            Paint(r.cells[3], OnThisOrder(o, g.who))
            Paint(r.cells[4], PaysText(g.who))
            r:SetScript("OnClick", function() GK.ShowPayHistory(g.who, details) end)
            r:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(Who(g.who))
                GameTooltip:AddLine("Click for every bounty of theirs.", 1, 1, 1)
                GameTooltip:Show()
            end)
            r:SetScript("OnLeave", function() GameTooltip:Hide() end)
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
