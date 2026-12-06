-- Wanted PvP - the public channel.
-- Grudgekeeper shares everything on the GUILD addon channel. This fork shares it on a hidden custom chat
-- channel instead, which every player running Wanted PvP joins by itself: the "guild" of the
-- original becomes everyone on your side who runs the addon (the community).
--
-- What this file does:
--   * joins the channel (a temporary one, so it never takes a number for good) once the game's own channels
--     are in, joins again if it is ever left, and keeps it out of every chat window
--   * GK.PublicSend(prefix, text): an addon message to the channel (AceComm, so long messages are split and
--     ChatThrottleLib paces them)
--   * GK.PublicRegister(prefix, fn): fn(prefix, text, "CHANNEL", sender) for each message heard there, with
--     a budget per sender (anyone can talk on a public channel, so a broken or hostile client must not be
--     able to make us work without bound) and the player's own ignore list
--   * who has been heard on the channel (GK.IsPublicMember), which stands in for "a guildie" where the
--     original trusts a guildie's whisper
--   * /wpvp channel, /wpvp ignore, /wpvp unignore, /wpvp ignored
--
-- A different channel name makes a different community: a group of friends can keep theirs apart with
-- /wpvp channel <name>. The default is the same for everyone.
local ADDON, GK = ...
local LIB = GK.Lib or LibStub("LibForever-1.0")

GK.SLASH = "wpvp"                     -- the slash command, without its "/" (Core.lua registers it)
local DEFAULT_CHANNEL = "WantedPvP"
GK.PUBLIC_DEFAULT_CHANNEL = DEFAULT_CHANNEL
GK.PUBLIC_STORE = "Public"               -- the shared store's key (GK.Store): one community, one store

local BUDGET, BUDGET_WINDOW = 30, 10     -- messages per sender per prefix, per this many seconds
local MAX_SENDERS = 3000                 -- budget rows and members heard, kept at most (in memory)
local HEARD_FOR = 600                    -- a member counts as online this long after we last heard them
local JOIN_WAIT = 15                     -- seconds after the first loading screen before we join
local CHECK_EVERY = 30                   -- how often we make sure we are still on the channel
local MAX_RETRY = 20
local MAX_IGNORED = 500

local holders = {}                       -- [prefix] = AceComm holder
local budget = {}                        -- [prefix][sender] = { n, since }
local heard, heardCount = {}, 0          -- [sender] = GetTime() we last heard them
local retry = {}                         -- messages refused by an addon-message lockdown
local stats = { sent = 0, received = 0, refused = 0, dropped = 0, ignored = 0 }
local joinAllowed, readyFired = false, false
local readyCallbacks = {}

local RESULT = Enum and Enum.SendAddonMessageResult or {}
local LOCKDOWN = RESULT.AddOnMessageLockdown or 11

local function Secret(v)
    return GK.Secret and GK.Secret(v) or false
end

-- ---------------------------------------------------------------------------
-- The channel
-- ---------------------------------------------------------------------------
--- The channel's name: the player's own pick (/wpvp channel <name>), else the default.
function GK.PublicChannelName()
    local name = GK.db and GK.db.publicChannel
    if type(name) == "string" and name:match("^[%w]+$") and #name <= 31 then return name end
    return DEFAULT_CHANNEL
end

--- The channel's number in this session, or nil while we are not on it.
function GK.PublicChannelId()
    if not GetChannelName then return nil end
    local ok, id = pcall(GetChannelName, GK.PublicChannelName())
    if ok and type(id) == "number" and not Secret(id) and id > 0 then return id end
    return nil
end

--- Whether we can talk to the community right now.
function GK.InCommunity()
    return GK.PublicChannelId() ~= nil
end

