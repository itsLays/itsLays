-- ForeverPlates settings window (/fp). Every change is saved to ForeverPlatesDB and
-- applied live to all nameplates and to the preview plate at the top of the window.
-- Widgets are built from plain frames rather than Blizzard templates so the menu
-- doesn't depend on UI templates that may differ in the Forever client.

local ADDON, ns = ...
local FLAT = ns.FLAT

local ACCENT = { 0.60, 0.40, 1.00 }
local PANEL_BG = { 0.07, 0.06, 0.05, 0.96 }
local CONTROL_BG = { 0.14, 0.12, 0.10, 1 }
local CONTROL_HOVER = { 0.20, 0.17, 0.14, 1 }

local window, preview
local controls = {} -- every control has :Sync() to re-read its value (used after a reset)

local function db() return ns.db end

local function Changed()
    ns.Refresh() -- also redraws the preview via ns.OnRefresh
end

--------------------------------------------------------------------------------
-- Widget helpers
--------------------------------------------------------------------------------

local function Backdrop(f, bg, border)
    f:SetBackdrop({ bgFile = FLAT, edgeFile = FLAT, edgeSize = 1 })
    f:SetBackdropColor(unpack(bg))
    f:SetBackdropBorderColor(unpack(border or { 0, 0, 0, 1 }))
end

local function Text(parent, template, text)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
    fs:SetText(text or "")
    return fs
end

