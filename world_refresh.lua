local _, ns = ...

-- The "World refresh in X minutes" bar. Blizzard anchors it to ChatAlertFrame; when the
-- option is on it can be dragged with Shift held down, and the place is kept in MiniTweakerDB.
local FRAME_NAME = "ShardTransferImminentFrame"
local FRAME_ADDON = "Blizzard_SocialToast"

local mover = ns.CreateMover("worldRefreshPosition")

local function Setup()
    local frame = _G[FRAME_NAME]
    if not frame then
        print("Mini Tweaker: " .. FRAME_NAME .. " was not found.")
        return
    end
    mover:Attach(frame)
end

function ns.SetupWorldRefresh()
    if _G[FRAME_NAME] then
        Setup()
        return
    end
    local loader = CreateFrame("Frame")
    loader:RegisterEvent("ADDON_LOADED")
    loader:SetScript("OnEvent", function(self, _, name)
        if name == FRAME_ADDON or _G[FRAME_NAME] then
            self:UnregisterEvent("ADDON_LOADED")
            Setup()
        end
    end)
end

function ns.SetWorldRefreshMovable(value)
    mover:SetEnabled(value)
end

function ns.ResetWorldRefreshPosition()
    mover:Reset()
end
