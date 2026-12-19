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
		self:addCart(company, saved.kind, index == 1 and self.starter or nil)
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

	local display = Instance.new("Folder")
	display.Name = id
	display:SetAttribute("Number", index)
	display:SetAttribute("VehicleType", kind)
	display:SetAttribute("Status", "Idle")
	display.Parent = company.cartDisplay

	local cart = {model = model, display = display, company = company, status = "Idle", node = company.depot,
		kind = kind, spec = self.tuning.vehicles[kind]}
	table.insert(company.fleet, cart)
	company.cartsById[id] = cart
end

local function makeMobile(cart)
	for _, part in cart.model:GetDescendants() do
		if part:IsA("BasePart") then part.CanCollide = false end
	end
end

function Fleet:isOpen(linkId)
	return self.world[linkId]:GetAttribute("State") == "Open"
end

-- Find a road-only approach from the cart's current junction to the loading yard.
function Fleet:connector(from, to)
	local queue = {{node = from, links = {}}}
	local visited = {[from] = true}
	local ids = {}
	for id in self.region.links do
		table.insert(ids, id)
	end
	table.sort(ids)

	local head = 1
	while queue[head] do
		local current = queue[head]
		head += 1
		if current.node == to then return current.links end
		for _, id in ids do
			local link = self.region.links[id]
			local nextNode = if link.from == current.node then link.to
				elseif link.to == current.node then link.from else nil
			if nextNode and not visited[nextNode] and self:isOpen(id) then
				local links = table.clone(current.links)
				table.insert(links, id)
				visited[nextNode] = true
				table.insert(queue, {node = nextNode, links = links})
			end
		end
	end
	return nil
end

function Fleet:path(from, ids)
	local nodes = self.region.nodes
	local points = {nodes[from].pos}
	local node = from
	for _, id in ids do
		local link = self.region.links[id]
		local via = if self.world[id]:GetAttribute("Alignment") == "western" then link.alternate else link.via
		if link.from == node then
			for _, point in via do table.insert(points, point) end
			node = link.to
		else
			for i = #via, 1, -1 do table.insert(points, via[i]) end
			node = link.from
		end
		table.insert(points, nodes[node].pos)
	end
	for i, point in points do
		points[i] = point + Vector3.yAxis * 0.2
	end
	return points
end

local function setStatus(cart, status)
	if cart.status == status then return end
	cart.status = status
	cart.display:SetAttribute("Status", status)
end

local function travelDistance(points)
	local distance = 0
	for i = 2, #points do
		distance += (points[i] - points[i - 1]).Magnitude
	end
	return distance
end

local function setJourney(cart, status, points)
	cart.points = points
	cart.nextPoint = 2
	setStatus(cart, status)
end

local function returnPath(points)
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
	cart.outbound = self:path(cart.route.from, cart.route.links)
	local duration = travelDistance(cart.outbound) / cart.spec.speed * 2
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
	if cart.node == route.from then
		self:beginLoading(cart, now)
		return
	end

	local approach = self:path(cart.node, connector)
	if (cart.model:GetPivot().Position - approach[1]).Magnitude > 0.05 then
		table.insert(approach, 1, cart.model:GetPivot().Position)
	end
	cart.display:SetAttribute("NextDepartureAt", math.ceil(now + travelDistance(approach) / cart.spec.speed))
	setJourney(cart, "Heading to pickup", approach)
end

local function setPaused(cart, paused)
	cart.paused = paused
	cart.display:SetAttribute("PauseRequested", paused)
end

function Fleet:restore(company, vehicles, now)
	for index, saved in vehicles do
		if saved.returning then
			company.fleet[index].trip = company.economy:restoreReturn(saved.returning)
		end
	end
	for index, saved in vehicles do
		local cart = company.fleet[index]
		cart.node = saved.node
		setPaused(cart, saved.paused)
		if not saved.route then continue end
		makeMobile(cart)
		if saved.returning then
			local route = self.routes[saved.route]
			local points = returnPath(self:path(route.from, route.links))
			cart.route = route
			cart.model:PivotTo(CFrame.lookAt(points[1], points[2]))
			cart.display:SetAttribute("RouteId", route.id)
			cart.display:SetAttribute("NextDepartureAt", math.ceil(now + travelDistance(points) / cart.spec.speed))
			if saved.pending then
				local nextRoute = self.routes[saved.pending]
				cart.pending = {route = nextRoute, connector = self:connector(route.from, nextRoute.from)}
				cart.display:SetAttribute("PendingRouteId", nextRoute.id)
			end
			setJourney(cart, "Returning", points)
		else
			local route = self.routes[saved.pending or saved.route]
			if cart.node ~= company.depot then
				cart.model:PivotTo(CFrame.new(self.region.nodes[cart.node].pos + Vector3.yAxis * 0.2))
			end
			self:startRoute(cart, route, self:connector(cart.node, route.from), now)
		end
	end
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
		if cart.pending then
			cart.pending = nil
			cart.display:SetAttribute("PendingRouteId", nil)
			return "Reassignment canceled."
		end
		return "Cart is assigned to this route."
	end
	if cart.pending and cart.pending.route == route then return "Reassignment already queued." end
	for _, id in route.links do
		if not self:isOpen(id) then return "This route needs a completed road." end
	end
	local from = if cart.route then cart.route.from else cart.node
	local connector = self:connector(from, route.from)
	if not connector then return "The cart cannot reach this route on open roads." end

	setPaused(cart, false)
	if cart.trip or cart.status == "Heading to pickup" then
		cart.pending = {route = route, connector = connector}
		cart.display:SetAttribute("PendingRouteId", route.id)
		return "Reassignment queued for the next pickup yard."
	end
	makeMobile(cart)
	self:startRoute(cart, route, connector, now)
	return "Cart assigned."
end

local function move(cart, distance)
	local position = cart.model:GetPivot().Position
	while cart.nextPoint <= #cart.points and distance > 0 do
		local target = cart.points[cart.nextPoint]
		local delta = target - position
		local length = delta.Magnitude
		if length > 0.001 then
			local direction = delta.Unit
			local step = math.min(length, distance)
			position += direction * step
			cart.model:PivotTo(CFrame.lookAt(position, position + direction))
			distance -= step
		end
		if length > 0.001 and (target - position).Magnitude > 0.001 then
			break
		end
		cart.nextPoint += 1
	end
	return cart.nextPoint > #cart.points
end

function Fleet:step(cart, now, dt)
	local status, route = cart.status, cart.route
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
			setJourney(cart, "Outbound", cart.outbound)
		end
	elseif status == "Unloading" then
		local fraction = math.clamp((cart.phaseEnd - now) / self.tuning.unloadingSeconds, 0, 1)
		placeCargo(cart, fraction)
		if fraction == 0 then
			cart.company.economy:deliver(cart.trip)
			cart.cargo:Destroy()
			cart.cargo = nil
			setJourney(cart, "Returning", returnPath(cart.outbound))
		end
	elseif move(cart, cart.spec.speed * dt) then
		if status == "Outbound" then
			cart.phaseEnd = now + self.tuning.unloadingSeconds
			setStatus(cart, "Unloading")
		else
			cart.node = route.from
			if status == "Returning" then
				cart.company.economy:complete(cart.trip)
				cart.trip = nil
			end
			if cart.pending then
				local nextJob = cart.pending
				self:startRoute(cart, nextJob.route, nextJob.connector, now)
			else
				self:beginLoading(cart, now)
			end
		end
	end
end

return Fleet
