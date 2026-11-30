-- ScrapTracker minimap button. Self-contained (no LibDBIcon): left-click opens
-- the window, drag moves the button around the minimap edge.
local _, ns = ...

local button

local function UpdatePosition()
    local angle = math.rad(ns.db.minimap.angle or 200)
    local radius = (Minimap:GetWidth() / 2) + 5
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function OnDragUpdate()
    local mx, my = Minimap:GetCenter()
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    cx, cy = cx / scale, cy / scale
    ns.db.minimap.angle = math.deg(math.atan2(cy - my, cx - mx)) % 360
    UpdatePosition()
end

local function CreateButton()
    local b = CreateFrame("Button", "ScrapTrackerMinimapButton", Minimap)
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local background = b:CreateTexture(nil, "BACKGROUND")
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetSize(20, 20)
    background:SetPoint("TOPLEFT", 7, -5)

    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ns.ICON)
    icon:SetSize(17, 17)
    icon:SetPoint("TOPLEFT", 7, -6)
    icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
    b.icon = icon

    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")

    b:SetScript("OnClick", function(_, mouseButton)
        if mouseButton == "LeftButton" then
            ns.ToggleUI()
        end
    end)

    b:SetScript("OnDragStart", function(self)
        self:LockHighlight()
        self:SetScript("OnUpdate", OnDragUpdate)
    end)
    b:SetScript("OnDragStop", function(self)
        self:UnlockHighlight()
        self:SetScript("OnUpdate", nil)
    end)

    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("ScrapTracker")
        local count, value = 0, 0
        for _, entry in pairs(ns.db.items) do
            count = count + entry.count
            value = value + (entry.price or 0) * entry.count
        end
        GameTooltip:AddDoubleLine("Junk looted:", count, 1, 1, 1, 1, 1, 1)
        GameTooltip:AddDoubleLine("Vendor value:", ns.FormatMoney(value), 1, 1, 1, 1, 1, 1)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Left-click to open. Drag to move.", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)

    return b
end

function ns.InitMinimapButton()
    button = button or CreateButton()
    UpdatePosition()
    button:SetShown(not ns.db.minimap.hide)
end

function ns.ToggleMinimapButton()
    ns.db.minimap.hide = not ns.db.minimap.hide
    ns.InitMinimapButton()
    print("|cff9d9d9dScrapTracker|r minimap button " .. (ns.db.minimap.hide and "hidden" or "shown")
        .. ". Type /scrap minimap to toggle.")
end
