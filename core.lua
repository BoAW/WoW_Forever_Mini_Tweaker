-- Shared helpers for the other files. Every file of the addon gets the same table as its
-- second argument, so functions put in it here can be used there.
local _, ns = ...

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
