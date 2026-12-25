local _, ns = ...

-- The settings window, the first-load choice and /enemylist.
-- Its layout is inspired by EllesmereUI's settings: sidebar, page header, titled groups in two columns, flat controls.

local WIDTH, HEIGHT = 980, 640
local SIDEBAR, HEADER, PAD = 184, 80, 22
local CELL_WIDTH, CELL_HEIGHT, HEADING_HEIGHT, FIRST_HEADING = 364, 42, 38, 26
local CONTROL_WIDTH, MARGIN = 150, 12
local window
local pages = {}
local painters = {} -- functions that recolour the window; each gets the theme's accent, text and background colours

function ns.RefreshOptions()
    if not window then return end
    -- The theme's own colours, so changing one of the list's colours does not change this window.
    local theme = ns.ThemeColors(ns.db.theme)
    local accent = CreateColor(ns.ParseColor(theme.gcdColor))
    local text = CreateColor(ns.ParseColor(theme.debuffTextColor))
    local background = CreateColor(ns.ParseColor(theme.bgColor))
    for _, paint in ipairs(painters) do paint(accent, text, background) end
    local r, g, b = accent:GetRGB()
    window.lock:SetLabel(ns.db.locked and "Unlock the list" or "Lock the list")
    for _, page in ipairs(pages) do
        for _, refresh in ipairs(page.refreshers) do refresh(r, g, b) end
    end
end

function ns.SetOption(key, value)
    if ns.db[key] == value then return end
    ns.db[key] = value
    if key:sub(1, 10) == "classColor" then ns.db.customClassColors = true end
    if key == "theme" then ns.ApplyTheme(value) end
    C_Timer.After(0, ns.RefreshOptions) -- not now, because a menu or slider may still be handling the click
    ns.UpdateMinimapButton()
    ns.QueueRefresh()
end

local function UseStyle(name)
    ns.ApplyStyle(name)
    ns.RefreshOptions()
    ns.QueueRefresh()
end

-- Drawing -------------------------------------------------------------------------------------------------

local function AddFill(parent, layer, r, g, b, a)
    local fill = parent:CreateTexture(nil, layer)
    fill:SetColorTexture(r, g, b, a)
    return fill
end

