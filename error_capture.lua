local _, ns = ...
local L = ns.L

-- Collects the Lua errors of every addon, Mini Tweaker's own and the game's included, and the
-- interface actions the game blocked (reported by action_blocked.lua). Each is kept in
-- MiniTweakerDB.errors, which the game writes to disk on /reload and logout, and shown in the
-- error log window (/mtw errors). A new error is written once per session in the chat. The
-- option "Collect errors" turns it off. Loaded right after the texts, so few errors happen
-- before it is in place; errors before that are not caught.

-- At most this many errors are kept; the oldest goes first.
local MAX_ERRORS = 200
-- Long stacks and locals are cut here, so a single error cannot fill the saved file.
local MAX_DETAIL_LENGTH = 4000

-- Errors caught before the saved variables are loaded; moved into MiniTweakerDB.errors then.
local pending = {}
local loaded = false
-- Messages already written in the chat this session.
local printed = {}
-- Called with no arguments when the list changes (the error log window).
local listeners = {}
-- True while an error is being recorded, so an error in here cannot loop.
local recording = false

local function IsOn()
    -- Not yet loaded, or never set: the option is on by default.
    return not loaded or MiniTweakerDB.captureErrors ~= false
end

local function GetList()
    return loaded and MiniTweakerDB.errors or pending
end

local function Cut(text)
    if type(text) ~= "string" then
        return nil
    end
    if #text > MAX_DETAIL_LENGTH then
        return text:sub(1, MAX_DETAIL_LENGTH) .. "\n..."
    end
    return text
end

-- The addon to blame: the one the game names as tainting, else the first addon folder in the
-- message, else in the stack.
local function FindAddon(message, stack)
    local name = message:match("tainted by '([^']+)'")
    if name then
        return name
    end
    local pattern = "Interface[/\\][Aa]dd[Oo]ns[/\\]([^/\\]+)[/\\]"
    return message:match(pattern) or (stack and stack:match(pattern)) or L.ErrorLog.UnknownAddon
end

local function NotifyListeners()
    for _, listener in ipairs(listeners) do
        listener()
    end
end

-- Keeps an error. entry has kind ("error" or "blocked"), addon, message, and maybe stack and
-- locals. The same error again only counts up and gets the new time.
function ns.RecordError(entry)
    if not IsOn() then
        return
    end
    local list = GetList()
    local time = date("%Y-%m-%d %H:%M:%S")
    for _, old in ipairs(list) do
        if old.kind == entry.kind and old.message == entry.message and old.stack == entry.stack then
            old.count = (old.count or 1) + 1
            old.time = time
            NotifyListeners()
            return
        end
    end
    entry.time = time
    entry.count = 1
    table.insert(list, entry)
    while #list > MAX_ERRORS do
        table.remove(list, 1)
    end
    NotifyListeners()
end

local function OnLuaError(message, stack, locals)
    message = tostring(message)
    local addon = FindAddon(message, stack)
    ns.RecordError({
        kind = "error",
        addon = addon,
        message = message,
        stack = Cut(stack),
        locals = Cut(locals),
    })
    if not printed[message] then
        printed[message] = true
        local firstLine = message:match("^[^\n]*")
        print(L.ErrorLog.MiniTweakerErrorIn:format(addon, firstLine))
    end
end

-- The game's error handler is wrapped: the error is kept first, then handed on, so the game's
-- own error display still works.
local previousHandler = geterrorhandler()
seterrorhandler(function(...)
    if not recording and IsOn() then
        recording = true
        -- Taken here, in the handler itself, so level 2 is the code where the error happened.
        local message = ...
        local stack = debugstack and debugstack(2)
        local locals = debuglocals and debuglocals(2)
        pcall(OnLuaError, message, stack, locals)
        recording = false
    end
    if previousHandler then
        return previousHandler(...)
    end
end)

-- Empties the list and forgets which errors were written in the chat.
function ns.ClearErrors()
    wipe(GetList())
    wipe(printed)
    NotifyListeners()
end

function ns.GetErrors()
    return GetList()
end

function ns.OnErrorsChanged(listener)
    table.insert(listeners, listener)
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, addonName)
    if addonName ~= "mini_tweaker" then
        return
    end
    self:UnregisterEvent("ADDON_LOADED")
    MiniTweakerDB = MiniTweakerDB or {}
    MiniTweakerDB.errors = MiniTweakerDB.errors or {}
    loaded = true
    local caught = pending
    pending = {}
    if MiniTweakerDB.captureErrors ~= false then
        for _, entry in ipairs(caught) do
            table.insert(MiniTweakerDB.errors, entry)
        end
        while #MiniTweakerDB.errors > MAX_ERRORS do
            table.remove(MiniTweakerDB.errors, 1)
        end
    end
    NotifyListeners()
end)
