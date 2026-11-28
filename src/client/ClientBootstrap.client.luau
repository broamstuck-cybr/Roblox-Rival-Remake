--!strict

local HUDController = require(script.Parent:WaitForChild("HUDController"))
local KeybindController = require(script.Parent:WaitForChild("KeybindController"))
local MovementController = require(script.Parent:WaitForChild("MovementController"))
local ReplicationController = require(script.Parent:WaitForChild("ReplicationController"))
local VFXController = require(script.Parent:WaitForChild("VFXController"))
local ViewmodelController = require(script.Parent:WaitForChild("ViewmodelController"))
local WeaponController = require(script.Parent:WaitForChild("WeaponController"))

KeybindController.Init()
MovementController.Init()
ViewmodelController.Init()
VFXController.Init()
ReplicationController.Init()
WeaponController.Init()
HUDController.Init()
