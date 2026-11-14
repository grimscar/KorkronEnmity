-- Kor'kron Enmity: saved settings, startup, /ke.
local ADDON_NAME, KE = ...

-- the list starts unlocked, left of the screen's middle, so a new player places it first
local DEFAULTS = {
    locked = false,
    range = true,
    point = { "BOTTOMLEFT", "CENTER", -460, -100 },
    probes = {},
}

KE:RegisterEvent("ADDON_LOADED", function(name)
    if name ~= ADDON_NAME then return end
    KorkronEnmityDB = KorkronEnmityDB or {}
    for k, v in pairs(DEFAULTS) do
        if KorkronEnmityDB[k] == nil then KorkronEnmityDB[k] = v end
    end
    KE.List.Build()
end)

KE:RegisterEvent("PLAYER_LOGIN", function()
    KE.Range.CheckNameplates()
    if not KorkronEnmityDB.locked then
        KE:Print("drag the box to place the enmity list, then click Lock. Type /ke for the commands.")
    end
end)

local HELP = "|cffffd100/ke lock|r keep the list in place, |cffffd100/ke unlock|r move it, " ..
    "|cffffd100/ke range on/off|r in fights, enemies within %d yards only (the game's nameplate distance, for the fight; now %s)."

local function ShowErrors(word)
    if word == "clear" then
        wipe(KE.errors)
        return KE:Print("errors cleared.")
    end
    if #KE.errors == 0 then return KE:Print("no errors.") end
    for _, e in ipairs(KE.errors) do
        KE:Print(("%s (x%d) %s"):format(date("%H:%M", e.time), e.count, e.message))
    end
end

local COMMANDS = {
    lock = function() KE.List.SetLocked(true) end,
    unlock = function() KE.List.SetLocked(false) end,
    range = function(word)
        if word ~= "on" and word ~= "off" then return KE:Print(HELP:format(KE.Range.YARDS, KorkronEnmityDB.range and "on" or "off")) end
        KE.Range.Set(word == "on")
        if word == "on" then
            KE:Print(("in fights, enemies within %d yards only (your nameplates too, until the fight ends)."):format(KE.Range.YARDS)
                .. (InCombatLockdown() and " From the next fight." or ""))
        else
            KE:Print("every enemy with a nameplate, at your own nameplate distance."
                .. (InCombatLockdown() and " Yours comes back when this fight ends." or ""))
        end
    end,
    probe = function() KE.Probe.Take() end,
    check = function() KE.Probe.Check() end,
    errors = ShowErrors,
}

-- Kor'kron Hub's window (it loads first: ## OptionalDeps) gets the list's two buttons; the name, icon and what it does
-- go too, for a Hub too old to have Enmity in its catalog
if KorkronHub then
    KorkronHub.Register(ADDON_NAME, {
        name = "Enmity", icon = "Interface\\Icons\\Ability_Warrior_Sunder",
        about = "An enmity list for fights: every enemy near you with your threat on it, its health, its cast and a letter your group shares. Click one to target it.",
        buttons = {
            { text = "Move", tooltip = "Show the box to drag the list into place (not in a fight).",
              onClick = function() KE.List.SetLocked(false) end },
            { text = "Lock", tooltip = "Keep the list in place: it shows only in fights.",
              onClick = function() KE.List.SetLocked(true) end },
        },
    })
end

SLASH_KORKRONENMITY1 = "/ke"
SlashCmdList.KORKRONENMITY = function(msg)
    local command, word = strtrim(msg or ""):lower():match("^(%S*)%s*(%S*)")
    local run = COMMANDS[command]
    if run then
        KE.Safe(run, word)
    else
        KE:Print(HELP:format(KE.Range.YARDS, KorkronEnmityDB.range and "on" or "off"))
    end
end
