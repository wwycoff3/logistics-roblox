local modules = game.ServerScriptService.LogisticsServer
local region = require(game.ReplicatedStorage.LogisticsShared.Region)
local Relations = require(modules.RegionalRelations)
local Data = require(modules.CompanyData)

local routes = {}
for _, route in region.freight do routes[route.id] = route end

local function legacy()
	local data = Data.new(101, region)
	data.mountainRelationship = nil
	data.roads.pass = true
	data.journey.stages.mountain = {discover = true, connect = true}
	return data
end

local function fixture()
	local notices, attributes = {}, {}
	local company = {
		mountainRelationship = "unknown", fleet = {{}, {}}, grownTowns = {}, credits = 500,
		player = {SetAttribute = function(_, key, value) attributes[key] = value end},
		notify = function(message) table.insert(notices, message) end,
	}
	Relations.publish(company)
	return company, attributes, notices
end

return function(t)
	local expect = t.expect
	t.test("discovery and a graded pass preserve exploration without granting trade rights", function()
		local data = legacy()
		Relations.migrate(data)
		expect.equal(data.mountainRelationship, "unknown")
		for _, tier in {"unknown", "acquainted", "provisional", "established", "trusted"} do
			expect.truthy(Relations.valid(tier))
		end
		expect.falsy(Relations.valid("partner"))
		expect.falsy(Relations.valid(true))
		local company, attributes = fixture()
		local cart = company.fleet[1]
		expect.equal(attributes.MountainRelationship, "unknown")
		expect.equal(Relations.request(company, cart, routes.grain_shortcut), nil)
		expect.truthy(Relations.request(company, cart, routes.grain_to_highridge))
		expect.truthy(Relations.request(company, cart, routes.stone_to_highridge))
		expect.falsy(Relations.established(company))
	end)

	t.test("E5 imports, exports, local quarry work and depot investments retain rights", function()
		for _, evidence in {
			{regionalFreight = {mountain = 3}},
			{deliveredByTown = {highridge = 2}},
			{regionalDepot = {remaining = 15}},
			{regionalDepot = {remaining = 0}},
			{journey = {stages = {mountain = {serve = true}}}},
			{journey = {stages = {mountain = {establish = true}}}},
			{vehicles = {{node = "depot", route = "stone_to_highridge"}}},
			{vehicles = {{node = "farm", route = "grain_shortcut", pending = "ore_to_valley"}}},
			{vehicles = {{node = "farm", route = "grain_to_highridge"}}},
			{vehicles = {{node = "quarry"}}},
		} do
			local data = legacy()
			for key, value in evidence do data[key] = value end
			Relations.migrate(data)
			Relations.migrate(data)
			expect.equal(data.mountainRelationship, "established")
			expect.equal(data.credits, 500)
		end
		local developed = legacy()
		developed.grownTowns.highridge = true
		Relations.migrate(developed)
		expect.equal(developed.mountainRelationship, "trusted")
	end)

	t.test("a saved trial assignment survives repeated migration without promotion", function()
		local data = legacy()
		data.mountainRelationship = "provisional"
		data.vehicles[1].route = "grain_to_highridge"
		Relations.migrate(data)
		Relations.migrate(data)
		expect.equal(data.mountainRelationship, "provisional")
		expect.equal(data.vehicles[1].route, "grain_to_highridge")
	end)

	t.test("one active or queued vehicle can take the provisional contract", function()
		local company, attributes = fixture()
		local first, second = company.fleet[1], company.fleet[2]
		local trial = routes.grain_to_highridge
		Relations.choose(company, "accept")
		expect.equal(attributes.MountainRelationship, "unknown")
		Relations.choose(company, "meet")
		expect.equal(attributes.MountainRelationship, "acquainted")
		expect.truthy(Relations.request(company, first, trial))
		Relations.choose(company, "accept")
		Relations.choose(company, "meet")
		expect.equal(attributes.MountainRelationship, "provisional")
		expect.falsy(Relations.established(company))
		expect.truthy(Relations.request(company, first, routes.stone_to_highridge))
		expect.truthy(Relations.request(company, first, routes.ore_to_valley))
		expect.equal(Relations.request(company, first, trial), nil)
		first.route, first.pending = routes.grain_shortcut, {route = trial}
		expect.truthy(Relations.request(company, second, trial))
		expect.equal(Relations.request(company, first, trial), nil)
		first.pending = nil
		expect.equal(Relations.request(company, second, trial), nil)
		second.route, second.removing = trial, true
		expect.truthy(Relations.request(company, first, trial))
		second.route, second.removing = nil, nil
		expect.equal(Relations.request(company, first, trial), nil)
	end)

	t.test("paid grain and town growth advance once and dialogue recognizes earned rights", function()
		local company, attributes, notices = fixture()
		local trial = routes.grain_to_highridge
		Relations.choose(company, "meet")
		Relations.choose(company, "accept")
		Relations.record(company, routes.grain_shortcut, 2)
		Relations.record(company, trial, 0)
		expect.equal(attributes.MountainRelationship, "provisional")
		Relations.record(company, trial, 2)
		Relations.record(company, trial, 2)
		expect.truthy(Relations.established(company))
		expect.equal(attributes.MountainRelationship, "established")
		expect.equal(Relations.request(company, company.fleet[1], routes.ore_to_valley), nil)
		expect.equal(Relations.request(company, company.fleet[1], routes.stone_to_highridge), nil)
		expect.equal(Relations.choose(company, "status"), notices[1])
		expect.equal(#notices, 1)
		company.grownTowns.highridge = true
		Relations.record(company, trial, 2)
		Relations.record(company, trial, 2)
		expect.equal(Relations.choose(company, "accept"), notices[2])
		expect.equal(attributes.MountainRelationship, "trusted")
		expect.truthy(Relations.established(company))
		expect.equal(#notices, 2)
		expect.equal(company.credits, 500)
	end)
end
