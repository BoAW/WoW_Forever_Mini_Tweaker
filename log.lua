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
local editBox
local scroll
local scrollToEnd = false
local logText = ""
local printHooked = false

local function SetLogText(text)
    logText = text
    if editBox then
        editBox:SetText(logText)
        -- The newest line is kept in view: the text box grows a moment later, so the scroll
        -- range is only known then (OnScrollRangeChanged below).
        scrollToEnd = true
        C_Timer.After(0, function()
            scroll:SetVerticalScroll(scroll:GetVerticalScrollRange())
        end)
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
    local func, loadError = loadstring(code, "Mini Tweaker log")
    if not func then
        AddLine(L["Error: "] .. tostring(loadError))
        return
    end
    setfenv(func, codeEnvironment)
    local ok, runError = pcall(func)
    if not ok then
        AddLine(L["Error: "] .. tostring(runError))
    end
end

local function CreateButton(text, onClick)
    local button = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
    button:SetText(text)
    button:SetSize(button:GetFontString():GetStringWidth() + 24, 22)
    button:SetScript("OnClick", onClick)
    return button
end

local function CreateWindow()
    window = ns.CreateStyledWindow(WINDOW_WIDTH)
    window:SetHeight(WINDOW_HEIGHT)
    window:SetPoint("CENTER")
    ns.SetWindowTitle(window, L["Mini Tweaker log"])
    -- Above the addon's other windows (the Vendors window and a vendor's items), so none of
    -- them covers it.
    window:SetFrameStrata("FULLSCREEN_DIALOG")
    -- The text size, chosen with Aa at the left of the title bar; the whole window follows it.
    window:SetScale(ns.GetTextScale(MiniTweakerDB.logTextSize))
    ns.CreateTextSizeButton(window, L["Choose the size of the text in the log window."], function()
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
    hint:SetText(L["What is printed in the chat is shown here while the window is open. Code run from the field below, written as after /run, prints only here."])

    local selectAll = CreateButton(L["Select all"], function()
        editBox:SetFocus()
        editBox:HighlightText()
    end)
    selectAll:SetPoint("BOTTOMLEFT", PADDING, PADDING)

    local clear = CreateButton(L["Clear"], function()
        SetLogText("")
    end)
    clear:SetPoint("LEFT", selectAll, "RIGHT", 6, 0)

    local closeAfterCopy = CreateFrame("CheckButton", nil, window, "UICheckButtonTemplate")
    closeAfterCopy:SetSize(22, 22)
    closeAfterCopy:SetPoint("LEFT", clear, "RIGHT", 12, 0)
    closeAfterCopy.label = closeAfterCopy:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    closeAfterCopy.label:SetPoint("LEFT", closeAfterCopy, "RIGHT", 2, 0)
    closeAfterCopy.label:SetText(L["Close after copying"])
    closeAfterCopy:SetHitRectInsets(0, -closeAfterCopy.label:GetStringWidth() - 4, 0, 0)
    closeAfterCopy:SetChecked(MiniTweakerDB.logCloseAfterCopy and true or false)
    closeAfterCopy:SetScript("OnClick", function(self)
        MiniTweakerDB.logCloseAfterCopy = self:GetChecked() and true or nil
    end)

    -- The code field and its Run button, above the buttons; Enter runs the code too.
    local code = CreateFrame("EditBox", nil, window, "InputBoxTemplate")
    local run = CreateButton(L["Run"], function()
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
    local box = CreateFrame("Frame", nil, window, "BackdropTemplate")
    box:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -6)
    box:SetPoint("BOTTOMRIGHT", -PADDING, PADDING + 58)
    box:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    box:SetBackdropColor(0.05, 0.05, 0.05, 1)
    box:SetBackdropBorderColor(0.6, 0.5, 0.25)

    scroll = CreateFrame("ScrollFrame", "MiniTweakerLogScroll", box, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", -26, 6)

    editBox = CreateFrame("EditBox", nil, scroll)
    editBox:SetMultiLine(true)
    editBox:SetAutoFocus(false)
    editBox:SetFontObject(ChatFontNormal)
    editBox:SetWidth(WINDOW_WIDTH - PADDING * 2 - 40)
    editBox:SetText(logText)
    scroll:SetScrollChild(editBox)
    scroll:HookScript("OnScrollRangeChanged", function(self, _, yRange)
        if scrollToEnd then
            scrollToEnd = false
            self:SetVerticalScroll(yRange or self:GetVerticalScrollRange())
        end
    end)
    -- A click anywhere in the box puts the cursor in the text.
    box:SetScript("OnMouseDown", function()
        editBox:SetFocus()
    end)
    -- Read-only: a change typed by the player is undone.
    editBox:SetScript("OnTextChanged", function(self, userInput)
        if userInput then
            self:SetText(logText)
        end
    end)
    editBox:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    editBox:SetScript("OnKeyDown", function(_, key)
        local copyKey = IsControlKeyDown() or (IsMetaKeyDown and IsMetaKeyDown())
        if key == "C" and copyKey and closeAfterCopy:GetChecked() then
            -- Closed a moment later, so the game copies the text first.
            C_Timer.After(0.1, function()
                window:Hide()
            end)
        end
    end)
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