local function AddText(parent, size, opacity)
    local text = parent:CreateFontString(nil, "OVERLAY")
    local path = ns.skin and ns.skin.GetFont()
    if not path or not text:SetFont(path, size, "") then text:SetFont(STANDARD_TEXT_FONT, size, "") end
    painters[#painters + 1] = function(_, color) text:SetTextColor(color.r, color.g, color.b, opacity) end
    text:SetJustifyH("LEFT")
    return text
end

-- A dark box with a thin light edge that brightens under the mouse.
local function AddBox(frame)
    local edge = AddFill(frame, "BACKGROUND", 1, 1, 1, 0.14)
    edge:SetAllPoints()
    local fill = AddFill(frame, "BORDER", 0, 0, 0, 1)
    painters[#painters + 1] = function(_, _, color) fill:SetColorTexture(color.r, color.g, color.b) end
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMRIGHT", -1, 1)
    local hover = AddFill(frame, "HIGHLIGHT", 1, 1, 1, 0.07)
    hover:SetAllPoints()
end

local function AddButton(parent, width, onClick)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, 26)
    AddBox(button)
    local text = AddText(button, 12, 0.9)
    text:SetPoint("CENTER")
    button:SetScript("OnClick", onClick)
    function button:SetLabel(label) text:SetText(label) end
    return button
end

-- Controls ------------------------------------------------------------------------------------------------
-- Each returns a function that shows the current value. It is given the accent colour.

local function AddSwitch(cell, key)
    local switch = CreateFrame("CheckButton", nil, cell)
    switch:SetSize(36, 18)
    switch:SetPoint("RIGHT", -MARGIN, 0)
    local track = AddFill(switch, "BACKGROUND", 1, 1, 1, 1)
    track:SetAllPoints()
    local knob = AddFill(switch, "ARTWORK", 1, 1, 1, 1)
    knob:SetSize(14, 14)
    switch:SetScript("OnClick", function(self) ns.SetOption(key, self:GetChecked() and true or false) end)
    return function(r, g, b)
        local on = ns.db[key]
        switch:SetChecked(on)
        knob:ClearAllPoints()
        if on then
            knob:SetPoint("RIGHT", -2, 0)
            knob:SetColorTexture(1, 1, 1)
            track:SetColorTexture(r, g, b)
        else
            knob:SetPoint("LEFT", 2, 0)
            knob:SetColorTexture(0.65, 0.65, 0.65)
            track:SetColorTexture(1, 1, 1, 0.15)
        end
    end
end

local function AddSlider(cell, key, low, high, step)
    local box = CreateFrame("EditBox", nil, cell)
    box:SetSize(38, 20)
    box:SetPoint("RIGHT", -MARGIN, 0)
    box:SetAutoFocus(false)
    box:SetFont(STANDARD_TEXT_FONT, 11, "")
    box:SetJustifyH("CENTER")
    AddBox(box)
    painters[#painters + 1] = function(_, color) box:SetTextColor(color.r, color.g, color.b) end

    local slider = CreateFrame("Slider", nil, cell)
    slider:SetOrientation("HORIZONTAL")
    slider:SetSize(CONTROL_WIDTH - 46, 18)
    slider:SetPoint("RIGHT", box, "LEFT", -8, 0)
    slider:SetMinMaxValues(low, high)
    slider:SetValueStep(step)
    slider:SetObeyStepOnDrag(true)
    local track = AddFill(slider, "BACKGROUND", 1, 1, 1, 0.15)
    track:SetPoint("LEFT")
    track:SetPoint("RIGHT")
    track:SetHeight(4)
    local thumb = AddFill(slider, "OVERLAY", 1, 1, 1, 1)
    thumb:SetSize(8, 14)
    slider:SetThumbTexture(thumb)
    local fill = AddFill(slider, "ARTWORK", 1, 1, 1, 1)
    fill:SetHeight(4)
    fill:SetPoint("LEFT")
    fill:SetPoint("RIGHT", thumb, "LEFT")

    slider:SetScript("OnValueChanged", function(_, value, byUser)
        if byUser then
            value = math.floor(value + 0.5)
            box:SetText(tostring(value))
            ns.SetOption(key, value)
        end
    end)
    local function ShowValue() box:SetText(tostring(ns.db[key])) end
    box:SetScript("OnEnterPressed", function()
        local value = tonumber(box:GetText())
        if value then ns.SetOption(key, math.max(low, math.min(high, math.floor(value + 0.5)))) end
        box:ClearFocus()
    end)
    box:SetScript("OnEscapePressed", function() box:ClearFocus() end)
    box:SetScript("OnEditFocusLost", ShowValue)
    return function(r, g, b)
        slider:SetValue(ns.db[key])
        fill:SetColorTexture(r, g, b)
        if not box:HasFocus() then ShowValue() end
    end
end

-- One list for every dropdown. Not the game's own menu, which cannot be given the theme's colours.
local MENU_WIDTH, MENU_ROWS, ROW_HEIGHT = 210, 14, 24
local menu

local function CreateMenu()
    -- Covers the screen, so a click anywhere else closes the list.
    menu = CreateFrame("Button", nil, window)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetAllPoints(UIParent)
    menu:RegisterForClicks("AnyDown")
    menu:SetScript("OnClick", menu.Hide)
    menu:SetScript("OnHide", menu.Hide) -- so it does not come back with the window
    menu:Hide()

    menu.box = CreateFrame("Frame", nil, menu)
    menu.box:SetClampedToScreen(true)
    menu.box:EnableMouse(true)
    local edge = AddFill(menu.box, "BACKGROUND", 1, 1, 1, 1)
    edge:SetAllPoints()
    local fill = AddFill(menu.box, "BORDER", 0, 0, 0, 1)
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMRIGHT", -1, 1)

    menu.rows = {}
    for i = 1, MENU_ROWS do
        local row = CreateFrame("Button", nil, menu.box)
        row:SetHeight(ROW_HEIGHT)
        row:SetPoint("TOPLEFT", 1, -4 - (i - 1) * ROW_HEIGHT)
        AddFill(row, "HIGHLIGHT", 1, 1, 1, 0.1):SetAllPoints()
        row.selected = AddFill(row, "ARTWORK", 1, 1, 1, 1)
        row.selected:SetPoint("TOPLEFT")
        row.selected:SetPoint("BOTTOMLEFT")
        row.selected:SetWidth(3)
        row.text = AddText(row, 12, 1)
        row.text:SetPoint("LEFT", 12, 0)
        row.text:SetPoint("RIGHT", -6, 0)
        row.text:SetWordWrap(false)
        row:SetScript("OnClick", function()
            menu:Hide()
            ns.SetOption(menu.key, row.value)
        end)
        menu.rows[i] = row
    end

    local scroll = CreateFrame("Slider", nil, menu.box)
    scroll:SetOrientation("VERTICAL")
    scroll:SetWidth(8)
    scroll:SetPoint("TOPRIGHT", -4, -4)
    scroll:SetPoint("BOTTOMRIGHT", -4, 4)
    scroll:SetValueStep(1)
    scroll:SetObeyStepOnDrag(true)
    AddFill(scroll, "BACKGROUND", 1, 1, 1, 0.1):SetAllPoints()
    local thumb = AddFill(scroll, "OVERLAY", 1, 1, 1, 1)
    thumb:SetSize(8, 40)
    scroll:SetThumbTexture(thumb)
    menu.scroll = scroll

    function menu.Draw(offset)
        for i, row in ipairs(menu.rows) do
            local choice = menu.choices[i + offset]
            row:SetShown(choice ~= nil)
            if choice then
                local current = choice[1] == ns.db[menu.key]
                local color = current and menu.accent or menu.color
                row.value = choice[1]
                row.text:SetText(choice[2])
                row.text:SetTextColor(color.r, color.g, color.b)
                row.selected:SetShown(current)
            end
        end
    end
    scroll:SetScript("OnValueChanged", function(_, value) menu.Draw(math.floor(value + 0.5)) end)
    menu:EnableMouseWheel(true)
    menu:SetScript("OnMouseWheel", function(_, delta) scroll:SetValue(scroll:GetValue() - delta * 2) end)

    painters[#painters + 1] = function(accent, text, background)
        menu.accent, menu.color = accent, text
        fill:SetColorTexture(background.r, background.g, background.b)
        -- Solid, because the list can hang over the edge of the window.
        edge:SetColorTexture(background.r * 0.7 + text.r * 0.3, background.g * 0.7 + text.g * 0.3, background.b * 0.7 + text.b * 0.3)
        thumb:SetColorTexture(accent.r, accent.g, accent.b)
        for _, row in ipairs(menu.rows) do row.selected:SetColorTexture(accent.r, accent.g, accent.b) end
    end
end

local function OpenMenu(dropdown, key, choices)
    menu.key, menu.choices = key, choices
    local visible = math.min(#choices, MENU_ROWS)
    local hidden = #choices - visible
    local offset = 0
    for i, choice in ipairs(choices) do
        if choice[1] == ns.db[key] then offset = math.max(0, math.min(hidden, i - math.ceil(MENU_ROWS / 2))) end
    end
    menu.box:SetSize(MENU_WIDTH, visible * ROW_HEIGHT + 8)
    menu.box:ClearAllPoints()
    menu.box:SetPoint("TOPRIGHT", dropdown, "BOTTOMRIGHT", 0, -2)
    for _, row in ipairs(menu.rows) do row:SetWidth(MENU_WIDTH - (hidden > 0 and 16 or 2)) end
    menu.scroll:SetShown(hidden > 0)
    menu.scroll:SetMinMaxValues(0, hidden)
    menu.scroll:SetValue(offset)
    menu.Draw(offset)
    menu:Show()
end

local function AddDropdown(cell, key, info)
    local dropdown = CreateFrame("Button", nil, cell)
    dropdown:SetSize(CONTROL_WIDTH, 22)
    dropdown:SetPoint("RIGHT", -MARGIN, 0)
    AddBox(dropdown)
    local arrow = dropdown:CreateTexture(nil, "OVERLAY")
    arrow:SetTexture(ns.ICONS .. "down.tga")
    arrow:SetSize(10, 10)
    arrow:SetPoint("RIGHT", -6, 0)
    painters[#painters + 1] = function(color) arrow:SetVertexColor(color.r, color.g, color.b) end
    local text = AddText(dropdown, 11, 0.9)
    text:SetPoint("LEFT", 8, 0)
    text:SetPoint("RIGHT", arrow, "LEFT", -4, 0)
    text:SetWordWrap(false)

    local function Choices()
        if not info.media then return info.choices end
        local choices = {}
        for i, name in ipairs(ns.MediaNames(info.media)) do choices[i] = { name, name } end
        return choices
    end
    dropdown:SetScript("OnClick", function() OpenMenu(dropdown, key, Choices()) end)
    return function()
        text:SetText(ns.db[key])
        for _, choice in ipairs(Choices()) do
            if choice[1] == ns.db[key] then text:SetText(choice[2]) end
        end
    end
end

-- The swatch, with what it colours next to it: the icon, a bar or text.
local function AddColor(cell, key, info)
    local swatch = CreateFrame("Button", nil, cell)
    swatch:SetSize(40, 18)
    swatch:SetPoint("RIGHT", -MARGIN, 0)
    AddBox(swatch)
    local fill = AddFill(swatch, "ARTWORK", 1, 1, 1, 1)
    fill:SetPoint("TOPLEFT", 2, -2)
    fill:SetPoint("BOTTOMRIGHT", -2, 2)

    local sample
    if info.sample == "text" then
        sample = AddText(cell, 12, 1)
        sample:SetText("Abc")
    else
        sample = cell:CreateTexture(nil, "ARTWORK")
        sample:SetTexture(info.icon and ns.ICONS .. info.icon .. ".tga" or ns.FLAT)
        if info.icon then sample:SetSize(18, 18) else sample:SetSize(26, 8) end
    end
    sample:SetPoint("CENTER", cell, "RIGHT", -MARGIN - 40 - 24, 0)

    swatch:SetScript("OnClick", function()
        local before = ns.db[key]
        local r, g, b = ns.Color(key)
        ColorPickerFrame:SetupColorPickerAndShow({
            r = r, g = g, b = b,
            swatchFunc = function()
                local red, green, blue = ColorPickerFrame:GetColorRGB()
                ns.SetOption(key, CreateColor(red, green, blue, 1):GenerateHexColor())
            end,
            cancelFunc = function() ns.SetOption(key, before) end,
        })
    end)
    return function()
        local r, g, b = ns.Color(key)
        fill:SetColorTexture(r, g, b)
        if info.sample == "text" then sample:SetTextColor(r, g, b) else sample:SetVertexColor(r, g, b) end
    end
end

-- Pages ---------------------------------------------------------------------------------------------------

local function AddCell(page, info, column, y, shaded, tipsBelow)
    local key, label, default = info[1], info[2], info[3]
    local cell = CreateFrame("Frame", nil, page.body)
    cell:SetSize(CELL_WIDTH, CELL_HEIGHT)
    cell:SetPoint("TOPLEFT", column * (CELL_WIDTH + 4), -y)
    AddFill(cell, "BACKGROUND", 1, 1, 1, shaded and 0.06 or 0.03):SetAllPoints()

    local text = AddText(cell, 12, 0.95)
    text:SetWidth(CELL_WIDTH - CONTROL_WIDTH - MARGIN * 2 - 8)
    text:SetText(label)
    if info.tip and tipsBelow then
        text:SetPoint("BOTTOMLEFT", cell, "LEFT", MARGIN, 1)
        local tip = AddText(cell, 10, 0.6)
        tip:SetPoint("TOPLEFT", cell, "LEFT", MARGIN, -3)
        tip:SetText(info.tip)
    else
        text:SetPoint("LEFT", MARGIN, 0)
    end
    if info.tip and not tipsBelow then
        cell:EnableMouse(true)
        cell:SetScript("OnEnter", function()
            GameTooltip:SetOwner(cell, "ANCHOR_TOPLEFT")
            GameTooltip:SetText(label)
            GameTooltip:AddLine(info.tip, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        cell:SetScript("OnLeave", GameTooltip_Hide)
    end

    local refresh
    if type(default) == "boolean" then
        refresh = AddSwitch(cell, key)
    elseif type(default) == "number" then
        refresh = AddSlider(cell, key, info[4], info[5], info[6])
    elseif info.media or info.choices then
        refresh = AddDropdown(cell, key, info)
    else
        refresh = AddColor(cell, key, info)
    end
    page.refreshers[#page.refreshers + 1] = refresh
end

local function AddHeading(page, title, y) -- y: where its rows start
    local text = AddText(page.body, 13, 1)
    text:SetPoint("BOTTOMLEFT", page.body, "TOPLEFT", 2, -y + 9)
    text:SetText(title)
    painters[#painters + 1] = function(color) text:SetTextColor(color.r, color.g, color.b) end
    local rule = AddFill(page.body, "ARTWORK", 1, 1, 1, 0.12)
    rule:SetHeight(1)
    rule:SetPoint("LEFT", text, "RIGHT", 10, 0)
    rule:SetPoint("RIGHT", page.body, "TOPRIGHT", 0, -y + 15)
end

local function AddReset(page, y)
    AddHeading(page, "Reset", y)
    local text = AddText(page.body, 12, 0.95)
    text:SetPoint("LEFT", page.body, "TOPLEFT", MARGIN, -y - CELL_HEIGHT / 2)
    text:SetText("Reset look and colors to:")
    local modern = AddButton(page.body, 140, function() UseStyle("modern") end)
    modern:SetPoint("LEFT", text, "RIGHT", 12, 0)
    modern:SetLabel("Minimalist Modern")
    local blizzard = AddButton(page.body, 110, function() UseStyle("blizzard") end)
    blizzard:SetPoint("LEFT", modern, "RIGHT", 8, 0)
    blizzard:SetLabel("WoW Default")
end

local function ShowPage(shown)
    for _, page in ipairs(pages) do
        page.scroll:SetShown(page == shown)
        page.selected:SetShown(page == shown)
        page.label:SetAlpha(page == shown and 1 or 0.6)
    end
    window.title:SetText(shown.section.name)
    window.about:SetText(shown.section.about)
end

local function AddPage(section)
    local page = { section = section, refreshers = {} }
    local tab = CreateFrame("Button", nil, window)
    tab:SetSize(SIDEBAR, 34)
    tab:SetPoint("TOPLEFT", 0, -HEADER - #pages * 34)
    page.selected = CreateFrame("Frame", nil, tab)
    page.selected:SetAllPoints()
    AddFill(page.selected, "BACKGROUND", 1, 1, 1, 0.08):SetAllPoints()
    local strip = AddFill(page.selected, "ARTWORK", 1, 1, 1, 1)
    strip:SetPoint("TOPLEFT")
    strip:SetPoint("BOTTOMLEFT")
    strip:SetWidth(3)
    painters[#painters + 1] = function(color) strip:SetColorTexture(color.r, color.g, color.b) end
    AddFill(tab, "HIGHLIGHT", 1, 1, 1, 0.05):SetAllPoints()
    page.label = AddText(tab, 13, 1)
    page.label:SetPoint("LEFT", 20, 0)
    page.label:SetText(section.name)
    tab:SetScript("OnClick", function() ShowPage(page) end)

    page.scroll = CreateFrame("ScrollFrame", nil, window, "ScrollFrameTemplate")
    page.scroll:SetPoint("TOPLEFT", SIDEBAR + PAD, -HEADER)
    page.scroll:SetPoint("BOTTOMRIGHT", -PAD - 14, PAD)
    if ns.skin and page.scroll.ScrollBar then ns.skin.ScrollBar(page.scroll.ScrollBar) end
    page.body = CreateFrame("Frame", nil, page.scroll)
    page.scroll:SetScrollChild(page.body)
    pages[#pages + 1] = page

    local y = 0
    for i, group in ipairs(section.groups) do
        y = y + (i == 1 and FIRST_HEADING or HEADING_HEIGHT)
        AddHeading(page, group[1], y)
        local settings = {}
        for _, info in ipairs(group[2]) do
            if (not info.ellesmere or ns.EllesmereActive()) and (not info.school or ns.classSchools[info.school]) then
                settings[#settings + 1] = info
            end
        end
        for i, info in ipairs(settings) do
            local row, column = math.floor((i - 1) / 2), (i - 1) % 2
            AddCell(page, info, column, y + row * CELL_HEIGHT, row % 2 == 1, section.name == "Colors")
        end
        y = y + math.floor((#settings + 1) / 2) * CELL_HEIGHT
    end
    if section.name == "General" then
        y = y + HEADING_HEIGHT
        AddReset(page, y)
        y = y + CELL_HEIGHT
    end
    page.body:SetSize(CELL_WIDTH * 2 + 4, y)
end

local function CreateWindow()
    window = CreateFrame("Frame", "EnemyListOptions", UIParent)
    window:SetSize(WIDTH, HEIGHT)
    window:SetPoint("CENTER")
    window:SetFrameStrata("HIGH")
    window:SetToplevel(true)
    window:SetClampedToScreen(true)
    window:EnableMouse(true)
    window:SetMovable(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", window.StopMovingOrSizing)
    window:Hide()
    UISpecialFrames[#UISpecialFrames + 1] = "EnemyListOptions" -- closes with Escape

    -- Not EllesmereUI's window skin, which adds a texture and a shadow.
    local fill = AddFill(window, "BACKGROUND", 0, 0, 0, 1)
    fill:SetAllPoints()
    painters[#painters + 1] = function(_, _, color) fill:SetColorTexture(color.r, color.g, color.b) end
    local side = AddFill(window, "BORDER", 0, 0, 0, 0.28)
    side:SetPoint("TOPLEFT")
    side:SetPoint("BOTTOMLEFT")
    side:SetWidth(SIDEBAR)
    local logo = window:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(ns.ICONS .. "logo.tga")
    logo:SetSize(32, 32)
    logo:SetPoint("TOPLEFT", 20, -26)
    local name = AddText(window, 15, 1)
    name:SetPoint("LEFT", logo, "RIGHT", 10, 0)
    name:SetText("Enemy List")

    window.title = AddText(window, 20, 1)
    window.title:SetPoint("TOPLEFT", SIDEBAR + PAD, -PAD)
    window.about = AddText(window, 12, 0.65)
    window.about:SetPoint("TOPLEFT", SIDEBAR + PAD, -48)
    local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
    close:SetPoint("CENTER", window, "TOPRIGHT", -PAD - 4, -32)
    if ns.skin then ns.skin.CloseButton(close) end

    CreateMenu()
    for _, section in ipairs(ns.sections) do AddPage(section) end

    local rule = AddFill(window, "ARTWORK", 1, 1, 1, 0.08)
    rule:SetWidth(1)
    rule:SetPoint("TOPLEFT", SIDEBAR, 0)
    rule:SetPoint("BOTTOMLEFT", SIDEBAR, 0)
    window.lock = AddButton(window, SIDEBAR - 40, function() ns.SetLocked(not ns.db.locked) end)
    window.lock:SetPoint("BOTTOMLEFT", 20, PAD)
end

function ns.ToggleOptions()
    if not window then
        CreateWindow()
        ShowPage(pages[1])
    end
    ns.RefreshOptions()
    window:SetShown(not window:IsShown())
end

-- First-load choice and slash command ---------------------------------------------------------------------

StaticPopupDialogs.ENEMYLIST_STYLE = {
    text = "Enemy List\n\nChoose a style. You can change it at any time by typing /enemylist.",
    button1 = "Minimalist Modern",
    button2 = "WoW Default",
    OnAccept = function() UseStyle("modern") end,
    OnCancel = function(_, _, reason)
        if reason == "clicked" then UseStyle("blizzard") end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = false,
}

function ns.AskStyle()
    StaticPopup_Show("ENEMYLIST_STYLE")
end

SLASH_ENEMYLIST1 = "/enemylist"
SlashCmdList.ENEMYLIST = function(message)
    message = strtrim(message):lower()
    if message == "lock" or message == "unlock" then
        ns.SetLocked(message == "lock")
    else
        ns.ToggleOptions()
    end
end
