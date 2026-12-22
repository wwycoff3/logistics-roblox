local Geography = require(game.ReplicatedStorage.LogisticsShared.Geography)
local Config = require(game.ReplicatedStorage.LogisticsShared.OverlandConfig)
local Landmarks = require(script.Parent.OverlandLandmarks)

local Overland = {}
local function part(parent, name, frame, size, color, material, shape)
	local block = Instance.new("Part")
	block.Name = name
	block.Anchored, block.CanTouch = true, false
	block.CFrame, block.Size = frame, size
	block.Color, block.Material = Color3.fromHex(color), material or Enum.Material.SmoothPlastic
	if shape then block.Shape = shape end
	block.Parent = parent
	return block
end

local function gateway(parent, name, ground, label, action, onUse)
	local gate = Instance.new("Model")
	gate.Name = name
	for _, side in {-1, 1} do
		part(gate, "Trail pillar", CFrame.new(ground + Vector3.new(0, 1.9, side * 5)),
			Vector3.new(2.2, 3.8, 2.2), "77695B", Enum.Material.Slate)
	end
	local beam = part(gate, "Trail marker", CFrame.new(ground + Vector3.new(0, 4.5, 0)),
		Vector3.new(1.6, 1.4, 12.2), "9C7043", Enum.Material.Wood)
	local sign = Instance.new("BillboardGui")
	sign.Size = UDim2.fromOffset(200, 30)
	sign.StudsOffset = Vector3.new(0, 1.6, 0)
	sign.MaxDistance = 55
	sign.Parent = beam
	local title = Instance.new("TextLabel")
	title.Size, title.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	title.Text, title.TextSize, title.Font = label, 15, Enum.Font.GothamBold
	title.TextColor3, title.TextStrokeTransparency = Color3.fromHex("FFF4CE"), 0.3
	title.Parent = sign
	local marker = Instance.new("Attachment")
	marker.Position = Vector3.new(0, -2.6, 0)
	marker.Parent = beam
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText, prompt.ActionText = label, action
	prompt.MaxActivationDistance, prompt.RequiresLineOfSight = Geography.gateRange - 2, false
	prompt.Parent = marker
	prompt.Triggered:Connect(onUse)
	gate.Parent = parent
end

local function settlement(parent, gateId, gate)
	local mountain = gateId == "mountain"
	local town = Instance.new("Model")
	town.Name = gate.place
	town:SetAttribute("RegionId", gateId)
	town:SetAttribute("LocationId", gate.place)
	for i, offset in {Vector3.new(-7, 0, -12), Vector3.new(0, 0, -15),
		Vector3.new(9, 0, -10), Vector3.new(-10, 0, 9), Vector3.new(8, 0, 10)} do
		local at = gate.miniature + offset
		local height = i == 2 and 4 or 2.7
		part(town, "House", CFrame.new(at + Vector3.new(0, height / 2, 0)),
			Vector3.new(5, height, 4), mountain and "B6AAA0" or "DBC493", Enum.Material.Plaster)
		part(town, "Roof", CFrame.new(at + Vector3.new(0, height + 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 4),
			Vector3.new(3.9, 3.9, 4.5), mountain and "485767" or "A45938", Enum.Material.Wood)
	end
	town.Parent = parent
end

local function build(parent, region, onUse)
	local scene = Instance.new("Model")
	scene.Name = "LogisticsOverland"
	scene.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	scene:SetAttribute("Scale", Geography.scale.overland)
	scene:SetAttribute("CorridorId", Geography.corridor)
	part(scene, "Highland basin", CFrame.new(6120, 5, 0), Vector3.new(380, 10, 230),
		"899968", Enum.Material.Grass)
	local previous = Geography.road[1]
	for index = 2, #Geography.road do
		local point = Geography.road[index]
		local delta = point - previous
		part(scene, "Mountain Pass", CFrame.lookAt(previous:Lerp(point, 0.5), point) + Vector3.new(0, 0.08, 0),
			Vector3.new(13, 0.17, delta.Magnitude + 2.5), "BA9D70", Enum.Material.Ground)
		previous = point
	end
	for _, hill in {
		{6009, -75, 47, 68, 49}, {6060, -83, 56, 82, 60}, {6120, -82, 44, 52, 60},
		{6167, -77, 55, 52, 61}, {6220, -70, 91, 69, 55}, {6270, -62, 74, 57, 69},
		{6037, 73, 40, 67, 57}, {6080, 86, 46, 54, 81}, {6180, 99, 54, 56, 57},
		{6240, 71, 70, 58, 61}, {6280, 56, 68, 53, 59},
	} do
		local x, z, height, width, depth = table.unpack(hill)
		local color = x > 6150 and "697471" or "838B66"
		part(scene, "Ridge", CFrame.new(x, 3 + height * 0.26, z), Vector3.new(width, height, depth),
			color, Enum.Material.Rock, Enum.PartType.Ball)
	end
	for gateId, gate in Geography.gates do
		settlement(scene, gateId, gate)
		gateway(scene, gateId, gate.miniature, region.regions[gateId].name, "Enter region",
			function(player) onUse(player, gateId, Geography.scale.overland) end)
	end
	scene.Parent = parent
	return scene
end

function Overland.place(world, region, onUse)
	for gateId, gate in Geography.gates do
		gateway(world, "Gateway_" .. gateId, gate.approach, "Mountain Pass",
			"Depart for " .. region.regions[gate.other].name,
			function(player) onUse(player, gateId, Geography.scale.localWorld) end)
	end
	local scene = build(nil, region, onUse)
	return scene, Landmarks.place(scene, Config)
end

return Overland
