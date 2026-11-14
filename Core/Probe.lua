-- Kor'kron Enmity: /ke probe (the owner's check, not in the help). Run in a fight: for every enemy with a nameplate it
-- records which values the game hides there ("hidden") and the readable ones, with your group's threat on it, so the
-- lead number's meaning can be checked (is 200 "twice second place"?). Kept in KorkronEnmityDB.probes (the last 10),
-- saved at logout or /reload. Nothing is sent anywhere.
local _, KE = ...

local Probe = {}
KE.Probe = Probe

local KEEP = 10

local function Describe(v)
    if issecretvalue(v) then return "hidden" end
    return v
end

local function Enemy(unit)
    local tanking, status, scaled, raw, threat = UnitDetailedThreatSituation("player", unit)
    local _, castText, _, castStart, castEnd = UnitCastingInfo(unit)
    local e = {
        -- the enemy's ID: the only thing two players' games share about it, if the game lets addons read it there
        guid = Describe(UnitGUID(unit)),
        inCombat = Describe(UnitAffectingCombat(unit)), name = Describe((UnitName(unit))),
        health = Describe(UnitHealth(unit)), healthMax = Describe(UnitHealthMax(unit)),
        isTarget = Describe(UnitIsUnit(unit, "target")), mark = Describe(GetRaidTargetIndex(unit)),
        tanking = Describe(tanking), status = Describe(status), scaled = Describe(scaled), raw = Describe(raw),
        threat = Describe(threat), lead = Describe(UnitThreatPercentageOfLead("player", unit)),
        cast = Describe(castText), castStart = Describe(castStart), castEnd = Describe(castEnd),
        others = {},
    }
    for _, g in ipairs(KE.GroupUnits()) do -- whoever else can be second on its threat list
        local _, _, _, _, theirs = UnitDetailedThreatSituation(g, unit)
        if KE.Known(theirs) then e.others[g] = Describe(theirs) end
    end
    return e
end

-- /ke check (the owner's, not in the help): where the chain from an enemy's nameplate to its row stops, out of a fight
-- near an enemy. For each nameplate: what the game's unit watch set on its row, is the row shown and its place; if the
-- first enemy's row isn't shown, the layout is run by hand for it. Printed, and kept in KorkronEnmityDB.check for after
-- a /reload.
function Probe.Check()
    if InCombatLockdown() then return KE:Print("check: out of a fight, please.") end
    local header, lines = KE.List.header, {}
    local function Say(text)
        lines[#lines + 1] = text
        KE:Print(text)
    end
    Say(("check: list %s, count %s, nameplate distance %s, enemy nameplates %s"):format(
        header:IsShown() and "shown" or "hidden", tostring(header:GetAttribute("count")),
        tostring(GetCVar("nameplateMaxDistance")), tostring(GetCVar("nameplateShowEnemies"))))
    local enemies = 0
    for i = 1, KE.List.ROWS do
        local unit, row = "nameplate" .. i, KE.List.rows[i]
        if UnitExists(unit) then
            Say(("%s: attackable %s, dead %s; watch %s; row %s, order %s"):format(unit,
                tostring(UnitCanAttack("player", unit)), tostring(UnitIsDead(unit)),
                tostring(row:GetAttribute("state-unitexists")), row:IsShown() and "shown" or "hidden",
                tostring(row:GetAttribute("order"))))
            if UnitCanAttack("player", unit) then
                enemies = enemies + 1
                if enemies == 1 and not row:IsShown() then
                    local ok, err = pcall(row.SetAttribute, row, "state-unitexists", true)
                    Say(("layout by hand for %s: %s; row %s"):format(unit, ok and "ran" or ("error " .. tostring(err)),
                        row:IsShown() and "shown" or "hidden"))
                end
            end
        end
    end
    if enemies == 0 then Say("check: no enemy nameplate near you: stand by an enemy with its nameplate showing, then again.") end
    KorkronEnmityDB.check = lines
end

function Probe.Take()
    local inInstance, kind = IsInInstance()
    local rec = { time = date("%Y-%m-%d %H:%M:%S"), instance = inInstance and kind or "outdoors",
        inCombat = InCombatLockdown(), distance = GetCVar("nameplateMaxDistance"), enemies = {} }
    local n = 0
    for i = 1, KE.List.ROWS do
        local unit = "nameplate" .. i
        if UnitExists(unit) and UnitCanAttack("player", unit) then
            rec.enemies[unit] = Enemy(unit)
            n = n + 1
        end
    end
    local probes = KorkronEnmityDB.probes
    table.insert(probes, rec)
    while #probes > KEEP do table.remove(probes, 1) end
    KE:Print(("probe saved: %d enemies (%s). Type /reload so the game saves it."):format(n, rec.instance))
end
