local _, KE = ...

local Row = {}
KE.Row = Row

Row.HEIGHT = 18
Row.THREAT = 40
Row.LETTER = 16
Row.HEALTH = 170
Row.CAST = 130
Row.GAP = 3
Row.WIDTH = Row.THREAT + Row.LETTER + Row.HEALTH + 2 * Row.GAP
Row.DIM = 0.35

local BAR = "Interface\\TargetingFrame\\UI-StatusBar"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local CAST_COLOR = CreateColor(1, 0.7, 0)
local LOCKED_COLOR = CreateColor(0.55, 0.55, 0.55)

local function Bar(parent, width)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetSize(width, Row.HEIGHT)
    bar:SetStatusBarTexture(BAR)
    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetTexture(WHITE)
    bg:SetVertexColor(0.07, 0.07, 0.07, 1)
    bar.text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.text:SetPoint("LEFT", 4, 0)
    bar.text:SetPoint("RIGHT", -4, 0)
    bar.text:SetJustifyH("LEFT")
    bar.text:SetWordWrap(false)
    return bar
end

local function Outline(parent, around, size, alpha)
    local t = parent:CreateTexture(nil, "BACKGROUND")
    t:SetTexture(WHITE)
    t:SetVertexColor(1, 0.82, 0, alpha)
    t:SetBlendMode("ADD")
    t:SetPoint("TOPLEFT", around, -size, size)
    t:SetPoint("BOTTOMRIGHT", around, size, -size)
    return t
end

function Row.Build(row)
    local c = CreateFrame("Frame", nil, row)
    c:SetAllPoints()
    row.content = c

    c.lead = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    c.pull = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    for _, fs in ipairs({ c.lead, c.pull }) do
        fs:SetPoint("LEFT")
        fs:SetWidth(Row.THREAT)
        fs:SetJustifyH("RIGHT")
    end

    c.letter = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    c.letter:SetPoint("LEFT", Row.THREAT + Row.GAP, 0)
    c.letter:SetWidth(Row.LETTER)
    c.letter:SetJustifyH("CENTER")

    c.health = Bar(c, Row.HEALTH)
    c.health:SetPoint("LEFT", c.letter, "RIGHT", Row.GAP, 0)
    c.health:SetStatusBarColor(0.7, 0.13, 0.11)
    c.glow = { Outline(c, c.health, 2, 0.95), Outline(c, c.health, 4, 0.35) }

    c.cast = Bar(c, Row.CAST)
    c.cast:SetPoint("LEFT", c.health, "RIGHT", Row.GAP + 2, 0)
    c.cast:Hide()
end

local function Percent(fs, value)
    if KE.Known(value) then fs:SetFormattedText("%d%%", value) else fs:SetText("") end
end

local function ShowThreat(c, unit)
    local tanking, _, scaled = UnitDetailedThreatSituation("player", unit)
    if not KE.Known(tanking) then
        c.lead:SetText("")
        c.pull:SetText("")
        return
    end
    Percent(c.lead, UnitThreatPercentageOfLead("player", unit))
    Percent(c.pull, scaled)
    c.lead:SetAlphaFromBoolean(tanking, 1, 0)
    c.pull:SetAlphaFromBoolean(tanking, 0, 1)
end

local function ShowCast(c, unit)
    local _, text, _, startMs, endMs, _, _, locked = UnitCastingInfo(unit)
    if not KE.Known(text) then
        _, text, _, startMs, endMs, _, locked = UnitChannelInfo(unit)
    end
    if not KE.Known(text) then
        c.cast:Hide()
        return
    end
    if not KE.Known(locked) then locked = false end
    c.cast:SetMinMaxValues(startMs, endMs)
    c.cast:SetValue(GetTime() * 1000)
    c.cast.text:SetText(text)
    c.cast:GetStatusBarTexture():SetVertexColorFromBoolean(locked, LOCKED_COLOR, CAST_COLOR)
    c.cast:Show()
end

function Row.Update(row, letter)
    local unit, c = row.unit, row.content
    c:SetAlpha(UnitAffectingCombat(unit) and 1 or Row.DIM)
    c.letter:SetText(letter or "")
    c.health:SetMinMaxValues(0, UnitHealthMax(unit))
    c.health:SetValue(UnitHealth(unit))
    c.health.text:SetText((UnitName(unit)))
    local isTarget = UnitIsUnit(unit, "target")
    for _, t in ipairs(c.glow) do t:SetAlphaFromBoolean(isTarget, 1, 0) end
    ShowThreat(c, unit)
    ShowCast(c, unit)
end
