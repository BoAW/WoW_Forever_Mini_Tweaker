local _, ns = ...
local L = ns.L

-- A log window, opened with /mtw log: what is printed in the chat, for example by a /run line,
-- is also written in the window while it is open, as text that can be selected and copied.
-- Code written in the window's code field is run like a /run line and prints only in the
-- window. With "Close after copying" ticked the window closes when the text is copied.

local WINDOW_WIDTH = 520
local WINDOW_HEIGHT = 400
local PADDING = 12

local window
local textBox
local logText = ""
local printHooked = false

local function SetLogText(text)
    logText = text
    if textBox then
        textBox:SetText(logText)
    end
end

-- The values as one line, written the same way the chat writes them.
local function AddLine(...)
    local line = strjoin(" ", tostringall(...))
    SetLogText(logText == "" and line or (logText .. "\n" .. line))
end

local function OnPrint(...)
    if window and window:IsShown() then
        AddLine(...)
    end
end

-- Lua code from the window's code field, run like a /run line. What it prints is written only
-- in the window, not in the chat; an error is written there too.
local codeEnvironment = setmetatable({ print = AddLine }, { __index = _G, __newindex = _G })

local function RunCode(code)
    local func, loadError = loadstring(code, L.Log.MiniTweakerLog)
    if not func then
        AddLine(L.Log.Error .. tostring(loadError))
        return
    end
    setfenv(func, codeEnvironment)
    local ok, runError = pcall(func)
    if not ok then
        AddLine(L.Log.Error .. tostring(runError))
    end
end

local function CreateWindow()
    window = ns.CreateStyledWindow(WINDOW_WIDTH)
    window:SetHeight(WINDOW_HEIGHT)
    window:SetPoint("CENTER")
    ns.SetWindowTitle(window, L.Log.MiniTweakerLog)
    -- Above the addon's other windows (the Vendors window and a vendor's items), so none of
    -- them covers it.
    window:SetFrameStrata("FULLSCREEN_DIALOG")
    -- The text size, chosen with Aa at the left of the title bar; the whole window follows it.
    window:SetScale(ns.GetTextScale(MiniTweakerDB.logTextSize))
    ns.CreateTextSizeButton(window, L.Log.ChooseSizeOfTextIn, function()
        return MiniTweakerDB.logTextSize
    end, function(value)
        MiniTweakerDB.logTextSize = value
        window:SetScale(ns.GetTextScale(value))
    end)
    table.insert(UISpecialFrames, "MiniTweakerLogWindow")
    _G.MiniTweakerLogWindow = window

    local hint = window:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hint:SetPoint("TOPLEFT", PADDING, -32)
    hint:SetPoint("RIGHT", -PADDING, 0)
    hint:SetJustifyH("LEFT")
    hint:SetTextColor(0.85, 0.85, 0.85)
    hint:SetText(L.Log.WhatIsPrintedInChat)

    local selectAll = ns.CreateTextButton(window, L.Common.SelectAll, function()
        textBox.editBox:SetFocus()
        textBox.editBox:HighlightText()
    end)
    selectAll:SetPoint("BOTTOMLEFT", PADDING, PADDING)

    local clear = ns.CreateTextButton(window, L.Log.Clear, function()
        SetLogText("")
    end)
    clear:SetPoint("LEFT", selectAll, "RIGHT", 6, 0)

    local closeAfterCopy = CreateFrame("CheckButton", nil, window, "UICheckButtonTemplate")
    closeAfterCopy:SetSize(22, 22)
    closeAfterCopy:SetPoint("LEFT", clear, "RIGHT", 12, 0)
    closeAfterCopy.label = closeAfterCopy:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    closeAfterCopy.label:SetPoint("LEFT", closeAfterCopy, "RIGHT", 2, 0)
    closeAfterCopy.label:SetText(L.Log.CloseAfterCopying)
    closeAfterCopy:SetHitRectInsets(0, -closeAfterCopy.label:GetStringWidth() - 4, 0, 0)
    closeAfterCopy:SetChecked(MiniTweakerDB.logCloseAfterCopy and true or false)
    closeAfterCopy:SetScript("OnClick", function(self)
        MiniTweakerDB.logCloseAfterCopy = self:GetChecked() and true or nil
    end)

    -- The code field and its Run button, above the buttons; Enter runs the code too.
    local code = CreateFrame("EditBox", nil, window, "InputBoxTemplate")
    local run = ns.CreateTextButton(window, L.Log.Run, function()
        local text = strtrim(code:GetText() or "")
        if text ~= "" then
            code:SetText("")
            RunCode(text)
        end
    end)
    run:SetPoint("BOTTOMRIGHT", -PADDING, PADDING + 28)
    code:SetHeight(22)
    code:SetPoint("BOTTOMLEFT", PADDING + 6, PADDING + 28)
    code:SetPoint("RIGHT", run, "LEFT", -8, 0)
    code:SetAutoFocus(false)
    code:SetScript("OnEnterPressed", function()
        run:Click()
    end)
    code:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)

    -- The text area: a box with a dark background and a scroll bar.
    textBox = ns.CreateCopyTextBox(window, "MiniTweakerLogScroll", WINDOW_WIDTH - PADDING * 2 - 40)
    textBox:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -6)
    textBox:SetPoint("BOTTOMRIGHT", -PADDING, PADDING + 58)
    textBox:SetText(logText)
    textBox.onCopy = function()
        if closeAfterCopy:GetChecked() then
            -- Closed a moment later, so the game copies the text first.
            C_Timer.After(0.1, function()
                window:Hide()
            end)
        end
    end
end

-- Opens the log window, or closes it when it is open.
function ns.ToggleLogWindow()
    if not window then
        CreateWindow()
    end
    -- print is only hooked once the log has been used.
    if not printHooked then
        hooksecurefunc("print", OnPrint)
        printHooked = true
    end
    window:SetShown(not window:IsShown())
end