--- Keep the channel out of a chat window. The function moved between clients: try each spelling.
local function HideIn(frame, name)
    if not frame then return end
    if type(frame.RemoveChannel) == "function" then pcall(frame.RemoveChannel, frame, name) end
    if ChatFrameUtil and type(ChatFrameUtil.RemoveChannel) == "function" then
        pcall(ChatFrameUtil.RemoveChannel, frame, name)
    end
    if type(ChatFrame_RemoveChannel) == "function" then pcall(ChatFrame_RemoveChannel, frame, name) end
end

local function HideEverywhere()
    local name = GK.PublicChannelName()
    for i = 1, (NUM_CHAT_WINDOWS or 10) do HideIn(_G["ChatFrame" .. i], name) end
end

-- Whatever someone types on the channel (it is a chat channel like any other) never reaches a chat window,
-- nor do its join and leave notices. The channel's name can be a secret in a chat lockdown: then we let the
-- line through rather than break, which is also what a client without filters does.
local OLD_CHANNEL, OLD_PREFIX = "GrudgekeeperPub", "GKPublic"   -- Grudgekeeper Public's, before 2.0.0

local function IsOurs(channelBaseName, channelName)
    local ok, ours = pcall(function()
        local want = GK.PublicChannelName():lower()
        for _, v in ipairs({ channelBaseName, channelName }) do
            if type(v) == "string" and not Secret(v) then
                local base = v:gsub("^%d+%.%s*", ""):lower()
                if base == want or base == OLD_CHANNEL:lower() then return true end
            end
        end
        return false
    end)
    return ok and ours or false
end

local function Filter(_, _, _, _, _, channelName, _, _, _, _, channelBaseName)
    return IsOurs(channelBaseName, channelName)
end

local function AddFilters()
    local add = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
    if type(add) ~= "function" then return end
    for _, event in ipairs({ "CHAT_MSG_CHANNEL", "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER",
        "CHAT_MSG_CHANNEL_JOIN", "CHAT_MSG_CHANNEL_LEAVE" }) do
        pcall(add, event, Filter)
    end
end

local function FireReady()
    if readyFired then return end
    readyFired = true
    if GK.Changed then GK.Changed() end           -- the Community page's Status says Joined
    for _, fn in ipairs(readyCallbacks) do
        local ok, err = pcall(fn)
        if not ok then LIB.Debug("public ready: %s", tostring(err)) end
    end
end

