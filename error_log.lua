local _, ns = ...
local L = ns.L

-- The error log window, opened with /mtw errors: the errors and blocked actions Mini Tweaker
-- has collected (error_capture.lua), oldest first, as text that can be selected and copied.
-- Clear, and /mtw errors clear, empty the list.

local WINDOW_WIDTH = 560
local WINDOW_HEIGHT = 420
local PADDING = 12

local window
local textBox

local function FormatEntry(entry)
    local kind = entry.kind == "blocked" and L.ErrorLog.BlockedAction or L.ErrorLog.LuaError
    local lines = {
        L.ErrorLog.EntryHeading:format(entry.time or "?", kind, entry.addon or L.ErrorLog.UnknownAddon,
            entry.count or 1),
        entry.message or "",
    }
    if entry.stack and entry.stack ~= "" then
        table.insert(lines, entry.stack)
    end
    if entry.locals and entry.locals ~= "" then
        table.insert(lines, L.ErrorLog.Locals)
        table.insert(lines, entry.locals)
    end
    return table.concat(lines, "\n")
end

local function UpdateText()
    if not textBox then
        return
    end
    -- Empty while no errors have been collected.
    local parts = {}
    for _, entry in ipairs(ns.GetErrors()) do
        table.insert(parts, FormatEntry(entry))
    end
    textBox:SetText(table.concat(parts, "\n\n"))
end

local function CreateWindow()
    window = ns.CreateStyledWindow(WINDOW_WIDTH)
    window:SetHeight(WINDOW_HEIGHT)
    window:SetPoint("CENTER")
    ns.SetWindowTitle(window, L.ErrorLog.MiniTweakerErrors)
    -- In the log window's layer, above the addon's other windows.
    window:SetFrameStrata("FULLSCREEN_DIALOG")
    -- The same text size as the log window.
    window:SetScale(ns.GetTextScale(MiniTweakerDB.logTextSize))
    table.insert(UISpecialFrames, "MiniTweakerErrorLogWindow")
    _G.MiniTweakerErrorLogWindow = window

    local hint = window:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hint:SetPoint("TOPLEFT", PADDING, -32)
    hint:SetPoint("RIGHT", -PADDING, 0)
    hint:SetJustifyH("LEFT")
    hint:SetTextColor(0.85, 0.85, 0.85)
    hint:SetText(L.ErrorLog.ErrorsCollectedHint)

    local selectAll = ns.CreateTextButton(window, L.Common.SelectAll, function()
        textBox.editBox:SetFocus()
        textBox.editBox:HighlightText()
    end)
    selectAll:SetPoint("BOTTOMLEFT", PADDING, PADDING)

    local clear = ns.CreateTextButton(window, L.Log.Clear, function()
        ns.ClearErrors()
    end)
    clear:SetPoint("LEFT", selectAll, "RIGHT", 6, 0)

    textBox = ns.CreateCopyTextBox(window, "MiniTweakerErrorLogScroll", WINDOW_WIDTH - PADDING * 2 - 40)
    textBox:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -6)
    textBox:SetPoint("BOTTOMRIGHT", -PADDING, PADDING + 30)

    window:HookScript("OnShow", UpdateText)
    -- Kept up to date while open when an error comes in or the list is cleared.
    -- At most one refresh per half second, so an addon erroring every frame cannot stall the game.
    local refreshPending = false
    ns.OnErrorsChanged(function()
        if not window:IsShown() or refreshPending then
            return
        end
        refreshPending = true
        C_Timer.After(0.5, function()
            refreshPending = false
            if window:IsShown() then
                UpdateText()
            end
        end)
    end)
end

-- Opens the error log window, or closes it when it is open.
function ns.ToggleErrorLogWindow()
    if not window then
        CreateWindow()
    end
    window:SetShown(not window:IsShown())
end

-- /mtw errors clear: empties the list and says so in the chat.
function ns.ClearErrorsFromCommand()
    ns.ClearErrors()
    print(L.ErrorLog.MiniTweakerErrorsCleared)
end
