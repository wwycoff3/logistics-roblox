local Geography = require(game.ReplicatedStorage.LogisticsShared.Geography)
local region = require(game.ReplicatedStorage.LogisticsShared.Region)
local Operations = require(game.ServerScriptService.LogisticsServer.PlayerOperations)

return function(t)
	local expect = t.expect
	t.test("overland gateways support both local regions and reject remote or stale entry", function()
		local character = Instance.new("Model")
		local root = Instance.new("Part", character)
		root.Name = "HumanoidRootPart"
		character.PrimaryPart = root
		Instance.new("Humanoid", character)
		local attributes, visits = {}, {}
		local player = {Character = character, SetAttribute = function(_, key, value) attributes[key] = value end}
		local company = {player = player, journey = {
			discover = function() end,
			visit = function(_, position) table.insert(visits, position) end,
		}}
		local operations = setmetatable({}, Operations)
		local gates, scale = Geography.gates, Geography.scale

		root.Position = region.nodes.depot.pos
		expect.falsy(operations:crossGateway(company, "starting", scale.localWorld))
		root.Position = gates.starting.approach
		expect.truthy(operations:crossGateway(company, "starting", scale.localWorld))
		expect.equal(root.Position, gates.starting.overlandArrival)
		expect.equal(attributes.OverlandOrigin, "starting")
		expect.falsy(operations:crossGateway(company, "starting", scale.localWorld))
		expect.falsy(operations:crossGateway(company, "mountain", scale.overland))

		root.Position = gates.mountain.miniature + Vector3.new(0, 3, 0)
		expect.truthy(operations:crossGateway(company, "mountain", scale.overland))
		expect.equal(root.Position, gates.mountain.localArrival)
		expect.equal(attributes.OverlandOrigin, nil)
		expect.equal(visits[1], gates.mountain.localArrival)
		root.Position = gates.mountain.approach
		expect.truthy(operations:crossGateway(company, "mountain", scale.localWorld))
		root.Position = gates.starting.miniature + Vector3.new(0, 3, 0)
		expect.truthy(operations:crossGateway(company, "starting", scale.overland))
		expect.equal(root.Position, gates.starting.localArrival)
		expect.equal(visits[2], gates.starting.localArrival)
		character:Destroy()
	end)

	t.test("respawn clears overland state and riding prevents a gateway transition", function()
		local attributes = {}
		local player = {SetAttribute = function(_, key, value) attributes[key] = value end}
		local operations = setmetatable({}, Operations)
		local company = {player = player}
		local character = Instance.new("Model")
		local root = Instance.new("Part", character)
		root.Name = "HumanoidRootPart"
		character.PrimaryPart = root
		Instance.new("Humanoid", character)
		player.Character = character
		root.Position = Geography.gates.starting.approach
		company.rider = {}
		expect.falsy(operations:crossGateway(company, "starting", Geography.scale.localWorld))
		company.rider = nil
		expect.truthy(operations:crossGateway(company, "starting", Geography.scale.localWorld))
		player.Character = nil
		operations:step(company)
		expect.equal(attributes.OverlandOrigin, nil)
		character:Destroy()
	end)
end
