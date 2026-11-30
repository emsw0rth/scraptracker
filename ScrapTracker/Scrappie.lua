-- Scrappie: a little scrap robot that reacts to the junk you loot.
local _, ns = ...

local GetItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo

local MEDIA = "Interface\\AddOns\\ScrapTracker\\Media\\scrappie-"
local TEXTURES = {
    idle = MEDIA .. "idle",
    blink = MEDIA .. "idle-blink",
    sad = MEDIA .. "sad",
    thumbsdown = MEDIA .. "thumbsdown",
    meh = MEDIA .. "meh",
    thumbsup = MEDIA .. "thumbsup",
    amazed = MEDIA .. "amazed",
    superamazed = MEDIA .. "super-amazed",
    inlove = MEDIA .. "inlove",
    thinking = MEDIA .. "thinking",
}

-- Price tiers in copper (per item, not per stack). Each face starts at its
-- threshold; anything below THUMBSDOWN_FROM (or unsellable) is sad.
-- Keep these in sync with tools/build_lines.py.
local PRICE_TIERS = {
    { from = 10000, face = "superamazed" }, -- 1 gold and up
    { from = 5000,  face = "amazed" },      -- 50 silver to 1 gold
    { from = 2500,  face = "thumbsup" },    -- 25 to 50 silver
    { from = 1000,  face = "meh" },         -- 10 to 25 silver
    { from = 500,   face = "thumbsdown" },  -- 5 to 10 silver
}

-- Items Scrappie is simply in love with, whatever they sell for.
local INLOVE_ITEMS = {
    [13819] = true, -- Balanced War Axe
    [13821] = true, -- Bulky Maul
}

local EMOTION_SECONDS = 3     -- how long a face is shown before going back to idle
local BLINK_MIN, BLINK_MAX = 2.5, 6 -- seconds between blinks while idle (random)
local BLINK_SECONDS = 0.15    -- how long his eyes stay closed
local DOUBLE_BLINK_CHANCE = 0.2
local BUBBLE_SECONDS = 4      -- minimum time a speech bubble stays fully visible
local BUBBLE_MAX_WIDTH = 240  -- text wraps onto more lines beyond this width
local BUBBLE_PADDING = 10     -- space between the bubble's border and its text
local BATCH_SECONDS = 0.4     -- loot within this window counts as one pickup
local MIN_SIZE, MAX_SIZE, DEFAULT_SIZE = 64, 320, 128

-- Fallback lines for items that have no lines of their own (e.g. items added to
-- the game after the data was scraped). %item% and %price% are filled in.
local GENERIC_LINES = {
    sad = {
        "%item%... only %price%. Well, every copper counts.",
        "Oh. %item%. I'll polish it, but it won't help much.",
    },
    thumbsdown = {
        "%item%? %price%. Nope. Thumbs down.",
        "Boo, %item%. Not worth the bag space.",
    },
    meh = {
        "%item%, %price%. Not bad, not great. Solid scrap!",
        "Hmm, %item%. A respectable bit of junk.",
    },
    thumbsup = {
        "%item%! %price%! Thumbs up, partner!",
        "Nice one! %item% is a keeper until the vendor.",
    },
    amazed = {
        "WOW! %item%! That's %price% of pure shine!",
        "Look at that %item%! Best scrap I've seen all day!",
    },
    superamazed = {
        "%item%?! %price%?! I'm seeing STARS!",
        "STARS IN MY EYES! %item% is a legendary grey!",
    },
    inlove = {
        "%item%... it's beautiful. I think I'm in love.",
        "My heart-gear is spinning! %item%!",
    },
    thinking = {
        "%item%? Hmm, I can't work out what that's worth...",
        "Hmm, %item%. Let me compute... no idea!",
    },
}

local scrappie, bubble, bubbleText
local emotionToken, bubbleToken = 0, 0
local currentEmotion = "idle"
local pending -- best loot seen in the current batch

local function db()
    return ns.db.scrappie
end

