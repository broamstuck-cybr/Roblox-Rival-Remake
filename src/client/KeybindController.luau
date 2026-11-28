--!strict
local UserInputService = game:GetService("UserInputService")

export type BindAction =
    | "Sprint"
    | "Crouch"
    | "Reload"
    | "QuickMelee"
    | "QuickUtility"
    | "LastWeapon"
    | "ThirdPerson"
    | "Inspect"
    | "Slot1"
    | "Slot2"
    | "Slot3"
    | "Slot4"
    | "Scoreboard"
    | "Emote"
    | "Interact"

export type ActionList = { BindAction }

local DEFAULT_BINDS: { [string]: Enum.KeyCode } = {
    Sprint = Enum.KeyCode.LeftShift,
    Crouch = Enum.KeyCode.C,
    Reload = Enum.KeyCode.R,
    QuickMelee = Enum.KeyCode.F,
    QuickUtility = Enum.KeyCode.E,
    LastWeapon = Enum.KeyCode.Q,
    ThirdPerson = Enum.KeyCode.V,
    Inspect = Enum.KeyCode.B,
    Slot1 = Enum.KeyCode.One,
    Slot2 = Enum.KeyCode.Two,
    Slot3 = Enum.KeyCode.Three,
    Slot4 = Enum.KeyCode.Four,
    Scoreboard = Enum.KeyCode.Tab,
    Emote = Enum.KeyCode.T,
    Interact = Enum.KeyCode.G,
}

local SECONDARY_CROUCH = Enum.KeyCode.LeftControl
local SECONDARY_UTILITY = Enum.KeyCode.G

local ACTION_ORDER: { BindAction } = {
    "Sprint" :: BindAction,
    "Crouch",
    "Reload",
    "QuickMelee",
    "QuickUtility",
    "LastWeapon",
    "ThirdPerson",
    "Inspect",
    "Slot1",
    "Slot2",
    "Slot3",
    "Slot4",
    "Scoreboard",
    "Emote",
    "Interact",
}

local KeybindController = {}

local currentBinds: { [string]: Enum.KeyCode } = table.clone(DEFAULT_BINDS)
local listeningAction: string? = nil
local actionListeners: { [string]: { (pressed: boolean) -> () } } = {}
local rebindCallbacks: { (action: string, key: Enum.KeyCode) -> () } = {}
local initialized = false

local function fireAction(action: string, pressed: boolean): ()
    local list = actionListeners[action]
    if list == nil then
        return
    end
    for _, cb in list do
        cb(pressed)
    end
end

local function isKeyForAction(action: string, keyCode: Enum.KeyCode): boolean
    if currentBinds[action] == keyCode then
        return true
    end
    if action == "Crouch" and keyCode == SECONDARY_CROUCH then
        return true
    end
    if action == "QuickUtility" and currentBinds.QuickUtility == Enum.KeyCode.E and keyCode == SECONDARY_UTILITY and currentBinds.Interact ~= SECONDARY_UTILITY then
        return true
    end
    return false
end

local function setBindInternal(action: string, newKey: Enum.KeyCode): ()
    local oldKey = currentBinds[action] or DEFAULT_BINDS[action]
    if oldKey == newKey then
        return
    end
    for otherAction, assignedKey in currentBinds do
        if otherAction ~= action and assignedKey == newKey then
            currentBinds[otherAction] = oldKey
            for _, cb in rebindCallbacks do
                cb(otherAction, oldKey)
            end
        end
    end
    currentBinds[action] = newKey
    for _, cb in rebindCallbacks do
        cb(action, newKey)
    end
end

function KeybindController.GetActionOrder(): { BindAction }
    return ACTION_ORDER
end

function KeybindController.GetBind(action: BindAction | string): Enum.KeyCode
    return currentBinds[action] or DEFAULT_BINDS[action] or Enum.KeyCode.None
end

function KeybindController.GetBindName(action: BindAction | string): string
    local kc = KeybindController.GetBind(action)
    if kc == Enum.KeyCode.LeftShift then
        return "LShift"
    elseif kc == Enum.KeyCode.LeftControl then
        return "LCtrl"
    elseif kc == Enum.KeyCode.One then
        return "1"
    elseif kc == Enum.KeyCode.Two then
        return "2"
    elseif kc == Enum.KeyCode.Three then
        return "3"
    elseif kc == Enum.KeyCode.Four then
        return "4"
    end
    return kc.Name
end

function KeybindController.SetBind(action: BindAction | string, newKey: Enum.KeyCode): ()
    setBindInternal(action, newKey)
end

function KeybindController.ResetDefaults(): ()
    for action, defaultKey in DEFAULT_BINDS do
        currentBinds[action] = defaultKey
        for _, cb in rebindCallbacks do
            cb(action, defaultKey)
        end
    end
end

function KeybindController.BeginListeningForRebind(action: BindAction | string): ()
    listeningAction = action
end

function KeybindController.CancelListeningForRebind(): ()
    listeningAction = nil
end

function KeybindController.IsListening(): string?
    return listeningAction
end

function KeybindController.OnRebind(callback: (action: string, key: Enum.KeyCode) -> ()): ()
    table.insert(rebindCallbacks, callback)
end

function KeybindController.OnAction(action: BindAction, callback: (pressed: boolean) -> ()): ()
    local list = actionListeners[action]
    if list == nil then
        list = {}
        actionListeners[action] = list
    end
    table.insert(list, callback)
end

function KeybindController.IsActionDown(action: BindAction): boolean
    local primaryKey = KeybindController.GetBind(action)
    if UserInputService:IsKeyDown(primaryKey) then
        return true
    end
    if action == "Crouch" and UserInputService:IsKeyDown(SECONDARY_CROUCH) then
        return true
    end
    if action == "QuickUtility" and currentBinds.QuickUtility == Enum.KeyCode.E and currentBinds.Interact ~= SECONDARY_UTILITY then
        return UserInputService:IsKeyDown(SECONDARY_UTILITY)
    end
    return false
end

function KeybindController.Init(): ()
    if initialized then
        return
    end
    initialized = true

    UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
        if input.UserInputType ~= Enum.UserInputType.Keyboard then
            return
        end
        local target = listeningAction
        if target ~= nil then
            listeningAction = nil
            if input.KeyCode ~= Enum.KeyCode.Escape and input.KeyCode ~= Enum.KeyCode.None then
                setBindInternal(target, input.KeyCode)
            end
            return
        end
        if gameProcessed then
            return
        end
        for _, action in ACTION_ORDER do
            if isKeyForAction(action, input.KeyCode) then
                fireAction(action, true)
            end
        end
    end)

    UserInputService.InputEnded:Connect(function(input: InputObject, _gameProcessed: boolean)
        if input.UserInputType ~= Enum.UserInputType.Keyboard then
            return
        end
        for _, action in ACTION_ORDER do
            if isKeyForAction(action, input.KeyCode) then
                fireAction(action, false)
            end
        end
    end)
end

return table.freeze(KeybindController)
