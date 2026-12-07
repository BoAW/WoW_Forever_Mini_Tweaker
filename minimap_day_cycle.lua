local _, ns = ...

-- The small day and night icon at the top of the minimap. Blizzard keeps it as
-- MinimapCluster.DielFrame; if that is missing, it is found among the minimap's child frames
-- by its art, whose name changes between day and night. It can be hidden, and moved with
-- Shift and drag through the shared mover in movable.lua: around the minimap's edge or freely.
local ART_NAMES = { "DayCycle", "NightCycle", "Frame-Cycle" }
-- Blizzard may create the icon a little after login, so it is looked for a few more times.
local SEARCH_TRIES = 10

local frame
local blizzardParent
local blizzardStrata
local blizzardLevel
local hidden = false
-- The icon's distance from the minimap's centre at Blizzard's place, in the minimap's units.
local radius

local mover = ns.CreateMover("dayCyclePosition", {
    angleKey = "dayCycleAngle",
    getRadius = function()
        return radius
    end,
})

-- Measured once, while the icon is still at Blizzard's place, so it keeps that distance
-- from the centre when it is moved around the edge.
local function MeasureRadius()
    local halfWidth = Minimap:GetWidth() / 2
    local frameX, frameY = frame:GetCenter()
    local mapX, mapY = Minimap:GetCenter()
    if not (frameX and mapX) then
        return halfWidth
    end
    local frameScale, mapScale = frame:GetEffectiveScale(), Minimap:GetEffectiveScale()
    local dx, dy = frameX * frameScale - mapX * mapScale, frameY * frameScale - mapY * mapScale
    local distance = math.sqrt(dx * dx + dy * dy) / mapScale
    -- A place measured before the minimap was laid out is not used.
    if distance < 1 or distance > halfWidth * 2 then
        return halfWidth
    end
    return distance
end

local function HasDayCycleArt(child)
    for _, region in ipairs({ child:GetRegions() }) do
        local atlas = region.GetAtlas and region:GetAtlas()
        if type(atlas) == "string" then
            for _, name in ipairs(ART_NAMES) do
                if atlas:find(name, 1, true) then
                    return true
                end
            end
        end
    end
    return false
end

local function FindFrame()
    if MinimapCluster and MinimapCluster.DielFrame then
        return MinimapCluster.DielFrame
    end
    for _, parent in ipairs({ MinimapCluster and MinimapCluster.MinimapContainer, MinimapCluster, Minimap }) do
        if parent then
            for _, child in ipairs({ parent:GetChildren() }) do
                if HasDayCycleArt(child) then
                    return child
                end
            end
        end
    end
end

-- The parent sets the icon's scale, so its place is put back after the parent changes.
-- SetParent also gives the icon a new frame level, which can put it under the minimap so
-- the minimap gets the mouse; Blizzard's level and strata are put back as well.
local function ApplyHidden()
    if frame then
        frame:SetParent(hidden and ns.hiddenParent or blizzardParent)
        frame:SetFrameStrata(blizzardStrata)
        frame:SetFrameLevel(blizzardLevel)
        mover:Apply()
    end
end

local function TryAttach()
    if frame then
        return true
    end
    local found = FindFrame()
    if not found then
        return false
    end
    frame = found
    blizzardParent = frame:GetParent()
    blizzardStrata = frame:GetFrameStrata()
    blizzardLevel = frame:GetFrameLevel()
    radius = MeasureRadius()
    mover:Attach(frame)
    ApplyHidden()
    return true
end

function ns.SetupDayCycle()
    if TryAttach() then
        return
    end
    local tries = 0
    local ticker
    ticker = C_Timer.NewTicker(1, function()
        tries = tries + 1
        if TryAttach() then
            ticker:Cancel()
        elseif tries >= SEARCH_TRIES then
            ticker:Cancel()
            print("Mini Tweaker: the day and night icon on the minimap was not found.")
        end
    end)
end

function ns.SetDayCycleHidden(value)
    hidden = value
    ApplyHidden()
end

function ns.SetDayCycleMovable(value)
    mover:SetEnabled(value)
end

function ns.SetDayCycleMoveMode(value)
    mover:SetMode(value)
end

function ns.ResetDayCyclePosition()
    mover:Reset()
end