---------------------------------------------------------------------------
-- Emotions and speech
---------------------------------------------------------------------------
-- price: copper per item, 0 = can't be sold, nil = unknown.
-- Unknown prices (an item missing from the bundled data and not yet cached by
-- the game) get "thinking"; everything else follows the price tiers.
local function EmotionFor(itemID, price)
    if INLOVE_ITEMS[itemID] then
        return "inlove"
    elseif price == nil then
        return "thinking"
    end
    for _, tier in ipairs(PRICE_TIERS) do
        if price >= tier.from then
            return tier.face
        end
    end
    return "sad"
end
ns.EmotionFor = EmotionFor

-- Show a face, mirrored if the player flipped Scrappie (/scrap bot flip).
-- The texture coordinates are re-applied on every change so the flip always sticks.
local function SetFace(face)
    scrappie.face:SetTexture(TEXTURES[face] or TEXTURES.idle)
    if db().flipped then
        scrappie.face:SetTexCoord(1, 0, 0, 1)
    else
        scrappie.face:SetTexCoord(0, 1, 0, 1)
    end
end

local function SetEmotion(emotion)
    currentEmotion = TEXTURES[emotion] and emotion or "idle"
    SetFace(currentEmotion)
    emotionToken = emotionToken + 1
    if currentEmotion ~= "idle" then
        local token = emotionToken
        C_Timer.After(EMOTION_SECONDS, function()
            if token == emotionToken then
                currentEmotion = "idle"
                SetFace("idle")
            end
        end)
    end
end

---------------------------------------------------------------------------
-- Blinking: while idle, Scrappie closes his eyes for a moment every few
-- seconds (sometimes twice in a row). Reactions are never interrupted.
---------------------------------------------------------------------------
local ScheduleBlink

local function Blink(blinksLeft)
    if currentEmotion ~= "idle" or not scrappie:IsVisible() then
        ScheduleBlink()
        return
    end
    local token = emotionToken
    SetFace("blink")
    C_Timer.After(BLINK_SECONDS, function()
        -- Only open the eyes if no reaction started while they were closed.
        if token ~= emotionToken then
            ScheduleBlink()
            return
        end
        SetFace("idle")
        if blinksLeft > 1 then
            C_Timer.After(BLINK_SECONDS, function()
                Blink(blinksLeft - 1)
            end)
        else
            ScheduleBlink()
        end
    end)
end

ScheduleBlink = function()
    local delay = BLINK_MIN + math.random() * (BLINK_MAX - BLINK_MIN)
    C_Timer.After(delay, function()
        Blink(math.random() < DOUBLE_BLINK_CHANCE and 2 or 1)
    end)
end

