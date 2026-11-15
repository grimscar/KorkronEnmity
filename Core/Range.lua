local _, KE = ...

local Range = {}
KE.Range = Range

Range.YARDS = 20
local DISTANCE = "nameplateMaxDistance"

local told = {}

local function Warn(key, text)
    if told[key] then return end
    told[key] = true
    KE:Print(text)
end

local function Restore()
    local db = KorkronEnmityDB
    if db.savedDistance == nil or InCombatLockdown() then return end
    SetCVar(DISTANCE, db.savedDistance)
    db.savedDistance = nil
end

local function FightStarts()
    local db = KorkronEnmityDB
    if not db.range then return end
    if InCombatLockdown() then
        return Warn("locked", "the game didn't let the nameplate distance change as the fight started, so the list reaches as far as your nameplates do.")
    end
    if db.savedDistance == nil then db.savedDistance = GetCVar(DISTANCE) end
    SetCVar(DISTANCE, Range.YARDS)
    local now = tonumber(GetCVar(DISTANCE))
    if now ~= Range.YARDS then
        Warn("clamped", ("the game keeps enemy nameplates at %s yards, so the list reaches that far."):format(tostring(now)))
    end
end

function Range.Set(on)
    KorkronEnmityDB.range = on
    if not on then Restore() end
end

KE:RegisterEvent("PLAYER_REGEN_DISABLED", FightStarts)
KE:RegisterEvent("PLAYER_REGEN_ENABLED", Restore)
KE:RegisterEvent("PLAYER_LOGIN", Restore)

function Range.CheckNameplates()
    if GetCVar("nameplateShowEnemies") ~= "1" then
        KE:Print("enemy nameplates are off, so the list stays empty. Turn them on (the V key, or the game's settings).")
    end
end
