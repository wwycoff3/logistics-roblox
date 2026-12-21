local shared = game.ReplicatedStorage.LogisticsShared
local modules = game.ServerScriptService.LogisticsServer
local region, tuning = require(shared.Region), require(shared.Tuning)
local Data = require(modules.CompanyData)
local Freight = require(modules.FreightConfig)
local Storage = require(modules.CompanyStorage)

local function valid(data)
	return Data.valid(data, 101, region, tuning, Freight)
end

local function formation()
	local data = Data.new(101, region)
	data.caravanUnlocked = true
	data.roads.pass = true
	data.vehicles[1].node = "farm"
	data.vehicles[2] = {
		kind = "caravan", name = "Summit Express", node = "farm", paused = false,
		route = "grain_to_highridge", supports = {"cart_01"},
	}
	return data, data.vehicles[2], data.vehicles[1]
end

return function(t)
	local expect = t.expect

	t.test("legacy mountain services survive migration and reset starts with one independent ox", function()
		local data = Data.new(101, region)
		data.caravanUnlocked = nil
		data.roads.pass = true
		data.vehicles[1].route = "grain_to_highridge"
		data.vehicles[1].name = "Pioneer"
		expect.truthy(valid(data))
		Data.migrate(data, region)
		Data.migrate(data, region)
		expect.equal(data.caravanUnlocked, false)
		expect.equal(data.vehicles[1].name, "Pioneer")
		expect.equal(data.vehicles[1].route, "grain_to_highridge")
		expect.truthy(valid(data))
		local reset = Data.new(101, region)
		expect.equal(reset.caravanUnlocked, false)
		expect.equal(#reset.vehicles, 1)
		expect.equal(reset.vehicles[1].kind, "ox")
		expect.equal(reset.vehicles[1].supports, nil)
		expect.equal(reset.vehicles[1].route, nil)
	end)

	t.test("one serialized leader retains the name, redirect and outstanding return cost", function()
		local data, leader = formation()
		local cost = tuning.vehicles.caravan.tripCost + tuning.vehicles.ox.tripCost
		leader.pending = "ore_to_valley"
		leader.returning = {cost = cost, service = false}
		data.credits = cost - 1
		expect.falsy(valid(data))
		data.credits = cost
		expect.truthy(valid(data))
		local store = Storage.new(Storage.localAdapter(), {
			attempts = 1, leaseSeconds = 60, clock = function() return 30 end,
		})
		local _, session = store:load(101, function() return data end, valid)
		expect.truthy(store:save(session, data, true))
		local restored = store:load(101, function() error("Missing caravan profile") end, valid, function(record)
			Data.migrate(record, region)
		end)
		expect.truthy(restored.caravanUnlocked)
		expect.deepEqual(restored.vehicles, data.vehicles)
		expect.equal(restored.vehicles[1].returning, nil)
		expect.equal(restored.vehicles[2].returning.cost, cost)
	end)

	t.test("caravan membership rejects malformed lists, missing vehicles and duplicate owners", function()
		local data, leader, support = formation()
		for _, ids in {false, "cart_01", {}, {1}, {"cart_1"}, {"cart_99"}, {"cart_02"},
			{[2] = "cart_01"}, {slot = "cart_01"}, {"cart_01", "cart_01"}} do
			leader.supports = ids
			expect.falsy(valid(data))
		end
		leader.supports = {"cart_01"}
		support.supports = {}
		expect.falsy(valid(data))
		support.supports = nil
		data.vehicles[3] = table.clone(leader)
		expect.falsy(valid(data))
		for index = 3, tuning.caravanTechnology.maxSupports + 2 do
			data.vehicles[index] = {kind = "ox", node = "farm", paused = false}
			table.insert(leader.supports, ("cart_%02d"):format(index))
		end
		expect.falsy(valid(data))
		leader.supports = {"cart_03"}
		expect.truthy(valid(data))
	end)

	t.test("support vehicles cannot hold an independent service, debt, pause or deployment", function()
		local data, leader, support = formation()
		support.route = "grain_shortcut"
		expect.falsy(valid(data))
		support.returning = {cost = tuning.vehicles.ox.tripCost, service = false}
		expect.falsy(valid(data))
		support.route = nil
		expect.falsy(valid(data))
		support.returning = nil
		support.node = "depot"
		expect.falsy(valid(data))
		support.node, support.paused = "farm", true
		expect.falsy(valid(data))
		support.paused = false
		data.regionalDepot = {remaining = 0}
		support.redeployTo = "ridge_depot"
		expect.falsy(valid(data))
		support.redeployTo = nil
		data.horse = true
		data.vehicles[3] = {kind = "horse", node = "farm", paused = false}
		leader.supports = {"cart_03"}
		expect.truthy(valid(data))
	end)

	t.test("only researched, supported leaders can operate interregional routes", function()
		local data, leader = formation()
		data.caravanUnlocked = "true"
		expect.falsy(valid(data))
		data.caravanUnlocked = false
		expect.falsy(valid(data))
		data.caravanUnlocked = true
		leader.pending = "grain_shortcut"
		expect.falsy(valid(data))
		leader.pending, leader.route = nil, "grain_shortcut"
		expect.falsy(valid(data))
		leader.route, leader.supports = "grain_to_highridge", nil
		expect.falsy(valid(data))
		leader.route = nil
		expect.truthy(valid(data))
		leader.supports = {}
		expect.truthy(valid(data))
		data.regionalDepot = {remaining = 0}
		leader.redeployTo = "ridge_depot"
		expect.falsy(valid(data))
	end)
end
