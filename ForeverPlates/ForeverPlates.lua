-- ForeverPlates: Plater-style enemy nameplates with a threat % above the health bar.
--
-- WoW: Forever runs Midnight's restricted addon API. For enemy units, many values
-- (health, threat, aura timers, cast info, even names) can come back as "secret
-- values": they can be handed straight to widgets (SetValue, SetText,
-- SetFormattedText, SetTexture, ...) but addon code can't compare them or do math
-- on them. Everything below is written to pass secrets through to widgets untouched
-- and only branch on values that are known to be plain.
--
-- All looks come from ForeverPlatesDB, edited through the /fp menu (Config.lua).

local ADDON, ns = ...
local FLAT = "Interface\\Buttons\\WHITE8X8"
local ARROW = "Interface\\AddOns\\" .. ADDON .. "\\media\\arrow.tga"
local FONT_DIR = "Interface\\AddOns\\" .. ADDON .. "\\media\\fonts\\"
local MAX_AURA_ICONS, AURA_GAP = 10, 2

ns.FLAT, ns.ARROW, ns.MAX_AURA_ICONS = FLAT, ARROW, MAX_AURA_ICONS

ns.TEXTURES = {
    { value = "flat",     label = "Flat",     path = FLAT },
    { value = "blizzard", label = "Blizzard", path = "Interface\\TargetingFrame\\UI-StatusBar" },
    { value = "raid",     label = "Raid",     path = "Interface\\RaidFrame\\Raid-Bar-Hp-Fill" },
    { value = "glossy",   label = "Glossy",   path = "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar" },
}
-- Fonts that ship with the game, plus free fonts bundled in media/fonts
-- (SIL Open Font License, see media/fonts/licenses).
local GAME_FONTS = {
    { value = "arialn",   label = "Arial Narrow",  path = "Fonts\\ARIALN.TTF" },
    { value = "friz",     label = "Friz Quadrata", path = "Fonts\\FRIZQT__.TTF" },
    { value = "morpheus", label = "Morpheus",      path = "Fonts\\MORPHEUS.TTF" },
    { value = "skurri",   label = "Skurri",        path = "Fonts\\SKURRI.TTF" },
}
local BUNDLED_FONTS = {
    { value = "montserrat", label = "Montserrat Bold",       path = FONT_DIR .. "Montserrat-Bold.ttf" },
    { value = "montsemi",   label = "Montserrat Semibold",   path = FONT_DIR .. "Montserrat-SemiBold.ttf" },
    { value = "poppins",    label = "Poppins Bold",          path = FONT_DIR .. "Poppins-Bold.ttf" },
    { value = "rubik",      label = "Rubik Bold",            path = FONT_DIR .. "Rubik-Bold.ttf" },
    { value = "nunito",     label = "Nunito ExtraBold",      path = FONT_DIR .. "Nunito-ExtraBold.ttf" },
    { value = "robotocond", label = "Roboto Condensed Bold", path = FONT_DIR .. "RobotoCondensed-Bold.ttf" },
    { value = "oswald",     label = "Oswald Semibold",       path = FONT_DIR .. "Oswald-SemiBold.ttf" },
    { value = "bebas",      label = "Bebas Neue",            path = FONT_DIR .. "BebasNeue-Regular.ttf" },
}