local function Say(text)
    if db().quiet or not text then
        return
    end
    bubble.fade:Stop()
    bubble:SetAlpha(1)

    -- Size the bubble to the text: short lines get a narrow bubble, long lines
    -- wrap at BUBBLE_MAX_WIDTH and the bubble grows taller. The text gets an
    -- explicit width and height so WoW never truncates it with "...".
    bubbleText:SetWidth(BUBBLE_MAX_WIDTH)
    bubbleText:SetHeight(0)
    bubbleText:SetText(text)
    local oneLineWidth = bubbleText.GetUnboundedStringWidth and bubbleText:GetUnboundedStringWidth()
        or bubbleText:GetStringWidth()
    local width = math.min(math.ceil(oneLineWidth) + 2, BUBBLE_MAX_WIDTH)
    bubbleText:SetWidth(width)
    local height = math.ceil(bubbleText:GetStringHeight()) + 2
    bubbleText:SetHeight(height)
    bubble:SetSize(width + BUBBLE_PADDING * 2, height + BUBBLE_PADDING * 2)
    bubble:Show()

    bubbleToken = bubbleToken + 1
    local token = bubbleToken
    -- Longer lines stay up longer so there's time to read them.
    local seconds = math.max(BUBBLE_SECONDS, #text / 15)
    C_Timer.After(seconds, function()
        if token == bubbleToken then
            bubble.fade:Play()
        end
    end)
end

local lastLineIndex = {} -- itemID -> index of the line Scrappie said last time

-- Pick one of the item's lines at random, never the same one twice in a row.
local function PickLine(itemID, name, price, emotion)
    local lines = ns.ScrappieLines and ns.ScrappieLines[itemID]
    if lines and #lines > 0 then
        local index = math.random(#lines)
        if #lines > 1 and index == lastLineIndex[itemID] then
            index = index % #lines + 1
        end
        lastLineIndex[itemID] = index
        return lines[index]
    end
    local pool = GENERIC_LINES[emotion]
    local line = pool[math.random(#pool)]
    line = line:gsub("%%item%%", function() return name or "that" end)
    line = line:gsub("%%price%%", function() return ns.FormatMoney(price) end)
    return line
end

local function React(itemID, name, price)
    if not scrappie or not db().shown then
        return
    end
    local emotion = EmotionFor(itemID, price)
    SetEmotion(emotion)
    Say(PickLine(itemID, name, price, emotion))
end

-- Called by Core for every junk item looted. Loot that arrives together (one
-- corpse, several items) is batched so Scrappie reacts once, to the best item.
function ns.ScrappieOnLoot(itemID, name, price)
    local candidate = { itemID = itemID, name = name, price = price }
    if pending then
        if (price or 0) > (pending.price or 0) then
            pending = candidate
        end
        return
    end
    pending = candidate
    C_Timer.After(BATCH_SECONDS, function()
        local best = pending
        pending = nil
        React(best.itemID, best.name, best.price)
    end)
end

---------------------------------------------------------------------------
-- Frame
---------------------------------------------------------------------------
local function SavePosition()
    local point, _, relPoint, x, y = scrappie:GetPoint(1)
    db().point = { point, relPoint, x, y }
    db().size = math.floor(scrappie:GetWidth() + 0.5)
end

local function ApplyLayout()
    local size = math.max(MIN_SIZE, math.min(MAX_SIZE, db().size or DEFAULT_SIZE))
    scrappie:SetSize(size, size)
    scrappie:ClearAllPoints()
    local p = db().point
    if p then
        scrappie:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else
        scrappie:SetPoint("CENTER", UIParent, "CENTER", 300, -100)
    end
end

local function ApplyLock()
    local locked = db().locked
    -- A locked Scrappie lets clicks pass straight through to the world.
    scrappie:EnableMouse(not locked)
    scrappie.grip:SetShown(not locked)
end

local function CreateScrappie()
    local f = CreateFrame("Frame", "ScrapTrackerScrappie", UIParent)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:SetResizable(true)
    if f.SetResizeBounds then
        f:SetResizeBounds(MIN_SIZE, MIN_SIZE, MAX_SIZE, MAX_SIZE)
    else
        f:SetMinResize(MIN_SIZE, MIN_SIZE)
        f:SetMaxResize(MAX_SIZE, MAX_SIZE)
    end
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePosition()
    end)

    -- The image stays square and centred while the frame is being resized.
    f.face = f:CreateTexture(nil, "ARTWORK")
    f.face:SetPoint("CENTER")
    f.face:SetTexture(TEXTURES.idle)

    -- Load every face up front (hidden) so the first blink or reaction
    -- doesn't flash an empty frame while the texture loads.
    for _, path in pairs(TEXTURES) do
        local preload = f:CreateTexture(nil, "BACKGROUND")
        preload:SetTexture(path)
        preload:SetSize(1, 1)
        preload:SetPoint("CENTER")
        preload:SetAlpha(0)
    end
    f:SetScript("OnSizeChanged", function(self, w, h)
        local s = math.min(w, h)
        self.face:SetSize(s, s)
    end)

    -- Resize grip (bottom-right corner).
    local grip = CreateFrame("Button", nil, f)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -2, 2)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function()
        f:StartSizing("BOTTOMRIGHT")
    end)
    grip:SetScript("OnMouseUp", function()
        f:StopMovingOrSizing()
        -- Snap back to a square.
        local s = math.floor(math.min(f:GetWidth(), f:GetHeight()) + 0.5)
        f:SetSize(s, s)
        SavePosition()
    end)
    f.grip = grip

    f:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Scrappie")
        GameTooltip:AddLine("Drag to move, drag the corner to resize.", 1, 1, 1)
        GameTooltip:AddLine("/scrap bot lock to lock him in place.", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", GameTooltip_Hide)

    -- Speech bubble above his head.
    local b = CreateFrame("Frame", nil, f, "BackdropTemplate")
    b:SetSize(BUBBLE_MAX_WIDTH, 40) -- resized to fit each line in Say()
    b:SetPoint("BOTTOM", f, "TOP", 0, -4)
    b:SetClampedToScreen(true) -- stay on screen even if Scrappie is near the top
    b:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    b:SetBackdropColor(0.08, 0.06, 0.04, 0.92)
    b:SetBackdropBorderColor(0.85, 0.55, 0.25, 1)
    b:Hide()

    bubbleText = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    bubbleText:SetPoint("CENTER")
    bubbleText:SetJustifyH("CENTER")
    bubbleText:SetJustifyV("MIDDLE")
    bubbleText:SetWordWrap(true)
    if bubbleText.SetNonSpaceWrap then
        bubbleText:SetNonSpaceWrap(true) -- break very long words instead of cutting them
    end
    if bubbleText.SetMaxLines then
        bubbleText:SetMaxLines(0) -- no line limit
    end

    b.fade = b:CreateAnimationGroup()
    local alpha = b.fade:CreateAnimation("Alpha")
    alpha:SetFromAlpha(1)
    alpha:SetToAlpha(0)
    alpha:SetDuration(0.6)
    b.fade:SetScript("OnFinished", function()
        b:Hide()
        b:SetAlpha(1)
    end)
    bubble = b

    return f
end

---------------------------------------------------------------------------
-- Public API
---------------------------------------------------------------------------
function ns.InitScrappie()
    if not scrappie then
        scrappie = CreateScrappie()
        ScheduleBlink() -- runs for the whole session; only blinks while idle and visible
    end
    ApplyLayout()
    ApplyLock()
    SetFace(currentEmotion) -- applies a saved flip
    scrappie:SetShown(db().shown)
end

local function Print(msg)
    print("|cff9d9d9dScrapTracker|r " .. msg)
end

function ns.ScrappieCommand(arg)
    local cmd, rest = (arg or ""):match("^(%S*)%s*(.-)$")
    local settings = db()
    if cmd == "" then
        settings.shown = not settings.shown
        scrappie:SetShown(settings.shown)
        Print("Scrappie " .. (settings.shown and "is back!" or "is taking a nap."))
    elseif cmd == "lock" then
        settings.locked = not settings.locked
        ApplyLock()
        Print("Scrappie is " .. (settings.locked and "locked." or "unlocked: drag to move, drag the corner to resize."))
    elseif cmd == "quiet" then
        settings.quiet = not settings.quiet
        if settings.quiet then
            bubble:Hide()
        end
        Print("Scrappie's speech bubbles are " .. (settings.quiet and "off." or "on."))
    elseif cmd == "reset" then
        settings.point = nil
        settings.size = DEFAULT_SIZE
        ApplyLayout()
        Print("Scrappie is back in his spot.")
    elseif cmd == "flip" then
        settings.flipped = not settings.flipped
        SetFace(currentEmotion)
        Print("Scrappie is now facing " .. (settings.flipped and "the other way." or "his usual way."))
    elseif cmd == "test" then
        local itemID = tonumber(rest) or 13819 -- Balanced War Axe
        local name, _, _, _, _, _, _, _, _, _, sellPrice = GetItemInfo(itemID)
        local price = sellPrice
        if not name then
            price = ns.GetBundledPrice(itemID)
        end
        if not settings.shown then
            settings.shown = true
            scrappie:Show()
        end
        React(itemID, name or ("item " .. itemID), price)
    else
        Print("Unknown Scrappie command. Type /scrap help for the list.")
    end
end
