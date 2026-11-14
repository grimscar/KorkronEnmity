-- Kor'kron Enmity: the list's range. The list holds the enemies that have a nameplate, so the game's nameplate distance
-- (nameplateMaxDistance) is its range. On (the default), it's 20 yards in fights only: set as a fight starts and the
-- player's own distance put back when it ends (owner, 2026-11-14), so other addons keep theirs out of a fight (RXP
-- Guides sets 41 at login for its quest-mob scan). The game doesn't let this setting change in a fight: the fight's
-- first event (PLAYER_REGEN_DISABLED) comes just before the game locks it.
local _, KE = ...

local Range = {}
KE.Range = Range

Range.YARDS = 20
local DISTANCE = "nameplateMaxDistance"

local told = {} -- each warning once a session

local function Warn(key, text)
    if told[key] then return end
    told[key] = true
    KE:Print(text)
end

-- the player's own distance back (kept in the saved settings, so a fight cut short by a reload or a crash still ends)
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

-- without enemy nameplates there are no rows at all
function Range.CheckNameplates()
    if GetCVar("nameplateShowEnemies") ~= "1" then
        KE:Print("enemy nameplates are off, so the list stays empty. Turn them on (the V key, or the game's settings).")
    end
end
