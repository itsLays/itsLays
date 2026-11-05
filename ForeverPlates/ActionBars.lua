-- Hides empty action bar slots (the see-through boxes with nothing in them).
-- Slots reappear while you drag a spell or item so you can still drop it in.
-- Only alpha is changed: action buttons are protected frames, and Show/Hide on them
-- would be blocked in combat, but SetAlpha is always allowed.

local ADDON, ns = ...

-- In Edit Mode order: index 1 is "Action Bar 1" (the main bar), and so on.
-- Each bar has its own setting, hideEmptyBar1 .. hideEmptyBar8.
local BAR_PREFIXES = {
    "ActionButton",
    "MultiBarBottomLeftButton",
    "MultiBarBottomRightButton",
    "MultiBarRightButton",
    "MultiBarLeftButton",
    "MultiBar5Button",
    "MultiBar6Button",
    "MultiBar7Button",
}
ns.ACTION_BAR_COUNT = #BAR_PREFIXES

local buttons, hooked, barIndex = {}, {}, {}
local dragging = false

local function ButtonHasAction(button)
    local ok, has = pcall(function()
        local action = button.action
        if not action and button.CalculateAction then action = button:CalculateAction() end
        return action and HasAction(action) and true or false
    end)
    return not ok or has -- if we can't tell, leave it visible
end

local function UpdateButton(button)
    local db = ns.db
    local hide = db and db.hideEmptyButtons and db["hideEmptyBar" .. barIndex[button]]
        and not dragging and not ButtonHasAction(button)
    button:SetAlpha(hide and 0 or 1)
end

local function UpdateAll()
    for _, button in ipairs(buttons) do UpdateButton(button) end
end
ns.UpdateActionBars = UpdateAll

local function Collect()
    for bar, prefix in ipairs(BAR_PREFIXES) do
        for i = 1, 12 do
            local button = _G[prefix .. i]
            if button and not hooked[button] then
                hooked[button] = true
                barIndex[button] = bar
                buttons[#buttons + 1] = button
                -- Re-check whenever Blizzard refreshes the button (page swaps, stance bars...)
                for _, method in ipairs({ "Update", "UpdateAction" }) do
                    if type(button[method]) == "function" then
                        hooksecurefunc(button, method, UpdateButton)
                    end
                end
            end
        end
    end
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        Collect()
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        self:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
        self:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
        self:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
        self:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
        self:RegisterEvent("ACTIONBAR_SHOWGRID")
        self:RegisterEvent("ACTIONBAR_HIDEGRID")
        self:RegisterEvent("PET_BAR_UPDATE")
        pcall(self.RegisterEvent, self, "EDIT_MODE_LAYOUTS_UPDATED")
    elseif event == "ACTIONBAR_SHOWGRID" then
        dragging = true -- picked up a spell/item: show every slot as a drop target
    elseif event == "ACTIONBAR_HIDEGRID" then
        dragging = false
    end
    UpdateAll()
end)
