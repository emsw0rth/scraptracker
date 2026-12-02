-- ScrapTracker: records every junk (Poor / grey quality) item the player loots.
local ADDON_NAME, ns = ...

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo

ns.ICON = "Interface\\Icons\\INV_Misc_Coin_02"

-- Poor-quality item links are coloured |cff9d9d9d. Using the link colour lets us
-- recognise junk instantly, even before the item is in the client's cache.
local POOR_COLOR = "|cff9d9d9d"

---------------------------------------------------------------------------
-- Saved data
---------------------------------------------------------------------------
-- ScrapTrackerDB = {
--   items   = { [itemID] = { count = n, name = "...", link = "...", icon = "...", price = copper } },
--   minimap = { angle = degrees, hide = bool },
--   sort    = { key = "total", ascending = false },
--   scrappie = { shown, locked, quiet, flipped, size, point = { point, relPoint, x, y } },
-- }
local function InitDB()
    ScrapTrackerDB = ScrapTrackerDB or {}
    local db = ScrapTrackerDB
    db.items = db.items or {}
    db.minimap = db.minimap or { angle = 200, hide = false }
    db.sort = db.sort or { key = "total", ascending = false }
    db.scrappie = db.scrappie or { shown = true, locked = false, quiet = false, size = 128 }
    ns.db = db
end

---------------------------------------------------------------------------
-- Item info
---------------------------------------------------------------------------
-- Vendor price from the bundled wowhead data (ScrapData.lua).
-- Returns copper, 0 for items that can't be sold, or nil if the item isn't listed.
function ns.GetBundledPrice(itemID)
    local price = ns.ScrapData and ns.ScrapData[itemID]
    if price == nil then
        return nil
    end
    return price or 0
end

-- Fill in name / icon / vendor price from the item cache. Returns true once
-- everything is known; false means the server hasn't sent the info yet
-- (GET_ITEM_INFO_RECEIVED will fire later and we try again). Until then the
-- bundled price is used so the window and Scrappie can react straight away.
local function RefreshItemInfo(itemID, entry)
    local name, link, _, _, _, _, _, _, _, icon, sellPrice = GetItemInfo(itemID)
    if not name then
        if entry.price == nil then
            entry.price = ns.GetBundledPrice(itemID)
        end
        return false
    end
    entry.name = name
    entry.link = link or entry.link
    entry.icon = icon
    entry.price = sellPrice or 0
    return true
end
ns.RefreshItemInfo = RefreshItemInfo

-- The most valuable junk (vendor price per item) this character has looted.
-- Scrappie judges every new find against it. Returns copper (0 if nothing
-- sellable has been looted yet) and the item's ID.
function ns.GetBestPrice()
    local best, bestID = 0, nil
    for itemID, entry in pairs(ns.db.items) do
        if (entry.price or 0) > best then
            best, bestID = entry.price, itemID
        end
    end
    return best, bestID
end

function ns.RefreshMissingInfo()
    for itemID, entry in pairs(ns.db.items) do
        if not entry.price or not entry.icon then
            RefreshItemInfo(itemID, entry)
        end
    end
end

---------------------------------------------------------------------------
-- Loot message parsing
---------------------------------------------------------------------------
-- Turn a GlobalStrings format such as "You receive loot: %sx%d." into a Lua
-- pattern. This keeps the addon working on every client locale.
local function FormatToPattern(fmt)
    local pattern = fmt:gsub("([%^%$%(%)%.%[%]%*%+%-%?])", "%%%1")
    pattern = pattern:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
    return "^" .. pattern .. "$"
end

-- The multiple-item pattern must be tried first: the single-item pattern
-- would also match "[Item]x3." and swallow the count.
local LOOT_PATTERNS = {
    { pattern = FormatToPattern(LOOT_ITEM_SELF_MULTIPLE), hasCount = true },
    { pattern = FormatToPattern(LOOT_ITEM_SELF), hasCount = false },
}

local function ParseLootMessage(msg)
    for _, p in ipairs(LOOT_PATTERNS) do
        local link, count = msg:match(p.pattern)
        if link then
            return link, p.hasCount and tonumber(count) or 1
        end
    end
