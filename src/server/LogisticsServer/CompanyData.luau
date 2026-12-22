local Accounts = require(script.Parent.Accounts)
local Journey = require(script.Parent.Journey)
local Relations = require(script.Parent.RegionalRelations)
local Data = {}
local VERSION = 1

local function number(value)
	return type(value) == "number" and value >= 0 and value < math.huge
end

local function integer(value)
	return number(value) and value % 1 == 0
end

local function validName(value)
	return value == nil or (type(value) == "string" and #value > 0 and #value <= 192 and utf8.len(value) ~= nil
		and not value:find("%c"))
end

function Data.migrate(data, region)
	if not data.journey then data.journey = Journey.initial(region,true) end
	data.journey.stages = data.journey.stages or {}
	if data.gravel == nil then data.gravel = false end
	if data.caravanUnlocked == nil then data.caravanUnlocked = false end
	Relations.migrate(data)
	data.regionalFreight = data.regionalFreight or {}
	if data.companion then return end
	local towns = region.adoptionTowns
	data.companion = {id = "dog_01", kind = "dog", adopted = false,
		town = towns[Random.new():NextInteger(1, #towns)]}
end

function Data.new(ownerId, region)
	local data = {
		version = VERSION, ownerId = ownerId, credits = region.start.credits, horse = false,
		mountainRelationship = "unknown",
		vehicles = {{kind = "ox", node = region.start.depot, paused = false}}, roads = {},
		deliveredByTown = {}, grownTowns = {}, journey = Journey.initial(region,false),
		economy = {accounts = Accounts.empty(), revenue = 0, bonuses = 0, expenses = 0, advance = 0, contractUnits = 0, contractComplete = false,
			supply = {}, demand = {}},
	}
	Data.migrate(data,region)
	return data
end

local function validRoad(road, link, tuning, gravel)
	if not link then return false end
	if road == true then return true end -- Legacy Direct grade.
	if type(road) ~= "table" then return false end
	local alignment = if road.alignment == nil then "direct" else road.alignment
	if not tuning.roadAlignments[alignment] or (alignment == "western" and not link.alternate) then return false end
	if road.open == true then
		return road.target == nil and road.remaining == nil and road.saved == nil
			and (road.quality == nil or road.quality == "graded" or (road.quality == "gravel" and gravel == true))
	end
	if road.open ~= nil or road.quality ~= nil or not number(road.remaining) or not number(road.saved) then return false end
	local target = if road.target == nil then "graded" else road.target
	if target ~= "graded" and not (target == "gravel" and gravel) then return false end
	local duration = tuning.roadQuality[target].seconds
	return road.remaining <= duration and road.saved <= duration * tuning.maxAssistFraction
end

-- A gravel construction record already represents a completed grade. A zero
-- timer is finished even if the last heartbeat ran just before the deadline.
local function graded(road)
	return road == true or (road and (road.open or road.target == "gravel" or road.remaining == 0))
end

-- Membership lives only on the leader. Validate references after checking every
-- vehicle so order in the fleet never determines whether a support can join.
local function validCaravans(data, routes, tuning)
	local byId, claimed = {}, {}
	for index, vehicle in data.vehicles do
		byId[("cart_%02d"):format(index)] = vehicle
	end
	for _, leader in data.vehicles do
		if leader.kind ~= "caravan" then
			if leader.supports ~= nil then return false end
			continue
		end
		if not data.caravanUnlocked or leader.redeployTo or (leader.paused and not leader.route) then return false end
		if leader.route and not routes[leader.route].interregional then return false end
		if leader.pending and not routes[leader.pending].interregional then return false end
		-- Only the local Rivercross contract can belong to the starter service.
		if leader.returning and leader.returning.service then return false end

		local supports = leader.supports
		if supports == nil then supports = {} end
		if type(supports) ~= "table" or #supports > tuning.caravanTechnology.maxSupports then return false end
		if leader.route and #supports == 0 then return false end
		local count = 0
		for slot, id in supports do
			if not integer(slot) or slot < 1 or slot > #supports or type(id) ~= "string" or claimed[id] then
				return false
			end
			local cart = byId[id]
			if not cart or (cart.kind ~= "ox" and cart.kind ~= "horse") or cart.node ~= leader.node
				or cart.paused or cart.route or cart.redeployTo then return false end
			-- The vehicle checks already require a route for pending work, a
			-- disruption, removal or return debt. A support cannot carry any.
			claimed[id] = true
			count += 1
		end
		if count ~= #supports then return false end
	end
	return true
end

function Data.valid(data, ownerId, region, tuning, config)
	if type(data) ~= "table" or data.version ~= VERSION or data.ownerId ~= ownerId
		or not number(data.credits) or type(data.horse) ~= "boolean" or not validName(data.name) then return false end

	if data.journey ~= nil and not Journey.valid(data.journey,region) then return false end
	if data.mountainRelationship ~= nil and not Relations.valid(data.mountainRelationship) then return false end
	if data.gravel ~= nil and type(data.gravel) ~= "boolean" then return false end
	if data.caravanUnlocked ~= nil and type(data.caravanUnlocked) ~= "boolean" then return false end
	local freight = data.regionalFreight
	if freight ~= nil then
		if type(freight) ~= "table" then return false end
		for key, count in freight do
			if (key ~= "mountain" and key ~= "mountainGrain") or not integer(count) then return false end
		end
		if (freight.mountainGrain or 0) > (freight.mountain or 0) then return false end
	end
	local pet = data.companion
	if pet ~= nil and (type(pet) ~= "table" or pet.id ~= "dog_01" or pet.kind ~= "dog"
		or type(pet.adopted) ~= "boolean" or not table.find(region.adoptionTowns,pet.town)
		or not validName(pet.name) or (not pet.adopted and pet.name ~= nil)) then return false end
	local e = data.economy
	if type(e) ~= "table" or not number(e.revenue) or not number(e.bonuses) or not number(e.expenses)
		or not number(e.advance) or not integer(e.contractUnits) or type(e.contractComplete) ~= "boolean"
		or type(e.supply) ~= "table" or type(e.demand) ~= "table" then return false end
	if e.accounts ~= nil and not Accounts.valid(e.accounts) then return false end
	if e.contractComplete ~= (e.service ~= nil) then return false end
	if e.service ~= nil and (type(e.service) ~= "table" or not number(e.service.revenue) or not number(e.service.expenses)) then
		return false
	end
	for _, kind in {"supply", "demand"} do
		for id, commodities in e[kind] do
			local location = config[kind][id]
			if not location or type(commodities) ~= "table" then return false end
			for cargo, amount in commodities do
				if not location[cargo] or not number(amount) then return false end
			end
		end
	end

	if type(data.roads) ~= "table" or type(data.deliveredByTown) ~= "table" or type(data.grownTowns) ~= "table" then
		return false
	end
	for id, road in data.roads do
		if not validRoad(road, region.links[id], tuning, data.gravel) then return false end
	end
	local passReady = graded(data.roads.pass)
	local depot = data.regionalDepot
	if depot ~= nil and (type(depot) ~= "table" or not number(depot.remaining)
		or depot.remaining > tuning.regionalDepot.seconds or not passReady) then return false end
	local depotReady = depot and depot.remaining == 0
	for id, count in data.deliveredByTown do
		if not config.demand[id] or not integer(count) then return false end
	end
	for id, grown in data.grownTowns do
		if not config.demand[id] or grown ~= true then return false end
	end

	local routes = {}
	for _, route in region.freight do routes[route.id] = route end
	local function validRoute(id)
		if type(id) ~= "string" then return false end
		local route = routes[id]
		if not route then return false end
		if route.requiresGrowth and not data.grownTowns[route.requiresGrowth] then return false end
		if route.requiresQuality and not graded(data.roads[route.requiresQuality]) then return false end
		-- Even a local quarry run needs a reachable pickup from the original depot.
		if region.nodes[route.from].region == "mountain" and not passReady then return false end
		return true
	end

	local vehicles = data.vehicles
	if type(vehicles) ~= "table" or #vehicles == 0 or not vehicles[1] then return false end
	local reserved, count = 0, 0
	for index, cart in vehicles do
		if not integer(index) or index < 1 or index > #vehicles or type(cart) ~= "table" then return false end
		count += 1
		if not tuning.vehicles[cart.kind] or (cart.kind == "horse" and not data.horse)
			or not region.nodes[cart.node] or type(cart.paused) ~= "boolean" or not validName(cart.name) then return false end
		if cart.node == tuning.regionalDepot.id and not depotReady then return false end
		if region.nodes[cart.node].region == "mountain" and not passReady then return false end
		if cart.redeployTo ~= nil and (cart.redeployTo ~= tuning.regionalDepot.id or not depotReady
			or cart.node == cart.redeployTo or cart.route ~= nil or cart.paused) then return false end
		if (cart.route ~= nil and not validRoute(cart.route))
			or (cart.pending ~= nil and (not cart.route or not validRoute(cart.pending))) then
			return false
		end
		if cart.removing ~= nil and (cart.removing ~= true or cart.pending or not cart.route) then return false end
		if cart.returning ~= nil then
			local trip = cart.returning
			if type(trip) ~= "table" or not cart.route or not number(trip.cost) or type(trip.service) ~= "boolean"
				or (trip.service and not e.service) then return false end
			reserved += trip.cost
		end
		local disruption = cart.disruption
		if disruption ~= nil and (type(disruption) ~= "table" or not cart.route or cart.returning
			or (disruption.done ~= true and not number(disruption.delay) and not number(disruption.remaining))
			or (disruption.paid ~= nil and type(disruption.paid) ~= "boolean")) then return false end
	end
	return count == #vehicles and vehicles[1].kind == "ox" and data.credits >= reserved
		and validCaravans(data, routes, tuning)
end

function Data.capture(company, projects, world, region, now, fleet)
	local journey = company.journey and company.journey.record
	local discoveryCopy, stageCopy = {}, {}
	if journey then
		for id,value in journey.discoveries do discoveryCopy[id] = table.clone(value) end
		for id,value in journey.stages or {} do stageCopy[id] = table.clone(value) end
	end
	local depot = company.regionalDepot
	local data = {
		journey = journey and {discoveries=discoveryCopy, stages=stageCopy,
			milestones=table.clone(journey.milestones), legacyTravel=journey.legacyTravel},
		version = VERSION, ownerId = company.ownerId, credits = company.credits, horse = company.horse,
		caravanUnlocked = company.caravanUnlocked == true,
		mountainRelationship = company.mountainRelationship,
		gravel = company.gravel == true, regionalFreight = table.clone(company.regionalFreight or {}),
		regionalDepot = depot and {remaining = math.max(0, (depot.finish or now) - now)},
		name = company.savedName or company.name,
		companion = company.companion and table.clone(company.companion),
		vehicles = fleet:snapshot(company), roads = {}, economy = company.economy:snapshot(company.fleet),
		deliveredByTown = table.clone(company.deliveredByTown), grownTowns = table.clone(company.grownTowns),
	}
	for id in region.links do
		local road = world[id]
		local project = projects[id]
		if project then
			data.roads[id] = {remaining = math.max(0, project.finish - now), saved = project.saved,
				alignment = road:GetAttribute("Alignment"), target = project.target}
		elseif road:GetAttribute("State") == "Open" then
			data.roads[id] = {open = true, alignment = road:GetAttribute("Alignment"), quality = road:GetAttribute("Quality")}
		end
	end
	return data
end

return Data
