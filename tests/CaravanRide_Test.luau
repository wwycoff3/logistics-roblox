local shared = game.ReplicatedStorage.LogisticsShared
local server = game.ServerScriptService.LogisticsServer
local Geography = require(shared.Geography)
local Roads = require(shared.RoadNetwork)
local region, tuning = require(shared.Region), require(shared.Tuning)
local Vehicles = require(server.OverlandVehicles)
local Operations = require(server.PlayerOperations)

local function fixture()
	local world = Instance.new("Folder")
	local pass = Instance.new("Folder", world)
	pass.Name = Geography.corridor
	pass:SetAttribute("Quality", "graded")
	local projections = Vehicles.new(world, region, world, tuning, function() end)
	local ops = setmetatable({overlandVehicles = projections, tuning = tuning}, Operations)
	local character = Instance.new("Model", world)
	local root = Instance.new("Part", character)
	root.Name, character.PrimaryPart = "HumanoidRootPart", root
	Instance.new("Humanoid", character)
	local attrs = {}
	local player = {Character = character, SetAttribute = function(_, key, value) attrs[key] = value end}
	local company = {player = player, travelCharacter = character, overlandOrigin = "starting", cartsById = {}}
	local route = {interregional = "mountain"}
	local points, segments = Roads.path(region, world, "kingston", {Geography.corridor})
	local leader = {
		kind = "caravan", id = "cart_02", model = Instance.new("Model", world),
		display = Instance.new("Folder", world), route = route, company = company,
		status = "Outbound", points = points, segments = segments, nextPoint = 4,
		travelPosition = points[3]:Lerp(points[4], 0.5), spec = tuning.vehicles.ox,
	}
	leader.display:SetAttribute("Callsign", "Ridge caravan")
	local support = {
		id = "cart_01", model = Instance.new("Model", world), spec = tuning.vehicles.ox,
	}
	local below = leader.travelPosition:Lerp(points[3], 0.5)
	support.model:PivotTo(CFrame.lookAt(below, points[4]))
	leader.supports, company.fleet = {support}, {support, leader}
	company.cartsById[leader.id] = leader
	return world, company, ops, leader, support, root, attrs
end

return function(t)
	local expect = t.expect

	t.test("overland proxy tracks authoritative pass direction and supporting vehicles", function()
		local world, company, ops, leader, support = fixture()
		ops:step(company)
		local formation = ops.overlandVehicles.formations[leader]
		expect.equal(formation.destination, "mountain")
		expect.truthy(formation.progress > 0 and formation.progress < 100)
		expect.truthy(formation.followers[support])
		expect.truthy(formation.followers[support]:GetPivot().Position.X < formation.frame.Position.X)
		local firstPosition, firstProgress = formation.frame.Position, formation.progress
		leader.travelPosition = leader.travelPosition:Lerp(leader.points[4], 0.6)
		ops:step(company)
		expect.truthy(formation.frame.Position.X > firstPosition.X)
		expect.truthy(formation.progress > firstProgress)
		expect.equal(formation.model:GetAttribute("VehicleId"), leader.id)

		company.overlandOrigin = nil
		ops:step(company)
		expect.falsy(ops.overlandVehicles.formations[leader])
		world:Destroy()
	end)

	t.test("overland boarding validates distance and disruption safely releases the passenger", function()
		local world, company, ops, leader, _, root, attrs = fixture()
		ops:step(company)
		local formation = ops.overlandVehicles.formations[leader]
		expect.falsy(ops:boardOverland(company, leader))
		root.CFrame = formation.frame
		expect.truthy(ops:boardOverland(company, leader))
		expect.falsy(ops:boardOverland(company, leader))
		expect.truthy(root.Anchored)
		expect.equal(attrs.RidingVehicle, leader.id)
		expect.equal(attrs.CaravanDestination, "mountain")

		leader.status = "Disrupted"
		ops:step(company)
		expect.falsy(root.Anchored)
		expect.falsy(company.rider)
		expect.falsy(attrs.RidingVehicle)
		expect.falsy(attrs.CaravanDestination)
		expect.equal(company.overlandOrigin, "starting")
		expect.truthy((root.Position - formation.frame.Position).Magnitude < 10)
		world:Destroy()
	end)
end
