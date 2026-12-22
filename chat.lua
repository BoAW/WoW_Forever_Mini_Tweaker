local _, ns = ...
local L = ns.L

local CHAT_BUTTON_PREVIEW_SCALE = 1

-- A still copy of a chat button's visible textures. A flash that is a child frame,
-- or a texture that is hidden right now, is left out.
local function CreateChatButtonPreview(button)
    if not button then
        return CreateFrame("Frame", nil, ns.hiddenParent)
    end

    local preview = ns.CreatePreviewFrame(button, CHAT_BUTTON_PREVIEW_SCALE)
    local stateTextures = {
        [button:GetPushedTexture() or false] = true,
        [button:GetHighlightTexture() or false] = true,
        [button:GetDisabledTexture() or false] = true,
    }

    local copies = {}
    for _, region in ipairs({ button:GetRegions() }) do
        if region:GetObjectType() == "Texture" and region:IsShown() and not stateTextures[region] then
            local layer, subLevel = region:GetDrawLayer()
            local copy = preview:CreateTexture(nil, layer, nil, subLevel)
            ns.CopyTextureArt(copy, region)
            copy:SetVertexColor(region:GetVertexColor())
            copy:SetSize(region:GetSize())
            copies[region] = copy
        end
    end

    -- Second pass, because a texture can be anchored to another texture of the button.
    for region, copy in pairs(copies) do
        for i = 1, region:GetNumPoints() do
            local point, relativeTo, relativePoint, x, y = region:GetPoint(i)
            copy:SetPoint(point, copies[relativeTo] or preview, relativePoint, x, y)
        end
    end

    return preview
end

-- Each button's own parent, remembered the first time it is hidden, so it can be put back.
local originalParents = {}

local function SetChatButtonHidden(button, notFoundText, hidden)
    if not button then
        print(notFoundText)
        return
    end
    originalParents[button] = originalParents[button] or button:GetParent()
    button:SetParent(hidden and ns.hiddenParent or originalParents[button])
end

function ns.CreateChatChannelPreview()
    return CreateChatButtonPreview(ChatFrameChannelButton)
end

function ns.SetChatChannelButtonHidden(hidden)
    SetChatButtonHidden(ChatFrameChannelButton, L.Errors.ChatChannelButtonNotFound, hidden)
end

-- The social (Quick Join) button above the chat window.
function ns.CreateSocialButtonPreview()
    return CreateChatButtonPreview(QuickJoinToastButton)
end

function ns.SetSocialButtonHidden(hidden)
    SetChatButtonHidden(QuickJoinToastButton, L.Errors.SocialButtonNotFound, hidden)
end
