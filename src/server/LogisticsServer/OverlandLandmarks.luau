local Landmarks = {}
Landmarks.__index = Landmarks

local function part(parent, name, origin, offset, size, color, material, rotation)
	local block = Instance.new("Part")
	block.Name, block.Size = name, size
	block.CFrame = CFrame.new(origin + offset) * (rotation or CFrame.identity)
	block.Color, block.Material = Color3.fromHex(color), material
	block.Anchored, block.CanTouch = true, false
	block.Parent = parent
	return block
end

local function label(part, name, height)
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromOffset(166, 24)
	board.StudsOffsetWorldSpace = Vector3.yAxis * height
	board.MaxDistance = 65
	board.Parent = part
	local text = Instance.new("TextLabel")
	text.Size, text.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	text.Text, text.Font, text.TextSize = name, Enum.Font.GothamBold, 14
	text.TextColor3, text.TextStrokeTransparency = Color3.fromHex("FFF2CF"), 0.25
	text.Parent = board
end

local function model(id, attribute)
	local result = Instance.new("Model")
	result.Name = id
	result:SetAttribute(attribute, id)
	return result
end

local function pineShelf(shelf, origin, name)
	-- The canopy and stone shelf frame a clear approach from the south.
	local rock = part(shelf, "Granite shelf", origin, Vector3.new(-1, 0.1, -6),
		Vector3.new(20, 2.3, 9), "727A71", Enum.Material.Rock)
	rock.Shape = Enum.PartType.Ball
	label(rock, name, 3)
	for _, tree in {{-7, -5, 1.1}, {0, -8, 1.35}, {7, -5, 0.88}} do
		local x, z, scale = table.unpack(tree)
		part(shelf, "Pine trunk", origin, Vector3.new(x, 3.5, z),
			Vector3.new(0.8, 7, 0.8) * scale, "755746", Enum.Material.Wood)
		for level = 1, 3 do
			local width = (6.3 - level) * scale
			local needles = part(shelf, "Pine boughs", origin, Vector3.new(x, (2.3 + level * 2) * scale, z),
				Vector3.new(width, 3.5 * scale, width), level == 3 and "537856" or "365A42", Enum.Material.Grass)
			needles.Shape = Enum.PartType.Ball
			needles.CanCollide = false
		end
	end
end

local function splitRock(site, origin, name)
	local slab = part(site, "West blade", origin, Vector3.new(-4.5, 4.6, 1.1),
		Vector3.new(4.8, 11.4, 3.8), "6F7981", Enum.Material.Slate, CFrame.Angles(-0.12, 0.28, 0.14))
	local other = part(site, "East blade", origin, Vector3.new(4.5, 3.8, -1),
		Vector3.new(4.2, 9.7, 3.9), "8A918F", Enum.Material.Rock, CFrame.Angles(0.19, -0.1, -0.17))
	other.Shape = Enum.PartType.Wedge
	label(slab, name, 3.1)
	for _, offset in {Vector3.new(-7, 0.2, 4), Vector3.new(7, 0.3, -4), Vector3.new(8, 0.4, 3)} do
		local chip = part(site, "Scree", origin, offset, Vector3.new(2, 1, 1.2), "91938A", Enum.Material.Rock)
		chip.Shape = Enum.PartType.Ball
		chip.CanCollide = false
	end
end

local function buildWaystation(station, origin, name)
	for _, x in {-5.8, 5.8} do
		for _, z in {-4.6, 4.6} do
			part(station, "Shelter post", origin, Vector3.new(x, 3, z),
				Vector3.new(0.85, 6, 0.85), "72513D", Enum.Material.Wood)
		end
		part(station, "Pitched roof", origin, Vector3.new(x * 0.62, 6.6, 0),
			Vector3.new(7.9, 0.55, 11.2), "854A36", Enum.Material.WoodPlanks,
			CFrame.Angles(0, 0, math.rad(-math.sign(x) * 20)))
	end
	local floor = part(station, "Stone floor", origin, Vector3.new(0, 0.13, 0),
		Vector3.new(13.4, 0.38, 10.4), "A89881", Enum.Material.Pavement)
	part(station, "Windbreak", origin, Vector3.new(0, 2.65, -4.6),
		Vector3.new(11.7, 4.2, 0.45), "A27A52", Enum.Material.WoodPlanks)
	part(station, "Rest bench", origin, Vector3.new(0, 1.24, -3.6),
		Vector3.new(8.6, 0.85, 1.45), "78583D", Enum.Material.Wood)
	local beam = part(station, "Front beam", origin, Vector3.new(0, 5.8, 4.65),
		Vector3.new(12.3, 0.75, 0.6), "6D4C3C", Enum.Material.Wood)
	label(beam, name, 3)
	for _, x in {-4.8, 4.8} do
		local lantern = part(station, "Lantern", origin, Vector3.new(x, 4.85, 4.65),
			Vector3.new(0.43, 0.7, 0.43), "F7B853", Enum.Material.Neon)
		lantern.CanCollide = false
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness = lantern.Color, 10, 0.65
		glow.Parent = lantern
	end
	for i = 1, 5 do
		local stone = part(station, "Footpath stone", origin, Vector3.new((i % 2 - 0.5) * 0.8, 0.03, 5.8 + 3.3 * i),
			Vector3.new(3.2, 0.12, 1.8), "ABAA8D", Enum.Material.Slate)
		stone.CanCollide = false
	end
	station.PrimaryPart = floor
end

function Landmarks.place(scene, config)
	local sites = Instance.new("Folder")
	sites.Name = "OverlandLandmarks"
	for _, info in {
		{id = "pine_shelf", name = "Pine Shelf", build = pineShelf},
		{id = "split_rock", name = "Split Rock", build = splitRock},
	} do
		local spec = config.overlandLandmarks[info.id]
		local site = model(info.id, "DiscoveryId")
		info.build(site, spec.position, spec.name or info.name)
		site.Parent = sites
	end
	sites.Parent = scene
	return setmetatable({sites = sites, development = config.corridorDevelopment}, Landmarks)
end

function Landmarks:setDeveloped(developed)
	local spec = self.development
	local current = self.sites:FindFirstChild(spec.id)
	if developed and not current then
		current = model(spec.id, "DevelopmentId")
		buildWaystation(current, spec.position, spec.name or "Pass Waystation")
		current.Parent = self.sites
	elseif not developed and current then
		current:Destroy()
	end
end

return Landmarks
