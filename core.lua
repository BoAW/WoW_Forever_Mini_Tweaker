-- Shared helpers for the other files. Every file of the addon gets the same table as its
-- second argument, so functions put in it here can be used there.
local _, ns = ...
local L = ns.L

-- The addon's icon, on the minimap button and in the About section of the options.
ns.ICON = "Interface\\Icons\\INV_Misc_Wrench_01"

-- Art lives under a permanently hidden parent, so it stays hidden even if
-- Blizzard's code calls Show on it again later.
local hiddenParent = CreateFrame("Frame")
hiddenParent:Hide()
ns.hiddenParent = hiddenParent

function ns.SetArtHidden(bar, barName, artKey, hidden)
    local art = bar and bar[artKey]
    if art then
        art:SetParent(hidden and hiddenParent or bar)
    else
        print(("Mini Tweaker: %s.%s was not found."):format(barName, artKey))
    end
end

-- Places a frame's centre on a circle around the minimap's centre. The angle is in degrees,
-- the radius in the minimap's own units; the frame may have another scale than the minimap.
function ns.PlaceOnMinimapCircle(frame, angle, radius)
    local scale = Minimap:GetEffectiveScale() / frame:GetEffectiveScale()
    local rad = math.rad(angle)
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", Minimap, "CENTER", math.cos(rad) * radius * scale, math.sin(rad) * radius * scale)
end

-- The cursor's direction from the minimap's centre, in degrees.
function ns.GetCursorAngleOnMinimap()
    local centerX, centerY = Minimap:GetCenter()
    local cursorX, cursorY = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    return math.deg(math.atan2(cursorY / scale - centerY, cursorX / scale - centerX)) % 360
end

-- A round button in the same layout as the game's own minimap buttons: icon, dark
-- background and ring. Returns the button and its icon texture.
function ns.CreateRoundButton(name, parent, iconTexture)
    local button = CreateFrame("Button", name, parent)
    button:SetSize(31, 31)
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetSize(20, 20)
    background:SetPoint("TOPLEFT", 7, -5)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(iconTexture)
    icon:SetSize(17, 17)
    icon:SetPoint("TOPLEFT", 7, -6)
    icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")

    return button, icon
end

-- Previews in the settings are built on demand from the real buttons' art.
function ns.CreatePreviewFrame(sourceButton, scale)
    local preview = CreateFrame("Frame", nil, hiddenParent)
    preview:SetScale(scale)
    preview:SetSize(sourceButton:GetSize())
    return preview
end

function ns.CopyTextureArt(target, source)
    if source:GetAtlas() then
        target:SetAtlas(source:GetAtlas())
    else
        target:SetTexture(source:GetTexture())
        target:SetTexCoord(source:GetTexCoord())
    end
end

-- Shows the tooltip on the side of the frame with the most room on the screen.
function ns.SetTooltipOwner(frame)
    local center = frame:GetCenter()
    local onRight = center and center * frame:GetEffectiveScale() > UIParent:GetWidth() * UIParent:GetEffectiveScale() / 2
    GameTooltip:SetOwner(frame, onRight and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
end

-- While the player moves and the mouse is not over the frame, the whole frame fades
-- (background, border and text), as the world map does.
local MOVING_ALPHA = 0.5
local FADE_SPEED = 4 -- alpha per second

function ns.AddMovingFade(frame)
    local alpha = 1
    frame:HookScript("OnUpdate", function(self, elapsed)
        local target = (IsPlayerMoving() and not self:IsMouseOver()) and MOVING_ALPHA or 1
        if alpha == target then
            return
        end
        if alpha < target then
            alpha = math.min(target, alpha + FADE_SPEED * elapsed)
        else
            alpha = math.max(target, alpha - FADE_SPEED * elapsed)
        end
        self:SetAlpha(alpha)
    end)
    frame:HookScript("OnHide", function(self)
        alpha = 1
        self:SetAlpha(alpha)
    end)
end

-- A window in the game's own style with a title bar and a close button, that can be dragged
-- and is never placed outside the screen. Used by the vendor list and the log window.
function ns.CreateStyledWindow(width)
    local frame = CreateFrame("Frame", nil, UIParent, "ButtonFrameTemplate")
    if ButtonFrameTemplate_HidePortrait then
        ButtonFrameTemplate_HidePortrait(frame)
    end
    if ButtonFrameTemplate_HideButtonBar then
        ButtonFrameTemplate_HideButtonBar(frame)
    end
    if frame.Inset then
        frame.Inset:Hide()
    end
    if frame.Bg then
        frame.Bg:SetAlpha(1)
    end
    frame:SetWidth(width)
    frame:SetFrameStrata("HIGH")
    -- Raised above the other windows in its layer when shown or clicked, so the contents of
    -- windows that overlap never mix.
    frame:SetToplevel(true)
    frame:Hide()
    frame:EnableMouse(true)
    -- Never placed outside the screen.
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        self:StartMoving()
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
    end)
    return frame
