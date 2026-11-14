-- Kor'kron Enmity: the list. One protected row per nameplate unit (nameplate1 to nameplate40), so a left click targets
-- that enemy and mouseover macros see it. The game's rules: addon code can't show, hide or move protected frames in a
-- fight, so the game's own restricted code does it (LAYOUT, run by the game's unit watch when a row's nameplate unit
-- comes or goes). That code can't tell whether an enemy is fighting you, so every enemy with a nameplate gets a row, and
-- UI/Row.lua dims the ones that aren't in a fight; the nameplate distance (Core/Range.lua) limits how far that goes.
local _, KE = ...

local List = {}
KE.List = List

List.ROWS = 40 -- the game's nameplate units
List.MOVER_ROWS = 5

-- In the game's restricted code, on a row, when the game's unit watch says its nameplate unit came or went (in a fight
-- too). Forever won't take nameplate units in macro conditions (/ke check, 2026-11-14: "exists no" for a unit that
-- exists), so a state driver can't switch rows; the unit watch only asks whether the unit exists, and whether it's a
-- living enemy is asked here. A row turning on gets the next number; the rows stack upward in that order, the first
-- enemy at the bottom, and a row turning off leaves no gap. Only what that code has: frame handles, their attributes,
-- PlayerCanAttack, UnitIsDead.
local LAYOUT = [[
    local header = self:GetFrameRef("header")
    local unit = self:GetAttribute("unit")
    if newstate and PlayerCanAttack(unit) and not UnitIsDead(unit) then
        local n = (header:GetAttribute("count") or 0) + 1
        header:SetAttribute("count", n)
        self:SetAttribute("order", n)
    else
        self:SetAttribute("order", nil)
        self:Hide()
    end
    local step, rows = header:GetAttribute("step"), header:GetAttribute("rows")
    local last, shown = 0, 0
    while true do
        local pick, pickOrder
        for k = 1, rows do
            local order = header:GetFrameRef("row" .. k):GetAttribute("order")
            if order and order > last and (not pickOrder or order < pickOrder) then pick, pickOrder = k, order end
        end
        if not pick then break end
        local r = header:GetFrameRef("row" .. pick)
        r:ClearAllPoints()
        r:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, shown * step)
        r:Show()
        shown, last = shown + 1, pickOrder
    end
]]

local header, mover
local rows = {}
List.rows = rows

local function SavePosition()
    local point, _, relPoint, x, y = header:GetPoint()
    KorkronEnmityDB.point = { point, relPoint, x, y }
end

-- the box shown while the list is unlocked: drag it to move the list (its bottom row's place), then Lock
local function BuildMover()
    mover = CreateFrame("Frame", nil, header)
    mover:SetPoint("BOTTOMLEFT")
    mover:SetSize(KE.Row.WIDTH + KE.Row.GAP + 2 + KE.Row.CAST, List.MOVER_ROWS * (KE.Row.HEIGHT + KE.Row.GAP))
    mover:SetFrameLevel(header:GetFrameLevel() + 10)
    local bg = mover:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    bg:SetVertexColor(0.1, 0.1, 0.1, 0.6)
    local title = mover:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", 0, -10)
    title:SetText("Kor'kron Enmity")
    local hint = mover:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("TOP", title, "BOTTOM", 0, -6)
    hint:SetText("Drag to move. The list grows up from the bottom.")
    local lock = CreateFrame("Button", nil, mover, "UIPanelButtonTemplate")
    lock:SetSize(80, 22)
    lock:SetPoint("BOTTOM", 0, 8)
    lock:SetText("Lock")
    lock:SetScript("OnClick", function() KE.Safe(List.SetLocked, true) end)
    mover:EnableMouse(true)
    mover:RegisterForDrag("LeftButton")
    mover:SetScript("OnDragStart", function()
        if not InCombatLockdown() then header:StartMoving() end
    end)
    mover:SetScript("OnDragStop", function()
        header:StopMovingOrSizing()
        KE.Safe(SavePosition)
    end)
end

function List.Build()
    header = CreateFrame("Frame", "KorkronEnmityList", UIParent, "SecureHandlerBaseTemplate")
    List.header = header
    header:SetSize(KE.Row.WIDTH, KE.Row.HEIGHT)
    local p = KorkronEnmityDB.point
    header:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    header:SetMovable(true)
    header:SetClampedToScreen(true)
    header:SetAttribute("step", KE.Row.HEIGHT + KE.Row.GAP)
    header:SetAttribute("rows", List.ROWS)
    for i = 1, List.ROWS do
        local row = CreateFrame("Button", "KorkronEnmityRow" .. i, header,
            "SecureUnitButtonTemplate, SecureHandlerStateTemplate")
        row.unit = "nameplate" .. i
        row:SetSize(KE.Row.WIDTH, KE.Row.HEIGHT)
        row:SetAttribute("unit", row.unit)
        row:SetAttribute("type1", "target")
        row:RegisterForClicks("AnyUp")
        row:Hide()
        KE.Row.Build(row)
        row:SetFrameRef("header", header)
        row:SetAttribute("_onstate-unitexists", LAYOUT)
        header:SetFrameRef("row" .. i, row)
        rows[i] = row
    end
    -- only once every row exists: a watch runs LAYOUT at once, and LAYOUT looks at all of them
    for _, row in ipairs(rows) do RegisterUnitWatch(row, true) end
    BuildMover()
    List.ApplyLock()
end

-- locked: the list shows only in a fight; unlocked: always, with the box to drag. Neither can change in a fight.
function List.ApplyLock()
    if KorkronEnmityDB.locked then
        mover:Hide()
        RegisterStateDriver(header, "visibility", "[combat] show; hide")
    else
        UnregisterStateDriver(header, "visibility")
        header:Show()
        mover:Show()
    end
end

function List.SetLocked(locked)
    if InCombatLockdown() then
        KE:Print("the list can't be locked or moved in a fight: try again after it.")
        return
    end
    KorkronEnmityDB.locked = locked
    List.ApplyLock()
    KE:Print(locked and "locked: it shows in a fight. /ke unlock to move it."
        or "unlocked: drag the box to move the list, then click Lock.")
end

-- the rows' numbers and letters (Core/Letters.lua), 20 times a second while the list is on screen. A row's letter is
-- kept by its place number from LAYOUT, new each time a row turns on, so a nameplate the game hands to another enemy
-- brings a new letter.
local updater = CreateFrame("Frame")
local elapsed = 0
updater:SetScript("OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed < 0.05 or not header or not header:IsVisible() then return end
    elapsed = 0
    KE.Safe(KE.Letters.Give, rows)
    for _, row in ipairs(rows) do
        if row:IsShown() then KE.Safe(KE.Row.Update, row, KE.Letters.Of(row)) end
    end
end)
