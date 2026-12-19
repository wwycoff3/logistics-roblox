local Roads = require(game:GetService("ReplicatedStorage").LogisticsShared.RoadNetwork)
local Disruption = require(script.Parent.TripDisruption)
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
		cart.savedDisruption = saved.disruption
	end
	self.starter = nil
end

function Fleet:addCart(company, kind, existing)
	local index = #company.fleet + 1
	local id = string.format("cart_%02d", index)
	local depot = self.region.nodes[company.depot].pos
	local parking = depot + Vector3.new(6 - (index - 1) * 11, 0, 5)
	local model = existing
	if not model then
		model = kind == "horse" and self.landscape.horseWagon(company.cartModels, parking) or self.template:Clone()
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
	display.Parent = company.cartDisplay

	local cart = {model = model, display = display, company = company, status = "Idle", node = company.depot, id = id,
		kind = kind, spec = self.tuning.vehicles[kind]}
	cart.indicator = self.landscape.vehicleIndicator(model)
	self.landscape.updateVehicleIndicator(cart.indicator, "Idle", display:GetAttribute("Callsign"))
	table.insert(company.fleet, cart)
	company.cartsById[id] = cart
	return cart
end

function Fleet:nameCart(cart, name)
	cart.name = name
	cart.display:SetAttribute("Callsign", name)
	self.landscape.updateVehicleIndicator(cart.indicator, cart.status, name)
end

local function makeMobile(cart)
	for _, part in cart.model:GetDescendants() do
		if part:IsA("BasePart") then part.CanCollide = false end
	end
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
			if nextNode and not visited[nextNode] then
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

local function setStatus(cart, status)
	if cart.status == status then return end
	cart.status = status
	cart.display:SetAttribute("Status", status)
	cart.model:SetAttribute("Status", status)
	cart.company.landscape.updateVehicleIndicator(cart.indicator, status, cart.display:GetAttribute("Callsign"))
	if status == "Waiting for funds" then
		cart.company.notify("Waiting for operating funds", "funds", cart.id)
	end
end

local function setJourney(cart, status, points, segments)
	cart.points = points
	cart.segments = segments
	cart.travelPosition = points[1]
	cart.nextPoint = 2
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
	cart.cargo:PivotTo(cart.model:GetPivot() * CFrame.new(side, lift, 0))
end

