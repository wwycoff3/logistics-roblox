local shared = game.ReplicatedStorage.LogisticsShared
local region, tuning = require(shared.Region), require(shared.Tuning)
local modules = game.ServerScriptService.LogisticsServer
local Data = require(modules.CompanyData)
local FreightConfig = require(modules.FreightConfig)
local makeFixture = require(script.Parent.Parent.FleetFixture)

local function fixture()
	local data = Data.new(101, region)
	data.roads.pass, data.caravanUnlocked = true, true
	data.mountainRelationship = "established"
	table.insert(data.vehicles, {kind = "caravan", node = region.start.depot, paused = false})
	table.insert(data.vehicles, {kind = "ox", node = region.start.depot, paused = false})
	local company, fleet, world = makeFixture(data)
	return company, fleet, world, company.fleet[2], company.fleet[1], company.fleet[3]
end

local function advance(company, fleet, done, start)
	local now = start or 0
	for _ = 1, 8000 do
		now += 0.1
		company.economy:update(now)
		for _, cart in company.fleet do fleet:step(cart, now, 0.1) end
		if done() then return now end
	end
	error("The service did not reach its expected phase.")
end

return function(t)
	local expect = t.expect
	t.test("only idle owned supports can join and they retain vehicle identity", function()
		local c, f, _, leader, ox, other = fixture()
		expect.equal(f:assign(c, leader.id, "grain_to_highridge", 0), "Add a supporting vehicle before assigning the caravan.")
		expect.equal(f:editFormation(c, leader.id, ox.id, true), "Support vehicle assembled at the caravan yard.")
		expect.equal(leader.display:GetAttribute("CaravanId"), "caravan_" .. leader.id)
		expect.equal(ox.display:GetAttribute("CaravanLeaderId"), leader.id)
		expect.equal(leader.spec.capacity, tuning.vehicles.caravan.capacity + tuning.vehicles.ox.capacity)
		expect.equal(leader.spec.speed, tuning.vehicles.ox.speed)
		expect.equal(f:editFormation(c, leader.id, ox.id, true), "This vehicle already belongs to a caravan.")
		expect.equal(f:editFormation(c, leader.id, other.id, true), "The caravan has reached its support limit.")
		expect.equal(f:assign(c, ox.id, "grain_shortcut", 0), "Remove this vehicle from its caravan before assigning it.")
		expect.equal(f:assign(c, leader.id, "grain_shortcut", 0), "Choose an interregional service for this caravan.")
		expect.equal(f:editFormation(c, leader.id, ox.id, false), "Supporting vehicle released.")
		expect.equal(c.cartsById[ox.id], ox)
		expect.equal(ox.display:GetAttribute("CaravanLeaderId"), nil)
		expect.equal(f:assign(c, ox.id, "grain_shortcut", 0), "Cart assigned.")
	end)

	t.test("formation reserves every physical slot across current and queued corridors", function()
		local c, f, w, leader, ox, other = fixture()
		f:editFormation(c, leader.id, ox.id, true)
		expect.equal(f:assign(c, other.id, "grain_via_depot", 0), "Cart assigned.")
		local rejected = f:assign(c, leader.id, "grain_to_highridge", 0)
		expect.truthy(rejected:find("full", 1, true))
		expect.equal(w.west:GetAttribute("Assigned"), 1)
		expect.equal(w.pass:GetAttribute("Assigned"), 0)
		w.west:SetAttribute("Quality", "graded")
		w.north:SetAttribute("Quality", "graded")
		expect.equal(f:assign(c, leader.id, "grain_to_highridge", 0), "Cart assigned.")
		expect.equal(f:assign(c, leader.id, "ore_to_valley", 0), "Reassignment queued for the next pickup yard.")
		expect.equal(w.pass:GetAttribute("Assigned"), 2)
		expect.equal(w.ridge_mine:GetAttribute("Assigned"), 2)
		expect.equal(w.west:GetAttribute("Assigned"), 3)
		expect.equal(f:editFormation(c, leader.id, ox.id, false), "Unassign the caravan and wait for its return before editing.")
	end)

	t.test("a restored caravan return settles one combined expense without paying freight twice", function()
		local c, f, w, leader, ox = fixture()
		f:editFormation(c, leader.id, ox.id, true)
		expect.equal(f:assign(c, leader.id, "grain_to_highridge", 0), "Cart assigned.")
		local now = advance(c, f, function() return leader.status == "Returning" end)
		local revenue = leader.spec.capacity * FreightConfig.demand.highridge.Grain.payment
		expect.equal(c.economy.freightRevenue, revenue)
		expect.equal(c.economy.reserved, leader.spec.tripCost)
		expect.equal(ox.trip, nil)
		local save = Data.capture(c, {}, w, region, now, f)
		expect.truthy(Data.valid(save, 101, region, tuning, FreightConfig))
		local restored, restoredFleet = makeFixture(save)
		local restoredLeader, restoredOx = restored.fleet[2], restored.fleet[1]
		expect.equal(restoredOx.caravanLeader, restoredLeader)
		expect.equal(restored.economy.freightRevenue, revenue)
		expect.equal(restored.economy.reserved, restoredLeader.spec.tripCost)
		restoredFleet:unassign(restored, restoredLeader.id)
		advance(restored, restoredFleet, function() return restoredLeader.status == "Idle" end)
		expect.equal(restored.economy.freightRevenue, revenue)
		expect.equal(restored.economy.expenses, restoredLeader.spec.tripCost)
		expect.equal(restored.economy.reserved, 0)
	end)
end