--- fn() once, as soon as we are on the channel (at once when we already are).
function GK.WhenPublicReady(fn)
    if readyFired then
        pcall(fn)
    else
        readyCallbacks[#readyCallbacks + 1] = fn
    end
end

local function Join()
    if not joinAllowed or (GK.db and GK.db.publicOff) then return end
    if GK.InCommunity() then
        HideEverywhere()
        FireReady()
        return
    end
    local name = GK.PublicChannelName()
    local join = JoinTemporaryChannel or JoinChannelByName
    if type(join) ~= "function" then return end
    pcall(join, name)
    -- the number comes a moment later
    C_Timer.After(2, function()
        if GK.InCommunity() then
            HideEverywhere()
            FireReady()
        end
    end)
end
GK.PublicJoin = Join

local function Leave(name)
    if type(LeaveChannelByName) == "function" then pcall(LeaveChannelByName, name) end
end

--- The Community page's switch: off leaves the channel (nothing shared or heard), on joins it again.
function GK.SetPublicOn(on)
    if not GK.db then return end
    GK.db.publicOff = not on or nil
    if on then
        Join()
        -- what was missed while off: everything is asked for again at the next login
        print(GK.TAG .. ": public channel on. /reload to hear what you missed.")
    else
        Leave(GK.PublicChannelName())
        readyFired = false
        print(GK.TAG .. ": public channel off. Nothing is shared or heard until you turn it on again.")
    end
end

--- How many players the player has ignored.
function GK.IgnoredCount()
    local n = 0
    for _ in pairs(GK.db and GK.db.publicIgnore or {}) do n = n + 1 end
    return n
end

-- ---------------------------------------------------------------------------
-- Sending
-- ---------------------------------------------------------------------------
local function Dispatch(m)
    local holder = holders[m.prefix]
    local id = GK.PublicChannelId()
    if not (holder and id) then return false end
    -- The bundled AceComm and ChatThrottleLib disagree on the chunk callback: depending on the pair it is
    -- (arg, sent, bytes, result) or (arg, bytesSoFar, wholeLength, sent) with no result. Read either.
    holder:SendCommMessage(m.prefix, m.text, "CHANNEL", tostring(id), m.prio, function(_, a, b, c)
        local bytes, ok, result
        if type(a) == "number" then
            bytes, ok, result = a, c ~= false, nil
        else
            bytes, ok, result = b, a and true or false, c
        end
        if not ok and not m.refusal then m.refusal = result or true end
        if (bytes or 0) < #m.text then return end
        if not m.refusal then
            stats.sent = stats.sent + 1
            return
        end
        stats.refused = stats.refused + 1
        -- a lockdown (or a refusal we can't name) is tried again later, three times at most
        m.tries = (m.tries or 0) + 1
        if (m.refusal == LOCKDOWN or m.refusal == true) and m.tries < 3 then
            m.refusal = nil
            if #retry >= MAX_RETRY then table.remove(retry, 1) end
            retry[#retry + 1] = m
        end
    end)
    return true
end

local function FlushRetry()
    if #retry == 0 then return end
    local queue = retry
    retry = {}
    for _, m in ipairs(queue) do Dispatch(m) end
end

--- Send a message to the community. Returns true when it was handed to the client.
function GK.PublicSend(prefix, text, prio)
    if GK.testMode or type(text) ~= "string" or not holders[prefix] then return false end
    if not GK.InCommunity() then return false end
    return Dispatch({ prefix = prefix, text = text, prio = prio or "NORMAL" })
end

-- ---------------------------------------------------------------------------
-- Receiving
-- ---------------------------------------------------------------------------
local function Prune(t, window)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    if n <= MAX_SENDERS then return end
    local now = GetTime()
    for k, v in pairs(t) do
        local at = type(v) == "table" and v.since or v
        if now - at > window then t[k] = nil end
    end
end

local function WithinBudget(prefix, sender)
    local now = GetTime()
    local per = budget[prefix]
    if not per then
        per = {}
        budget[prefix] = per
    end
    Prune(per, BUDGET_WINDOW)
    local row = per[sender]
    if not row or now - row.since > BUDGET_WINDOW then
        per[sender] = { n = 1, since = now }
        return true
    end
    row.n = row.n + 1
    return row.n <= BUDGET
end

local function Heard(sender)
    if not heard[sender] then
        if heardCount >= MAX_SENDERS then
            Prune(heard, HEARD_FOR)
            heardCount = 0
            for _ in pairs(heard) do heardCount = heardCount + 1 end
            if heardCount >= MAX_SENDERS then return end
        end
        heardCount = heardCount + 1
    end
    heard[sender] = GetTime()
end

--- Whether a player has talked on the community channel this session.
function GK.IsPublicMember(key)
    return type(key) == "string" and heard[key] ~= nil
end

--- About how many of the community are online: whoever we heard in the last ten minutes.
function GK.PublicOnline()
    local now, n = GetTime(), 0
    for _, at in pairs(heard) do
        if now - at <= HEARD_FOR then n = n + 1 end
    end
    return n
end

--- Whether the player has chosen not to hear this sender.
function GK.IsIgnored(key)
    local list = GK.db and GK.db.publicIgnore
    return type(key) == "string" and type(list) == "table" and list[key] == true
end

--- Whether a player is hidden by the level check (below), until the player shows them again.
function GK.LevelFlagged(key)
    local list = GK.db and GK.db.levelFlags
    return type(key) == "string" and type(list) == "table" and list[key] ~= nil
end

--- Whether nothing of this player's is read, from them or passed on by anyone: ignored, or hidden by the level check.
function GK.Shunned(key)
    return GK.IsIgnored(key) or GK.LevelFlagged(key)
end

--- Register a prefix on the channel. onMessage(prefix, text, "CHANNEL", senderKey)
function GK.PublicRegister(prefix, onMessage)
    local AceComm = LibStub and LibStub("AceComm-3.0", true)
    if not AceComm then
        LIB.Debug("AceComm-3.0 missing; %s cannot sync", prefix)
        return false
    end
    local holder = { prefix = prefix }
    AceComm:Embed(holder)
    holder:RegisterComm(prefix, function(_, text, dist, sender)
        if dist ~= "CHANNEL" or type(text) ~= "string" then return end
        local key = LIB.FullName(sender)
        if not key or LIB.IsMyStoredName(key) then return end
        if GK.Shunned(key) then
            stats.ignored = stats.ignored + 1
            return
        end
        if not WithinBudget(prefix, key) then
            stats.dropped = stats.dropped + 1
            return
        end
        Heard(key)
        stats.received = stats.received + 1
        onMessage(prefix, text, dist, key)
    end)
    holders[prefix] = holder
    return true
end

-- ---------------------------------------------------------------------------
-- Ignoring a sender: their messages are dropped, and what they told us goes
-- ---------------------------------------------------------------------------
local function Forget(key)
    local s = GK.Store and GK.Store()
    if type(s) ~= "table" then return end
    if s.board then
        s.board[key] = nil
        for who, r in pairs(s.board) do
            if r.rb == key then s.board[who] = nil end          -- rows they passed on (Guild.lua, OnRelayedBoard)
        end
    end
    if s.orders then
        for id, o in pairs(s.orders) do
            if o.by == key then s.orders[id] = nil end
        end
    end
    if s.people then
        for _, p in pairs(s.people) do
            if p.notes then p.notes[key] = nil end
            if p.marks then p.marks[key] = nil end
        end
    end
    if GK.InvalidateOrders then GK.InvalidateOrders() end
    if GK.Changed then GK.Changed() end
end

-- ---------------------------------------------------------------------------
-- The level check (Grudgekeeper 1.16.0's, for Wanted PvP). The score each player sends (B) carries their level, and the
-- low-level guard reads it (Guild.lua, Pub.TooLow): a level 70 who said 12 could post on level 20s. A level no honest
-- client says - lower than they said before, higher than anyone levels in the time since we heard them, or more than
-- one level from what our own client shows on them - hides the sender, as an ignore does, until the player shows them
-- again (Settings, Public channel, Hidden players). Roomy on purpose, as Grudgekeeper's: about one level per 3 minutes
-- under 20 and one per 10 minutes over, and two at once; too tight a rate would hide honest players.
-- ---------------------------------------------------------------------------
local LEVEL = { LOW = 20, LOW_RATE = 3 * 60, HIGH_RATE = 10 * 60, BURST = 2, MAX = 300, MAX_FLAGS = 200,
    LOOK = { "target", "mouseover", "focus" } }

--- The highest level a player said to be at level l can have after secs seconds.
function LEVEL.Reachable(l, secs)
    l = l + LEVEL.BURST
    while l < 100 do
        local cost = l < LEVEL.LOW and LEVEL.LOW_RATE or LEVEL.HIGH_RATE
        if secs < cost then break end
        secs, l = secs - cost, l + 1
    end
    return math.min(l, 100)
end

--- The level our own client shows on this player now, or nil: not in sight, hidden ("??") or kept secret.
function LEVEL.Seen(who)
    local function On(unit)
        if not (UnitExists and UnitExists(unit)) or LIB.UnitKey(unit) ~= who then return nil end
        local l = UnitLevel(unit)
        if Secret(l) then return nil end
        l = GK.ValidLevel(l)
        return (l and l > 0) and l or nil
    end
    for _, unit in ipairs(LEVEL.LOOK) do
        local l = On(unit)
        if l then return l end
    end
    if IsInGroup and IsInGroup() then
        local raid = IsInRaid and IsInRaid()
        for i = 1, raid and 40 or 4 do
            local l = On((raid and "raid" or "party") .. i)
            if l then return l end
        end
    end
    return nil
end

--- The oldest entry of a table of { at = time } goes, when it holds max.
function LEVEL.Room(list, max)
    local n, oldest, oldKey = 0, nil, nil
    for k, r in pairs(list) do
        n = n + 1
        local at = type(r) == "table" and tonumber(r.at) or 0
        if not oldest or at < oldest then oldest, oldKey = at, k end
    end
    if n >= max and oldKey then list[oldKey] = nil end
end

--- Hide a player for a level no honest client says: why "down", "fast" or "seen".
function GK.FlagLevel(who, said, why)
    if type(who) ~= "string" or not GK.db then return end
    GK.db.levelFlags = type(GK.db.levelFlags) == "table" and GK.db.levelFlags or {}
    if GK.db.levelFlags[who] == nil then LEVEL.Room(GK.db.levelFlags, LEVEL.MAX_FLAGS) end
    GK.db.levelFlags[who] = { at = time(), l = said, why = why }
    Forget(who)
    if GK.Changed then GK.Changed() end
end

--- Show a player the level check hid, and measure them afresh.
function GK.UnflagLevel(who)
    if not (GK.db and type(GK.db.levelFlags) == "table") then return end
    GK.db.levelFlags[who] = nil
    if type(GK.db.publicLevels) == "table" then GK.db.publicLevels[who] = nil end
    if GK.Changed then GK.Changed() end
end

--- Does the level a player says of themselves hold? false: a lie, and they are hidden (GK.FlagLevel). nil: no level.
function GK.LevelHolds(who, said, now)
    said = GK.ValidLevel(said)
    if type(who) ~= "string" or not GK.db or not said or said < 1 then return nil end
    now = now or time()
    GK.db.publicLevels = type(GK.db.publicLevels) == "table" and GK.db.publicLevels or {}
    local list = GK.db.publicLevels
    local r = type(list[who]) == "table" and list[who] or {}
    local l, t, top = GK.ValidLevel(r.l), tonumber(r.t), GK.ValidLevel(r.top)
    if not (l and l > 0 and t and top and top >= l) then l, t, top = nil, nil, nil end
    local why
    if l and said < top then why = "down"
    elseif l and now >= t and said > LEVEL.Reachable(l, now - t) then why = "fast" end
    local seen = not why and LEVEL.Seen(who)
    if seen and (said > seen + 1 or said < seen - 1) then why = "seen" end
    if why then
        GK.FlagLevel(who, said, why)
        return false
    end
    -- measured from the new level only when it bounds them at least as tightly as the old one: one said at the top of
    -- what the old one allows would hand a liar BURST more levels with every message
    if not l or now < t or said + LEVEL.BURST <= LEVEL.Reachable(l, now - t) then l, t = said, now end
    if list[who] == nil then LEVEL.Room(list, LEVEL.MAX) end
    list[who] = { l = l, t = t, top = math.max(top or said, said), at = now }
    return true
end

--- The players the level check hid: { { key, l, why, at } }, the latest first.
function GK.LevelFlags()
    local out = {}
    for key, r in pairs(GK.db and type(GK.db.levelFlags) == "table" and GK.db.levelFlags or {}) do
        if type(r) == "table" then out[#out + 1] = { key = key, l = r.l, why = r.why, at = tonumber(r.at) or 0 } end
    end
    table.sort(out, function(a, b) return a.at > b.at end)
    return out
end

function GK.Ignore(key, on)
    if type(key) ~= "string" or key == "" or not GK.db then return false end
    GK.db.publicIgnore = GK.db.publicIgnore or {}
    if on then
        local n = 0
        for _ in pairs(GK.db.publicIgnore) do n = n + 1 end
        if n >= MAX_IGNORED then return false end
        GK.db.publicIgnore[key] = true
        Forget(key)
    else
        GK.db.publicIgnore[key] = nil
    end
    return true
end

-- ---------------------------------------------------------------------------
-- Slash commands, around the addon's own
-- ---------------------------------------------------------------------------
local function KeyFromInput(text)
    text = strtrim(text or "")
    if text == "" then
        local unit = UnitExists("target") and UnitIsPlayer("target") and "target" or nil
        return unit and LIB.UnitKey(unit) or nil
    end
    return LIB.FullName((text:gsub("^%l", string.upper)))
end

local function Status()
    local name, id = GK.PublicChannelName(), GK.PublicChannelId()
    print(("%s: channel %s - %s. %d heard in the last 10 min."):format(GK.TAG, name,
        id and ("joined (/%d)"):format(id) or "not joined", GK.PublicOnline()))
    print(("  this session: %d sent, %d received, %d refused by the game, %d over budget, %d from ignored players")
        :format(stats.sent, stats.received, stats.refused, stats.dropped, stats.ignored))
end

local function OnSlash(msg)
    local cmd, rest = strtrim(msg or ""):match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()
    if cmd == "rules" then                              -- Wanted PvP 2.4.0 (Rules.lua)
        if GK.OpenRules then GK.OpenRules() end
        return true
    elseif cmd == "hidden" then
        if GK.OpenHiddenPlayers then GK.OpenHiddenPlayers() end
        return true
    elseif cmd == "channel" then
        if rest == "" then
            Status()
            return true
        end
        local new = rest:lower() == "default" and DEFAULT_CHANNEL or rest
        if not new:match("^[%w]+$") or #new > 31 then
            print(GK.TAG .. ": a channel name is letters and digits only, 31 at most.")
            return true
        end
        local old = GK.PublicChannelName()
        GK.db.publicChannel = (new == DEFAULT_CHANNEL) and nil or new
        if old ~= GK.PublicChannelName() then
            Leave(old)
            readyFired = false
            C_Timer.After(1, Join)
            print(GK.TAG .. ": now on channel " .. GK.PublicChannelName() .. ". /reload so everything is asked for again.")
        end
        return true
    elseif cmd == "ignore" or cmd == "unignore" then
        local key = KeyFromInput(rest)
        if not key then
            print(GK.TAG .. ": /wpvp " .. cmd .. " Name (or target the player).")
        elseif GK.Ignore(key, cmd == "ignore") then
            print(("%s: %s %s."):format(GK.TAG, GK.Show and GK.Show(key) or key,
                cmd == "ignore" and "ignored - what they shared is gone" or "no longer ignored"))
        else
            print(GK.TAG .. ": could not change that (the list holds " .. MAX_IGNORED .. " at most).")
        end
        return true
    elseif cmd == "hide" or cmd == "unhide" then
        -- every kill order on a player, hidden for you alone (Guild.lua, GK.HideTarget)
        local key = KeyFromInput(rest)
        if not key then
            print(GK.TAG .. ": /" .. GK.SLASH .. " " .. cmd .. " Name (or target the player).")
        elseif GK.HideTarget and GK.HideTarget(key, cmd == "hide") then
            print(("%s: kill orders on %s %s."):format(GK.TAG, GK.Show and GK.Show(key) or key,
                cmd == "hide" and "are hidden for you" or "are shown again"))
        end
        return true
    elseif cmd == "ignored" then
        local names = {}
        for key in pairs(GK.db.publicIgnore or {}) do names[#names + 1] = GK.Show and GK.Show(key) or key end
        table.sort(names)
        print(GK.TAG .. ": ignored - " .. (#names > 0 and table.concat(names, ", ") or "nobody"))
        return true
    end
    return false
end

function GK.PublicHelp()
    print("  /wpvp channel  - the public channel: joined or not, and its traffic")
    print("  /wpvp channel <name>  - use another channel (a community of its own); 'default' to go back")
    print("  /wpvp ignore <name>  - drop a player's messages and what they shared (or your target)")
    print("  /wpvp unignore <name>, /wpvp ignored")
    print("  /wpvp hide <name>  - hide every kill order on a player, for you alone (or your target); /wpvp unhide <name>")
    print("  /wpvp hidden  - everyone you don't see, each to show again")
    print("  /wpvp rules  - the rules of kill orders and bounties")
end

-- ---------------------------------------------------------------------------
-- Startup
-- ---------------------------------------------------------------------------
LIB.On("PLAYER_LOGIN", function()
    AddFilters()
    -- Both addons count the same kills, each on its own, and each adds its line to an enemy's tooltip: say so once
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Grudgekeeper")
    if loaded then
        C_Timer.After(12, function()
            print(GK.TAG .. ": Grudgekeeper is enabled too. Both count your kills and add a line to enemy tooltips "
                .. "(\"Grudge\" is Grudgekeeper's, \"Wanted PvP\" is ours). Disable one in the AddOn list if you only want one.")
        end)
    end
    local inner = SlashCmdList.WANTEDPVP
    SlashCmdList.WANTEDPVP = function(msg)
        if not (GK.db and OnSlash(msg)) and inner then inner(msg) end
    end
end)

-- ---------------------------------------------------------------------------
-- Players still on Grudgekeeper Public
-- ---------------------------------------------------------------------------
-- Before 2.0.0 this addon was Grudgekeeper Public, on its own channel and prefix: a player who hasn't updated hears
-- nobody here, and nobody here hears them. Once a login, until 1 March 2027, we step onto the old channel for a few
-- seconds and send our score there as Grudgekeeper Public reads it, with our version (2.0.0). Their addon then says
-- in chat that a newer version is out, which sends them to CurseForge, where the project is Wanted PvP now.
local OLD_UNTIL = 1803859200          -- 1 March 2027, 00:00 UTC
local toldOld = false

local function TellOldChannel()
    if toldOld or time() >= OLD_UNTIL or not GK.InCommunity() then return end
    local text = GK.lastBoardText
    if type(text) ~= "string" then return end
    toldOld = true
    local wasOn = GetChannelName and select(1, GetChannelName(OLD_CHANNEL)) or 0
    wasOn = type(wasOn) == "number" and not Secret(wasOn) and wasOn > 0
    local join = JoinTemporaryChannel or JoinChannelByName
    if not wasOn and type(join) == "function" then pcall(join, OLD_CHANNEL) end
    C_Timer.After(3, function()
        local ok, id = pcall(GetChannelName, OLD_CHANNEL)
        local AceComm = LibStub and LibStub("AceComm-3.0", true)
        if ok and type(id) == "number" and not Secret(id) and id > 0 and AceComm then
            local holder = {}
            AceComm:Embed(holder)
            pcall(holder.SendCommMessage, holder, OLD_PREFIX, text, "CHANNEL", tostring(id), "BULK")
        end
        -- and off it again, unless the player was on it already (the old addon is still enabled)
        if not wasOn then C_Timer.After(15, function() Leave(OLD_CHANNEL) end) end
    end)
end
GK.TellOldChannel = TellOldChannel
GK.WhenPublicReady(function() C_Timer.After(60, TellOldChannel) end)

LIB.On("PLAYER_ENTERING_WORLD", function()
    if joinAllowed then return Join() end
    -- after the game's own channels (General, Trade...), so ours never takes their numbers
    C_Timer.After(JOIN_WAIT, function()
        joinAllowed = true
        Join()
        C_Timer.NewTicker(CHECK_EVERY, Join)
    end)
end)

LIB.On("CHANNEL_UI_UPDATE", function()
    if joinAllowed and GK.InCommunity() then HideEverywhere() end
end)

pcall(LIB.On, "ADDON_RESTRICTION_STATE_CHANGED", function()
    if #retry > 0 then C_Timer.After(1, FlushRetry) end
end)
C_Timer.NewTicker(15, FlushRetry)
