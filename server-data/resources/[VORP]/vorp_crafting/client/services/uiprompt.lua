UIPrompt = {}

local promptGroup = GetRandomIntInRange(0, 0xffffff)

local shown
UIPrompt.activate = function(title, text)
    text = text or _U('CraftText')
    if text ~= shown then
        shown = text
        UiPromptSetText(CraftPrompt, VarString(10, 'LITERAL_STRING', text))
    end
    local label = VarString(10, 'LITERAL_STRING', title)
    UiPromptSetActiveGroupThisFrame(promptGroup, label, 0, 0, 0, 0)
end

UIPrompt.initialize = function()
    local str = _U('CraftText')
    CraftPrompt = UiPromptRegisterBegin()
    UiPromptSetControlAction(CraftPrompt, Config.Keys["G"])
    str = VarString(10, 'LITERAL_STRING', str)
    UiPromptSetText(CraftPrompt, str)
    UiPromptSetEnabled(CraftPrompt, true)
    UiPromptSetVisible(CraftPrompt, true)
    UiPromptSetStandardMode(CraftPrompt, true)
    UiPromptSetGroup(CraftPrompt, promptGroup, 0)
    UiPromptRegisterEnd(CraftPrompt)
end
