local Accounts = require(script.Parent.Accounts)
local Journey = require(script.Parent.Journey)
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
	if data.companion then return end
	local towns = region.adoptionTowns
	data.companion = {id = "dog_01", kind = "dog", adopted = false,
		town = towns[Random.new():NextInteger(1, #towns)]}
end

function Data.new(ownerId, region)
	local data = {
		version = VERSION, ownerId = ownerId, credits = region.start.credits, horse = false,
		vehicles = {{kind = "ox", node = region.start.depot, paused = false}}, roads = {},
		deliveredByTown = {}, grownTowns = {}, journey = Journey.initial(region,false),
		economy = {accounts = Accounts.empty(), revenue = 0, bonuses = 0, expenses = 0, advance = 0, contractUnits = 0, contractComplete = false,
			supply = {}, demand = {}},
	}
	Data.migrate(data,region)
	return data
end

function Data.valid(data, ownerId, region, tuning, config)
	if type(data) ~= "table" or data.version ~= VERSION or data.ownerId ~= ownerId
		or not number(data.credits) or type(data.horse) ~= "boolean" or not validName(data.name) then return false end

	if data.journey ~= nil and not Journey.valid(data.journey,region) then return false end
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
		if not region.links[id] then return false end
		if road == true then continue end
		if type(road) ~= "table" then return false end
		local alignment = road.alignment or "direct"
		if not tuning.roadAlignments[alignment] or (alignment == "western" and not region.links[id].alternate) then return false end
		if road.open ~= true and (road.open ~= nil or not number(road.remaining) or not number(road.saved)) then return false end
	end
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
end

function Data.capture(company, projects, world, region, now, fleet)
	local journey = company.journey and company.journey.record
	local discoveryCopy = {}
	if journey then
		for id,value in journey.discoveries do discoveryCopy[id] = table.clone(value) end
	end
	local data = {
		journey = journey and {discoveries=discoveryCopy,milestones=table.clone(journey.milestones),legacyTravel=journey.legacyTravel},
		version = VERSION, ownerId = company.ownerId, credits = company.credits, horse = company.horse,
		name = company.savedName or company.name,
		companion = company.companion and table.clone(company.companion),
		vehicles = fleet:snapshot(company), roads = {}, economy = company.economy:snapshot(company.fleet),
		deliveredByTown = table.clone(company.deliveredByTown), grownTowns = table.clone(company.grownTowns),
	}
	for id, link in region.links do
		if world[id]:GetAttribute("State") == "Open" then
			data.roads[id] = {open = true, alignment = world[id]:GetAttribute("Alignment")}
		end
	end
	for id, project in projects do
		data.roads[id] = {remaining = math.max(0, project.finish - now), saved = project.saved,
			alignment = project.road:GetAttribute("Alignment")}
	end
	return data
end

return Data