end

local function RecordLoot(link, count)
    local itemID = tonumber(link:match("item:(%d+)"))
    if not itemID then
        return
    end

    local isJunk = link:find(POOR_COLOR, 1, true) ~= nil
    if not isJunk then
        local _, _, quality = GetItemInfo(itemID)
        isJunk = quality == 0
    end
    if not isJunk then
        return
    end

    -- Remember the best item before this one is added, so Scrappie can tell
    -- whether it beats everything looted so far.
    local bestBefore = ns.GetBestPrice()

    local entry = ns.db.items[itemID]
    if not entry then
        entry = { count = 0, link = link, name = link:match("%[(.-)%]") }
        ns.db.items[itemID] = entry
    end
    entry.count = entry.count + count
    RefreshItemInfo(itemID, entry)

    if ns.RefreshUI then
        ns.RefreshUI()
    end
    if ns.ScrappieOnLoot then
        ns.ScrappieOnLoot(itemID, entry.name, entry.price, bestBefore)
    end
end

---------------------------------------------------------------------------
-- Public helpers used by the UI
---------------------------------------------------------------------------
function ns.ResetData()
    wipe(ns.db.items)
    if ns.RefreshUI then
        ns.RefreshUI()
    end
end

local GOLD = "|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:2:0|t"
local SILVER = "|TInterface\\MoneyFrame\\UI-SilverIcon:12:12:2:0|t"
local COPPER = "|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:2:0|t"

function ns.FormatMoney(copper)
    if not copper then
        return "|cff808080?|r"
    end
    copper = math.floor(copper)
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    local parts = {}
    if g > 0 then
        parts[#parts + 1] = g .. GOLD
    end
    if s > 0 or (g > 0 and c > 0) then
        parts[#parts + 1] = s .. SILVER
    end
    if c > 0 or #parts == 0 then
        parts[#parts + 1] = c .. COPPER
    end
    return table.concat(parts, " ")
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("CHAT_MSG_LOOT")
events:RegisterEvent("GET_ITEM_INFO_RECEIVED")

events:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON_NAME then
            InitDB()
        end
    elseif event == "PLAYER_LOGIN" then
        ns.RefreshMissingInfo()
        if ns.InitMinimapButton then
            ns.InitMinimapButton()
        end
        if ns.InitScrappie then
            ns.InitScrappie()
        end
    elseif event == "CHAT_MSG_LOOT" then
        if not ns.db then
            return
        end
        local link, count = ParseLootMessage(arg1)
        if link then
            RecordLoot(link, count)
        end
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        local entry = ns.db and ns.db.items[arg1]
        if entry and RefreshItemInfo(arg1, entry) and ns.RefreshUI then
            ns.RefreshUI()
        end
    end
end)

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------
SLASH_SCRAPTRACKER1 = "/scrap"
SLASH_SCRAPTRACKER2 = "/scraptracker"
local HELP = {
    "|cff9d9d9dScrapTracker|r commands:",
    "  /scrap - open or close the junk list",
    "  /scrap minimap - show or hide the minimap button",
    "  /scrap reset - clear the tracked items",
    "  /scrap bot - show or hide Scrappie",
    "  /scrap bot lock - lock or unlock Scrappie's position and size",
    "  /scrap bot quiet - turn Scrappie's speech bubbles off or on",
    "  /scrap bot flip - mirror Scrappie so he faces the other way",
    "  /scrap bot reset - put Scrappie back in the middle at default size",
    "  /scrap bot test <itemID> [best] - make Scrappie react as if you looted that item",
    "      (optionally pretend your best item so far is worth [best] copper)",
}

SlashCmdList.SCRAPTRACKER = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    local cmd, rest = msg:match("^(%S*)%s*(.-)$")
    if cmd == "" then
        ns.ToggleUI()
    elseif cmd == "minimap" then
        ns.ToggleMinimapButton()
    elseif cmd == "reset" then
        StaticPopup_Show("SCRAPTRACKER_RESET")
    elseif cmd == "bot" then
        ns.ScrappieCommand(rest)
    else
        for _, line in ipairs(HELP) do
            print(line)
        end
    end
end
