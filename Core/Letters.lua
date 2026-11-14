-- Kor'kron Enmity: each enemy's letter, A to Z in the order it joins the fight, kept while it's listed and never given
-- again in that fight (owner, 2026-11-14). Solo, your next fight starts again at A.
--
-- In a group the leader's Enmity sets them for everyone (owner, 2026-11-14): it sends its letters to the group by each
-- enemy's ID (GUID: the only thing two players' games share about an enemy), and a member's Enmity that has an enemy
-- in its fight the leader hasn't lettered (out of the leader's 20 yards) tells the leader's, which gives it the next
-- letter. The group's fight lasts from the first of them in combat to the last out of it; the next starts at A. Where
-- the game hides enemies' IDs, and in a group whose leader hasn't got Enmity, each player keeps their own letters.
--
-- Messages (prefix KorkronEnmity, to the party or raid):
--   R^fight                   the leader: a new group fight, letters from A
--   L^fight^guid=letter^...   the leader: these enemies' letters
--   S^guid^...                a member: enemies in its fight without a letter from the leader
local _, KE = ...

local Letters = {}
KE.Letters = Letters

local PREFIX = "KorkronEnmity"
local CLOSE_CHECK = 1 -- seconds between the leader's checks for the group's fight being over
local MAX_TEXT = 255  -- an addon message's length

local own, given = {}, 0     -- [row order] = letter: ours (solo, a member not following, or the leader's own rows)
local byGuid = {}            -- [enemy GUID] = letter: the group's
local reported = {}          -- [enemy GUID] = true: told to the leader
local following, leaderName  -- a member: the leader's group fight we show letters from, and who sends them
local lastFight, fight = 0, 0 -- the leader: the open group fight's number (0: none)
local ticker

C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)

local function Letter(n) -- 1 = A ... 26 = Z, then A2, B2 ...
    local letter = string.char(65 + (n - 1) % 26)
    return n > 26 and letter .. (math.floor((n - 1) / 26) + 1) or letter
end

local function Guid(unit) -- the enemy's ID, where the game shows it
    local guid = UnitGUID(unit)
    if not issecretvalue(guid) then return guid end
end

local function Leading()
    return IsInGroup() and UnitIsGroupLeader("player")
end

-- "kind^part^part...", split so each message fits
local function Send(kind, parts)
    local channel = IsInRaid() and "RAID" or "PARTY"
    local text = kind
    for _, part in ipairs(parts) do
        if #text + 1 + #part > MAX_TEXT then
            C_ChatInfo.SendAddonMessage(PREFIX, text, channel)
            text = kind
        end
        text = text .. "^" .. part
    end
    if text ~= kind or #parts == 0 then C_ChatInfo.SendAddonMessage(PREFIX, text, channel) end
end

local function GroupFighting()
    if UnitAffectingCombat("player") then return true end
    for _, unit in ipairs(KE.GroupUnits()) do
        if UnitAffectingCombat(unit) then return true end
    end
    return false
end

-- the leader ------------------------------------------------------------------------------------------------------

local function Close()
    fight = 0
    if ticker then ticker:Cancel() end
    ticker = nil
end

local function Open()
    wipe(own)
    wipe(byGuid)
    given = 0
    lastFight = math.max(lastFight + 1, time())
    fight = lastFight
    Send("R^" .. fight, {})
    ticker = C_Timer.NewTicker(CLOSE_CHECK, function()
        KE.Safe(function() if not GroupFighting() then Close() end end)
    end)
end

local function Give(guid) -- the group's letter for this enemy, the next one if it has none; true if new
    if byGuid[guid] then return byGuid[guid], false end
    given = given + 1
    byGuid[guid] = Letter(given)
    return byGuid[guid], true
end

local function Seen(guids) -- a member's report
    if fight == 0 then Open() end
    local parts = {}
    for _, guid in ipairs(guids) do parts[#parts + 1] = guid .. "=" .. (Give(guid)) end
    Send("L^" .. fight, parts)
end

-- every update (UI/List.lua): letters for the shown rows whose enemy is in a fight and has none yet, in the order the
-- rows came; a member tells the leader about the enemies it hasn't lettered
function Letters.Give(rows)
    local leading = Leading() and fight > 0
    local new, letters, seen = {}, {}, {}
    for _, row in ipairs(rows) do
        local order = row:GetAttribute("order")
        if row:IsShown() and order and not own[order] and UnitAffectingCombat(row.unit) then new[#new + 1] = row end
    end
    table.sort(new, function(a, b) return a:GetAttribute("order") < b:GetAttribute("order") end)
    for _, row in ipairs(new) do
        local guid, order = Guid(row.unit), row:GetAttribute("order")
        if leading and guid then
            local letter, isNew = Give(guid)
            own[order] = letter
            if isNew then letters[#letters + 1] = guid .. "=" .. letter end
        else
            given = given + 1
            own[order] = Letter(given)
        end
    end
    if #letters > 0 then Send("L^" .. fight, letters) end
    if IsInGroup() and not Leading() then
        for _, row in ipairs(rows) do
            local guid = row:IsShown() and UnitAffectingCombat(row.unit) and Guid(row.unit)
            if guid and not byGuid[guid] and not reported[guid] then
                reported[guid] = true
                seen[#seen + 1] = guid
            end
        end
        if #seen > 0 then Send("S", seen) end
    end
end

-- the letter a row shows: following the leader, the group's for its enemy (none until the leader's comes), else ours
function Letters.Of(row)
    local guid = following and Guid(row.unit)
    if guid then return byGuid[guid] end
    return own[row:GetAttribute("order")]
end

-- events ----------------------------------------------------------------------------------------------------------

local function Unfollow()
    following, leaderName = nil, nil
    wipe(byGuid)
    wipe(reported)
end

local function Split(text)
    local out = {}
    for part in text:gmatch("[^%^]+") do out[#out + 1] = part end
    return out
end

local RECEIVE = {
    R = function(parts, sender)
        if Leading() then return end
        Unfollow()
        following, leaderName = tonumber(parts[1]), sender
    end,
    L = function(parts, sender)
        if Leading() or sender ~= leaderName or tonumber(parts[1]) ~= following then return end
        for i = 2, #parts do
            local guid, letter = parts[i]:match("^(.+)=(.+)$")
            if guid then byGuid[guid] = letter end
        end
    end,
    S = function(parts)
        if Leading() then Seen(parts) end
    end,
}

KE:RegisterEvent("CHAT_MSG_ADDON", function(prefix, text, _, sender)
    -- inside instances the game may hide what a message says or who sent it: such a message is skipped
    if issecretvalue(prefix) or prefix ~= PREFIX or issecretvalue(text) or issecretvalue(sender) then return end
    local parts = Split(text)
    local receive = RECEIVE[table.remove(parts, 1)]
    if receive then receive(parts, sender) end
end)

KE:RegisterEvent("PLAYER_REGEN_DISABLED", function()
    if Leading() then
        if fight == 0 then Open() end
        return
    end
    wipe(own)
    given = 0
    if not following then wipe(reported) end
end)

KE:RegisterEvent("PARTY_LEADER_CHANGED", function()
    Unfollow()
    Close()
    if Leading() and GroupFighting() then Open() end
end)

KE:RegisterEvent("GROUP_ROSTER_UPDATE", function()
    if not IsInGroup() then
        Unfollow()
        Close()
    end
end)
