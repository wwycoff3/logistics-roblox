local Shared = game:GetService("ReplicatedStorage").LogisticsShared
local Geography = require(Shared.Geography)
local Roads = require(Shared.RoadNetwork)

local Vehicles = {}
Vehicles.__index = Vehicles
Vehicles.boardRange = 10

local function measure(points)
	local distance = {0}
	for i = 2, #points do
		distance[i] = distance[i - 1] + (points[i] - points[i - 1]).Magnitude
	end
	return distance
end

-- Project the rendered vehicle's lane position onto the same pass centerline
-- used by Fleet. Both maps parameterize their own road by distance.
local function project(points, distances, position)
	local closest, along
	for i = 2, #points do
		local a = points[i - 1]
		local delta = points[i] - a
		local fraction = math.clamp((position - a):Dot(delta) / delta:Dot(delta), 0, 1)
		local gap = (position - (a + delta * fraction)).Magnitude
		if not closest or gap < closest then
			closest = gap
			along = distances[i - 1] + delta.Magnitude * fraction
		end
	end
	return along
end

local function sample(points, distances, along)
	for i = 2, #points do
		if along <= distances[i] then
			local delta = points[i] - points[i - 1]
			return points[i - 1] + delta.Unit * (along - distances[i - 1]), delta.Unit
		end
	end
	return points[#points], (points[#points] - points[#points - 1]).Unit
end

local function part(model, name, size, offset, color)
	local object = Instance.new("Part")
	object.Name, object.Size, object.CFrame = name, size, CFrame.new(offset)
	object.Color = Color3.fromHex(color)
	object.Anchored, object.CanCollide, object.CanTouch, object.CanQuery = true, false, false, false
	object.Parent = model
	return object
end

local function wagon(cart, leader)
	local model = Instance.new("Model")
	model.Name = cart.id
	model:SetAttribute("VehicleId", cart.id)
	local deck = part(model, "Wagon bed", Vector3.new(2.4, 0.7, 3.8), Vector3.new(0, 0.75, 0.7), "825339")
	model.PrimaryPart = deck
	part(model, "Draft animal", Vector3.new(1.2, 1.35, 2.45), Vector3.new(0, 0.73, -1.9), "714A38")
	part(model, "Harness", Vector3.new(1.3, 0.27, 0.4), Vector3.new(0, 1.12, -1.72), "C89047")
	for _, x in {-1.3, 1.3} do
		for _, z in {-0.2, 1.8} do
			local wheel = part(model, "Wheel", Vector3.new(0.3, 1.25, 1.25), Vector3.new(x, 0.63, z), "47382D")
			wheel.Shape = Enum.PartType.Cylinder
		end
	end
	if leader then
		part(model, "Canopy", Vector3.new(2.5, 1.25, 2.45), Vector3.new(0, 1.72, 0.67), "2F7774")
		part(model, "Passenger step", Vector3.new(1.9, 0.32, 0.9), Vector3.new(0, 1.05, 2.45), "9C714D")
		part(model, "Pennant pole", Vector3.new(0.12, 2.9, 0.12), Vector3.new(0.8, 1.9, 1.3), "4C3C2D")
		part(model, "Pennant", Vector3.new(0.12, 0.58, 0.95), Vector3.new(0.8, 3.04, 1.74), "E7B653")
	else
		part(model, "Crates", Vector3.new(1.9, 0.95, 2.6), Vector3.new(0, 1.45, 0.85), "B69469")
	end
	model:PivotTo(CFrame.new())
	return model
end

function Vehicles.new(scene, region, world, tuning, onBoard)
	local pass = region.links[Geography.corridor]
	local start = Geography.gates.starting.approach.X
	local finish = Geography.gates.mountain.approach.X
	local localPoints = {}
	local a = region.nodes[pass.from].pos
	for i = 1, #pass.via + 1 do
		local b = pass.via[i] or region.nodes[pass.to].pos
		if a.X < finish and b.X > start then
			local low, high = math.max(a.X, start), math.min(b.X, finish)
			if #localPoints == 0 then table.insert(localPoints, a:Lerp(b, (low - a.X) / (b.X - a.X))) end
			table.insert(localPoints, a:Lerp(b, (high - a.X) / (b.X - a.X)))
		end
		a = b
	end
	local container = Instance.new("Folder")
	container.Name, container.Parent = "Caravans", scene
	return setmetatable({container = container, localPoints = localPoints, localDistance = measure(localPoints),
		overlandDistance = measure(Geography.road), formations = {}, road = world[Geography.corridor],
		tuning = tuning, onBoard = onBoard, start = start, finish = finish}, Vehicles)
end

-- Returning and outbound freight both use roads oriented by the current
-- simulation segment. Positions, stops and resumption come from that state.
function Vehicles:pose(position, towardMountain)
	if position.X < self.start or position.X > self.finish then return nil end
	local localLength = self.localDistance[#self.localDistance]
	local fraction = project(self.localPoints, self.localDistance, position) / localLength
	local overlandLength = self.overlandDistance[#self.overlandDistance]
	local p, forward = sample(Geography.road, self.overlandDistance, fraction * overlandLength)
	if not towardMountain then forward = -forward end
	local side = forward:Cross(Vector3.yAxis)
	local pivot = p + side * 2.8 + Vector3.yAxis * 0.82
	return CFrame.lookAt(pivot, pivot + forward), if towardMountain then fraction else 1 - fraction, localLength
end

function Vehicles:step(company)
	local visible = {}
	if company.overlandOrigin then
		for _, cart in company.fleet do
			if cart.kind ~= "caravan" or not cart.route or not cart.route.interregional
				or not cart.supports or #cart.supports == 0 then continue end
			local step = cart.nextPoint and cart.nextPoint - 1
			local segment = step and cart.segments and cart.segments[step]
			if not segment or segment.road ~= self.road or not cart.travelPosition then continue end
			local status = cart.status
			if status ~= "Outbound" and status ~= "Returning" and status ~= "Heading to pickup"
				and status ~= "Disrupted" and status ~= "Repairing" then continue end
			local towardMountain = cart.points[step + 1].X > cart.points[step].X
			local frame, progress, localLength = self:pose(cart.travelPosition, towardMountain)
			if not frame then continue end
			local formation = self.formations[cart]
			if not formation then
				local model = wagon(cart, true)
				model:SetAttribute("CaravanId", "caravan_" .. cart.id)
				local prompt = Instance.new("ProximityPrompt")
				prompt.ActionText, prompt.MaxActivationDistance = "Board caravan", Vehicles.boardRange
				prompt.RequiresLineOfSight = false
				prompt.Parent = model.PrimaryPart
				prompt.Triggered:Connect(function(player) self.onBoard(player, cart) end)
				model.Parent = self.container
				formation = {model = model, prompt = prompt, followers = {}}
				self.formations[cart] = formation
			end
			visible[cart] = true
			local canRide = not cart.removing and not cart.paused and not cart.pending
				and status ~= "Disrupted" and status ~= "Repairing"
			formation.frame, formation.canRide, formation.route = frame, canRide, cart.route
			formation.destination = if towardMountain then "mountain" else "starting"
			formation.progress = math.floor(progress * 100 + 0.5)
			formation.status = cart.shown or status
			formation.eta = if formation.status == "Queued" then nil
				else math.ceil((1 - progress) * localLength / (cart.spec.speed * Roads.multiplier(self.tuning, segment)))
			formation.model:PivotTo(frame)
			formation.prompt.Enabled = canRide and not company.rider
			formation.prompt.ObjectText = cart.display:GetAttribute("Callsign")
			local shown = {}
			for _, support in cart.supports do
				local localFrame = support.model:GetPivot()
				local center = localFrame.Position + localFrame.LookVector * support.spec.center
				local supportFrame = self:pose(center, towardMountain)
				if not supportFrame then continue end
				local model = formation.followers[support]
				if not model then
					model = wagon(support, false)
					model:SetAttribute("CaravanId", "caravan_" .. cart.id)
					model.Parent = self.container
					formation.followers[support] = model
				end
				shown[support] = true
				model:PivotTo(supportFrame)
			end
			for support, model in formation.followers do
				if not shown[support] then
					model:Destroy()
					formation.followers[support] = nil
				end
			end
		end
	end
	for cart, formation in self.formations do
		if not visible[cart] then
			for _, model in formation.followers do model:Destroy() end
			formation.model:Destroy()
			self.formations[cart] = nil
		end
	end
end

return Vehicles
