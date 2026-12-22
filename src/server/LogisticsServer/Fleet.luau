local Roads = require(game:GetService("ReplicatedStorage").LogisticsShared.RoadNetwork)
local Disruption = require(script.Parent.TripDisruption)
local Traffic = require(script.Parent.Traffic)
local Relations = require(script.Parent.RegionalRelations)
local Fleet = {}
Fleet.__index = Fleet

function Fleet.new(region, tuning, world, landscape)
	local container = Instance.new("Folder")
	container.Name = "Fleet"
	container.Parent = world

	local starter = world[region.start.depot].cart_01
	local template = starter:Clone()
	local routes = {}
	for _, route in region.freight do
		routes[route.id] = route
	end

	return setmetatable({
		region = region,
		traffic = Traffic.new(region, tuning),
		tuning = tuning,
		world = world,
		landscape = landscape,
		container = container,
		starter = starter,
		template = template,
		routes = routes,
		announced = {},
		random = Random.new(),
	}, Fleet)
end

function Fleet:initialize(company, player, vehicles)
	local folder = Instance.new("Folder")
	folder.Name = company.id
	folder.Parent = self.container
	company.cartModels = folder

	local display = Instance.new("Folder")
	display.Name = "Fleet"
	display.Parent = player
	company.cartDisplay = display
	for index, saved in vehicles do
		local cart = self:addCart(company, saved.kind, index == 1 and self.starter or nil)
		if saved.name then self:nameCart(cart, saved.name) end
		cart.savedName = saved.savedName
		cart.savedDisruption = saved.disruption
	end
	self.starter = nil
end

function Fleet:addCart(company, kind, existing)
	local index = #company.fleet + 1
	local id = string.format("cart_%02d", index)
	local parking = self.region.nodes[company.depot].pos
	local model = existing
	if not model then
		if kind == "caravan" then
			model = self.landscape.caravanLeader(company.cartModels, parking)
		elseif kind == "horse" then
			model = self.landscape.horseWagon(company.cartModels, parking)
		else
			model = self.template:Clone()
		end
		model:PivotTo(CFrame.new(parking))
		model.Parent = company.cartModels
	end
	model.Name = id
	model:SetAttribute("VehicleType", kind)
	model:SetAttribute("OwnerId", company.ownerId)

	local display = Instance.new("Folder")
	display.Name = id
	display:SetAttribute("Number", index)
	display:SetAttribute("VehicleType", kind)
	display:SetAttribute("Callsign", ("%s %03d"):format(self.tuning.vehicles[kind].name, index))
	display:SetAttribute("Status", "Idle")
	display:SetAttribute("Node", company.depot)
	display.Parent = company.cartDisplay

	local cart = {model = model, display = display, company = company, status = "Idle", node = company.depot, id = id,
		kind = kind, spec = self.tuning.vehicles[kind]}
	if kind == "caravan" then
		cart.supports = {}
		display:SetAttribute("CaravanId", "caravan_" .. id)
		self:updateFormation(cart)
	end
	self.traffic:park(cart, company.depot)
	cart.indicator = self.landscape.vehicleIndicator(model)
	self.landscape.updateVehicleIndicator(cart.indicator, "Idle", display:GetAttribute("Callsign"))
	table.insert(company.fleet, cart)
	company.cartsById[id] = cart
	return cart
end

function Fleet:nameCart(cart, name)
	cart.savedName = nil
	cart.name = name
	cart.display:SetAttribute("Callsign", name)
	self.landscape.updateVehicleIndicator(cart.indicator, cart.shown or cart.status, name)
end

local function makeMobile(cart)
	for _, part in cart.model:GetDescendants() do
		if part:IsA("BasePart") then part.CanCollide = false end
	end
end

local function mobileFormation(cart)
	makeMobile(cart)
	for _, support in cart.supports or {} do makeMobile(support) end
end

-- Position empty vehicles along the quickest valid roads.
function Fleet:connector(from, to)
	local distance, paths, visited = {[from] = 0}, {[from] = {}}, {}
	while true do
		local current, shortest
		for node, length in distance do
			if not visited[node] and (not shortest or length < shortest or (length == shortest and node < current)) then
				current, shortest = node, length
			end
		end
		if not current then return nil end
		if current == to then return paths[current] end
		visited[current] = true
		for id, link in self.region.links do
			local nextNode = if link.from == current then link.to elseif link.to == current then link.from else nil
			if nextNode and not visited[nextNode] and Roads.routeAccess(self.tuning,self.world,{requiresQuality=link.requiresGrade and id}) then
				local points, segments = self:path(current, {id})
				local candidate = shortest + Roads.seconds(self.tuning, 1, points, segments)
				if distance[nextNode] and candidate >= distance[nextNode] then continue end
				local links = table.clone(paths[current])
				table.insert(links, id)
				distance[nextNode], paths[nextNode] = candidate, links
			end
		end
	end