local function Button(parent, label, w, h, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(w, h)
    Backdrop(b, CONTROL_BG)
    b.text = Text(b, "GameFontHighlightSmall", label)
    b.text:SetPoint("CENTER")
    b:SetScript("OnEnter", function(self) self:SetBackdropColor(unpack(CONTROL_HOVER)) end)
    b:SetScript("OnLeave", function(self) self:SetBackdropColor(unpack(self.bg or CONTROL_BG)) end)
    b:SetScript("OnClick", onClick)
    return b
end

-- Pages stack their controls top to bottom in up to two columns.
local function Place(page, widget, height, column)
    local col = column or 1
    page.cursorY = rawget(page, "cursorY") or { -10, -10 }
    widget:SetPoint("TOPLEFT", page, "TOPLEFT", col == 1 and 14 or 250, page.cursorY[col])
    page.cursorY[col] = page.cursorY[col] - height
end

local function Header(page, label, column)
    local fs = Text(page, "GameFontNormal", label)
    local holder = CreateFrame("Frame", nil, page)
    holder:SetSize(220, 20)
    fs:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", 0, 2)
    Place(page, holder, 26, column)
end

local function Check(page, label, key, column)
    local holder = CreateFrame("Frame", nil, page)
    holder:SetSize(220, 24)
    local cb = CreateFrame("CheckButton", nil, holder)
    cb:SetSize(24, 24)
    cb:SetPoint("LEFT")
    cb:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
    cb:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
    cb:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
    cb:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
    local fs = Text(holder, "GameFontHighlightSmall", label)
    fs:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    cb:SetScript("OnClick", function(self)
        db()[key] = self:GetChecked() and true or false
        Changed()
    end)
    function holder:Sync() cb:SetChecked(db()[key]) end
    controls[#controls + 1] = holder
    Place(page, holder, 26, column)
    return holder
end

local function Slider(page, label, key, minV, maxV, step, fmt, column)
    local holder = CreateFrame("Frame", nil, page)
    holder:SetSize(220, 40)
    local title = Text(holder, "GameFontHighlightSmall", label)
    title:SetPoint("TOPLEFT")
    local valueText = Text(holder, "GameFontNormalSmall")
    valueText:SetPoint("TOPRIGHT")

    local s = CreateFrame("Slider", nil, holder, "BackdropTemplate")
    s:SetOrientation("HORIZONTAL")
    s:SetSize(220, 12)
    s:SetPoint("TOPLEFT", 0, -18)
    Backdrop(s, CONTROL_BG)
    s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    s:SetMinMaxValues(minV, maxV)
    s:SetValueStep(step)
    s:SetObeyStepOnDrag(true)
    s:EnableMouseWheel(true)

    local function show(v) valueText:SetText(string.format(fmt or "%d", v)) end
    local syncing = false
    s:SetScript("OnValueChanged", function(self, v)
        v = math.floor(v / step + 0.5) * step
        show(v)
        if syncing or db()[key] == v then return end
        db()[key] = v
        Changed()
    end)
    s:SetScript("OnMouseWheel", function(self, delta)
        self:SetValue(math.max(minV, math.min(maxV, self:GetValue() + delta * step)))
    end)
    function holder:Sync()
        syncing = true
        s:SetValue(db()[key])
        show(db()[key])
        syncing = false
    end
    controls[#controls + 1] = holder
    Place(page, holder, 44, column)
    return holder
end

-- A value picker: left-click for the next option, right-click for the previous.
local function Choice(page, label, key, options, column, showFont)
    local holder = CreateFrame("Frame", nil, page)
    holder:SetSize(220, 42)
    local title = Text(holder, "GameFontHighlightSmall", label)
    title:SetPoint("TOPLEFT")
    local b = Button(holder, "", 220, 20)
    b:SetPoint("TOPLEFT", 0, -16)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local l = Text(b, "GameFontNormalSmall", "<")
    l:SetPoint("LEFT", 8, 0)
    local r = Text(b, "GameFontNormalSmall", ">")
    r:SetPoint("RIGHT", -8, 0)

    local function index()
        for i, o in ipairs(options) do
            if o.value == db()[key] then return i end
        end
        return 1
    end
    b:SetScript("OnClick", function(_, mouse)
        local i = index() + (mouse == "RightButton" and -1 or 1)
        if i > #options then i = 1 elseif i < 1 then i = #options end
        db()[key] = options[i].value
        holder:Sync()
        Changed()
        if key == "damageFont" then ns.SyncControls() end
    end)
    function holder:Sync()
        local o = options[index()]
        b.text:SetText(o.label)
        -- Font pickers show each name in its own font
        if showFont then
            if not (o.path and b.text:SetFont(o.path, 13, "")) then b.text:SetFontObject("GameFontHighlightSmall") end
        end
    end
    controls[#controls + 1] = holder
    Place(page, holder, 46, column)
    return holder
end

local function Note(page, text, column)
    local holder = CreateFrame("Frame", nil, page)
    holder:SetSize(220, 16)
    local fs = Text(holder, "GameFontDisableSmall", text)
    fs:SetPoint("TOPLEFT")
    Place(page, holder, 20, column)
end

-- Sample numbers drawn in the chosen damage font
local function DamageSample(page, column)
    local holder = CreateFrame("Frame", nil, page)
    holder:SetSize(220, 44)
    -- A font must be set before SetText; Sync swaps in the chosen damage font
    local fs = holder:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    fs:SetPoint("LEFT", 4, 0)
    fs:SetTextColor(1, 0.82, 0)
    fs:SetText("6   10   142")
    function holder:Sync()
        local o = ns.Lookup(ns.DAMAGE_FONTS, db().damageFont)
        if not (o.path and fs:SetFont(o.path, 30, "OUTLINE")) then
            fs:SetFont("Fonts\\FRIZQT__.TTF", 30, "OUTLINE") -- the game's usual damage font
        end
    end
    controls[#controls + 1] = holder
    Place(page, holder, 48, column)
end

local function OpenColorPicker(key, onChange)
    local c = db().colors[key]
    local r, g, b = c[1], c[2], c[3]
    local function apply(nr, ng, nb)
        c[1], c[2], c[3] = nr, ng, nb
        onChange()
    end
    if ColorPickerFrame.SetupColorPickerAndShow then
        ColorPickerFrame:SetupColorPickerAndShow({
            r = r, g = g, b = b, hasOpacity = false,
            swatchFunc = function() apply(ColorPickerFrame:GetColorRGB()) end,
            cancelFunc = function() apply(r, g, b) end,
        })
    else
        ColorPickerFrame.hasOpacity = false
        ColorPickerFrame.func = function() apply(ColorPickerFrame:GetColorRGB()) end
        ColorPickerFrame.cancelFunc = function() apply(r, g, b) end
        ColorPickerFrame:SetColorRGB(r, g, b)
        ColorPickerFrame:Hide()
        ColorPickerFrame:Show()
    end
end

local function Swatch(page, label, key, column)
    local holder = CreateFrame("Frame", nil, page)
    holder:SetSize(220, 24)
    local b = CreateFrame("Button", nil, holder, "BackdropTemplate")
    b:SetSize(28, 16)
    b:SetPoint("LEFT")
    Backdrop(b, { 1, 1, 1, 1 })
    local fs = Text(holder, "GameFontHighlightSmall", label)
    fs:SetPoint("LEFT", b, "RIGHT", 8, 0)
    function holder:Sync()
        local c = db().colors[key]
        b:SetBackdropColor(c[1], c[2], c[3], 1)
    end
    b:SetScript("OnClick", function()
        OpenColorPicker(key, function() holder:Sync(); Changed() end)
    end)
    b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(1, 1, 1, 1) end)
    b:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(0, 0, 0, 1) end)
    controls[#controls + 1] = holder
    Place(page, holder, 26, column)
    return holder
end

--------------------------------------------------------------------------------
-- Preview plate: a static copy of your target's nameplate
--------------------------------------------------------------------------------

local PREVIEW_AURAS = {
    { icon = "Interface\\Icons\\Spell_Shadow_AbominationExplosion", start = 4, dur = 18 },
    { icon = "Interface\\Icons\\Spell_Shadow_CurseOfSargeras", start = 10, dur = 24, stacks = 3 },
    { icon = "Interface\\Icons\\Spell_Shadow_Requiem", start = 30, dur = 330 },
}

local function FillPreview()
    if not preview then return end
    local d, f = db(), preview
    ns.ApplyLayout(f)
    f:SetScale(math.min(d.scale * d.targetScale, 1.6))

    f.health:SetMinMaxValues(0, 100)
    f.health:SetValue(68.4)
    f.health:SetStatusBarColor(ns.C(d.threatColors and "dpsAggro" or "hostile"))
    f.name:SetText("Edwin VanCleef")
    f.level:SetText("20+")
    if d.levelColor == "gold" then f.level:SetTextColor(1, 0.82, 0) else f.level:SetTextColor(1, 1, 1) end
    if d.healthFormat == "value" then
        f.hpText:SetText("3.7K")
    elseif d.healthFormat == "percent" then
        f.hpText:SetText("68.4%")
    else
        f.hpText:SetText("3.7K 68.4%")
    end

    f.targetBorder:SetShown(d.targetBorder)
    f.arrowL:SetShown(d.targetArrows)
    f.arrowR:SetShown(d.targetArrows)

    f.threat:SetText("100%")
    f.threat:SetTextColor(1, 0, 0)
    f.threat:SetShown(d.showThreat)

    local shown = d.showAuras and math.min(#PREVIEW_AURAS, d.auraMax) or 0
    for i, a in ipairs(f.auras) do
        local info = PREVIEW_AURAS[i]
        if i <= shown and info then
            a.icon:SetTexture(info.icon)
            if not a.previewStarted then
                a.cd:SetCooldown(GetTime() - info.start, info.dur)
                a.previewStarted = true
            end
            a.count:SetText(info.stacks or "")
            a:Show()
        else
            a:Hide()
        end
    end
    ns.LayoutAuraRow(f, shown)

    f.raid:SetTexCoord(0.75, 1, 0.25, 0.5) -- skull
    f.raid:SetShown(d.showRaid)

    local cb = f.cast
    cb:SetMinMaxValues(0, 1)
    cb:SetValue(0.6)
    cb:SetStatusBarColor(ns.C("cast"))
    cb.icon:SetTexture("Interface\\Icons\\Spell_Shadow_ShadowBolt")
    cb.text:SetText("Shadow Bolt")
    cb:SetShown(d.showCast)
end
ns.OnRefresh = FillPreview

--------------------------------------------------------------------------------
-- Pages
--------------------------------------------------------------------------------

local PAGES = {
    { name = "General", build = function(p)
        Header(p, "Size")
        Slider(p, "Scale", "scale", 0.5, 2, 0.05, "%.2f")
        Slider(p, "Width", "width", 80, 250, 1)
        Slider(p, "Height", "height", 6, 40, 1)
        Header(p, "Look", 2)
        Choice(p, "Bar texture", "texture", ns.TEXTURES, 2)
        Choice(p, "Nameplate font", "font", ns.FONTS, 2, true)
        Choice(p, "Text outline", "outline", ns.OUTLINES, 2)
        Slider(p, "Font size", "fontSize", 6, 20, 1, nil, 2)
        Header(p, "Visibility")
        Check(p, "Always show enemy nameplates", "alwaysShowPlates")
        Note(p, "Off: only your target and mobs fighting you.")
        Check(p, "Nameplates on enemy players", "showEnemyPlayers")
    end },
    { name = "Health", build = function(p)
        Header(p, "Text on the health bar")
        Check(p, "Show name", "showName")
        Check(p, "Show level", "showLevel")
        Choice(p, "Level colour", "levelColor", {
            { value = "white",      label = "White" },
            { value = "gold",       label = "Gold" },
            { value = "difficulty", label = "Difficulty (brightened)" },
        })
        Choice(p, "Last names", "lastName", {
            { value = "game",   label = "Follow game setting" },
            { value = "always", label = "Always show" },
            { value = "never",  label = "Never show" },
        })
        Choice(p, "Health text", "healthFormat", {
            { value = "both",    label = "3.7K 68.4%" },
            { value = "percent", label = "68.4%" },
            { value = "value",   label = "3.7K" },
            { value = "none",    label = "Hidden" },
        })
        Header(p, "Bar colours", 2)
        Swatch(p, "Hostile", "hostile", 2)
        Swatch(p, "Neutral", "neutral", 2)
        Swatch(p, "Friendly", "friendly", 2)
        Swatch(p, "Tapped by someone else", "tapped", 2)
        Swatch(p, "Totems", "totem", 2)
        Check(p, "Colour totems", "colorTotems", 2)
        Slider(p, "Totem if max health is at most (0 = off)", "totemMaxHealth", 0, 100, 5, nil, 2)
        Check(p, "Grey when someone else has the tag", "greyTapped", 2)
    end },
    { name = "Target", build = function(p)
        Header(p, "Your current target")
        Check(p, "Show border", "targetBorder")
        Check(p, "Show arrows", "targetArrows")
        Slider(p, "Target size boost", "targetScale", 1, 1.5, 0.05, "x%.2f")
        Swatch(p, "Border and arrow colour", "target")
        Header(p, "Other nameplates", 2)
        Slider(p, "Opacity while you have a target", "nonTargetAlpha", 0.2, 1, 0.05, "%.2f", 2)
    end },
    { name = "Threat", build = function(p)
        Header(p, "Threat %")
        Check(p, "Show threat %", "showThreat")
        Choice(p, "Position above the bar", "threatPos", {
            { value = "left",   label = "Left" },
            { value = "center", label = "Centre" },
            { value = "right",  label = "Right" },
        })
        Slider(p, "Text size", "threatSize", 6, 20, 1)
        Header(p, "Threat colours on the bar", 2)
        Check(p, "Colour the bar by threat", "threatColors", 2)
        Choice(p, "Colour mode", "role", {
            { value = "auto", label = "Auto (group role)" },
            { value = "dps",  label = "DPS / healer" },
            { value = "tank", label = "Tank" },
        }, 2)
        Swatch(p, "DPS: about to pull", "dpsWarn", 2)
        Swatch(p, "DPS: you have aggro", "dpsAggro", 2)
        Swatch(p, "Tank: solid aggro", "tankSolid", 2)
        Swatch(p, "Tank: losing aggro", "tankLosing", 2)
        Swatch(p, "Tank: lost aggro", "tankLost", 2)
    end },
    { name = "Buffs & debuffs", build = function(p)
        Header(p, "Your debuffs")
        Check(p, "Show debuffs", "showAuras")
        Choice(p, "Debuff icons", "auraSource", {
            { value = "game",  label = "Game's own (works in combat)" },
            { value = "addon", label = "ForeverPlates' own" },
        })
        Slider(p, "How many", "auraMax", 1, ns.MAX_AURA_ICONS, 1)
        Choice(p, "Side", "auraSide", {
            { value = "right",  label = "Right" },
            { value = "center", label = "Centre" },
            { value = "left",   label = "Left" },
        })
        Check(p, "Show stack count", "auraStacks")
        Header(p, "Icons", 2)
        Slider(p, "Icon width (ForeverPlates' own)", "auraWidth", 12, 40, 1, nil, 2)
        Slider(p, "Icon height (ForeverPlates' own)", "auraHeight", 10, 40, 1, nil, 2)
        Slider(p, "Countdown text size", "auraTimerSize", 6, 20, 1, nil, 2)
        Slider(p, "Game's own icon size", "gameAuraScale", 0.5, 2, 0.05, "%.2f", 2)
        Header(p, "Buffs (game's own icons)", 2)
        Check(p, "Show buffs on enemies", "showBuffs", 2)
        Check(p, "Show buffs on allies", "showAllyBuffs", 2)
        Choice(p, "Buff side", "buffSide", {
            { value = "left",   label = "Left" },
            { value = "center", label = "Centre" },
            { value = "right",  label = "Right" },
        }, 2)
        Choice(p, "Buffs on allies", "friendlyBuffs", {
            { value = "all",  label = "All buffs" },
            { value = "mine", label = "Only buffs you cast" },
        }, 2)
    end },
    { name = "Cast bar", build = function(p)
        Header(p, "Cast bar")
        Check(p, "Show cast bar", "showCast")
        Check(p, "Show spell icon", "castIcon")
        Check(p, "Show spell name", "castText")
        Slider(p, "Height", "castHeight", 4, 24, 1)
        Header(p, "Colours", 2)
        Swatch(p, "Interruptible", "cast", 2)
        Swatch(p, "Can't be interrupted", "castLocked", 2)
    end },
    { name = "Damage numbers", build = function(p)
        Header(p, "Numbers that float up from hits")
        Choice(p, "Damage number font", "damageFont", ns.DAMAGE_FONTS, nil, true)
        DamageSample(p)
        Note(p, "Separate from the nameplate font.")
        Note(p, "Log out and back in to see a change in game.")
    end },
    { name = "Action bars", build = function(p)
        Header(p, "Action bars")
        Check(p, "Hide empty action bar slots", "hideEmptyButtons")
        Note(p, "Empty slots reappear while you drag a spell")
        Note(p, "or item, so you can still drop it in.")
        Header(p, "Hide empty slots on", 2)
        for i = 1, ns.ACTION_BAR_COUNT or 8 do
            Check(p, "Action Bar " .. i .. (i == 1 and " (main bar)" or ""), "hideEmptyBar" .. i, 2)
        end
    end },
    { name = "Friendly", build = function(p)
        Header(p, "Friendly nameplates")
        Check(p, "Use ForeverPlates bars on allies", "styleFriendly")
        Check(p, "Show friendly nameplates", "showFriendlyPlates")
        Check(p, "Include friendly NPCs", "friendlyNPCs")
        Choice(p, "Friendly nameplates on", "friendlyWho", {
            { value = "everyone", label = "Everyone" },
            { value = "group",    label = "Party/raid (others: name only)" },
        })
        Check(p, "Show level on allies", "friendlyLevel")
        Slider(p, "Friendly nameplate size", "friendlyScale", 0.5, 1.5, 0.05, "x%.2f")
        Note(p, "Players use their class colour.")
        Note(p, "In dungeons and raids the game keeps")
        Note(p, "its own friendly nameplates.")
        Note(p, "Shift+V also toggles friendly nameplates.")
    end },
    { name = "Raid marker", build = function(p)
        Header(p, "Raid marker")
        Check(p, "Show raid marker", "showRaid")
        Slider(p, "Size", "raidSize", 10, 40, 1)
    end },
}

--------------------------------------------------------------------------------
-- Window
--------------------------------------------------------------------------------

local function SyncAll()
    for _, c in ipairs(controls) do c:Sync() end
end
ns.SyncControls = SyncAll

local function BuildWindow()
    window = CreateFrame("Frame", "ForeverPlatesConfig", UIParent, "BackdropTemplate")
    window:SetSize(640, 560)
    window:SetPoint("CENTER")
    window:SetFrameStrata("DIALOG")
    window:SetToplevel(true)
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", window.StopMovingOrSizing)
    Backdrop(window, PANEL_BG)
    tinsert(UISpecialFrames, "ForeverPlatesConfig") -- Escape closes it

    local title = Text(window, "GameFontNormalLarge", "ForeverPlates")
    title:SetPoint("TOPLEFT", 14, -12)
    local hint = Text(window, "GameFontDisableSmall", "Changes save and apply instantly")
    hint:SetPoint("LEFT", title, "RIGHT", 10, -1)

    local close = Button(window, "X", 22, 22, function() window:Hide() end)
    close:SetPoint("TOPRIGHT", -8, -8)

    -- Preview strip
    local box = CreateFrame("Frame", nil, window, "BackdropTemplate")
    box:SetPoint("TOPLEFT", 14, -40)
    box:SetPoint("TOPRIGHT", -14, -40)
    box:SetHeight(120)
    Backdrop(box, { 0.02, 0.02, 0.02, 1 })
    box:SetClipsChildren(true)
    local boxLabel = Text(box, "GameFontDisableSmall", "Preview: your target")
    boxLabel:SetPoint("TOPLEFT", 8, -6)
    local anchor = CreateFrame("Frame", nil, box)
    anchor:SetSize(1, 1)
    anchor:SetPoint("CENTER", 0, -6)
    preview = ns.CreatePlateFrame(anchor)

    -- Tabs on the left, pages on the right
    local content = CreateFrame("Frame", nil, window, "BackdropTemplate")
    content:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 118, -10)
    content:SetPoint("BOTTOMRIGHT", -14, 48)
    Backdrop(content, { 0.10, 0.09, 0.07, 1 })

    local tabs, pages = {}, {}
    local function select(i)
        for j, page in ipairs(pages) do
            page:SetShown(i == j)
            tabs[j].bg = (i == j) and { ACCENT[1] * 0.45, ACCENT[2] * 0.45, ACCENT[3] * 0.45, 1 } or CONTROL_BG
            tabs[j]:SetBackdropColor(unpack(tabs[j].bg))
            tabs[j]:SetBackdropBorderColor(unpack((i == j) and { ACCENT[1], ACCENT[2], ACCENT[3], 1 } or { 0, 0, 0, 1 }))
        end
    end
    for i, def in ipairs(PAGES) do
        local tab = Button(window, def.name, 108, 26, function() select(i) end)
        tab:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -10 - (i - 1) * 30)
        tabs[i] = tab
        local page = CreateFrame("Frame", nil, content)
        page:SetAllPoints()
        page:Hide()
        def.build(page)
        pages[i] = page
    end

    -- Reset asks for a second click instead of popping a dialog
    local reset
    reset = Button(window, "Reset all settings", 150, 24, function()
        if reset.armed then
            reset.armed = false
            reset.text:SetText("Reset all settings")
            ns.ResetDB()
            SyncAll()
            Changed()
            print("|cff9966ffForeverPlates|r: settings reset to defaults.")
        else
            reset.armed = true
            reset.text:SetText("|cffff5555Click again to reset|r")
            C_Timer.After(3, function()
                if reset.armed then
                    reset.armed = false
                    reset.text:SetText("Reset all settings")
                end
            end)
        end
    end)
    reset:SetPoint("BOTTOMLEFT", 14, 14)

    local done = Button(window, "Done", 100, 24, function() window:Hide() end)
    done:SetPoint("BOTTOMRIGHT", -14, 14)

    local tip = Text(window, "GameFontDisableSmall", "Right-click a choice to go back")
    tip:SetPoint("BOTTOM", 0, 20)

    select(1)
end

-- /fp always opens the window (and brings it to the front) rather than toggling,
-- so it never closes a window that was open behind something else. The window is
-- shown before its controls are filled in, so a problem there can't keep it hidden.
local warned = {}
local function Warn(what, err)
    if warned[what] then return end
    warned[what] = true
    print("|cff9966ffForeverPlates|r: problem while " .. what .. ": " .. tostring(err))
end

function ns.OpenConfig()
    if not window then
        local ok, err = pcall(BuildWindow)
        if not ok then Warn("building the settings window", err) end
        if not window then return end
    end
    window:Show()
    window:Raise()
    local ok, err = pcall(SyncAll)
    if not ok then Warn("filling in the settings", err) end
    ok, err = pcall(FillPreview)
    if not ok then Warn("drawing the preview", err) end
end
ns.ToggleConfig = ns.OpenConfig

-- Esc > Options > AddOns entry with a button that opens the window.
function ns.RegisterOptionsPanel()
    if not (Settings and Settings.RegisterCanvasLayoutCategory) then return end
    local panel = CreateFrame("Frame")
    local title = Text(panel, "GameFontNormalLarge", "ForeverPlates")
    title:SetPoint("TOPLEFT", 16, -16)
    local sub = Text(panel, "GameFontHighlightSmall", "All settings are in the ForeverPlates window. You can also type /fp.")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    local open = Button(panel, "Open ForeverPlates settings", 200, 26, function()
        if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
        if not (window and window:IsShown()) then ns.ToggleConfig() end
    end)
    open:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -14)
    local category = Settings.RegisterCanvasLayoutCategory(panel, "ForeverPlates")
    Settings.RegisterAddOnCategory(category)
end
