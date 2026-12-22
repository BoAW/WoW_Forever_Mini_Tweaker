local _, ns = ...
local L = ns.L

-- The "World refresh in X minutes" bar. Blizzard's bar sits in the alert frames above the chat,
-- and moving it from addon code tainted Blizzard's later layout (the objective tracker failed on a
-- shard transfer). So when the option is on, the addon shows its own copy of the bar, which can be
-- dragged with Shift held down, and Blizzard's bar and its minimise button are only made invisible:
-- they are never moved, shown or hidden by the addon. The place is kept in MiniTweakerDB.
local FRAME_NAME = "ShardTransferImminentFrame"
local MINIMIZE_NAME = "ShardTransferImminentMinimizeButton"
local FRAME_ADDON = "Blizzard_SocialToast"
local TEXT_COLOUR = { 0.510, 0.773, 1 }

local mover = ns.CreateMover("worldRefreshPosition")
local enabled = false
local minimized = false
local blizzardBar, blizzardMinimize
local bar, minimizeButton

local function SetBlizzardVisible(frame, visible)
    if not frame then
        return
    end
    frame:SetAlpha(visible and 1 or 0)
    frame:EnableMouse(visible)
end

-- Our copy follows Blizzard's bar: shown while Blizzard's is shown, with the same text.
local function UpdateCopy()
    if not bar then
        return
    end
    local active = enabled and blizzardBar:IsShown()
    bar:SetShown(active and not minimized)
    minimizeButton:SetShown(active and blizzardMinimize ~= nil and blizzardMinimize:IsShown())
    minimizeButton:SetNormalAtlas(minimized and "RedButton-Expand" or "RedButton-Condense")
end

local function CopyText()
    bar.Text:SetText(blizzardBar.Text and blizzardBar.Text:GetText() or "")
    bar:SetHeight(bar.Text:GetStringHeight() + 20)
end

local function CreateCopy()
    bar = CreateFrame("Button", "MiniTweakerWorldRefreshBar", UIParent, "BackdropTemplate")
    bar:SetSize(250, 50)
    bar:SetFrameStrata("LOW")
    bar:SetToplevel(true)
    bar:SetBackdrop(BACKDROP_TOAST_12_12)
    bar:Hide()

    bar.Text = bar:CreateFontString(nil, "BORDER", "FriendsFont_Normal")
    bar.Text:SetJustifyH("LEFT")
    bar.Text:SetPoint("TOPLEFT", 10, -10)
    bar.Text:SetPoint("RIGHT", -10, 0)
    bar.Text:SetTextColor(unpack(TEXT_COLOUR))

    -- Without a saved place, the copy sits exactly where Blizzard's bar is.
    bar:SetPoint("TOPLEFT", blizzardBar, "TOPLEFT")
    bar:SetScript("OnUpdate", CopyText)
    bar:SetScript("OnShow", CopyText)

    -- A click is passed on to Blizzard's bar, which opens its own "Refresh now" dialog.
    -- Not with Shift held down, as that is how the bar is dragged.
    bar:RegisterForClicks("LeftButtonUp")
    bar:SetScript("OnClick", function()
        if not IsShiftKeyDown() then
            blizzardBar:Click()
        end
    end)

    minimizeButton = CreateFrame("Button", nil, UIParent)
    minimizeButton:SetSize(24, 24)
    minimizeButton:SetFrameStrata("LOW")
    minimizeButton:SetNormalAtlas("RedButton-Condense")
    minimizeButton:SetPoint("TOPRIGHT", bar, "TOPLEFT", -5, 0)
    minimizeButton:Hide()
    minimizeButton:SetScript("OnClick", function()
        minimized = not minimized
        UpdateCopy()
    end)
end

local function Setup()
    blizzardBar = _G[FRAME_NAME]
    blizzardMinimize = _G[MINIMIZE_NAME]
    if not blizzardBar then
        print(L.Errors.FrameNotFound:format(FRAME_NAME))
        return
    end
    CreateCopy()

    -- Post-hooks only: Blizzard's own scripts run untouched.
    -- After a /reload, Blizzard's bar was seen again next to the copy, so while the option is on
    -- it is made invisible again whenever it shows up, on every frame Blizzard updates it.
    local function KeepBlizzardHidden(frame)
        if enabled and (frame:GetAlpha() > 0 or frame:IsMouseEnabled()) then
            SetBlizzardVisible(frame, false)
        end
    end
    blizzardBar:HookScript("OnUpdate", KeepBlizzardHidden)
    if blizzardMinimize then
        blizzardMinimize:HookScript("OnUpdate", KeepBlizzardHidden)
    end
    blizzardBar:HookScript("OnShow", UpdateCopy)
    blizzardBar:HookScript("OnHide", UpdateCopy)
    if blizzardMinimize then
        -- A new warning starts with the bar open again.
        blizzardMinimize:HookScript("OnShow", function()
            minimized = false
            UpdateCopy()
        end)
        blizzardMinimize:HookScript("OnHide", UpdateCopy)
    end

    mover:Attach(bar)
    ns.SetWorldRefreshMovable(enabled)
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
    enabled = value
    mover:SetEnabled(value)
    SetBlizzardVisible(blizzardBar, not value)
    SetBlizzardVisible(blizzardMinimize, not value)
    UpdateCopy()
end

function ns.ResetWorldRefreshPosition()
    mover:Reset()
end