function Fleet:beginLoading(cart, now)
	if cart.paused then
		cart.display:SetAttribute("NextDepartureAt", nil)
		setStatus(cart, "Paused")
		return
	end

	local trip, status, nextAt = cart.company.economy:book(cart.route, cart.spec, now)
	if not trip then
		cart.display:SetAttribute("NextDepartureAt", nextAt and math.ceil(nextAt))
		setStatus(cart, status)
		return
	end

	cart.trip = trip
	cart.display:SetAttribute("Load", trip.quantity)
	trip.disruption = Disruption.start(self.tuning.disruption, self.random, cart.savedDisruption)
	cart.savedDisruption = nil
	cart.outbound, cart.outboundSegments = self:path(cart.route.from, cart.route.links)
	local duration = Roads.seconds(self.tuning, cart.spec.speed, cart.outbound, cart.outboundSegments) * 2
		+ self.tuning.loadingSeconds + self.tuning.unloadingSeconds
	cart.display:SetAttribute("NextDepartureAt", math.ceil(now + duration))
	cart.cargo = self.landscape.loadCargo(cart.model, cart.route.cargo, trip.quantity, cart.kind)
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
	if (cart.model:GetPivot().Position - approach[1]).Magnitude > 0.05 then
		table.insert(approach, 1, cart.model:GetPivot().Position)
		table.insert(segments, 1, false)
	end
	cart.display:SetAttribute("NextDepartureAt", math.ceil(now + Roads.seconds(self.tuning, cart.spec.speed, approach, segments)))
	setJourney(cart, "Heading to pickup", approach, segments)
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
			if uses(cart, id) then count += 1 end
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
		if saved.route then self.announced[saved.route] = true end
		if saved.pending then self.announced[saved.pending] = true end
		if saved.returning then
			company.fleet[index].trip = company.economy:restoreReturn(saved.returning)
		end
	end
	for index, saved in vehicles do
		local cart = company.fleet[index]
		cart.node = saved.node
		setPaused(cart, saved.paused)
		if not saved.route or (saved.removing and not saved.returning) then
			if cart.node ~= company.depot then
				makeMobile(cart)
				cart.model:PivotTo(CFrame.new(self.region.nodes[cart.node].pos + Vector3.yAxis * 0.2))
			end
			cart.savedDisruption = nil
			setPaused(cart, false)
			continue
		end
		makeMobile(cart)
		if saved.returning then
			local route = self.routes[saved.route]
			local outbound, links = self:path(route.from, route.links)
			local points, segments = reverseArray(outbound), reverseArray(links)
			cart.route = route
			cart.model:PivotTo(CFrame.lookAt(points[1], points[2]))
			cart.display:SetAttribute("RouteId", route.id)
			cart.display:SetAttribute("NextDepartureAt", math.ceil(now + Roads.seconds(self.tuning, cart.spec.speed, points, segments)))
			if saved.removing then
				cart.removing = true
				cart.display:SetAttribute("Removing", true)
			elseif saved.pending then
				local nextRoute = self.routes[saved.pending]
				cart.pending = {route = nextRoute, connector = self:connector(route.from, nextRoute.from)}
				cart.display:SetAttribute("PendingRouteId", nextRoute.id)
			end
			setJourney(cart, "Returning", points, segments)
		else
			local route = self.routes[saved.pending or saved.route]
			if saved.pending then cart.savedDisruption = nil end
			if cart.node ~= company.depot then
				cart.model:PivotTo(CFrame.new(self.region.nodes[cart.node].pos + Vector3.yAxis * 0.2))
			end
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
		vehicles[index] = {
			kind = cart.kind, node = cart.node, paused = cart.paused == true, returning = returning,
			name = cart.name, removing = cart.removing,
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

function Fleet:assign(company, cartId, routeId, now)
	local cart, route = company.cartsById[cartId], self.routes[routeId]
	if not cart or not route then return "Select a valid cart and freight route." end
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
	if route.requiresGrowth and not company.grownTowns[route.requiresGrowth] then
		return "This market opens when the town grows."
	end
	-- This check and the reservation mutation below never yield.
	for _, id in route.links do
		local road = self.world[id]
		local limit = Roads.capacity(self.tuning, road)
		local used = road:GetAttribute("Assigned") or 0
		if not uses(cart, id) and used >= limit then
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
	makeMobile(cart)
	cart.savedDisruption = nil
	self:startRoute(cart, route, connector, now)
	self:publishUsage(company)
	return "Cart assigned."
end

function Fleet:move(cart, dt)
	local position = cart.travelPosition
	while cart.nextPoint <= #cart.points and dt > 0 do
		local target = cart.points[cart.nextPoint]
		local delta = target - position
		local length = delta.Magnitude
		if length > 0.001 then
			local direction = delta.Unit
			local speed = cart.spec.speed * Roads.multiplier(self.tuning, cart.segments[cart.nextPoint - 1])
			local step = math.min(length, speed * dt)
			position += direction * step
			local lateral = self.tuning.laneOffset + ((cart.display:GetAttribute("Number") - 1) % 3) * 1.3
			local segmentLength = (target - cart.points[cart.nextPoint - 1]).Magnitude
			local progress = segmentLength - (target - position).Magnitude
			local stagger = ((cart.display:GetAttribute("Number") - 1) % 4) * self.tuning.laneStagger
			stagger = math.min(stagger, progress, (target - position).Magnitude)
			local displayPosition = position + direction:Cross(Vector3.yAxis) * lateral - direction * stagger
			cart.model:PivotTo(CFrame.lookAt(displayPosition, displayPosition + direction))
			dt -= step / speed
		end
		if length > 0.001 and (target - position).Magnitude > 0.001 then break end
		cart.nextPoint += 1
	end
	cart.travelPosition = position
	return cart.nextPoint > #cart.points
end

-- Recalculate at phase changes and when construction finishes, never every frame.
-- A booked outbound leg keeps its original alignment. The return follows the current one.
function Fleet:updateETA(cart, now)
	local status = cart.status
	if not cart.route or cart.paused then return end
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
	local status, route = cart.status, cart.route
	if status == "Outbound" or status == "Disrupted" or status == "Repairing" then
		local state = cart.trip.disruption
		if Disruption.advance(state, self.tuning.disruption, dt) then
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
			setJourney(cart, "Outbound", cart.outbound, cart.outboundSegments)
		end
	elseif status == "Unloading" then
		local fraction = math.clamp((cart.phaseEnd - now) / self.tuning.unloadingSeconds, 0, 1)
		placeCargo(cart, fraction)
		if fraction == 0 then
			cart.company.economy:deliver(cart.trip)
			cart.cargo:Destroy()
			cart.cargo = nil
			cart.display:SetAttribute("Load", nil)
			local points, segments = self:path(route.from, route.links)
			setJourney(cart, "Returning", reverseArray(points), reverseArray(segments))
			self:updateETA(cart,now)
		end
	elseif self:move(cart, dt) then
		if status == "Outbound" then
			cart.phaseEnd = now + self.tuning.unloadingSeconds
			setStatus(cart, "Unloading")
		else
			cart.node = route.from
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
	cart.company.economy:payRepair(spec.price, cart.trip.service)
	setStatus(cart, "Repairing")
	self:updateETA(cart,now)
	cart.display:SetAttribute("RepairUntil", math.ceil(now + cart.trip.disruption.remaining))
	return "Accelerated repair started."
end

return Fleet