-- Nameplate text fonts
ns.FONTS = {}
for _, f in ipairs(GAME_FONTS) do ns.FONTS[#ns.FONTS + 1] = f end
for _, f in ipairs(BUNDLED_FONTS) do ns.FONTS[#ns.FONTS + 1] = f end

-- Font for the damage numbers that float up from mobs (the game's own combat text).
-- "bold" and "semibold" keep the values earlier versions saved.
ns.DAMAGE_FONTS = {
    { value = "bold",     label = "Montserrat Bold",     path = FONT_DIR .. "Montserrat-Bold.ttf" },
    { value = "semibold", label = "Montserrat Semibold", path = FONT_DIR .. "Montserrat-SemiBold.ttf" },
}
for i = 3, #BUNDLED_FONTS do ns.DAMAGE_FONTS[#ns.DAMAGE_FONTS + 1] = BUNDLED_FONTS[i] end
ns.DAMAGE_FONTS[#ns.DAMAGE_FONTS + 1] = { value = "default", label = "WoW default" }
for _, f in ipairs(GAME_FONTS) do ns.DAMAGE_FONTS[#ns.DAMAGE_FONTS + 1] = f end

ns.OUTLINES = {
    { value = "OUTLINE",      label = "Outline" },
    { value = "THICKOUTLINE", label = "Thick outline" },
    { value = "",             label = "None" },
}

function ns.Lookup(list, value)
    for _, o in ipairs(list) do
        if o.value == value then return o end
    end
    return list[1]
end

ns.DEFAULTS = {
    -- General
    scale = 1.0,
    width = 150,
    height = 16,
    texture = "flat",
    font = "arialn",
    fontSize = 10,
    outline = "OUTLINE",
    damageFont = "bold",
    -- Health
    showName = true,
    lastName = "game",     -- "game": as the game shows it | "always" | "never"
    showLevel = true,      -- level before the name (enemies)
    friendlyLevel = false, -- also on friendly nameplates
    levelColor = "white",  -- "white" | "gold" | "difficulty" (brightened)
    healthFormat = "both", -- "both" | "percent" | "value" | "none"
    -- Target
    targetBorder = true,
    targetArrows = true,
    targetScale = 1.0,
    nonTargetAlpha = 1.0,
    -- Threat
    showThreat = true,
    threatColors = true,   -- colour the health bar by threat situation
    role = "auto",         -- "auto" | "tank" | "dps"
    threatPos = "left",    -- "left" | "center" | "right"
    threatSize = 10,
    -- Debuffs
    showAuras = true,
    showBuffs = true,      -- buffs on enemies (the game's buff icons)
    showAllyBuffs = true,  -- buffs on allies (drawn by ForeverPlates)
    buffSide = "left",     -- buffs opposite the debuffs by default
    friendlyBuffs = "all", -- on allies: "all" buffs or only "mine"
    auraSource = "game",   -- "game": borrow the game's own debuff icons | "addon": read debuffs ourselves
    auraMax = 5,
    auraWidth = 22,
    auraHeight = 16,
    auraSide = "right",    -- "right" | "center" | "left"
    auraTimerSize = 11,
    auraStacks = true,
    -- Cast bar
    showCast = true,
    castHeight = 10,
    castIcon = true,
    castText = true,
    -- Visibility
    alwaysShowPlates = true, -- turns on the game's "Always Show Nameplates"
    showEnemyPlayers = true, -- off: no nameplates on enemy players, only mobs
    colorTotems = true,    -- own bar colour for totems
    totemMaxHealth = 30,   -- mobs with this much max health or less count as totems (0 = off)
    greyTapped = true,     -- grey bar when someone outside your group has the tag
    -- Friendly
    styleFriendly = true,       -- ForeverPlates bars on friendly players/NPCs
    showFriendlyPlates = true,  -- turn on the game's friendly nameplates
    friendlyNPCs = false,       -- include friendly NPCs (off: players only)
    friendlyScale = 1.0,
    friendlyWho = "everyone", -- "everyone" | "group": only party/raid members
    -- Action bars
    hideEmptyButtons = true,
    hideEmptyBar1 = false, -- Action Bar 1 (main bar) keeps its empty slots showing
    hideEmptyBar2 = true,
    hideEmptyBar3 = true,
    hideEmptyBar4 = true,
    hideEmptyBar5 = true,
    hideEmptyBar6 = true,
    hideEmptyBar7 = true,
    hideEmptyBar8 = true,
    -- Raid marker
    showRaid = true,
    raidSize = 18,
    colors = {
        hostile    = { 0.85, 0.13, 0.13 },
        neutral    = { 0.95, 0.85, 0.10 },
        friendly   = { 0.20, 0.80, 0.20 },
        tapped     = { 0.50, 0.50, 0.50 },
        totem      = { 0.10, 0.80, 0.70 },
        dpsWarn    = { 1.00, 0.55, 0.00 }, -- you're above the tank, about to pull
        dpsAggro   = { 0.60, 0.40, 1.00 }, -- you have aggro
        tankSolid  = { 0.25, 0.55, 1.00 }, -- securely tanking
        tankLosing = { 1.00, 0.55, 0.00 }, -- tanking, but someone is close
        tankLost   = { 1.00, 0.10, 0.40 }, -- someone else has it
        cast       = { 1.00, 0.75, 0.10 },
        castLocked = { 0.55, 0.55, 0.55 },
        target     = { 1.00, 1.00, 1.00 },
    },
}

local db
local function issecret(v) return issecretvalue ~= nil and issecretvalue(v) or false end
local plates = {}        -- plate -> our frame
local hiddenUF = setmetatable({}, { __mode = "k" }) -- Blizzard UnitFrames we hide
local hookedUF = setmetatable({}, { __mode = "k" })

-- A value is only usable in Lua logic if it isn't secret.
local function isNil(v) return not issecret(v) and v == nil end

-- /fp debug prints what happens to each nameplate (throttled so it can't spam).
local lastDebug = {}
function ns.Debug(...)
    if not (db and db.debug) then return end
    local parts = {}
    for i = 1, select("#", ...) do
        local v = select(i, ...)
        parts[#parts + 1] = issecret(v) and "<secret>" or tostring(v)
    end
    local msg = table.concat(parts, " ")
    local now = GetTime()
    if lastDebug[msg] and now - lastDebug[msg] < 10 then return end
    lastDebug[msg] = now
    print("|cff9966ffForeverPlates debug:|r " .. msg)
end

local function C(key)
    local c = db.colors[key] or ns.DEFAULTS.colors[key]
    return c[1], c[2], c[3]
end
ns.C = C

--------------------------------------------------------------------------------
-- Saved settings
--------------------------------------------------------------------------------

local function CopyDefaults(src, dst)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            CopyDefaults(v, dst[k])
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

local function InitDB()
    ForeverPlatesDB = ForeverPlatesDB or {}
    db = ForeverPlatesDB
    db.maxAuras = nil -- replaced by auraMax
    if db.friendlyBuffs == "off" then -- older versions: "Off" was a choice, now a checkbox
        db.friendlyBuffs, db.showAllyBuffs = "all", false
    end
    CopyDefaults(ns.DEFAULTS, db)
    ns.db = db
end

function ns.ResetDB()
    wipe(ForeverPlatesDB)
    CopyDefaults(ns.DEFAULTS, ForeverPlatesDB)
end

--------------------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------------------

local function IsEnemy(unit)
    local ok, r = pcall(function() return UnitCanAttack("player", unit) and true or false end)
    if ok then return r end
    ok, r = pcall(function() return not UnitIsFriend("player", unit) end)
    if ok then return r end
    return true -- can't tell: style it
end

local function IsTankRole()
    if db.role == "tank" then return true end
    if db.role == "dps" then return false end
    local ok, role = pcall(UnitGroupRolesAssigned, "player")
    if ok and not issecret(role) and role == "TANK" then return true end
    -- solo or no role assigned: use the spec's role where the game has specs
    local okS, specRole = pcall(function() return GetSpecializationRole(GetSpecialization()) end)
    return okS and not issecret(specRole) and specRole == "TANK" or false
end

local function SetFontStyle(fs, size)
    fs:SetFont(ns.Lookup(ns.FONTS, db.font).path, size, db.outline)
end

local function NewText(parent, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(ns.FONTS[1].path, 10, "OUTLINE")
    -- Outline only: a drop shadow makes the text look lower than the bar's middle
    fs:SetShadowOffset(0, 0)
    fs:SetJustifyH(justify or "LEFT")
    fs:SetJustifyV("MIDDLE")
    fs:SetWordWrap(false)
    return fs
end

local function NewBorder(parent, size, r, g, b)
    local border = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    border:SetPoint("TOPLEFT", -size, size)
    border:SetPoint("BOTTOMRIGHT", size, -size)
    border:SetBackdrop({ edgeFile = FLAT, edgeSize = size })
    border:SetBackdropBorderColor(r, g, b, 1)
    border:SetFrameLevel(parent:GetFrameLevel() + 2)
    return border
end

local function NewBar(parent)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetStatusBarTexture(FLAT)
    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.05, 0.05, 0.05, 0.85)
    bar.bg = bg
    bar.border = NewBorder(bar, 1, 0, 0, 0)
    return bar
end

--------------------------------------------------------------------------------
-- Blizzard plate hiding
--------------------------------------------------------------------------------

local function HideBlizzard(plate)
    local uf = plate.UnitFrame
    if not uf or (uf.IsForbidden and uf:IsForbidden()) then return end
    hiddenUF[uf] = true
    uf:SetAlpha(0)
    if not hookedUF[uf] then
        hookedUF[uf] = true
        hooksecurefunc(uf, "SetAlpha", function(self, a)
            if hiddenUF[self] and a ~= 0 then self:SetAlpha(0) end
        end)
    end
end

local function ShowBlizzard(plate)
    local uf = plate.UnitFrame
    if not uf or not hiddenUF[uf] then return end
    hiddenUF[uf] = nil
    if not (uf.IsForbidden and uf:IsForbidden()) then uf:SetAlpha(1) end
end

--------------------------------------------------------------------------------
-- Borrowing the game's own debuff icons
--------------------------------------------------------------------------------
-- Forever doesn't let addons read enemy debuffs in combat, but the game's own
-- nameplate still draws them. So we take that debuff frame, move it onto our
-- plate (above the health bar), and give it back when the plate is released.

local AURA_KEYS = { "AurasFrame", "BuffFrame", "DebuffFrame", "BuffsFrame", "aurasFrame" }
local borrowedBy = setmetatable({}, { __mode = "k" }) -- game aura frame -> our frame
local lent = setmetatable({}, { __mode = "k" })       -- our frame -> { af, from, points }
local hookedAura = setmetatable({}, { __mode = "k" })
local anchoring = false

local function FindGameAuraFrame(uf)
    for _, k in ipairs(AURA_KEYS) do
        local ok, v = pcall(function() return uf[k] end)
        if ok and type(v) == "table" and v.SetParent then return v, k end
    end
    local found, key
    pcall(function()
        for k, v in pairs(uf) do
            if type(k) == "string" and type(v) == "table" and v.SetParent then
                local l = k:lower()
                if l:find("aura") or l:find("buff") then found, key = v, k; return end
            end
        end
    end)
    return found, key
end
ns.FindGameAuraFrame = FindGameAuraFrame

-- The game's debuff frame is a holder: the icons sit in one or more rows inside
-- it (debuffs, buffs, crowd control...), and those rows are positioned relative
-- to the game's own health bar, not to the holder. So we find the rows that hold
-- visible icons and move each row, measuring the icons themselves because a row
-- can be wider than the icons packed at one end of it.

local rowOwner = setmetatable({}, { __mode = "k" }) -- row frame -> holder frame

local function IsIcon(c, holderScale)
    local l, r = c:GetLeft(), c:GetRight()
    local cs = c:GetEffectiveScale()
    return l and r and cs and (r - l) * cs < 80 * holderScale
end

local function VisibleIcons(frame, holderScale)
    local icons = {}
    for _, c in ipairs({ frame:GetChildren() }) do
        if c:IsShown() and IsIcon(c, holderScale) then icons[#icons + 1] = c end
    end
    return icons
end

-- Rows = the lists inside the game's debuff holder that have icons in them.
-- On Forever the holder (AurasFrame) is 0x0 and holds DebuffListFrame,
-- BuffListFrame and CrowdControlListFrame; each list shrinks to fit its icons.
local ROW_KEYS = { "DebuffListFrame", "BuffListFrame", "CrowdControlListFrame" }

local function HasShownChild(fr)
    for _, c in ipairs({ fr:GetChildren() }) do
        if c:IsShown() then return true end
    end
    return false
end

local function FindIconRows(af)
    local rows = {}
    for _, k in ipairs(ROW_KEYS) do
        local ok, r = pcall(function() return af[k] end)
        if ok and type(r) == "table" and r.GetChildren and r:IsShown() and HasShownChild(r) then
            rows[#rows + 1] = r
        end
    end
    if #rows > 0 then return rows end
    -- other layouts: any shown child of the holder that has shown children
    for _, c in ipairs({ af:GetChildren() }) do
        if c:IsShown() and HasShownChild(c) then rows[#rows + 1] = c end
    end
    if #rows == 0 and HasShownChild(af) then rows[1] = af end
    return rows
end
ns.FindIconRows = FindIconRows

-- Where a row's visible icons sit inside it, in the row's own units:
-- offset of the first icon from the row's left, total width, offset from its bottom.
local function MeasureRow(row)
    local rl, rb, rs = row:GetLeft(), row:GetBottom(), row:GetEffectiveScale()
    if not (rl and rb and rs and rs > 0) then return end
    local minL, maxR, minB
    for _, c in ipairs(VisibleIcons(row, rs)) do
        local cs = c:GetEffectiveScale()
        local l, r, b = c:GetLeft() * cs / rs, c:GetRight() * cs / rs, (c:GetBottom() or rb) * cs / rs
        minL = math.min(minL or l, l)
        maxR = math.max(maxR or r, r)
        minB = math.min(minB or b, b)
    end
    if not minL then return end
    return minL - rl, maxR - minL, minB - rb
end
ns.MeasureRow = MeasureRow

local AnchorGameAuras
local AnchorGameAurasSoon

local function WatchRow(row, af, loan)
    if row == af then return end
    rowOwner[row] = af
    if not loan.rowPoints[row] then
        local pts = {}
        pcall(function()
            for i = 1, row:GetNumPoints() do pts[i] = { row:GetPoint(i) } end
        end)
        loan.rowPoints[row] = pts
    end
    if not hookedAura[row] then
        hookedAura[row] = true
        -- the game lays its rows out again on every aura change: put them back
        hooksecurefunc(row, "SetPoint", function(self)
            local holder = rowOwner[self]
            local owner = holder and borrowedBy[holder]
            if owner and not anchoring then AnchorGameAuras(holder, owner) end
        end)
        -- a new aura makes a row grow without moving it, so the rows next to it
        -- (debuffs beside crowd control, e.g. Moonfire beside Entangling Roots) must move
        pcall(row.HookScript, row, "OnSizeChanged", function(self)
            local holder = rowOwner[self]
            local owner = holder and borrowedBy[holder]
            if owner and not anchoring then AnchorGameAurasSoon(holder, owner) end
        end)
        if type(row.Layout) == "function" then
            pcall(hooksecurefunc, row, "Layout", function(self)
                local holder = rowOwner[self]
                local owner = holder and borrowedBy[holder]
                if owner and not anchoring then AnchorGameAurasSoon(holder, owner) end
            end)
        end
    end
end

local function NoteAnchorError(what, err)
    ns.lastAnchorError = what .. ": " .. tostring(err)
    ns.Debug("debuff anchor failed -", ns.lastAnchorError)
end

-- Places one row. First try lining up the icons we can measure; if Forever hides
-- their positions, pin the row by its edge instead (the lists shrink to fit their
-- icons, so the edge is where the icons end).
local function PlaceRow(row, f, used, side, lift, prev)
    local okM, left, width, bottom = pcall(MeasureRow, row)
    if okM and left and not issecret(left) and not issecret(width) and not issecret(bottom) then
        local k = f.health:GetEffectiveScale() / row:GetEffectiveScale()
        local y = (2 + lift) * k - bottom
        row:ClearAllPoints()
        if side == "left" then
            row:SetPoint("BOTTOMLEFT", f.health, "TOPLEFT", -left + used, y)
        elseif side == "center" then
            row:SetPoint("BOTTOMLEFT", f.health, "TOP", -left - width / 2 + used, y)
        else -- right: the last icon flush with the bar's right edge
            row:SetPoint("BOTTOMLEFT", f.health, "TOPRIGHT", -left - width - used, y)
        end
        return width + 2 * k
    end
    if not okM then NoteAnchorError("measure", left) end
    row:ClearAllPoints()
    local okW, w = pcall(row.GetWidth, row)
    w = okW and not issecret(w) and w or 0
    if prev then
        -- can't measure: line it up against the row before it, edge to edge
        if side == "right" then
            row:SetPoint("BOTTOMRIGHT", prev, "BOTTOMLEFT", -2, 0)
        else
            row:SetPoint("BOTTOMLEFT", prev, "BOTTOMRIGHT", 2, 0)
        end
        return w + 2, true
    end
    local okK, k = pcall(function() return f.health:GetEffectiveScale() / row:GetEffectiveScale() end)
    k = okK and not issecret(k) and k and k > 0 and k or 1
    local y = (2 + lift) * k
    if side == "left" then
        row:SetPoint("BOTTOMLEFT", f.health, "TOPLEFT", used, y)
    elseif side == "center" then
        row:SetPoint("BOTTOM", f.health, "TOP", used, y)
    else
        row:SetPoint("BOTTOMRIGHT", f.health, "TOPRIGHT", -used, y)
    end
    return w + 2, true
end

-- The Icon width/height sliders also size the game's own icons: each icon is
-- resized (its picture cropped to fit, like ours), then the game's row lays
-- them out again so they sit side by side at the new size.
local gameIconSize = setmetatable({}, { __mode = "k" }) -- icon -> its original { w, h }

local function SizeGameIcons(row)
    local w, h = db.auraWidth, db.auraHeight
    local changed = false
    for _, c in ipairs({ row:GetChildren() }) do
        local okS, cw, ch = pcall(function() return c:GetWidth(), c:GetHeight() end)
        if okS and not issecret(cw) and not issecret(ch) and cw and ch and cw > 0 and cw < 80 then
            if not gameIconSize[c] then gameIconSize[c] = { cw, ch } end
            if math.abs(cw - w) > 0.01 or math.abs(ch - h) > 0.01 then
                if pcall(c.SetSize, c, w, h) then changed = true end
            end
            local icon = c.Icon or c.icon
            if type(icon) == "table" and icon.SetTexCoord then
                pcall(function()
                    icon:ClearAllPoints()
                    icon:SetPoint("TOPLEFT", c, "TOPLEFT", 1, -1)
                    icon:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -1, 1)
                    -- crop the square picture to the icon's shape so it isn't squashed
                    local crop = math.max(0, (1 - math.min(1, h / w)) / 2) * 0.84
                    local cropX = math.max(0, (1 - math.min(1, w / h)) / 2) * 0.84
                    icon:SetTexCoord(0.08 + cropX, 0.92 - cropX, 0.08 + crop, 0.92 - crop)
                end)
            end
        end
    end
    if changed and type(row.Layout) == "function" then pcall(row.Layout, row) end
end

AnchorGameAuras = function(af, f)
    anchoring = true
    local ok, err = pcall(function()
        af:ClearAllPoints()
        af:SetPoint("BOTTOMLEFT", f.health, "TOPLEFT", 0, 2)
        af:SetAlpha(1) -- shown/hidden per row below
    end)
    if not ok then NoteAnchorError("holder", err) end
    local okR, rows = pcall(FindIconRows, af)
    if not okR then
        NoteAnchorError("find rows", rows)
        rows = {}
    end
    -- Buffs get their own side; debuffs and crowd control share the debuff side.
    -- A row on the same side as the threat % sits just above it.
    local okB, buffRow = pcall(function() return af.BuffListFrame end)
    buffRow = okB and buffRow or nil
    local threatSide = (db.showThreat and not f.friendly) and db.threatPos or nil
    local loan, used, edgeRow = lent[f], { }, { }
    for _, row in ipairs(rows) do
        if loan then
            local okW, errW = pcall(WatchRow, row, af, loan)
            if not okW then NoteAnchorError("watch row", errW) end
        end
        pcall(SizeGameIcons, row)
        local isBuff = row == buffRow
        local side = isBuff and db.buffSide or db.auraSide
        local lift = (side == threatSide) and (db.threatSize + 4) or 0
        pcall(row.SetAlpha, row, (isBuff and db.showBuffs and not f.friendly or (not isBuff and db.showAuras)) and 1 or 0)
        local okP, step, byEdge = pcall(PlaceRow, row, f, used[side] or 0, side, lift, edgeRow[side])
        if okP then
            used[side] = (used[side] or 0) + step
            if byEdge then edgeRow[side] = row end
        else
            NoteAnchorError("place row", step)
        end
    end
    anchoring = false
end

-- The game lays its icons out after its own aura update, which can run after ours,
-- so line them up again on the next frame too.
AnchorGameAurasSoon = function(af, f)
    AnchorGameAuras(af, f)
    C_Timer.After(0, function()
        if borrowedBy[af] == f then AnchorGameAuras(af, f) end
    end)
    C_Timer.After(0.1, function()
        if borrowedBy[af] == f then AnchorGameAuras(af, f) end
    end)
end

local function ReturnGameAuras(f)
    local loan = lent[f]
    if not loan then return end
    lent[f] = nil
    local af = loan.af
    borrowedBy[af] = nil
    anchoring = true
    pcall(function()
        af:SetParent(loan.from)
        af:ClearAllPoints()
        for _, pt in ipairs(loan.points) do af:SetPoint(unpack(pt)) end
        af:SetAlpha(1)
        for row, pts in pairs(loan.rowPoints) do
            rowOwner[row] = nil
            for icon, size in pairs(gameIconSize) do
                if icon:GetParent() == row then
                    pcall(icon.SetSize, icon, size[1], size[2])
                    gameIconSize[icon] = nil
                end
            end
            if type(row.Layout) == "function" then pcall(row.Layout, row) end
            row:ClearAllPoints()
            for _, pt in ipairs(pts) do row:SetPoint(unpack(pt)) end
        end
    end)
    anchoring = false
end

local function BorrowGameAuras(f, plate)
    if db.auraSource ~= "game" or f.nameOnly then ReturnGameAuras(f); return end
    local uf = plate.UnitFrame
    if not uf or lent[f] then return end
    local af, key = FindGameAuraFrame(uf)
    if not af then
        ns.Debug("no game debuff frame found on", f.unit)
        return
    end
    -- remember where it was so it can go back
    local points = {}
    pcall(function()
        for i = 1, af:GetNumPoints() do points[i] = { af:GetPoint(i) } end
    end)
    lent[f] = { af = af, from = uf, points = points, rowPoints = {} }
    borrowedBy[af] = f
    if not hookedAura[af] then
        hookedAura[af] = true
        -- the game re-anchors or re-parents it now and then: put it back on our plate
        hooksecurefunc(af, "SetPoint", function(self)
            local owner = borrowedBy[self]
            if owner and not anchoring then AnchorGameAuras(self, owner) end
        end)
        hooksecurefunc(af, "SetParent", function(self, parent)
            local owner = borrowedBy[self]
            if owner and not anchoring and parent ~= owner then
                anchoring = true
                pcall(self.SetParent, self, owner)
                anchoring = false
                AnchorGameAuras(self, owner)
            end
        end)
    end
    anchoring = true
    pcall(af.SetParent, af, f)
    anchoring = false
    AnchorGameAurasSoon(af, f)
    ns.Debug("using the game's debuff icons (" .. key .. ") on", f.unit)
end

--------------------------------------------------------------------------------
-- Frame construction (widgets only; sizes, fonts and anchors come from ApplyLayout)
--------------------------------------------------------------------------------

local function NewAuraIcon(f)
    local a = CreateFrame("Frame", nil, f)
    a.icon = a:CreateTexture(nil, "ARTWORK")
    a.icon:SetAllPoints()
    a.icon:SetTexCoord(0.08, 0.92, 0.2, 0.8)
    a.border = NewBorder(a, 1, 0, 0, 0)
    a.cd = CreateFrame("Cooldown", nil, a, "CooldownFrameTemplate")
    a.cd:SetAllPoints()
    a.cd:SetDrawEdge(false)
    a.cd:SetDrawSwipe(true)
    a.cd:SetReverse(true)
    a.cd:SetHideCountdownNumbers(false)
    local cdText = a.cd:GetRegions()
    if cdText and cdText.SetFont then
        a.cdText = cdText
        cdText:ClearAllPoints()
        cdText:SetPoint("CENTER", a, "CENTER", 1, 0)
        cdText:SetJustifyV("MIDDLE")
    end
    a.count = NewText(a, "RIGHT")
    a.count:SetPoint("BOTTOMRIGHT", 1, -1)
    a.count:SetParent(a.border) -- above the cooldown swipe
    a:Hide()
    return a
end

function ns.CreatePlateFrame(parent)
    local f = CreateFrame("Frame", nil, parent)
    f.nameOnly, f.friendly = false, false
    f:SetPoint("CENTER", parent, "CENTER", 0, 0)
    f:EnableMouse(false)

    local hp = NewBar(f)
    hp:SetPoint("CENTER")
    f.health = hp
    f.level = NewText(hp, "LEFT")
    f.name = NewText(hp, "LEFT")
    f.hpText = NewText(hp, "RIGHT")

    -- Target highlight: border + chevrons either side (Plater style)
    f.targetBorder = NewBorder(hp, 2, 1, 1, 1)
    f.targetBorder:Hide()
    f.arrowL = hp:CreateTexture(nil, "OVERLAY")
    f.arrowL:SetTexture(ARROW)
    f.arrowR = hp:CreateTexture(nil, "OVERLAY")
    f.arrowR:SetTexture(ARROW)
    f.arrowR:SetTexCoord(1, 0, 0, 1) -- mirrored, points left
    f.arrowL:Hide(); f.arrowR:Hide()

    f.threat = NewText(f, "LEFT")
    f.threat:Hide()

    -- Totem tint: drawn over the health fill when the game hides a mob's max health
    -- but a colour curve says it's low enough to be a totem (see TotemTint)
    f.totemTint = hp:CreateTexture(nil, "ARTWORK", nil, 7)
    f.totemTint:SetTexture(FLAT)
    f.totemTint:SetAllPoints(hp:GetStatusBarTexture())
    f.totemTint:Hide()

    f.raid = hp:CreateTexture(nil, "OVERLAY")
    f.raid:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    f.raid:Hide()

    f.auras, f.buffIcons = {}, {}
    for i = 1, MAX_AURA_ICONS do
        f.auras[i] = NewAuraIcon(f)
        f.buffIcons[i] = NewAuraIcon(f)
    end

    local cb = NewBar(f)
    cb.icon = cb:CreateTexture(nil, "OVERLAY")
    cb.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    cb.text = NewText(cb, "LEFT")
    cb.text:SetPoint("TOPLEFT", 3, 0)
    cb.text:SetPoint("BOTTOMRIGHT", -3, 0)
    cb:Hide()
    f.cast = cb

    ns.ApplyLayout(f)
    return f
end

-- Positions the first `shown` aura icons according to the debuff settings.
function ns.LayoutAuraRow(f, shown, icons, side, lift)
    icons, side, lift = icons or f.auras, side or db.auraSide, lift or 0
    local w = db.auraWidth
    local rowW = shown * w + math.max(shown - 1, 0) * AURA_GAP
    for i = 1, shown do
        local a, step = icons[i], (i - 1) * (w + AURA_GAP)
        a:ClearAllPoints()
        if side == "left" then
            a:SetPoint("BOTTOMLEFT", f.health, "TOPLEFT", step, 2 + lift)
        elseif side == "center" then
            a:SetPoint("BOTTOMLEFT", f.health, "TOP", -rowW / 2 + step, 2 + lift)
        else -- right: anchored to the right edge, growing leftwards
            a:SetPoint("BOTTOMRIGHT", f.health, "TOPRIGHT", -step, 2 + lift)
        end
    end
end

-- Level shows on enemies, and on allies only if asked for
function ns.WantsLevel(f)
    return db.showLevel and not f.nameOnly and (not f.friendly or db.friendlyLevel) and true or false
end

-- Name-only plates (allies outside your group in group-only mode): just the
-- name in class colour, centred, with no bar, health text, auras or cast bar.
function ns.ApplyNameOnly(f)
    local on = f.nameOnly and true or false
    local hp = f.health
    pcall(function() hp:GetStatusBarTexture():SetAlpha(on and 0 or 1) end)
    if hp.bg then hp.bg:SetShown(not on) end
    if hp.border then hp.border:SetShown(not on) end
    ns.AnchorName(f)
    if on then
        f.hpText:Hide(); f.level:Hide(); f.threat:Hide(); f.cast:Hide(); f.targetBorder:Hide()
        for _, a in ipairs(f.auras) do a:Hide() end
        for _, a in ipairs(f.buffIcons or {}) do a:Hide() end
        f.name:SetJustifyH("CENTER")
        pcall(function() f.name:SetTextColor(ns.ReactionColor(f.unit, true)) end)
    else
        f.hpText:SetShown(db.healthFormat ~= "none")
        f.name:SetJustifyH("LEFT")
        f.name:SetTextColor(1, 1, 1)
    end
end

-- The name starts after the level when the level is shown, else at the bar's edge
function ns.AnchorName(f)
    f.name:ClearAllPoints()
    if f.nameOnly then
        f.name:SetPoint("TOPLEFT", f.health, "TOPLEFT", 0, 0)
        f.name:SetPoint("BOTTOMRIGHT", f.health, "BOTTOMRIGHT", 0, 0)
        return
    end
    if ns.WantsLevel(f) then
        f.name:SetPoint("TOPLEFT", f.level, "TOPRIGHT", 3, 0)
    else
        f.name:SetPoint("TOPLEFT", f.health, "TOPLEFT", 3, 0)
    end
    -- right edge: up to the health text, or the bar's edge when that's hidden
    if db.healthFormat == "none" then
        f.name:SetPoint("BOTTOMRIGHT", f.health, "BOTTOMRIGHT", -3, 0)
    else
        f.name:SetPoint("BOTTOMRIGHT", f.hpText, "BOTTOMLEFT", -4, 0)
    end
end

function ns.ApplyLayout(f)
    local w, h, fs = db.width, db.height, db.fontSize
    local hp, cb = f.health, f.cast
    local tex = ns.Lookup(ns.TEXTURES, db.texture).path

    f:SetSize(w, h)
    hp:SetSize(w, h)
    hp:SetStatusBarTexture(tex)
    if f.totemTint then
        f.totemTint:SetTexture(tex)
        f.totemTint:ClearAllPoints()
        f.totemTint:SetAllPoints(hp:GetStatusBarTexture())
    end

    -- Text boxes span the bar's full height so the text is centred vertically
    SetFontStyle(f.name, fs)
    SetFontStyle(f.hpText, fs)
    f.level:SetFont(FONT_DIR .. "Montserrat-Bold.ttf", fs, "OUTLINE") -- bold, easy to read
    -- Level sits at the left inside the bar, sized to its text; the name follows it
    f.level:ClearAllPoints()
    f.level:SetPoint("TOPLEFT", hp, "TOPLEFT", 3, 0)
    f.level:SetPoint("BOTTOMLEFT", hp, "BOTTOMLEFT", 3, 0)
    f.level:SetShown(ns.WantsLevel(f))
    -- Health text sits on the right; the name fills the space up to it and gets
    -- cut off with "..." instead of running into the numbers.
    f.hpText:ClearAllPoints()
    f.hpText:SetPoint("TOPRIGHT", hp, "TOPRIGHT", -3, 0)
    f.hpText:SetPoint("BOTTOMRIGHT", hp, "BOTTOMRIGHT", -3, 0)
    f.hpText:SetShown(db.healthFormat ~= "none")
    ns.AnchorName(f)
    f.name:SetShown(db.showName)

    f.targetBorder:SetBackdropBorderColor(C("target"))
    f.arrowL:SetSize(h + 6, h + 6)
    f.arrowL:ClearAllPoints()
    f.arrowL:SetPoint("RIGHT", hp, "LEFT", -3, 0)
    f.arrowR:SetSize(h + 6, h + 6)
    f.arrowR:ClearAllPoints()
    f.arrowR:SetPoint("LEFT", hp, "RIGHT", 3, 0)
    f.arrowL:SetVertexColor(C("target"))
    f.arrowR:SetVertexColor(C("target"))

    SetFontStyle(f.threat, db.threatSize)
    f.threat:ClearAllPoints()
    if db.threatPos == "right" then
        f.threat:SetPoint("BOTTOMRIGHT", hp, "TOPRIGHT", 0, 3)
        f.threat:SetJustifyH("RIGHT")
    elseif db.threatPos == "center" then
        f.threat:SetPoint("BOTTOM", hp, "TOP", 0, 3)
        f.threat:SetJustifyH("CENTER")
    else
        f.threat:SetPoint("BOTTOMLEFT", hp, "TOPLEFT", 0, 3)
        f.threat:SetJustifyH("LEFT")
    end

    f.raid:SetSize(db.raidSize, db.raidSize)
    f.raid:ClearAllPoints()
    f.raid:SetPoint("BOTTOM", hp, "TOP", 0, db.auraHeight + 6) -- above the debuff row

    local allIcons = {}
    for _, a in ipairs(f.auras) do allIcons[#allIcons + 1] = a end
    for _, a in ipairs(f.buffIcons or {}) do allIcons[#allIcons + 1] = a end
    for _, a in ipairs(allIcons) do
        a:SetSize(db.auraWidth, db.auraHeight)
        if a.cdText then SetFontStyle(a.cdText, db.auraTimerSize) end
        SetFontStyle(a.count, math.max(fs - 1, 6))
        a.count:SetShown(db.auraStacks)
    end

    cb:SetSize(w, db.castHeight)
    cb:ClearAllPoints()
    cb:SetPoint("TOP", hp, "BOTTOM", 0, -3)
    cb:SetStatusBarTexture(tex)
    cb.icon:SetSize(db.castHeight + 4, db.castHeight + 4)
    cb.icon:ClearAllPoints()
    cb.icon:SetPoint("RIGHT", cb, "LEFT", -2, 0)
    cb.icon:SetShown(db.castIcon)
    SetFontStyle(cb.text, math.max(fs - 1, 6))
    cb.text:SetShown(db.castText)
end

--------------------------------------------------------------------------------
-- Updates
--------------------------------------------------------------------------------

-- Totems are their own creature type (id 11). The name is localized, so ask the
-- game for it, with the English name as a fallback.
-- In dungeons Forever can hide a mob's name and type from addons, so several
-- sources are tried, and any mob found to be a totem/ward is remembered by its
-- NPC id (saved between sessions) so it is still recognised when everything is hidden.
local TOTEM_NAME
local function readable(v) return v ~= nil and not issecret(v) end

local function LooksLikeTotem(text)
    if type(text) ~= "string" or issecret(text) or text == "" then return false end
    local lower = text:lower()
    return lower == (TOTEM_NAME or "totem"):lower() or lower == "totem"
        or lower:find("ward$") ~= nil or lower:find(" ward ") ~= nil or lower:find("totem") ~= nil
end

local function NpcID(unit)
    local ok, guid = pcall(UnitGUID, unit)
    if not ok or not readable(guid) or type(guid) ~= "string" then return nil end
    local kind, _, _, _, _, id = strsplit("-", guid)
    if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
end
ns.NpcID = NpcID

local function DetectTotem(unit)
    local ok, t = pcall(UnitCreatureType, unit)
    if ok and readable(t) and (t == TOTEM_NAME or t == "Totem") then return true end
    -- Mob "wards" (Healing Ward, ...) act like totems but often aren't typed as one
    local okN, name = pcall(UnitName, unit)
    if okN and LooksLikeTotem(name) then return true end
    -- the game's own nameplate text
    local okP, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
    local fs = okP and type(plate) == "table" and type(plate.UnitFrame) == "table" and plate.UnitFrame.name
    if type(fs) == "table" and type(fs.GetText) == "function" then
        local okT, text = pcall(fs.GetText, fs)
        if okT and LooksLikeTotem(text) then return true end
    end
    -- very low max health (totems have a handful of hit points); not players or neutral critters
    local limit = db.totemMaxHealth or 0
    if limit > 0 then
        local okM, maxHP = pcall(UnitHealthMax, unit)
        local okP, player = pcall(UnitIsPlayer, unit)
        local okR, reaction = pcall(UnitReaction, unit, "player")
        if okM and readable(maxHP) and maxHP > 0 and maxHP <= limit
            and not (okP and readable(player) and player)
            and not (okR and readable(reaction) and reaction == 4) then
            return true
        end
    end
    -- tooltip lines (name, and "Totem" as the creature type line)
    if C_TooltipInfo and C_TooltipInfo.GetUnit then
        local okI, info = pcall(C_TooltipInfo.GetUnit, unit)
        if okI and type(info) == "table" and readable(info.lines) and type(info.lines) == "table" then
            for i = 1, math.min(#info.lines, 4) do
                local line = info.lines[i]
                local okL, left = pcall(function() return line.leftText end)
                if okL and LooksLikeTotem(left) then return true end
            end
        end
    end
    return false
end

local totemCache = {} -- unit token -> { yes, recheckAt }; cleared when a plate is added
ns.totemCache = totemCache

local function IsTotem(unit)
    local now = GetTime and GetTime() or 0
    local c = totemCache[unit]
    if c and now < c[2] then return c[1] end
    local yes = ns.CheckTotem(unit)
    totemCache[unit] = { yes, now + (yes and 30 or 2) }
    return yes
end

function ns.CheckTotem(unit)
    if not TOTEM_NAME then
        local ok, info = pcall(function() return C_CreatureInfo.GetCreatureTypeInfo(11) end)
        TOTEM_NAME = ok and type(info) == "table" and readable(info.name) and info.name or "Totem"
    end
    local id = NpcID(unit)
    local known = id and db.totemNPCs and db.totemNPCs[id]
    if known ~= nil then return known end
    local okD, yes = pcall(DetectTotem, unit)
    yes = okD and yes or false
    if yes and id then
        db.totemNPCs = db.totemNPCs or {}
        db.totemNPCs[id] = true
    end
    return yes
end
ns.IsTotem = IsTotem

local function ReactionColor(unit, friendly)
    if db.colorTotems and IsTotem(unit) then return C("totem") end
    local ok, r, g, b = pcall(function()
        local tapped = UnitIsTapDenied(unit)
        if db.greyTapped and not issecret(tapped) and tapped then return C("tapped") end
        if UnitIsPlayer(unit) then
            local _, class = UnitClass(unit)
            local c = class and RAID_CLASS_COLORS[class]
            if c then return c.r, c.g, c.b end
        end
        local reaction = UnitReaction(unit, "player")
        if reaction and reaction >= 5 then return C("friendly") end
        if reaction == 4 then return C("neutral") end
        return C("hostile")
    end)
    if ok then return r, g, b end
    return C(friendly and "friendly" or "hostile")
end

-- Names: Forever characters have a first and last name ("Zo Zac"), and
-- UnitName only returns the first. So show exactly what the game's own nameplate
-- shows, and follow it whenever the game changes that text.
local nameOwner = setmetatable({}, { __mode = "k" }) -- game name FontString -> our frame
local hookedName = setmetatable({}, { __mode = "k" })

ns.ReactionColor = ReactionColor

local UpdateName

local function GameNameText(f)
    local plate = f:GetParent()
    local uf = type(plate) == "table" and plate.UnitFrame
    local fs = type(uf) == "table" and uf.name
    if type(fs) == "table" and type(fs.GetText) == "function" then return fs end
end

UpdateName = function(f)
    local mode = db.lastName
    -- "never": first name only
    if mode == "never" then
        pcall(function() f.name:SetText((UnitName(f.unit))) end)
        return
    end
    local gameName = GameNameText(f)
    if gameName then
        nameOwner[gameName] = f
        if not hookedName[gameName] then
            hookedName[gameName] = true
            hooksecurefunc(gameName, "SetText", function(self)
                local owner = nameOwner[self]
                if owner and owner.unit then pcall(UpdateName, owner) end
            end)
        end
        local ok, text = pcall(gameName.GetText, gameName)
        -- "always" only trusts the game's text when it already has a last name in it
        local usable = ok and (issecret(text) or (text and text ~= ""))
        if usable and mode == "always" and not issecret(text) and not text:find(" ") then usable = false end
        if usable then
            pcall(f.name.SetText, f.name, text)
            return
        end
    end
    -- fallback: first name plus the second part UnitName returns, if any
    local ok = pcall(function()
        local first, second = UnitName(f.unit)
        if not issecret(second) and type(second) == "string" and second ~= "" and not issecret(first) then
            f.name:SetText(first .. " " .. second)
        else
            f.name:SetText(first)
        end
    end)
    if not ok then pcall(f.name.SetText, f.name, UnitName(f.unit)) end
end

local function UpdateHealth(f)
    local unit, hp = f.unit, f.health
    pcall(function()
        hp:SetMinMaxValues(0, UnitHealthMax(unit))
        hp:SetValue(UnitHealth(unit))
    end)
    if db.healthFormat == "none" or f.nameOnly then return end

    -- "3.7K 68.4%"
    local ok = pcall(function()
        local cur, max = UnitHealth(unit), UnitHealthMax(unit)
        local pct
        if UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then
            pct = UnitHealthPercent(unit, true, CurveConstants.ScaleTo100)
        elseif not issecret(cur) and not issecret(max) and max > 0 then
            pct = cur / max * 100
        end
        local hasPct = issecret(pct) or pct ~= nil
        if db.healthFormat == "value" or not hasPct then
            f.hpText:SetText(AbbreviateNumbers(cur))
        elseif db.healthFormat == "percent" then
            f.hpText:SetFormattedText("%.1f%%", pct)
        else
            f.hpText:SetFormattedText("%s %.1f%%", AbbreviateNumbers(cur), pct)
        end
    end)
    if not ok then f.hpText:SetText("") end
end

-- Threat colours when Forever hides the threat status (a "secret" 0-3):
-- the game's colour curves turn a hidden value into a colour without us reading
-- it. Without curves, fall back to "do I have aggro?" via a boolean colour pick.
local THREAT_TEXT = { { 0.69, 0.69, 0.69 }, { 1, 1, 0.47 }, { 1, 0.6, 0 }, { 1, 0, 0 } } -- status 0..3
local curveCache = {}

local function StatusColors(tank, r, g, b)
    if tank then
        -- 0: someone else has it, 1-2: you're losing it / close, 3: solid
        return { { C("tankLost") }, { C("tankLosing") }, { C("tankLosing") }, { C("tankSolid") } }
    end
    -- DPS: 0 normal, 1 about to pull, 2-3 you have aggro
    return { { r, g, b }, { C("dpsWarn") }, { C("dpsAggro") }, { C("dpsAggro") } }
end

local function ColorFromHiddenStatus(status, colors)
    local key = {}
    for i = 1, 4 do key[i] = string.format("%.3f,%.3f,%.3f", colors[i][1], colors[i][2], colors[i][3]) end
    key = table.concat(key, "|")
    local curve = curveCache[key]
    if not curve then
        curve = C_CurveUtil.CreateColorCurve()
        if curve.SetType and Enum.LuaCurveType then curve:SetType(Enum.LuaCurveType.Step) end
        for i = 1, 4 do curve:AddPoint(i - 1, CreateColor(colors[i][1], colors[i][2], colors[i][3])) end
        curveCache[key] = curve
    end
    return curve:Evaluate(status)
end

local function PaintBar(f, color)
    local ok = pcall(function() f.health:SetStatusBarColor(color:GetRGB()) end)
    if not ok then
        ok = pcall(function() f.health:GetStatusBarTexture():SetVertexColor(color:GetRGBA()) end)
    end
    return ok
end

-- When the game hides a mob's max health, a colour curve still turns it into
-- "totem colour" (low) or "see-through" (high); that tint is laid over the bar,
-- and a second curve hides the threat % on totems.
local tintCurves = {}
local function TotemTint(f)
    local tint = f.totemTint
    if not tint then return end
    tint:Hide()
    f.tintState = "off"
    pcall(f.threat.SetAlpha, f.threat, 1)
    local limit = db.totemMaxHealth or 0
    if not db.colorTotems or limit <= 0 or f.friendly then return end
    if not (C_CurveUtil and C_CurveUtil.CreateColorCurve) then f.tintState = "no colour curve"; return end
    local ok, maxHP = pcall(UnitHealthMax, f.unit)
    if not ok then f.tintState = "max hp error"; return end
    if not issecret(maxHP) then f.tintState = "max hp readable: " .. tostring(maxHP); return end
    local okP, player = pcall(UnitIsPlayer, f.unit)
    if okP and readable(player) and player then f.tintState = "player"; return end
    local okR, reaction = pcall(UnitReaction, f.unit, "player")
    if okR and readable(reaction) and reaction == 4 then f.tintState = "neutral"; return end
    local r, g, b = C("totem")
    local key = string.format("%d|%.3f,%.3f,%.3f", limit, r, g, b)
    local curves = tintCurves[key]
    if not curves then
        local function make(low, high)
            local c = C_CurveUtil.CreateColorCurve()
            if c.SetType and Enum.LuaCurveType then c:SetType(Enum.LuaCurveType.Step) end
            c:AddPoint(0, low)
            c:AddPoint(limit + 0.5, high)
            return c
        end
        curves = {
            bar = make(CreateColor(r, g, b, 1), CreateColor(0, 0, 0, 0)),
            text = make(CreateColor(1, 1, 1, 0), CreateColor(1, 1, 1, 1)),
        }
        tintCurves[key] = curves
    end
    local okV, err = pcall(function() tint:SetVertexColor(curves.bar:Evaluate(maxHP):GetRGBA()) end)
    f.tintState = okV and "tint applied" or ("tint error: " .. tostring(err))
    if okV then
        tint:Show()
        pcall(function() f.threat:SetAlpha(select(4, curves.text:Evaluate(maxHP):GetRGBA())) end)
    end
end

local UpdateThreatInner
local function UpdateThreat(f)
    UpdateThreatInner(f)
    pcall(TotemTint, f)
end

UpdateThreatInner = function(f)
    local unit = f.unit
    if db.colorTotems and IsTotem(unit) then -- totems: their own colour, no threat tint
        f.threat:Hide()
        f.health:SetStatusBarColor(C("totem"))
        return
    end
    if f.friendly then -- no threat on allies; just class/reaction colour
        f.threat:Hide()
        f.health:SetStatusBarColor(ReactionColor(unit, true))
        return
    end
    local r, g, b = ReactionColor(unit)
    local ok, isTanking, status, scaled = pcall(UnitDetailedThreatSituation, "player", unit)
    local tank = IsTankRole()

    if not ok or not db.showThreat then
        f.threat:Hide()
    elseif issecret(scaled) then
        -- Hidden from Lua, but the widget can still render it.
        local shown = pcall(f.threat.SetFormattedText, f.threat, "%.0f%%", scaled)
        f.threat:SetShown(shown)
        if not pcall(function() f.threat:SetTextColor(GetThreatStatusColor(status)) end)
            and not pcall(function()
                local c = ColorFromHiddenStatus(status, THREAT_TEXT)
                f.threat:SetTextColor(c:GetRGB())
            end) then
            f.threat:SetTextColor(1, 1, 1)
        end
    elseif scaled == nil then
        f.threat:Hide() -- not on this mob's threat table
    else
        f.threat:SetFormattedText("%.0f%%", scaled)
        if not issecret(status) and status then
            f.threat:SetTextColor(GetThreatStatusColor(status))
        else
            f.threat:SetTextColor(1, 1, 1)
        end
        f.threat:Show()
    end

    -- Tagged by someone outside your group: grey, whatever the threat says.
    -- If Forever hides the tag, the game's colour picker chooses grey or not.
    local okTap, tapped = pcall(UnitIsTapDenied, unit)
    tapped = db.greyTapped and okTap and tapped or nil
    if tapped and not issecret(tapped) then
        f.health:SetStatusBarColor(C("tapped"))
        return
    end
    local tapHidden = tapped ~= nil and issecret(tapped)
    local function PaintBarTap(f2, color)
        if tapHidden and C_CurveUtil and C_CurveUtil.EvaluateColorFromBoolean then
            local okE, c = pcall(C_CurveUtil.EvaluateColorFromBoolean, tapped, CreateColor(C("tapped")), color)
            if okE and c then return PaintBar(f2, c) end
        end
        return PaintBar(f2, color)
    end

    -- Plater-style threat colouring of the health bar
    if ok and db.threatColors and issecret(status) then
        -- hidden status: let the game's colour curve pick, else "do I have aggro?"
        local colors = StatusColors(tank, r, g, b)
        if pcall(function() assert(PaintBarTap(f, ColorFromHiddenStatus(status, colors))) end) then return end
        if issecret(isTanking) and C_CurveUtil and C_CurveUtil.EvaluateColorFromBoolean and pcall(function()
            local yes = CreateColor(C(tank and "tankSolid" or "dpsAggro"))
            local no = tank and CreateColor(C("tankLost")) or CreateColor(r, g, b)
            assert(PaintBarTap(f, C_CurveUtil.EvaluateColorFromBoolean(isTanking, yes, no)))
        end) then return end
        ns.Debug("threat colours: status hidden and no colour helper worked on", unit)
    elseif ok and db.threatColors and status ~= nil then
        local key
        if tank then
            key = (status == 3 and "tankSolid") or (status == 2 and "tankLosing") or "tankLost"
        else
            key = (status >= 2 and "dpsAggro") or (status == 1 and "dpsWarn")
        end
        if key then r, g, b = C(key) end
    end
    if not (tapHidden and pcall(function() assert(PaintBarTap(f, CreateColor(r, g, b))) end)) then
        f.health:SetStatusBarColor(r, g, b)
    end
end

local function HasTarget()
    local ok, r = pcall(function() return UnitExists("target") and true or false end)
    return ok and r
end

local function UpdateTarget(f)
    local isTarget = C_NamePlate.GetNamePlateForUnit("target") == f:GetParent()
    f.targetBorder:SetShown(isTarget and db.targetBorder and not f.nameOnly)
    f.arrowL:SetShown(isTarget and db.targetArrows)
    f.arrowR:SetShown(isTarget and db.targetArrows)
    f:SetScale(db.scale * (f.friendly and db.friendlyScale or 1) * (isTarget and db.targetScale or 1))
    f:SetAlpha((isTarget or not HasTarget()) and 1 or db.nonTargetAlpha)
end

-- Raid markers. When the marker number is readable we draw it ourselves; when
-- Forever hides it (secret), we borrow the game's own marker from its nameplate
-- (UnitFrame.RaidTargetFrame), which still shows it, and put it above our bar.
local raidLoan = setmetatable({}, { __mode = "k" }) -- our frame -> { rf, from, points }

local function ReturnRaidFrame(f)
    local loan = raidLoan[f]
    if not loan then return end
    raidLoan[f] = nil
    pcall(function()
        loan.rf:SetParent(loan.from)
        loan.rf:ClearAllPoints()
        for _, pt in ipairs(loan.points) do loan.rf:SetPoint(unpack(pt)) end
    end)
end

local function BorrowRaidFrame(f)
    local plate = f:GetParent()
    local uf = type(plate) == "table" and plate.UnitFrame
    local rf = type(uf) == "table" and uf.RaidTargetFrame
    if type(rf) ~= "table" or not rf.SetParent then return false end
    if not raidLoan[f] then
        local points = {}
        pcall(function()
            for i = 1, rf:GetNumPoints() do points[i] = { rf:GetPoint(i) } end
        end)
        raidLoan[f] = { rf = rf, from = uf, points = points }
    end
    return pcall(function()
        rf:SetParent(f)
        rf:ClearAllPoints()
        rf:SetPoint("BOTTOM", f.health, "TOP", 0, db.auraHeight + 6)
        rf:SetSize(db.raidSize, db.raidSize)
        rf:SetAlpha(1)
    end)
end

local function UpdateRaidIcon(f)
    if not db.showRaid then
        f.raid:Hide()
        if raidLoan[f] then pcall(raidLoan[f].rf.SetAlpha, raidLoan[f].rf, 0) end
        return
    end
    local okIdx, idx = pcall(GetRaidTargetIndex, f.unit)
    if okIdx and issecret(idx) then
        f.raid:Hide()
        if not BorrowRaidFrame(f) then ns.Debug("raid marker hidden and no game marker to borrow on", f.unit) end
        return
    end
    ReturnRaidFrame(f)
    local ok = okIdx and pcall(function()
        if idx == nil then error("none") end
        idx = idx - 1
        local x, y = idx % 4, math.floor(idx / 4)
        f.raid:SetTexCoord(x * 0.25, (x + 1) * 0.25, y * 0.25, (y + 1) * 0.25)
    end)
    f.raid:SetShown(ok)
end

-- Fills one icon from an aura. Every value may be secret, so they only go to widgets.
local function ShowAura(a, unit, aura)
    local id = aura.auraInstanceID
    pcall(a.icon.SetTexture, a.icon, aura.icon)

    -- Timer (secret-safe duration object first)
    local timed = C_UnitAuras.GetAuraDuration and a.cd.SetCooldownFromDurationObject
        and pcall(function() a.cd:SetCooldownFromDurationObject(C_UnitAuras.GetAuraDuration(unit, id)) end)
    if not timed and not pcall(function()
        if aura.duration > 0 then
            a.cd:SetCooldown(aura.expirationTime - aura.duration, aura.duration)
        else
            a.cd:Clear()
        end
    end) then
        a.cd:Clear()
    end

    -- Stacks
    if not (C_UnitAuras.GetAuraApplicationDisplayCount and pcall(function()
        a.count:SetText(C_UnitAuras.GetAuraApplicationDisplayCount(unit, id, 2, 99))
    end)) and not pcall(function()
        a.count:SetText(aura.applications > 1 and aura.applications or "")
    end) then
        a.count:SetText("")
    end
    a:Show()
end

local AURA_FILTER = "HARMFUL|PLAYER"

-- Your debuffs on a unit. Forever blocks reading auras by index on enemies
-- ("Auras cannot be accessed when secret"), so ask for aura instance IDs first,
-- which is how the game's own frames read them, and fall back to the index API.
local function CollectAuras(unit, max, filter)
    filter = filter or AURA_FILTER
    local list = {}
    local U = C_UnitAuras
    if U.GetUnitAuraInstanceIDs and U.GetAuraDataByAuraInstanceID then
        local ok, ids = pcall(U.GetUnitAuraInstanceIDs, unit, filter)
        if ok and type(ids) == "table" and not issecret(ids) then
            for _, id in ipairs(ids) do
                if #list >= max then break end
                local okData, aura = pcall(U.GetAuraDataByAuraInstanceID, unit, id)
                if okData and type(aura) == "table" and not issecret(aura) then
                    list[#list + 1] = aura
                else
                    ns.Debug("aura data blocked on", unit, "-", aura)
                end
            end
            return list, "instance IDs"
        end
        ns.Debug("aura IDs blocked on", unit, "-", ids)
    end
    if U.GetAuraDataByIndex then
        for i = 1, 40 do
            if #list >= max then break end
            local ok, aura = pcall(U.GetAuraDataByIndex, unit, i, filter)
            if not ok then
                ns.Debug("auras blocked on", unit, "-", aura)
                break
            end
            if issecret(aura) or not aura then break end
            list[#list + 1] = aura
        end
    end
    return list, "index"
end
ns.CollectAuras = CollectAuras

local function UpdateAuras(f)
    if f.nameOnly then ns.ApplyNameOnly(f); return end
    local unit, shown = f.unit, 0
    if lent[f] then
        AnchorGameAurasSoon(lent[f].af, f) -- the game draws them; keep them in place
    elseif db.showAuras and C_UnitAuras then
        for _, aura in ipairs((CollectAuras(unit, db.auraMax))) do
            shown = shown + 1
            ShowAura(f.auras[shown], unit, aura)
        end
    end
    for i = shown + 1, #f.auras do f.auras[i]:Hide() end
    ns.LayoutAuraRow(f, shown)

    -- Buffs we draw ourselves: always on allies (the game's friendly nameplates
    -- don't show buffs), and on enemies when using ForeverPlates' own icons
    -- (otherwise the game's buff row is borrowed instead).
    local buffs = 0
    local wanted = f.friendly and db.showAllyBuffs or (not f.friendly and db.showBuffs)
    if wanted and C_UnitAuras and (f.friendly or not lent[f]) then
        local filter = (f.friendly and db.friendlyBuffs == "mine") and "HELPFUL|PLAYER" or "HELPFUL"
        for _, aura in ipairs((CollectAuras(unit, db.auraMax, filter))) do
            buffs = buffs + 1
            ShowAura(f.buffIcons[buffs], unit, aura)
        end
    end
    for i = buffs + 1, #f.buffIcons do f.buffIcons[i]:Hide() end
    local threatSide = (db.showThreat and not f.friendly) and db.threatPos or nil
    local buffLift = db.buffSide == threatSide and (db.threatSize + 4) or 0
    -- our own buffs on the same side as our own debuffs: a row higher, never on top of them
    if shown > 0 and db.buffSide == db.auraSide then buffLift = buffLift + db.auraHeight + AURA_GAP end
    ns.LayoutAuraRow(f, buffs, f.buffIcons, db.buffSide, buffLift)
end

-- Cast bar ---------------------------------------------------------------------

local function CastOnUpdate(cb)
    local now = GetTime()
    if now >= cb.endT then cb:Hide(); cb:SetScript("OnUpdate", nil); return end
    if cb.channel then
        cb:SetValue(cb.endT - now)
    else
        cb:SetValue(now - cb.startT)
    end
end

local function UpdateCast(f)
    if f.nameOnly then f.cast:SetScript("OnUpdate", nil); f.cast:Hide(); return end
    local unit, cb = f.unit, f.cast
    local channel = false
    local name, text, tex, startMS, endMS, _, _, notInt = UnitCastingInfo(unit)
    if isNil(name) then
        name, text, tex, startMS, endMS, _, notInt = UnitChannelInfo(unit)
        channel = true
    end
    if not db.showCast or isNil(name) then
        cb:SetScript("OnUpdate", nil)
        cb:Hide()
        return
    end

    pcall(cb.icon.SetTexture, cb.icon, tex)
    if issecret(text) or text ~= nil then
        pcall(cb.text.SetText, cb.text, text)
    else
        pcall(cb.text.SetText, cb.text, name)
    end

    -- Interruptible colouring
    if issecret(notInt) then
        if not (C_CurveUtil and C_CurveUtil.EvaluateColorFromBoolean and pcall(function()
            local c = C_CurveUtil.EvaluateColorFromBoolean(notInt,
                CreateColor(C("castLocked")), CreateColor(C("cast")))
            cb:SetStatusBarColor(c:GetRGB())
        end)) then
            cb:SetStatusBarColor(C("cast"))
        end
    else
        cb:SetStatusBarColor(C(notInt and "castLocked" or "cast"))
    end

    -- Progress: prefer the secret-safe duration objects, fall back to timestamps.
    cb:SetScript("OnUpdate", nil)
    local timed = cb.SetTimerDuration and UnitCastingDuration and pcall(function()
        local dir = Enum.StatusBarTimerDirection
        local dur = channel and UnitChannelDuration(unit) or UnitCastingDuration(unit)
        cb:SetTimerDuration(dur, Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate or 0,
            channel and dir.RemainingTime or dir.ElapsedTime)
    end)
    if not timed then
        local ok = pcall(function()
            cb.startT, cb.endT, cb.channel = startMS / 1000, endMS / 1000, channel
            cb:SetMinMaxValues(0, cb.endT - cb.startT)
        end)
        if ok then
            cb:SetScript("OnUpdate", CastOnUpdate)
        else
            cb:SetMinMaxValues(0, 1); cb:SetValue(1)
        end
    end
    cb:Show()
end

-- Each part runs on its own so one blocked API can't stop the rest of the plate.
local function Safe(fn, f, label)
    local ok, err = pcall(fn, f)
    if not ok then ns.Debug(label, "failed on", f.unit, "-", err) end
end

-- Level, coloured like the game colours mob difficulty: "12", "12+" for elites,
-- "??" for bosses/skulls. If Forever hides the level it is still shown, in white.
local ELITE = { elite = "+", rareelite = "+", worldboss = "+" }
local function UpdateLevel(f)
    local want = ns.WantsLevel(f)
    f.level:SetShown(want)
    ns.AnchorName(f) -- the plate may have switched between ally and enemy
    if not want then
        f.level:SetText("")
        return
    end
    local unit = f.unit
    local ok = pcall(function()
        local lvl = UnitLevel(unit)
        if issecret(lvl) then
            f.level:SetFormattedText("%d", lvl)
            if db.levelColor == "gold" then f.level:SetTextColor(1, 0.82, 0) else f.level:SetTextColor(1, 1, 1) end
            return
        end
        if lvl == nil then error("no level") end
        if lvl < 0 then
            f.level:SetText("??")
            f.level:SetTextColor(1, 0.1, 0.1)
            return
        end
        local okC, class = pcall(UnitClassification, unit)
        local plus = (okC and not issecret(class) and ELITE[class]) or ""
        f.level:SetText(lvl .. plus)
        if db.levelColor == "gold" then
            f.level:SetTextColor(1, 0.82, 0)
        elseif db.levelColor == "difficulty" then
            local okD, c = pcall(GetCreatureDifficultyColor, lvl)
            if okD and type(c) == "table" then
                -- brightened towards white so grey/green still read on a coloured bar
                f.level:SetTextColor(c.r + (1 - c.r) * 0.35, c.g + (1 - c.g) * 0.35, c.b + (1 - c.b) * 0.35)
            else
                f.level:SetTextColor(1, 1, 1)
            end
        else
            f.level:SetTextColor(1, 1, 1)
        end
    end)
    if not ok then f.level:SetText("") end
end

local function UpdateAll(f)
    Safe(UpdateName, f, "name")
    Safe(UpdateLevel, f, "level")
    Safe(UpdateHealth, f, "health")
    Safe(UpdateThreat, f, "threat")
    Safe(UpdateTarget, f, "target")
    Safe(UpdateRaidIcon, f, "raid marker")
    Safe(UpdateAuras, f, "debuffs")
    UpdateCast(f)
    Safe(ns.ApplyNameOnly, f, "name-only")
end

--------------------------------------------------------------------------------
-- Per-plate unit events
--------------------------------------------------------------------------------

local UNIT_EVENTS = {
    UNIT_HEALTH = UpdateHealth,
    UNIT_MAXHEALTH = UpdateHealth,
    UNIT_NAME_UPDATE = UpdateName,
    UNIT_LEVEL = UpdateLevel,
    UNIT_CLASSIFICATION_CHANGED = UpdateLevel,
    UNIT_FACTION = UpdateThreat,
    UNIT_THREAT_LIST_UPDATE = UpdateThreat,
    UNIT_AURA = UpdateAuras,
    UNIT_SPELLCAST_START = UpdateCast,
    UNIT_SPELLCAST_STOP = UpdateCast,
    UNIT_SPELLCAST_FAILED = UpdateCast,
    UNIT_SPELLCAST_INTERRUPTED = UpdateCast,
    UNIT_SPELLCAST_DELAYED = UpdateCast,
    UNIT_SPELLCAST_CHANNEL_START = UpdateCast,
    UNIT_SPELLCAST_CHANNEL_UPDATE = UpdateCast,
    UNIT_SPELLCAST_CHANNEL_STOP = UpdateCast,
    UNIT_SPELLCAST_INTERRUPTIBLE = UpdateCast,
    UNIT_SPELLCAST_NOT_INTERRUPTIBLE = UpdateCast,
}

local function OnUnitEvent(f, event)
    local fn = UNIT_EVENTS[event]
    if fn and f.unit then Safe(fn, f, event) end
end

-- Finds a unit's nameplate, falling back to scanning every plate.
local function FindPlate(unit)
    local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
    if ok and plate then return plate end
    ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit, true)
    if ok and plate then return plate end
    local okAll, all = pcall(C_NamePlate.GetNamePlates)
    if okAll and all then
        for _, p in ipairs(all) do
            if p.namePlateUnitToken == unit then return p end
        end
    end
end

-- Ore nodes, herbs, chairs and other objects you can interact with also get a
-- nameplate in modern WoW. They aren't creatures, so they keep the game's own
-- label instead of a health bar.
local function IsObjectPlate(unit)
    local function yes(fn, ...)
        if type(fn) ~= "function" then return false end
        local ok, v = pcall(fn, ...)
        return ok and not issecret(v) and v and true or false
    end
    if yes(UnitIsGameObject, unit) then return true end
    if yes(UnitNameplateShowsWidgetsOnly, unit) then return true end
    if yes(UnitIsUnit, unit, "softinteract") and not yes(UnitIsPlayer, unit) then
        local okA, attackable = pcall(UnitCanAttack, "player", unit)
        local okF, friend = pcall(UnitIsFriend, "player", unit)
        if not ((okA and not issecret(attackable) and attackable) or (okF and not issecret(friend) and friend)) then
            return true
        end
    end
    -- no health at all: not a creature
    local okM, maxHP = pcall(UnitHealthMax, unit)
    if okM and not issecret(maxHP) and (maxHP == nil or maxHP == 0) then return true end
    return false
end
ns.IsObjectPlate = IsObjectPlate

local function OnPlateAdded(unit)
    ns.totemCache[unit] = nil
    local plate = FindPlate(unit)
    if not plate then
        ns.Debug(unit, "added, but no nameplate frame was found")
        return
    end
    if IsObjectPlate(unit) then
        ns.Debug(unit, "added: object (ore, herb, chair...), left as the game's")
        if plates[plate] then
            ReturnGameAuras(plates[plate])
            ReturnRaidFrame(plates[plate])
            plates[plate]:Hide(); plates[plate].unit = nil
        end
        ShowBlizzard(plate)
        return
    end
    local enemy = IsEnemy(unit)
    -- In dungeons and raids the game locks friendly nameplates ("forbidden"),
    -- so those always stay Blizzard's.
    local okF, forbidden = pcall(function() return plate.IsForbidden and plate:IsForbidden() end)
    -- Enemy players get no nameplate at all when those are turned off. Allies
    -- outside your party/raid (group-only mode) keep just their name, no bar.
    local hideReason, nameOnly
    if enemy and not db.showEnemyPlayers then
        local okP, isPlayer = pcall(function() return UnitIsPlayer(unit) and true or false end)
        if okP and isPlayer then hideReason = "enemy player" end
    elseif not enemy and db.friendlyWho == "group" then
        local okG, inGroup = pcall(function()
            return (UnitInParty(unit) or UnitInRaid(unit)) and true or false
        end)
        if okG and not inGroup then nameOnly = true end
    end
    do
        if hideReason then
            ns.Debug(unit, "added:", hideReason, "- hidden by setting")
            if plates[plate] then
                ReturnGameAuras(plates[plate])
                ReturnRaidFrame(plates[plate])
                plates[plate]:Hide(); plates[plate].unit = nil
            end
            HideBlizzard(plate)
            return
        end
    end
    local styleIt = enemy or (db.styleFriendly and not (okF and forbidden))
    ns.Debug(unit, "added:", enemy and "enemy" or "friendly", styleIt and "- styling it" or "- left as Blizzard's")
    if not styleIt then
        if plates[plate] then
            ReturnGameAuras(plates[plate])
            ReturnRaidFrame(plates[plate])
            plates[plate]:Hide(); plates[plate].unit = nil
        end
        ShowBlizzard(plate)
        return
    end

    local f = plates[plate]
    if not f then
        f = ns.CreatePlateFrame(plate)
        f:SetScript("OnEvent", OnUnitEvent)
        plates[plate] = f
    end
    f.unit = unit
    f.friendly = not enemy
    f.nameOnly = nameOnly and true or false
    f:UnregisterAllEvents()
    for event in pairs(UNIT_EVENTS) do
        pcall(f.RegisterUnitEvent, f, event, unit)
    end
    -- start empty so a reused plate never keeps the last unit's health
    f.health:SetMinMaxValues(0, 1)
    f.health:SetValue(0)
    f:Show() -- before the updates, so a failing part never leaves the plate hidden
    HideBlizzard(plate)
    pcall(BorrowGameAuras, f, plate)
    UpdateAll(f)
end

local function OnPlateRemoved(unit)
    local plate = FindPlate(unit)
    local f = plate and plates[plate]
    if f then
        ReturnGameAuras(f)
        ReturnRaidFrame(f)
        f:UnregisterAllEvents()
        f.cast:SetScript("OnUpdate", nil)
        f.unit = nil
        f:Hide()
    end
    if plate then ShowBlizzard(plate) end
end

-- /fp report: one-shot diagnostics printed to chat and saved to
-- WTF/Account/<account>/SavedVariables/ForeverPlates.lua (written on /reload or logout).
function ns.Report()
    local function out(...)
        local parts = {}
        for i = 1, select("#", ...) do
            local v = select(i, ...)
            parts[#parts + 1] = issecret(v) and "<secret>" or tostring(v)
        end
        local line = table.concat(parts, " ")
        print("|cff9966ffFP|r " .. line)
        db.lastReport[#db.lastReport + 1] = line
    end
    db.lastReport = { date("%Y-%m-%d %H:%M:%S") }
    local function try(fn, ...)
        local ok, a, b2 = pcall(fn, ...)
        if not ok then return "ERR: " .. tostring(a) end
        return a, b2
    end
    local getCVar = (C_CVar and C_CVar.GetCVar) or GetCVar
    out("version", C_AddOns and C_AddOns.GetAddOnMetadata and try(C_AddOns.GetAddOnMetadata, ADDON, "Version") or "?",
        "| showEnemies", try(getCVar, "nameplateShowEnemies"), "| showAll", try(getCVar, "nameplateShowAll"),
        "| combat", InCombatLockdown and InCombatLockdown())

    -- Every nameplate CVar and its value, to find what limits which mobs get a plate
    local names = {}
    local okCmds, cmds = pcall(function() return C_Console and C_Console.GetAllCommands and C_Console.GetAllCommands() end)
    if okCmds and type(cmds) == "table" then
        for _, c in ipairs(cmds) do
            local n = type(c) == "table" and c.command
            if type(n) == "string" and n:lower():find("nameplate") then names[#names + 1] = n end
        end
    end
    if #names == 0 then
        names = { "nameplateMaxDistance", "nameplateShowEnemyMinions", "nameplateShowEnemyMinus",
            "nameplateShowEnemyGuardians", "nameplateShowEnemyPets", "nameplateShowEnemyTotems",
            "nameplateShowOnlyNames", "nameplateTargetRadialPosition", "nameplateOtherTopInset" }
    end
    table.sort(names)
    local line = {}
    for _, n in ipairs(names) do
        local v = try(getCVar, n)
        if v ~= nil then line[#line + 1] = n:gsub("^[Nn]ameplate", "") .. "=" .. tostring(v) end
        if #line == 6 then out("cvars:", table.concat(line, " ")); line = {} end
    end
    if #line > 0 then out("cvars:", table.concat(line, " ")) end

    -- 1. Which nameplates does the game have right now, and what did we do with them?
    local okAll, all = pcall(C_NamePlate.GetNamePlates)
    out("plates the game has:", okAll and all and #all or ("ERR " .. tostring(all)))
    if okAll and all then
        for i, plate in ipairs(all) do
            if i > 8 then out("...more"); break end
            local unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
            local f = plates[plate]
            out(i, unit, "| enemy", unit and IsEnemy(unit), "| name", unit and try(UnitName, unit),
                "| plateShown", try(plate.IsShown, plate),
                "| ours", f and (f.unit or "unused") or "none",
                "| oursVisible", f and try(f.IsVisible, f), "| alpha", f and try(f.GetEffectiveAlpha, f))
        end
    end

    -- Threat on the target: which values Forever hides, and which colour helpers exist
    local okT, tk, st, sc = pcall(UnitDetailedThreatSituation, "player", "target")
    local function kind(v) return issecret(v) and "secret" or tostring(v) end
    out("target threat:", okT and ("tanking=" .. kind(tk) .. " status=" .. kind(st) .. " pct=" .. kind(sc)) or ("ERR " .. tostring(tk)),
        "| tank role:", IsTankRole(), "| colour curve:", C_CurveUtil and C_CurveUtil.CreateColorCurve ~= nil,
        "| bool colour:", C_CurveUtil and C_CurveUtil.EvaluateColorFromBoolean ~= nil)

    -- Totem detection on the target: which sources Forever hides
    do
        local function k(fn, ...)
            local okK, v = pcall(fn, ...)
            if not okK then return "ERR" end
            return issecret(v) and "secret" or tostring(v)
        end
        out("target totem check:", "type", k(UnitCreatureType, "target"), "| name", k(UnitName, "target"),
            "| guid", (function() local g = k(UnitGUID, "target"); return (g == "secret" or g == "nil" or g == "ERR") and g or "readable" end)(),
            "| max hp", k(UnitHealthMax, "target"),
            "| npc id", tostring(NpcID("target")), "| counts as totem", tostring(IsTotem("target")),
            "| reaction", k(UnitReaction, "target", "player"), "| player", k(UnitIsPlayer, "target"))
        local okTP, tp = pcall(C_NamePlate.GetNamePlateForUnit, "target")
        local tf = okTP and tp and plates[tp]
        out("target totem tint:", tf and tostring(tf.tintState) or "no ForeverPlates plate",
            "| colour totems", tostring(db.colorTotems), "| max hp limit", tostring(db.totemMaxHealth))
    end

    -- 2. Debuff access on the target
    if C_UnitAuras then
        out("target aura by index:", try(C_UnitAuras.GetAuraDataByIndex, "target", 1, "HARMFUL|PLAYER"))
        local okC, list, how = pcall(CollectAuras, "target", 10)
        out("target debuffs found:", okC and #list or ("ERR " .. tostring(list)), "via", how)
        out("aura APIs:", "InstanceIDs", C_UnitAuras.GetUnitAuraInstanceIDs ~= nil,
            "| ByInstanceID", C_UnitAuras.GetAuraDataByAuraInstanceID ~= nil,
            "| Duration", C_UnitAuras.GetAuraDuration ~= nil)
    end

    -- 3. What Blizzard's target nameplate is made of (to reuse its debuff icons)
    local tplate = select(1, pcall(C_NamePlate.GetNamePlateForUnit, "target")) and C_NamePlate.GetNamePlateForUnit("target")
    local uf = tplate and tplate.UnitFrame
    if uf then
        local keys = {}
        local okKeys = pcall(function()
            for k, v in pairs(uf) do
                if type(k) == "string" and type(v) == "table" and v.GetObjectType then keys[#keys + 1] = k end
            end
        end)
        table.sort(keys)
        out("target UnitFrame parts:", okKeys and table.concat(keys, ", ") or "can't read (forbidden)")
        local af, key = FindGameAuraFrame(uf)
        out("game debuff frame:", key or "not found", "| using it:", db.auraSource == "game" and af ~= nil)
        if af then
            local function desc(fr)
                local okN, n = pcall(function() return fr.GetDebugName and fr:GetDebugName() or "?" end)
                local okS, w, h = pcall(function() return fr:GetWidth(), fr:GetHeight() end)
                local okP, p1, rel = pcall(function()
                    local p, r = fr:GetPoint(1)
                    return p, r and (r.GetDebugName and r:GetDebugName() or tostring(r))
                end)
                local okV, shown = pcall(function() return fr:IsShown() end)
                local okK, kids = pcall(function() return select("#", fr:GetChildren()) end)
                return (okN and tostring(n):gsub("^.*%.", "") or "?") .. " shown=" .. (okV and tostring(shown) or "?")
                    .. " size=" .. (okS and string.format("%.0fx%.0f", w or 0, h or 0) or "?")
                    .. " kids=" .. (okK and kids or "?")
                    .. " at=" .. (okP and tostring(p1) .. ">" .. tostring(rel):gsub("^.*%.", "") or "?")
            end
            out("holder:", desc(af))
            local n = 0
            local okC, kids = pcall(function() return { af:GetChildren() } end)
            for _, c in ipairs(okC and kids or {}) do
                n = n + 1
                if n > 6 then out("  ...more"); break end
                out("  row:", desc(c))
            end
            local okR, rows = pcall(FindIconRows, af)
            out("icon rows found:", okR and #rows or ("ERR " .. tostring(rows)))
            out("last anchor error:", ns.lastAnchorError or "none")
            local tf = plates[tplate]
            if okR and tf then
                for i, row in ipairs(rows) do
                    local okG, rr, br = pcall(function() return row:GetRight(), tf.health:GetRight() end)
                    out("  row", i, "right edge vs bar right edge:",
                        okG and (issecret(rr) and "<secret>" or tostring(rr and math.floor(rr + 0.5))) .. " / " .. tostring(br and math.floor(br + 0.5)) or ("ERR " .. tostring(rr)))
                    local okI, ir = pcall(function()
                        local m
                        for _, c in ipairs({ row:GetChildren() }) do
                            if c:IsShown() then
                                local r = c:GetRight()
                                if r and not issecret(r) then m = math.max(m or r, r) end
                            end
                        end
                        return m
                    end)
                    out("  row", i, "rightmost icon edge:", okI and tostring(ir and math.floor(ir + 0.5)) or ("ERR " .. tostring(ir)))
                end
            end
        end
    else
        out("no target nameplate (target a mob and run /fp report again)")
    end
    print("|cff9966ffFP|r Report saved. Type /reload, then send the file WTF/Account/<your account>/SavedVariables/ForeverPlates.lua")
end

local function ForEachActive(fn)
    for _, f in pairs(plates) do
        if f.unit then fn(f) end
    end
end

--------------------------------------------------------------------------------
-- Nameplate visibility (game CVars)
--------------------------------------------------------------------------------

-- By default the game only creates enemy nameplates for your target and for mobs
-- fighting you. These CVars make it create one for every enemy in range. CVars
-- can't be changed in combat, so a change made then waits until combat ends.
local cvarsPending = false
local lastApplied = {} -- setting -> value we last applied

-- Each of our settings turns game CVars on; turning it off again only resets the
-- CVars if we were the ones who turned them on (so a first login with it off
-- never overrides your own game settings).
local CVAR_SETTINGS = {
    alwaysShowPlates = { on = { nameplateShowEnemies = "1", nameplateShowAll = "1" }, off = { nameplateShowAll = "0" } },
    showFriendlyPlates = { on = { nameplateShowFriends = "1" }, off = { nameplateShowFriends = "0" } },
    friendlyNPCs = { on = { nameplateShowFriendlyNPCs = "1" }, off = { nameplateShowFriendlyNPCs = "0" } },
}

local function SetGameCVar(name, value)
    local set = (C_CVar and C_CVar.SetCVar) or SetCVar
    if set then pcall(set, name, value) end
end

local function ApplyVisibilityCVars()
    local changed = false
    for key in pairs(CVAR_SETTINGS) do
        if (db[key] and true or false) ~= lastApplied[key] then changed = true end
    end
    if not changed then return end
    if InCombatLockdown and InCombatLockdown() then cvarsPending = true; return end
    cvarsPending = false
    for key, def in pairs(CVAR_SETTINGS) do
        local want = db[key] and true or false
        if want ~= lastApplied[key] then
            if want then
                for name, value in pairs(def.on) do SetGameCVar(name, value) end
            elseif lastApplied[key] ~= nil then
                for name, value in pairs(def.off) do SetGameCVar(name, value) end
            end
            lastApplied[key] = want
        end
    end
end

-- Re-applies every setting to every nameplate (called by the menu on each change).
-- Re-sorts every nameplate on screen (who gets one can change with settings or
-- when your group changes).
local function ResortAllPlates()
    local ok, all = pcall(C_NamePlate.GetNamePlates)
    for _, plate in ipairs(ok and all or {}) do
        local unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
        if unit then pcall(OnPlateAdded, unit) end
    end
end

local lastWho
function ns.Refresh()
    local who = tostring(db.showEnemyPlayers) .. db.friendlyWho
    if lastWho ~= nil and lastWho ~= who then ResortAllPlates() end
    lastWho = who
    for plate, f in pairs(plates) do
        ns.ApplyLayout(f)
        if f.unit then pcall(BorrowGameAuras, f, plate) end
        if f.unit then UpdateAll(f) end
    end
    if ns.OnRefresh then ns.OnRefresh() end
    if ns.UpdateActionBars then ns.UpdateActionBars() end
    ApplyVisibilityCVars()
end

--------------------------------------------------------------------------------
-- Global events
--------------------------------------------------------------------------------

local core = CreateFrame("Frame")
core:RegisterEvent("ADDON_LOADED")
core:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 ~= ADDON then return end
        InitDB()
        -- The game reads this while the world loads, so it has to be set here;
        -- a change in the menu shows after logging out and back in.
        local dmg = ns.Lookup(ns.DAMAGE_FONTS, db.damageFont)
        if dmg.path then DAMAGE_TEXT_FONT = dmg.path end
        self:UnregisterEvent("ADDON_LOADED")
        self:RegisterEvent("NAME_PLATE_UNIT_ADDED")
        self:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
        self:RegisterEvent("PLAYER_TARGET_CHANGED")
        self:RegisterEvent("RAID_TARGET_UPDATE")
        self:RegisterEvent("UNIT_THREAT_SITUATION_UPDATE")
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
        self:RegisterEvent("PLAYER_REGEN_DISABLED")
        self:RegisterEvent("PLAYER_ROLES_ASSIGNED")
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        self:RegisterEvent("GROUP_ROSTER_UPDATE")
        if ns.RegisterOptionsPanel then pcall(ns.RegisterOptionsPanel) end
        -- If another addon also claims /fp, WoW may send /fp there instead.
        C_Timer.After(5, function()
            for key in pairs(SlashCmdList) do
                if key ~= "FOREVERPLATES" then
                    local i = 1
                    while _G["SLASH_" .. key .. i] do
                        if tostring(_G["SLASH_" .. key .. i]):lower() == "/fp" then
                            print("|cff9966ffForeverPlates|r: another addon also uses /fp. If /fp doesn't open ForeverPlates, type /fplates instead.")
                            return
                        end
                        i = i + 1
                    end
                end
            end
        end)

        -- Threat events can be sparse; poll lightly as a safety net.
        C_Timer.NewTicker(0.25, function() ForEachActive(UpdateThreat) end)
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        OnPlateAdded(arg1)
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        OnPlateRemoved(arg1)
    elseif event == "PLAYER_TARGET_CHANGED" then
        ForEachActive(UpdateTarget)
    elseif event == "RAID_TARGET_UPDATE" then
        ForEachActive(UpdateRaidIcon)
    elseif event == "PLAYER_ENTERING_WORLD" then
        ApplyVisibilityCVars()
    elseif event == "GROUP_ROSTER_UPDATE" then
        if db.friendlyWho == "group" then ResortAllPlates() end
    else
        if event == "PLAYER_REGEN_ENABLED" and cvarsPending then ApplyVisibilityCVars() end
        ForEachActive(UpdateThreat)
    end
end)

--------------------------------------------------------------------------------
-- Slash commands: /fp opens the menu; a few shortcuts still work.
--------------------------------------------------------------------------------

SLASH_FOREVERPLATES1 = "/fplates"
SLASH_FOREVERPLATES2 = "/fp"
SlashCmdList.FOREVERPLATES = function(msg)
    local cmd, arg = strsplit(" ", strtrim((msg or ""):lower()), 2)
    if cmd == "scale" and tonumber(arg) then
        db.scale = math.max(0.5, math.min(2, tonumber(arg)))
    elseif cmd == "role" and (arg == "auto" or arg == "tank" or arg == "dps") then
        db.role = arg
    elseif cmd == "threat" then
        db.showThreat = not db.showThreat
    elseif cmd == "colors" then
        db.threatColors = not db.threatColors
    elseif cmd == "report" then
        ns.Report()
        return
    elseif cmd == "debug" then
        db.debug = not db.debug
        print("|cff9966ffForeverPlates|r debug " .. (db.debug and "on: walk near some mobs, then screenshot the chat. /fp debug again to stop." or "off."))
        return
    elseif cmd == "totem" then
        local id = NpcID("target")
        if not id then
            print("|cff9966ffForeverPlates|r: target a mob first (the game hides this one's id).")
            return
        end
        db.totemNPCs = db.totemNPCs or {}
        db.totemNPCs[id] = not IsTotem("target")
        wipe(totemCache)
        print("|cff9966ffForeverPlates|r: your target " .. (db.totemNPCs[id] and "now counts as a totem." or "no longer counts as a totem."))
    elseif cmd == "reset" then
        ns.ResetDB()
    elseif cmd == "help" then
        print("|cff9966ffForeverPlates|r: /fp opens the settings menu. Shortcuts:")
        print("  /fp scale <0.5-2>, /fp role auto|tank|dps, /fp threat, /fp colors, /fp reset, /fp debug, /fp report")
        print("  /fp totem: target a mob to make it use (or stop using) the totem colour")
        return
    else
        if ns.OpenConfig then ns.OpenConfig() end
        return
    end
    ns.Refresh()
    print("|cff9966ffForeverPlates|r updated.")
end
