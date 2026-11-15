local _, KE = ...

local Letters = {}
KE.Letters = Letters

local PREFIX = "KorkronEnmity"
local CLOSE_CHECK = 1
local MAX_TEXT = 255

local own, given = {}, 0
local byGuid = {}
local reported = {}
local following, leaderName
local lastFight, fight = 0, 0
local ticker

C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)

local function Letter(n)
    local letter = string.char(65 + (n - 1) % 26)
    return n > 26 and letter .. (math.floor((n - 1) / 26) + 1) or letter
end

local function Guid(unit)
    local guid = UnitGUID(unit)
    if not issecretvalue(guid) then return guid end
end

local function Leading()
    return IsInGroup() and UnitIsGroupLeader("player")
end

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

local function Give(guid)
    if byGuid[guid] then return byGuid[guid], false end
    given = given + 1
    byGuid[guid] = Letter(given)
    return byGuid[guid], true
end

local function Seen(guids)
    if fight == 0 then Open() end
    local parts = {}
    for _, guid in ipairs(guids) do parts[#parts + 1] = guid .. "=" .. (Give(guid)) end
    Send("L^" .. fight, parts)
end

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

function Letters.Of(row)
    local guid = following and Guid(row.unit)
    if guid then return byGuid[guid] end
    return own[row:GetAttribute("order")]
end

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
