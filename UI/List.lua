local _, KE = ...

local List = {}
KE.List = List

List.ROWS = 40
List.MOVER_ROWS = 5

local KEY_NAME = "KorkronEnmityNext"
local KEY_ACTION = "CLICK " .. KEY_NAME .. ":LeftButton"

BINDING_HEADER_KORKRONENMITY = "Kor'kron Enmity"
_G["BINDING_NAME_" .. KEY_ACTION] = "Target the next enemy in the list"

local LAYOUT = [[
    for k = 1, rows do
        local r = header:GetFrameRef("row" .. k)
        local aim = r:GetAttribute("unit") .. "target"
        if r:GetAttribute("enemy") and not r:GetAttribute("order") and UnitExists(aim) and PlayerCanAssist(aim) then
            local n = (header:GetAttribute("count") or 0) + 1
            header:SetAttribute("count", n)
            r:SetAttribute("order", n)
        end
    end
    local step, last, shown = header:GetAttribute("step"), 0, 0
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

local ROW_CHANGED = [[
    local header, unit = self:GetFrameRef("header"), self:GetAttribute("unit")
    local rows = header:GetAttribute("rows")
    self:SetAttribute("enemy", newstate and PlayerCanAttack(unit) and not UnitIsDead(unit) or nil)
    self:SetAttribute("order", nil)
    self:Hide()
]] .. LAYOUT

local AIM_CHANGED = [[
    if not newstate then return end
    local header = self:GetFrameRef("header")
    local rows = header:GetAttribute("rows")
]] .. LAYOUT

local NEXT = [[
    local header = self:GetFrameRef("header")
    local rows = header:GetAttribute("rows")
]] .. LAYOUT .. [[
    local pick, first
    if header:IsVisible() then
        for k = 1, rows do
            local r = header:GetFrameRef("row" .. k)
            local order = r:GetAttribute("order")
            if order and not UnitIsDead(r:GetAttribute("unit")) then
                if order > (current or 0) and (not pick or order < pick:GetAttribute("order")) then pick = r end
                if not first or order < first:GetAttribute("order") then first = r end
            end
        end
    end
    pick = pick or first
    if pick then
        current = pick:GetAttribute("order")
        self:SetAttribute("type", "target")
        self:SetAttribute("unit", pick:GetAttribute("unit"))
    else
        self:SetAttribute("type", "macro")
        self:SetAttribute("unit", nil)
    end
]]

local CLICKED = [[
    if button == "LeftButton" then current = self:GetAttribute("order") or current end
]]

local header, mover, key
local rows = {}
List.rows = rows

local function SavePosition()
    local point, _, relPoint, x, y = header:GetPoint()
    KorkronEnmityDB.point = { point, relPoint, x, y }
end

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

local tabHeld = false

local function HoldTab()
    local hold = GetBindingAction("TAB") == "TARGETNEARESTENEMY" and not GetBindingKey(KEY_ACTION)
    if hold == tabHeld or InCombatLockdown() then return end
    tabHeld = hold
    if hold then
        SetOverrideBindingClick(key, false, "TAB", KEY_NAME, "LeftButton")
    else
        ClearOverrideBindings(key)
    end
end

local function BuildKey()
    key = CreateFrame("Button", KEY_NAME, nil, "SecureActionButtonTemplate")
    key:RegisterForClicks("AnyDown")
    key:SetAttribute("useOnKeyDown", true)
    key:SetAttribute("macrotext", "/targetenemy")
    SecureHandlerSetFrameRef(key, "header", header)
    SecureHandlerWrapScript(key, "OnClick", header, NEXT)
    for _, row in ipairs(rows) do SecureHandlerWrapScript(row, "OnClick", header, CLICKED) end
    for _, event in ipairs({ "PLAYER_LOGIN", "UPDATE_BINDINGS", "PLAYER_REGEN_ENABLED" }) do
        KE:RegisterEvent(event, HoldTab)
    end
end

function List.Build()
    header = CreateFrame("Frame", "KorkronEnmityList", UIParent, "SecureHandlerStateTemplate")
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
        row:SetAttribute("_onstate-unitexists", ROW_CHANGED)
        row.aim = CreateFrame("Frame", nil, header, "SecureHandlerStateTemplate")
        row.aim:SetAttribute("unit", row.unit .. "target")
        row.aim:SetFrameRef("header", header)
        row.aim:SetAttribute("_onstate-unitexists", AIM_CHANGED)
        header:SetFrameRef("row" .. i, row)
        rows[i] = row
    end
    BuildKey()
    header:SetAttribute("_onstate-fight", "current = nil")
    RegisterStateDriver(header, "fight", "[combat] 1; 0")
    for _, row in ipairs(rows) do
        RegisterUnitWatch(row, true)
        RegisterUnitWatch(row.aim, true)
    end
    BuildMover()
    List.ApplyLock()
end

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
