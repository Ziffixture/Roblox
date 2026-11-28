--[[
Author     Ziffixture (74087102)
Date       11/27/2026 (MM/DD/YYYY)
Version    1.1.1
]]



--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService  = game:GetService("UserInputService")
local GuiService        = game:GetService("GuiService")


local Vendor = ReplicatedStorage.Vendor
local Signal = require(Vendor.Signal)
-- https://github.com/Data-Oriented-House/LemonSignal


local SimpleDrag2D = {}
SimpleDrag2D.__index = SimpleDrag2D



local function onInput(event: RBXScriptSignal, callback: () -> (), inputType: Enum.UserInputType, inputState: Enum.UserInputState?): RBXScriptConnection	
	return event:Connect(function(input: InputObject)
		if inputState and input.UserInputState ~= inputState then
			return
		end

		if input.UserInputType == inputType then
			callback()
		end
	end)
end


function SimpleDrag2D.new(container: GuiObject, axes: Vector2): SimpleDrag2D
	local self = setmetatable({}, SimpleDrag2D) :: SimpleDrag2D

	self._Dragging    = false
	self._Connections = {}

	self._XAxis          = axes.X == 1
	self._YAxis          = axes.Y == 1
	self._Container      = container
	self._IgnoreGuiInset = false
	
	self.Dragged   = Signal.new()
	self.Released  = Signal.new()

	self:SetDragInstigator(container)

	return self
end

function SimpleDrag2D:GetMouseLocation(): Vector2
	local mouseLocation = UserInputService:GetMouseLocation()

	if not self._IgnoreGuiInset then
		mouseLocation -= GuiService:GetGuiInset()
	end

	return mouseLocation
end

function SimpleDrag2D:GetDragPosition(): Vector2
	local mouseLocation = self:GetMouseLocation()

	local absoluteContainerSize     = self._Container.AbsoluteSize
	local absoluteContainerPosition = self._Container.AbsolutePosition
	
	local xScale = 0
	local yScale = 0
	
	if self._XAxis then
		xScale = math.clamp(mouseLocation.X - absoluteContainerPosition.X, 0, absoluteContainerSize.X) / absoluteContainerSize.X
	end

	if self._YAxis then
		yScale = math.clamp(mouseLocation.Y - absoluteContainerPosition.Y, 0, absoluteContainerSize.Y) / absoluteContainerSize.Y
	end

	return Vector2.new(xScale, yScale)
end

function SimpleDrag2D:SetDragInstigator(instigator: GuiObject)
	local function onDragged()
		self:Drag()
	end

	local function onDragEnded()
		self:Release()
	end

	local function onDragStarted()
		if self._Dragging then
			return
		end

		self._Connections[1] = onInput(UserInputService.TouchEnded, onDragEnded, Enum.UserInputType.Touch)
		self._Connections[2] = onInput(UserInputService.InputEnded, onDragEnded, Enum.UserInputType.MouseButton1)

		self._Connections[3] = onInput(UserInputService.TouchMoved,   onDragged, Enum.UserInputType.Touch)
		self._Connections[4] = onInput(UserInputService.InputChanged, onDragged, Enum.UserInputType.MouseMovement)

		onDragged()
	end

	onInput(instigator.InputBegan, onDragStarted, Enum.UserInputType.Touch, Enum.UserInputState.Begin)
	onInput(instigator.InputBegan, onDragStarted, Enum.UserInputType.MouseButton1)
end

function SimpleDrag2D:SetIgnoreGuiInset(ignore: boolean)
	self._IgnoreGuiInset = ignore
end

function SimpleDrag2D:Drag()
	self._Dragging = true

	self.Dragged:Fire(self:GetDragPosition())
end

function SimpleDrag2D:Release()
	if not self._Dragging then
		return
	end

	self._Dragging = false

	for index = 1, #self._Connections do
		self._Connections[index]:Disconnect()
		self._Connections[index] = nil
	end

	self.Released:Fire(self:GetDragPosition())
end

function SimpleDrag2D:IsDragging(): boolean
	return self._Dragging
end



export type SimpleDrag2D = {
	_Dragging    : boolean,
	_Connections : {RBXScriptConnection},

	_XAxis          : boolean,
	_YAxis          : boolean,
	_IgnoreGuiInset : boolean,
	_Container      : GuiObject,
	
	Dragged  : Signal.Signal<Vector2>,
	Released : Signal.Signal<Vector2>,

	SetDragInstigator : (self: SimpleDrag2D, instigator: GuiObject) -> (),
	SetIgnoreGuiInset : (self: SimpleDrag2D, ignore: boolean) -> (),

	GetMouseLocation : (self: SimpleDrag2D) -> Vector2,
	GetDragPosition  : (self: SimpleDrag2D) -> Vector2,

	Drag    : (self: SimpleDrag2D) -> (),
	Release : (self: SimpleDrag2D) -> (),

	IsDragging : (self: SimpleDrag2D) -> boolean,
}



return SimpleDrag2D
