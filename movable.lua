local _, ns = ...

-- Lets a Blizzard frame be dragged with Shift held down while its option is on. When the
-- option is off or nothing is saved, the frame keeps Blizzard's own place. The frame can be
-- attached later than the options are applied.
--
-- Two ways of moving:
-- "free": anywhere on the screen; the place is kept in MiniTweakerDB[dbKey].
-- "edge": only around the minimap's edge (needs `edge`); the angle is kept in
--         MiniTweakerDB[edge.angleKey], and edge.getRadius() gives the distance from the centre.
function ns.CreateMover(dbKey, edge)
    local mover = {}
    local frame
    local enabled = false
    local mode = "free"
    local applying = false
    local reapplyPending = false
    local blizzardPoints = {}
    local mouseWasEnabled
    local waitingForCombatEnd = false

    -- Runs the edge drag; a frame of our own, so Blizzard's OnUpdate on the frame is untouched.
    local dragDriver = CreateFrame("Frame")
    dragDriver:Hide()

    local function CanMoveNow()
        return not (frame:IsProtected() and InCombatLockdown())
    end

    local function RememberBlizzardPoints()
        blizzardPoints = {}
        for i = 1, frame:GetNumPoints() do
            blizzardPoints[i] = { frame:GetPoint(i) }
        end
    end

    local function SavedEdgeAngle()
        return edge and mode == "edge" and MiniTweakerDB[edge.angleKey]
    end

    local function SavedFreePlace()
        return mode == "free" and MiniTweakerDB[dbKey]
    end

    local combatWatcher = CreateFrame("Frame")
    combatWatcher:SetScript("OnEvent", function(self)
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
        waitingForCombatEnd = false
        mover:Apply()
    end)

    -- Puts the frame where it belongs now: the saved place for the chosen way of moving when
    -- the option is on and a place is saved, otherwise Blizzard's own place.
    function mover:Apply()
        if not frame then
            return
        end
        if not CanMoveNow() then
            if not waitingForCombatEnd then
                waitingForCombatEnd = true
                combatWatcher:RegisterEvent("PLAYER_REGEN_ENABLED")
            end
            return
        end

        local angle = enabled and SavedEdgeAngle()
        local place = enabled and SavedFreePlace()
        applying = true
        if angle then
            ns.PlaceOnMinimapCircle(frame, angle, edge.getRadius())
        else
            frame:ClearAllPoints()
            if place then
                frame:SetPoint(place.point, UIParent, place.relativePoint, place.x, place.y)
            else
                for _, p in ipairs(blizzardPoints) do
                    frame:SetPoint(unpack(p))
                end
            end
        end
        applying = false
    end

    -- Blizzard may place the frame again later. That is noted as Blizzard's place, and the
    -- saved place is put back on the next frame, once Blizzard is done placing it.
    local function OnBlizzardSetPoint()
        if applying or reapplyPending then
            return
        end
        reapplyPending = true
        C_Timer.After(0, function()
            reapplyPending = false
            RememberBlizzardPoints()
            if enabled and (SavedEdgeAngle() or SavedFreePlace()) then
                mover:Apply()
            end
        end)
    end

    -- The cursor in the frame's own units, the same units SetPoint offsets are in.
    local function GetCursorInFrameUnits()
        local x, y = GetCursorPosition()
        local scale = frame:GetEffectiveScale()
        return x / scale, y / scale
    end

    -- Both ways of moving are done here, not with the game's StartMoving, so the frame
    -- is placed only through Apply and the saved place is always the one that is used.
    -- Where on the frame it was grabbed, so it does not jump to the cursor in free moving.
    local grabX, grabY
    dragDriver:SetScript("OnUpdate", function()
        if edge and mode == "edge" then
            MiniTweakerDB[edge.angleKey] = ns.GetCursorAngleOnMinimap()
        else
            local x, y = GetCursorInFrameUnits()
            MiniTweakerDB[dbKey] = { point = "CENTER", relativePoint = "BOTTOMLEFT", x = x + grabX, y = y + grabY }
        end
        mover:Apply()
    end)

    local function OnDragStart()
        if not (enabled and IsShiftKeyDown() and CanMoveNow()) then
            return
        end
        local centerX, centerY = frame:GetCenter()
        if not centerX then
            return
        end
        local cursorX, cursorY = GetCursorInFrameUnits()
        grabX, grabY = centerX - cursorX, centerY - cursorY
        dragDriver:Show()
    end

    local function OnDragStop()
        dragDriver:Hide()
    end

    function mover:Attach(target)
        frame = target
        RememberBlizzardPoints()
        mouseWasEnabled = frame:IsMouseEnabled()
        frame:SetClampedToScreen(true)
        frame:RegisterForDrag("LeftButton")
        frame:HookScript("OnDragStart", OnDragStart)
        frame:HookScript("OnDragStop", OnDragStop)
        hooksecurefunc(frame, "SetPoint", OnBlizzardSetPoint)
        self:SetEnabled(enabled)
    end

    function mover:SetEnabled(value)
        enabled = value
        if not frame then
            return
        end
        frame:EnableMouse(value or mouseWasEnabled)
        self:Apply()
    end

    -- When the way of moving is changed and the frame has been moved, it stays where it is:
    -- its place now is saved for the new way. Not on the first call, which only restores the
    -- saved way of moving at login.
    local modeRestored = false

    local function KeepPlaceForMode(newMode)
        if not (frame and enabled and frame:IsVisible() and (SavedEdgeAngle() or SavedFreePlace())) then
            return
        end
        local centerX, centerY = frame:GetCenter()
        local mapX, mapY = Minimap:GetCenter()
        if not (centerX and mapX) then
            return
        end
        if newMode == "edge" then
            local frameScale, mapScale = frame:GetEffectiveScale(), Minimap:GetEffectiveScale()
            local dx, dy = centerX * frameScale - mapX * mapScale, centerY * frameScale - mapY * mapScale
            MiniTweakerDB[edge.angleKey] = math.deg(math.atan2(dy, dx)) % 360
        else
            MiniTweakerDB[dbKey] = { point = "CENTER", relativePoint = "BOTTOMLEFT", x = centerX, y = centerY }
        end
    end

    function mover:SetMode(value)
        if modeRestored and edge and value ~= mode then
            KeepPlaceForMode(value)
        end
        modeRestored = true
        mode = value
        self:Apply()
    end

    -- Back to Blizzard's place, for both ways of moving.
    function mover:Reset()
        MiniTweakerDB[dbKey] = nil
        if edge then
            MiniTweakerDB[edge.angleKey] = nil
        end
        self:Apply()
    end

    return mover
end