end

function Fleet:path(from, ids)
	return Roads.path(self.region, self.world, from, ids)
end

-- Keep the journey phase for repairs, redirects and settlement while reporting a queue.
local function setStatus(cart, phase, queued)
	cart.status = phase
	local status = queued and "Queued" or phase
	if cart.shown == status then return end
	cart.shown = status
	cart.display:SetAttribute("Status", status)
	cart.model:SetAttribute("Status", status)
	cart.company.landscape.updateVehicleIndicator(cart.indicator, status, cart.display:GetAttribute("Callsign"))
	if status == "Waiting for funds" then
		cart.company.notify("Waiting for operating funds", "funds", cart.id)
	end
end

function Fleet:updateFormation(leader)
	local spec = table.clone(self.tuning.vehicles.caravan)
	local previous, distance = leader, 0
	for _, support in leader.supports do
		spec.speed = math.min(spec.speed, support.spec.speed)
		spec.tripCost += support.spec.tripCost
		spec.capacity += support.spec.capacity
		distance += (previous.spec.length + support.spec.length) / 2 + self.tuning.caravanTechnology.spacing
		support.formationOffset = distance
		previous = support
	end
	leader.spec = spec
	leader.formationTail = if distance == 0 then 0 else distance + (previous.spec.length - spec.length) / 2
	leader.display:SetAttribute("CaravanSize", #leader.supports + 1)
	leader.display:SetAttribute("EffectiveSpeed", spec.speed)
	leader.display:SetAttribute("EffectiveCapacity", spec.capacity)
	leader.display:SetAttribute("EffectiveTripCost", spec.tripCost)
end

local function idle(cart)
	return cart.status == "Idle" and not cart.route and not cart.pending and not cart.trip and not cart.redeployTo
end

function Fleet:editFormation(company, leaderId, supportId, adding)
	local leader, support = company.cartsById[leaderId], company.cartsById[supportId]
	if not leader or not leader.supports then return "Choose an owned caravan leader." end
	if not support or support.supports then return "Choose an owned ox cart or horse wagon." end
	if not idle(leader) then return "Unassign the caravan and wait for its return before editing." end
	if adding then
		if support.caravanLeader then return "This vehicle already belongs to a caravan." end
		if not idle(support) or (company.rider and company.rider.cart == support) then
			return "Choose an idle, unassigned support vehicle."
		end
		if #leader.supports >= self.tuning.caravanTechnology.maxSupports then return "The caravan has reached its support limit." end
		if not self:connector(support.node, leader.node) then return "No usable road connects this vehicle to the assembly yard." end
		table.insert(leader.supports, support)
		support.caravanLeader = leader
		support.display:SetAttribute("CaravanLeaderId", leader.id)
		setStatus(support, "In caravan")
	else
		if support.caravanLeader ~= leader then return "This vehicle is not part of the caravan." end
		table.remove(leader.supports, table.find(leader.supports, support))
		support.caravanLeader, support.formationOffset = nil, nil
		support.display:SetAttribute("CaravanLeaderId", nil)
		setStatus(support, "Idle")
	end
	support.node = leader.node
	support.display:SetAttribute("Node", support.node)
	self.traffic:park(support, support.node)
	self:updateFormation(leader)
	return adding and "Support vehicle assembled at the caravan yard." or "Supporting vehicle released."
end

function Fleet:setJourney(cart, status, points, segments)
	local origin = status == "Returning" and cart.route.to or cart.node
	self.traffic:journey(cart, origin, points, segments)
	setStatus(cart, status)
end

local function reverseArray(points)
	local reverse = {}
	for i = #points, 1, -1 do table.insert(reverse, points[i]) end
	return reverse
end

local function placeCargo(cart, fraction)
	local side = (1 - fraction) * 5
	local lift = math.sin(fraction * math.pi) * 1.4 - (1 - fraction) * 1.5
	for vehicle, cargo in cart.cargo do
		cargo:PivotTo(vehicle.model:GetPivot() * CFrame.new(side, lift, 0))
	end
end

function Fleet:loadCargo(cart, trip)
	local function load(vehicle, quantity)
		cart.cargo[vehicle] = self.landscape.loadCargo(vehicle.model, cart.route.cargo, quantity, vehicle.kind)
	end
	cart.cargo = {}
	local leadUnits = math.min(trip.quantity, self.tuning.vehicles[cart.kind].capacity)
	load(cart, leadUnits)
	local remaining = trip.quantity - leadUnits
	for _, support in cart.supports or {} do
		if remaining <= 0 then break end
		local units = math.min(remaining, support.spec.capacity)
		load(support, units)
		remaining -= units
	end
end

function Fleet:beginLoading(cart, now)
	if cart.paused then
		self.traffic:park(cart, cart.node)
		cart.display:SetAttribute("NextDepartureAt", nil)
		setStatus(cart, "Paused")
		return
	end

	local quantity, status, nextAt = cart.company.economy:offer(cart.route, cart.spec, now)
	if not quantity then
		if not cart.parking then self.traffic:park(cart, cart.node) end
		cart.display:SetAttribute("NextDepartureAt", nextAt and math.ceil(nextAt))
		setStatus(cart, status)
		return
	end

	if cart.parking then
		local points, segments = self:path(cart.node, {})
		self:setJourney(cart, "Heading to pickup", points, segments)
		self:updateETA(cart, now)
		return
	end

	local trip = cart.company.economy:book(cart.route, cart.spec, now)
	cart.trip = trip
	cart.display:SetAttribute("Load", trip.quantity)
	trip.disruption = Disruption.start(self.tuning.disruption, self.random, cart.savedDisruption)
	cart.savedDisruption = nil
	cart.outbound, cart.outboundSegments = self:path(cart.route.from, cart.route.links)
	local duration = Roads.seconds(self.tuning, cart.spec.speed, cart.outbound, cart.outboundSegments) * 2
		+ self.tuning.loadingSeconds + self.tuning.unloadingSeconds
	cart.display:SetAttribute("NextDepartureAt", math.ceil(now + duration))
	self:loadCargo(cart, trip)
	placeCargo(cart, 0)
	cart.phaseEnd = now + self.tuning.loadingSeconds
	setStatus(cart, "Loading")
end

function Fleet:startRoute(cart, route, connector, now)
	cart.route = route
	cart.pending = nil
	cart.display:SetAttribute("PendingRouteId", nil)
	cart.display:SetAttribute("RouteId", route.id)
	if not self.announced[route.id] and not cart.company.economy.contract:matches(route) then
		self.announced[route.id] = true
		cart.company.notify(route.cargo .. " service started to " .. self.region.nodes[route.to].name, "service", route.id)
	end
	if cart.node == route.from then
		self:beginLoading(cart, now)
		return
	end

	local approach, segments = self:path(cart.node, connector)
	self:setJourney(cart, "Heading to pickup", approach, segments)
	self:updateETA(cart, now)
end

local function setPaused(cart, paused)
	cart.paused = paused
	cart.display:SetAttribute("PauseRequested", paused)
end

-- Reserve the union of current and queued links until the pickup yard.
-- Recompute on assignment changes only. No independent reservation state is saved.
local function uses(cart, id)
	return (cart.route and table.find(cart.route.links, id))
		or (cart.pending and table.find(cart.pending.route.links, id))
end

function Fleet:publishUsage(company)
	for id in self.region.links do
		local count = 0
		for _, cart in company.fleet do
			if uses(cart, id) then count += 1 + #(cart.supports or {}) end
		end
		self.world[id]:SetAttribute("Assigned", count)
	end
end

local function clearQueue(cart)
	cart.pending, cart.removing = nil, nil
	cart.display:SetAttribute("PendingRouteId", nil)
	cart.display:SetAttribute("Removing", nil)
end

function Fleet:release(cart)
	self.traffic:park(cart, cart.node)
	clearQueue(cart)
	setPaused(cart, false)
	cart.route, cart.savedDisruption = nil, nil
	cart.display:SetAttribute("RouteId", nil)
	cart.display:SetAttribute("NextDepartureAt", nil)
	setStatus(cart, "Idle")
	self:publishUsage(cart.company)
end

function Fleet:unassign(company, cartId)
	local cart = company.cartsById[cartId]
	if not cart or not cart.route then return "Select an assigned vehicle." end
	if cart.trip or cart.status == "Heading to pickup" then
		clearQueue(cart)
		cart.removing = true
		cart.display:SetAttribute("Removing", true)
		self:publishUsage(company)
		return "Vehicle will leave service at the next pickup yard."
	end
	self:release(cart)
	return "Vehicle unassigned."
end

function Fleet:restore(company, vehicles, now)
	for index, saved in vehicles do
		local leader = company.fleet[index]
		if saved.supports then
			for _, supportId in saved.supports do
				local support = company.cartsById[supportId]
				table.insert(leader.supports, support)
				support.caravanLeader = leader
				support.display:SetAttribute("CaravanLeaderId", leader.id)
				setStatus(support, "In caravan")
			end
			self:updateFormation(leader)
		end
	end
	for index, saved in vehicles do
		if saved.route then self.announced[saved.route] = true end
		if saved.pending then self.announced[saved.pending] = true end
		if saved.returning then
			company.fleet[index].trip = company.economy:restoreReturn(saved.returning, self.routes[saved.route])
		end
	end
	for index, saved in vehicles do
		local cart = company.fleet[index]
		cart.node = saved.node
		cart.display:SetAttribute("Node",cart.node)
		if cart.caravanLeader then continue end
		self.traffic:park(cart, saved.returning and self.routes[saved.route].to or cart.node)
		setPaused(cart, saved.paused)
		if saved.redeployTo then self:deploy(company,cart.id,saved.redeployTo,now) continue end
		if not saved.route or (saved.removing and not saved.returning) then
			cart.savedDisruption = nil
			setPaused(cart, false)
			continue
		end
		mobileFormation(cart)
		if saved.returning then
			local route = self.routes[saved.route]
			local outbound, links = self:path(route.from, route.links)
			local points, segments = reverseArray(outbound), reverseArray(links)
			cart.route = route
			cart.display:SetAttribute("RouteId", route.id)
			if saved.removing then
				cart.removing = true
				cart.display:SetAttribute("Removing", true)
			elseif saved.pending then
				local nextRoute = self.routes[saved.pending]
				cart.pending = {route = nextRoute, connector = self:connector(route.from, nextRoute.from)}
				cart.display:SetAttribute("PendingRouteId", nextRoute.id)
			end
			self:setJourney(cart, "Returning", points, segments)
			self:updateETA(cart, now)
		else
			local route = self.routes[saved.pending or saved.route]
			if saved.pending then cart.savedDisruption = nil end
			self:startRoute(cart, route, self:connector(cart.node, route.from), now)
		end
	end
	self:publishUsage(company)
	company.economy:publish()
end

function Fleet:snapshot(company)
	local vehicles = {}
	for index, cart in company.fleet do
		local returning
		if cart.trip and cart.trip.state == "Delivered" then
			returning = {cost = cart.trip.cost, service = cart.trip.service ~= nil}
		end
		local supports
		if cart.supports and #cart.supports > 0 then
			supports = {}
			for _, support in cart.supports do table.insert(supports, support.id) end
		end
		vehicles[index] = {
			kind = cart.kind, node = (cart.caravanLeader or cart).node, paused = cart.paused == true, returning = returning,
			supports = supports,
			redeployTo = cart.redeployTo,
			name = cart.savedName or cart.name, removing = cart.removing,
			disruption = cart.trip and cart.trip.state == "Booked" and table.clone(cart.trip.disruption)
				or (cart.savedDisruption and table.clone(cart.savedDisruption)),
			route = cart.route and cart.route.id, pending = cart.pending and cart.pending.route.id,
		}
	end
	return vehicles
end

function Fleet:pause(company, cartId, paused, now)
	local cart = company.cartsById[cartId]
	if not cart or not cart.route then return "Select an assigned vehicle." end
	if cart.paused == paused then return paused and "Pause already set." or "Cart is already running." end
	setPaused(cart, paused)
	if not paused then self:updateETA(cart,now) end
	if cart.trip or cart.status == "Heading to pickup" then
		return paused and "Cart will pause at the next pickup yard." or "Cart will keep running."
	end
	self:beginLoading(cart, now)
	return paused and "Cart paused." or "Cart resumed."
end

function Fleet:deploy(company, cartId, target, now)
	local cart = company.cartsById[cartId]
	if cart and (cart.supports or cart.caravanLeader) then return "Deploy a vehicle outside a caravan." end
	if target~="ridge_depot" or not company.regionalDepot or company.regionalDepot.finish then
		return "Establish the regional depot first."
	end
	if not cart or cart.route or cart.redeployTo or cart.status~="Idle" then return "Choose an idle, unassigned vehicle." end
	if cart.node==target then return "The vehicle is already at Ridge Depot." end
	local connector = self:connector(cart.node,target)
	if not connector then return "No usable road connects this vehicle to the depot." end
	makeMobile(cart)
	cart.redeployTo = target
	cart.display:SetAttribute("RedeployTo",target)
	local points,segments = self:path(cart.node,connector)
	self:setJourney(cart,"Deploying",points,segments)
	return "Vehicle dispatched to Ridge Depot."
end

function Fleet:assign(company, cartId, routeId, now)
	local cart, route = company.cartsById[cartId], self.routes[routeId]
	if not cart or not route then return "Select a valid cart and freight route." end
	if cart.caravanLeader then return "Remove this vehicle from its caravan before assigning it." end
	if cart.supports then
		if #cart.supports == 0 then return "Add a supporting vehicle before assigning the caravan." end
		if not route.interregional then return "Choose an interregional service for this caravan." end
	end
	if cart.redeployTo then return "Wait for this vehicle to reach Ridge Depot." end
	local accessible, reason = Roads.routeAccess(self.tuning,self.world,route)
	if not accessible then return reason end
	local supply, demand = company.economy:market(route)
	if not supply or not demand or demand.spec.payment <= 0 then return "This route has no freight market." end
	if cart.route == route then
		if cart.pending or cart.removing then
			clearQueue(cart)
			self:publishUsage(company)
			return "Reassignment canceled."
		end
		return "Cart is assigned to this route."
	end
	if cart.pending and cart.pending.route == route then return "Reassignment already queued." end
	local tradeRestriction = Relations.request(company, cart, route)
	if tradeRestriction then return tradeRestriction end
	if route.requiresGrowth and not company.grownTowns[route.requiresGrowth] then
		return "This market opens when the town grows."
	end
	-- This check and the reservation mutation below never yield.
	for _, id in route.links do
		local road = self.world[id]
		local limit = Roads.capacity(self.tuning, road)
		local used = road:GetAttribute("Assigned") or 0
		if not uses(cart, id) and used + 1 + #(cart.supports or {}) > limit then
			return ("%s full (%d/%d). Unassign a vehicle or improve this corridor."):format(
				self.region.links[id].name, used, limit)
		end
	end
	local from = if cart.route then cart.route.from else cart.node
	local connector = self:connector(from, route.from)
	if not connector then return "The cart cannot reach this route on open roads." end

	clearQueue(cart)
	setPaused(cart, false)
	if cart.trip or cart.status == "Heading to pickup" then
		cart.pending = {route = route, connector = connector}
		cart.display:SetAttribute("PendingRouteId", route.id)
		self:publishUsage(company)
		return "Reassignment queued for the next pickup yard."
	end
	mobileFormation(cart)
	cart.savedDisruption = nil
	self:startRoute(cart, route, connector, now)
	self:publishUsage(company)
	return "Cart assigned."
end

-- Recalculate at phase changes and when construction finishes, never every frame.
-- A booked outbound leg keeps its original alignment. The return follows the current one.
function Fleet:updateETA(cart, now)
	local status = cart.status
	if not cart.route or cart.paused or cart.shown == "Queued" then return end
	local seconds = 0
	if status == "Heading to pickup" or status == "Returning" then
		seconds = Roads.seconds(self.tuning,cart.spec.speed,cart.points,cart.segments,nil,cart.nextPoint,cart.travelPosition)
	elseif cart.trip and cart.trip.state == "Booked" then
		if status == "Loading" then
			seconds = math.max(0,cart.phaseEnd-now) + Roads.seconds(self.tuning,cart.spec.speed,cart.outbound,cart.outboundSegments)
		elseif status ~= "Unloading" then
			seconds = Roads.seconds(self.tuning,cart.spec.speed,cart.points,cart.segments,nil,cart.nextPoint,cart.travelPosition)
				+ (cart.trip.disruption.remaining or 0)
		end
		seconds += status == "Unloading" and math.max(0,cart.phaseEnd-now) or self.tuning.unloadingSeconds
		local points,segments = self:path(cart.route.from,cart.route.links)
		seconds += Roads.seconds(self.tuning,cart.spec.speed,points,segments)
	else
		return
	end
	cart.display:SetAttribute("NextDepartureAt",math.ceil(now+seconds))
end

function Fleet:step(cart, now, dt)
	if cart.caravanLeader then return end
	local status, route = cart.status, cart.route
	if status == "Outbound" or status == "Disrupted" or status == "Repairing" then
		local state = cart.trip.disruption
		if (status ~= "Outbound" or cart.shown ~= "Queued") and Disruption.advance(state, self.tuning.disruption, dt) then
			if status == "Outbound" then
				setStatus(cart, state.paid and "Repairing" or "Disrupted")
				self:updateETA(cart,now)
				cart.company.notify("Disrupted • inspect for repairs", "vehicle", cart.id)
			end
			cart.display:SetAttribute("RepairUntil", math.ceil(now + state.remaining))
			return
		elseif status ~= "Outbound" then
			cart.display:SetAttribute("RepairUntil", nil)
			setStatus(cart, "Outbound")
			status = "Outbound"
		end
	end
	if status == "Idle" or status == "Paused" then return end
	if status == "Waiting for supply" or status == "Waiting for demand" or status == "Waiting for funds"
		or status == "Unprofitable route" then
		self:beginLoading(cart, now)
		return
	end
	if status == "Loading" then
		local fraction = math.clamp(1 - (cart.phaseEnd - now) / self.tuning.loadingSeconds, 0, 1)
		placeCargo(cart, fraction)
		if fraction == 1 then
			self:setJourney(cart, "Outbound", cart.outbound, cart.outboundSegments)
		end
	elseif status == "Unloading" then
		local fraction = math.clamp((cart.phaseEnd - now) / self.tuning.unloadingSeconds, 0, 1)
		placeCargo(cart, fraction)
		if fraction == 0 then
			cart.company.economy:deliver(cart.trip)
			for _, cargo in cart.cargo do cargo:Destroy() end
			cart.cargo = nil
			cart.display:SetAttribute("Load", nil)
			local points, segments = self:path(route.from, route.links)
			self:setJourney(cart, "Returning", reverseArray(points), reverseArray(segments))
			self:updateETA(cart,now)
		end
		return
	else
		local arrived, queued, delay = self.traffic:advance(cart, dt, now)
		if delay then
			cart.waitSeconds = (cart.waitSeconds or 0) + delay
			if now >= (cart.nextEstimate or 0) then
				self:updateETA(cart, now)
				cart.nextEstimate = now + 1
			end
		end
		if queued then
			setStatus(cart, status, true)
			cart.display:SetAttribute("NextDepartureAt", nil)
			cart.waitSeconds = (cart.waitSeconds or 0) + dt
			return
		elseif cart.shown == "Queued" then
			setStatus(cart, status)
			self:updateETA(cart, now)
		end
		if not arrived then return end
		if status=="Deploying" then
			cart.node,cart.redeployTo = cart.redeployTo,nil
			cart.display:SetAttribute("Node",cart.node)
			cart.display:SetAttribute("RedeployTo",nil)
			self.traffic:park(cart,cart.node)
			setStatus(cart,"Idle")
			return
		end
		if status == "Outbound" then
			cart.phaseEnd = now + self.tuning.unloadingSeconds
			setStatus(cart, "Unloading")
		else
			cart.node = route.from
			cart.display:SetAttribute("Node",cart.node)
			if status == "Returning" then
				cart.company.economy:complete(cart.trip)
				cart.trip = nil
			end
			if cart.removing then
				self:release(cart)
			elseif cart.pending then
				local nextJob = cart.pending
				self:startRoute(cart, nextJob.route, nextJob.connector, now)
				self:publishUsage(cart.company)
			else
				self:beginLoading(cart, now)
			end
		end
	end
end

function Fleet:repair(cart, now)
	local spec = self.tuning.disruption
	if cart.status ~= "Disrupted" then return "No repair is available." end
	if not cart.company.economy:canInvest(spec.price) then return "Not enough credits for an accelerated repair." end
	if not Disruption.accelerate(cart.trip.disruption, spec) then return "The vehicle will resume shortly." end
	cart.company.economy:payRepair(spec.price, cart.trip.service, cart.route)
	setStatus(cart, "Repairing")
	self:updateETA(cart,now)
	cart.display:SetAttribute("RepairUntil", math.ceil(now + cart.trip.disruption.remaining))
	return "Accelerated repair started."
end

return Fleet