end

function ns.SetWindowTitle(frame, text)
    if frame.SetTitle then
        frame:SetTitle(text)
    else
        local titleText = frame.TitleText or (frame.TitleContainer and frame.TitleContainer.TitleText)
        if titleText then
            titleText:SetText(text)
        end
    end
end

-- The text sizes to choose from: the game's own small text, or a size in points as in the
-- chat. Used by the Vendors window, the log window and the World map options page.
-- The game's small text is shown with its size in points, as the chat does, and a size the
-- same as it is not offered twice; the sizes are in order, smallest first.
local STANDARD_TEXT_SIZE = math.floor((select(2, GameFontNormalSmall:GetFont()) or 0) + 0.5)
ns.TEXT_SIZES = { { value = "standard", label = STANDARD_TEXT_SIZE .. " pt", points = STANDARD_TEXT_SIZE } }
for _, points in ipairs({ 12, 14, 16, 18, 20 }) do
    if points ~= STANDARD_TEXT_SIZE then
        table.insert(ns.TEXT_SIZES, { value = tostring(points), label = points .. " pt", points = points })
    end
end
table.sort(ns.TEXT_SIZES, function(a, b) return a.points < b.points end)

-- A kept size in points the same as the game's small text, chosen before it was left out,
-- counts as the small text.
function ns.NormalizeTextSize(value)
    if tonumber(value) == STANDARD_TEXT_SIZE then
        return "standard"
    end
    return value
end

-- The scale that gives a window's text the chosen size; its buttons, rows and width follow
-- the text.
function ns.GetTextScale(value)
    local size = tonumber(value)
    local _, standardSize = GameFontNormalSmall:GetFont()
    if size and standardSize and standardSize > 0 then
        return size / standardSize
    end
    return 1
end

-- An Aa button at the left of a window's title bar that opens a menu with the text sizes.
-- getValue gives the chosen size, setValue is called with a new one.
function ns.CreateTextSizeButton(window, description, getValue, setValue)
    -- A red button as the Items buttons, so it is easy to see.
    local button = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
    button:SetSize(32, 18)
    button:SetPoint("TOPLEFT", 6, -2)
    -- In the close button's layer, above the frame's border and title, which cover lower layers.
    button:SetFrameLevel(window.CloseButton:GetFrameLevel())
    button:SetText("Aa")
    button:SetScript("OnClick", function(self)
        MenuUtil.CreateContextMenu(self, function(_, root)
            root:CreateTitle(L["Text size"])
            for _, size in ipairs(ns.TEXT_SIZES) do
                root:CreateRadio(size.label, function()
                    return (getValue() or "standard") == size.value
                end, function()
                    setValue(size.value)
                end)
            end
        end)
    end)
    button:SetScript("OnEnter", function(self)
        ns.SetTooltipOwner(self)
        GameTooltip:SetText(L["Text size"])
        GameTooltip:AddLine(description, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    return button
end
