local _, ns = ...
local L = ns.L

-- A round button on the edge of the minimap that opens the options. It can be dragged
-- along the edge; its place is kept as an angle around the minimap's centre.
local DEFAULT_ANGLE = 225
-- How far outside the minimap's edge the button's centre sits.
local EDGE_OFFSET = 10

local button

local function PlaceButton()
    ns.PlaceOnMinimapCircle(button, MiniTweakerDB.minimapButtonAngle or DEFAULT_ANGLE,
        Minimap:GetWidth() / 2 + EDGE_OFFSET)
end

-- While dragging, the button follows the cursor's direction from the minimap's centre.
local function FollowCursor()
    MiniTweakerDB.minimapButtonAngle = ns.GetCursorAngleOnMinimap()
    PlaceButton()
end

local function ShowTooltip(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("Mini Tweaker")
    GameTooltip:AddLine(L["Click to open the options."], 1, 1, 1)
    GameTooltip:AddLine(L["Drag to move the button around the minimap."], 1, 1, 1)
    GameTooltip:Show()
end

local function CreateButton()
    button = ns.CreateRoundButton("MiniTweakerMinimapButton", Minimap, ns.ICON)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)

    button:RegisterForClicks("LeftButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnClick", function()
        ns.OpenSettings()
    end)
    button:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        self:SetScript("OnUpdate", FollowCursor)
    end)
    button:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
    end)
    button:SetScript("OnEnter", ShowTooltip)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    PlaceButton()
end

function ns.SetMinimapButtonShown(shown)
    if not button then
        CreateButton()
    end
    button:SetShown(shown)
end
