-- Kor'kron Enmity: namespace, chat output, error capture, game events, hidden values.
local ADDON_NAME, KE = ...

KorkronEnmity = KE
KE.name = ADDON_NAME

local CHAT_TAG = "|cffc41f3bKor'kron Enmity:|r "

function KE:Print(text)
    DEFAULT_CHAT_FRAME:AddMessage(CHAT_TAG .. text)
end

-- Forever hides some values from addons in a fight ("secret" values): comparing one or doing maths on it throws, but
-- the game's bars and texts take them. Known(v): the game gave a value, hidden or not, rather than nothing. The secret
-- check comes first: even `v ~= nil` is a comparison.
function KE.Known(v)
    return issecretvalue(v) or v ~= nil
end

-- your pet and your group's players and pets
function KE.GroupUnits()
    local out = { "pet" }
    local prefix, n = "party", GetNumSubgroupMembers()
    if IsInRaid() then prefix, n = "raid", GetNumGroupMembers() end
    for i = 1, n do
        out[#out + 1] = prefix .. i
        out[#out + 1] = prefix .. "pet" .. i
    end
    return out
end

-- errors ------------------------------------------------------------------------
-- WoW hides addon errors by default, so a failure would silently stop a feature. Everything event-, click-, update-
-- and command-driven runs through Safe: errors are kept for /ke errors and announced once in chat.
KE.errors = {}

local function RecordError(err)
    err = tostring(err)
    for _, e in ipairs(KE.errors) do
        if e.message == err then
            e.count = e.count + 1
            return
        end
    end
    local first = #KE.errors == 0
    table.insert(KE.errors, { message = err, count = 1, time = time() })
    if #KE.errors > 20 then table.remove(KE.errors, 1) end
    if first then
        KE:Print("something went wrong. Type |cffffd100/ke errors|r to see what, and send it to the addon author.")
    end
end

local function Traceback(e)
    local stack = debugstack and debugstack(2, 4, 0)
    return tostring(e) .. (stack and ("\n" .. stack) or "")
end

function KE.Safe(fn, ...)
    local n = select("#", ...)
    local args = { ... }
    local ok, result = xpcall(function() return fn(unpack(args, 1, n)) end, Traceback)
    if not ok then
        RecordError(result)
        return nil
    end
    return result
end

-- game events --------------------------------------------------------------------

local eventFrame = CreateFrame("Frame")
local eventHandlers = {}

function KE:RegisterEvent(event, handler)
    if not eventHandlers[event] then
        eventFrame:RegisterEvent(event)
        eventHandlers[event] = {}
    end
    table.insert(eventHandlers[event], handler)
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    for _, handler in ipairs(eventHandlers[event]) do
        KE.Safe(handler, ...)
    end
end)
