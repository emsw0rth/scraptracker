-- ScrapTracker main window: a sortable list of looted junk items.
local _, ns = ...

local ROW_HEIGHT = 20
local NUM_ROWS = 15
local FRAME_WIDTH = 520

-- Column layout. `key` is what the list sorts by when the header is clicked.
local COLUMNS = {
    { key = "name",  label = "Item",        width = 220, justify = "LEFT" },
    { key = "count", label = "Count",       width = 60,  justify = "RIGHT" },
    { key = "price", label = "Each",        width = 85,  justify = "RIGHT" },
    { key = "total", label = "Total value", width = 105, justify = "RIGHT" },
}

local frame
local rows = {}
local headers = {}
local sorted = {}

---------------------------------------------------------------------------
-- Sorting
---------------------------------------------------------------------------
local function SortValue(row, key)
    if key == "name" then
        return (row.entry.name or ""):lower()
    elseif key == "count" then
        return row.entry.count
    elseif key == "price" then
        return row.entry.price or -1
    else
        return row.total or -1
    end
end

local function BuildSortedList()
    wipe(sorted)
    for itemID, entry in pairs(ns.db.items) do
        local total = entry.price and entry.price * entry.count or nil
        sorted[#sorted + 1] = { itemID = itemID, entry = entry, total = total }
    end

    local key = ns.db.sort.key
    local ascending = ns.db.sort.ascending
    table.sort(sorted, function(a, b)
        local va, vb = SortValue(a, key), SortValue(b, key)
        if va == vb then
            -- Stable tie-breaker so rows don't jump around.
            return (a.entry.name or "") < (b.entry.name or "")
        end
        if ascending then
            return va < vb
        end
        return va > vb
    end)
end

local function UpdateHeaderArrows()
    for _, header in ipairs(headers) do
        if header.key == ns.db.sort.key then
            header.arrow:SetTexture(ns.db.sort.ascending
                and "Interface\\Buttons\\Arrow-Up-Up"
                or "Interface\\Buttons\\Arrow-Down-Up")
            header.arrow:Show()
        else
            header.arrow:Hide()
        end
    end
end

local function OnHeaderClick(header)
    local sort = ns.db.sort
    if sort.key == header.key then
        sort.ascending = not sort.ascending
    else
        sort.key = header.key
        -- Names read naturally A-Z; numbers are most useful biggest-first.
        sort.ascending = header.key == "name"
    end
    ns.RefreshUI()
end

---------------------------------------------------------------------------
-- Rows
---------------------------------------------------------------------------
local function Update()
    if not frame or not frame:IsShown() then
        return
    end

    BuildSortedList()
    UpdateHeaderArrows()

    local offset = FauxScrollFrame_GetOffset(frame.scroll)
    if offset > math.max(0, #sorted - NUM_ROWS) then
        -- The list shrank (e.g. after a reset): jump back to the top.
        offset = 0
        FauxScrollFrame_SetOffset(frame.scroll, 0)
        frame.scroll:SetVerticalScroll(0)
    end
    for i = 1, NUM_ROWS do
        local row = rows[i]
        local data = sorted[offset + i]
        if data then
            local entry = data.entry
            row.itemID = data.itemID
            row.link = entry.link
            row.icon:SetTexture(entry.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            row.name:SetText("|cff9d9d9d" .. (entry.name or "?") .. "|r")
            row.count:SetText(entry.count)
            row.price:SetText(ns.FormatMoney(entry.price))
            row.total:SetText(ns.FormatMoney(data.total))
            row:Show()
        else
            row:Hide()
        end
    end
    FauxScrollFrame_Update(frame.scroll, #sorted, NUM_ROWS, ROW_HEIGHT)

    local totalCount, totalValue = 0, 0
    for _, data in ipairs(sorted) do
        totalCount = totalCount + data.entry.count
        totalValue = totalValue + (data.total or 0)
    end
    frame.summary:SetText(string.format("%d items (%d types)   Total: %s",
        totalCount, #sorted, ns.FormatMoney(totalValue)))
    frame.empty:SetShown(#sorted == 0)
end

local function CreateRow(parent, index)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(ROW_HEIGHT)
    row:SetPoint("TOPLEFT", parent.listTop, "BOTTOMLEFT", 0, -2 - (index - 1) * ROW_HEIGHT)
    row:SetPoint("RIGHT", parent.scroll, "RIGHT", 0, 0)

    if index % 2 == 0 then
        local stripe = row:CreateTexture(nil, "BACKGROUND")
        stripe:SetAllPoints()
        stripe:SetColorTexture(1, 1, 1, 0.04)
    end

    local highlight = row:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 1, 1, 0.10)

    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ROW_HEIGHT - 4, ROW_HEIGHT - 4)
    row.icon:SetPoint("LEFT", 4, 0)

    local x = 0
    for _, col in ipairs(COLUMNS) do
        local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetJustifyH(col.justify)
        fs:SetWordWrap(false)
        if col.key == "name" then
            fs:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
            fs:SetWidth(col.width - ROW_HEIGHT - 6)
        else
            fs:SetPoint("LEFT", x, 0)
            fs:SetWidth(col.width - 6)
        end
        row[col.key] = fs
        x = x + col.width
    end

    row:SetScript("OnEnter", function(self)
        if not self.itemID then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink("item:" .. self.itemID)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    row:SetScript("OnClick", function(self)
        -- Shift-click links the item in chat, like everywhere else in the UI.
        if self.link and IsModifiedClick("CHATLINK") then
            ChatEdit_InsertLink(self.link)
        end
    end)

    row:Hide()
    return row
end

---------------------------------------------------------------------------
-- Frame
---------------------------------------------------------------------------
local function CreateMainFrame()
    local f = CreateFrame("Frame", "ScrapTrackerFrame", UIParent, "BasicFrameTemplateWithInset")
    f:SetSize(FRAME_WIDTH, 110 + NUM_ROWS * ROW_HEIGHT)
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()

    -- Closes with Escape.
    tinsert(UISpecialFrames, "ScrapTrackerFrame")

    local title = f.TitleText or f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    if not f.TitleText then
        title:SetPoint("TOP", 0, -5)
    end
    title:SetText("ScrapTracker")

    -- Column headers
    local headerRow = CreateFrame("Frame", nil, f)
    headerRow:SetPoint("TOPLEFT", 12, -30)
    headerRow:SetPoint("TOPRIGHT", -32, -30)
    headerRow:SetHeight(20)
    f.listTop = headerRow

    local x = 0
    for _, col in ipairs(COLUMNS) do
        local h = CreateFrame("Button", nil, headerRow)
        h:SetSize(col.width, 20)
        h:SetPoint("LEFT", x, 0)
        h.key = col.key

        local text = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        text:SetText(col.label)
        h.arrow = h:CreateTexture(nil, "OVERLAY")
        h.arrow:SetSize(12, 12)

        if col.justify == "LEFT" then
            text:SetPoint("LEFT", 4, 0)
            h.arrow:SetPoint("LEFT", text, "RIGHT", 2, 0)
        else
            text:SetPoint("RIGHT", -6, 0)
            h.arrow:SetPoint("RIGHT", text, "LEFT", -2, 0)
        end

        local hl = h:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 0.82, 0, 0.12)

        h:SetScript("OnClick", OnHeaderClick)
        headers[#headers + 1] = h
        x = x + col.width
    end

    local divider = f:CreateTexture(nil, "ARTWORK")
    divider:SetColorTexture(1, 0.82, 0, 0.35)
    divider:SetHeight(1)
    divider:SetPoint("TOPLEFT", headerRow, "BOTTOMLEFT", 0, 0)
    divider:SetPoint("TOPRIGHT", headerRow, "BOTTOMRIGHT", 0, 0)

    -- Scroll frame (FauxScrollFrame: fixed rows, we swap their contents)
    local scroll = CreateFrame("ScrollFrame", "ScrapTrackerScrollFrame", f, "FauxScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", headerRow, "BOTTOMLEFT", 0, -2)
    scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -32, 44)
    scroll:SetScript("OnVerticalScroll", function(self, offset)
        FauxScrollFrame_OnVerticalScroll(self, offset, ROW_HEIGHT, Update)
    end)
    f.scroll = scroll

    for i = 1, NUM_ROWS do
        rows[i] = CreateRow(f, i)
    end

    f.empty = f:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    f.empty:SetPoint("CENTER", scroll, "CENTER")
    f.empty:SetText("No junk looted yet. Go kill something!")

    -- Footer
    f.summary = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.summary:SetPoint("BOTTOMLEFT", 16, 16)

    local reset = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    reset:SetSize(80, 22)
    reset:SetPoint("BOTTOMRIGHT", -12, 12)
    reset:SetText("Reset")
    reset:SetScript("OnClick", function()
        StaticPopup_Show("SCRAPTRACKER_RESET")
    end)

    f:SetScript("OnShow", function()
        ns.RefreshMissingInfo()
        Update()
    end)

    return f
end

StaticPopupDialogs["SCRAPTRACKER_RESET"] = {
    text = "Clear all tracked junk items for this character?",
    button1 = YES,
    button2 = NO,
    OnAccept = function()
        ns.ResetData()
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

---------------------------------------------------------------------------
-- Public API
---------------------------------------------------------------------------
function ns.ToggleUI()
    frame = frame or CreateMainFrame()
    frame:SetShown(not frame:IsShown())
end

function ns.RefreshUI()
    Update()
end
