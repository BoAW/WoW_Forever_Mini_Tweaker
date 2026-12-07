local _, ns = ...

-- The icon the game shows beside a banker's "deposit box" option (Interface\GossipFrame\BankerGossipIcon).
local BANKER_ICON = 132050

local openBankDirectly = false
local chooseOnlyOption = false
-- Only one option is chosen each time a dialogue is opened, so a next page cannot loop.
local chosenThisDialogue = false

local function OnGossipShow()
    if chosenThisDialogue or not (openBankDirectly or chooseOnlyOption) then
        return
    end

    local options = C_GossipInfo.GetOptions()
    if #options ~= 1 then
        return
    end
    if #C_GossipInfo.GetAvailableQuests() > 0 or #C_GossipInfo.GetActiveQuests() > 0 then
        return
    end

    local option = options[1]
    local isBanker = option.icon == BANKER_ICON
    if chooseOnlyOption or (openBankDirectly and isBanker) then
        chosenThisDialogue = true
        C_GossipInfo.SelectOption(option.gossipOptionID)
    end
end

function ns.SetupGossip()
    if not (C_GossipInfo and C_GossipInfo.GetOptions and C_GossipInfo.SelectOption) then
        print("Mini Tweaker: the NPC dialogue functions were not found.")
        return
    end

    local frame = CreateFrame("Frame")
    frame:RegisterEvent("GOSSIP_SHOW")
    frame:RegisterEvent("GOSSIP_CLOSED")
    frame:SetScript("OnEvent", function(_, event)
        if event == "GOSSIP_SHOW" then
            OnGossipShow()
        else
            chosenThisDialogue = false
        end
    end)
end

function ns.SetOpenBankDirectly(value)
    openBankDirectly = value
end

function ns.SetChooseOnlyOption(value)
    chooseOnlyOption = value
end
