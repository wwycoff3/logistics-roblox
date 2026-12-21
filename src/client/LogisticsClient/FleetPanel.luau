local Roads = require(game:GetService("ReplicatedStorage").LogisticsShared.RoadNetwork)
local Panels = {}
local vehicleTypes = {
	{id = "ox", purchase = "BuyCart"},
	{id = "horse", purchase = "BuyWagon", unlock = "HorseUnlocked", technology = "Horse Wagon"},
	{id = "caravan", purchase = "BuyCaravan", unlock = "CaravanUnlocked", technology = "Caravan Transportation"},
}

local function vehicleSpec(ctx, cart)
	local base = ctx.tuning.vehicles[cart:GetAttribute("VehicleType")]
	if cart:GetAttribute("VehicleType") ~= "caravan" then return base end
	local spec = table.clone(base)
	spec.speed = cart:GetAttribute("EffectiveSpeed") or base.speed
	spec.capacity = cart:GetAttribute("EffectiveCapacity") or base.capacity
	spec.tripCost = cart:GetAttribute("EffectiveTripCost") or base.tripCost
	return spec
end

local function estimateKey(cart, route)
	local kind = cart:GetAttribute("VehicleType")
	return route.id .. "/" .. (kind == "caravan" and cart.Name or kind)
end

local function title(ctx, route)
	if not route then return "Unassigned" end
	if ctx.discovery(route.id) == 0 then return "Assigned" end
	local nodes = ctx.region.nodes
	return route.cargo .. " • " .. nodes[route.from].name .. " → " .. nodes[route.to].name
		.. (route.viaDepot and " via depot" or "")
end

local function estimate(ctx, route, spec)
	local points, segments = Roads.path(ctx.region,ctx.world,route.from,route.links)
	local seconds = Roads.seconds(ctx.tuning,spec.speed,points,segments)
	local supply, demand = ctx.freight[route.from][route.cargo],ctx.freight[route.to][route.cargo]
	return Roads.estimate(ctx.tuning,spec,seconds,supply,demand)
end

-- Split replenishment proportionally across vehicles competing for the same stocks.
function Panels.project(ctx)
	local trips, rates, byRoute = {},{},{}
	for _,cart in ctx.fleet:GetChildren() do
		local route = ctx.routes[cart:GetAttribute("PendingRouteId") or cart:GetAttribute("RouteId")]
		if not route or cart:GetAttribute("PauseRequested") or cart:GetAttribute("Removing")
			or cart:GetAttribute("Status") == "Waiting for funds" then continue end
		local spec = vehicleSpec(ctx, cart)
		local key = estimateKey(cart, route)
		local trip = trips[key]
		if not trip then
			local _, seconds = estimate(ctx,route,spec)
			trip = {supply = ctx.freight[route.from][route.cargo], demand = ctx.freight[route.to][route.cargo],
				rate = spec.capacity * 60 / seconds, spec = spec, count = 0, id = route.id}
			trips[key] = trip
		end
		trip.count += 1
		for _,stock in {trip.supply,trip.demand} do rates[stock] = (rates[stock] or 0) + trip.rate end
	end
	local total = 0
	for _,trip in trips do
		local fraction = math.min(1, trip.supply:GetAttribute("UnitsPerMinute") / rates[trip.supply],
			trip.demand:GetAttribute("UnitsPerMinute") / rates[trip.demand])
		local load = math.max(1,trip.spec.capacity*fraction)
		local profit = trip.rate*fraction*trip.count*(trip.demand:GetAttribute("Payment")-trip.spec.tripCost/load)
		byRoute[trip.id] = (byRoute[trip.id] or 0) + profit
		total += profit
	end
	return total,byRoute
end

local function description(ctx, cart)
	local a = cart:GetAttributes()
	local spec = vehicleSpec(ctx, cart)
	local status = a.Status == "Outbound" and "Transporting" or a.Status
	if a.CaravanLeaderId then
		local leader = ctx.fleet:FindFirstChild(a.CaravanLeaderId)
		return ("%s   •   %s\nSupporting %s"):format(a.Callsign,spec.name,leader and leader:GetAttribute("Callsign") or "caravan")
	end
	local text = ("%s   •   %s\n%s   •   %d/%d loaded\n%s"):format(a.Callsign,status,spec.name,a.Load or 0,spec.capacity,
		title(ctx,ctx.routes[a.RouteId]))
	if a.VehicleType == "caravan" then
		text ..= ("\n%d vehicles • %g studs/s • %d cr per round trip"):format(a.CaravanSize or 1,spec.speed,spec.tripCost)
	end
	if a.Removing then text ..= "\nLeaving at pickup"
	elseif a.PendingRouteId then text ..= "\nNext • " .. title(ctx,ctx.routes[a.PendingRouteId])
	elseif a.PauseRequested and status ~= "Paused" then text ..= "\nPausing at pickup" end
	if a.RedeployTo and ctx.discovery(a.RedeployTo) > 0 then
		text ..= "\nDeploying to " .. ctx.region.nodes[a.RedeployTo].name
	elseif (status == "Idle" or status == "Paused") and a.Node and ctx.discovery(a.Node) > 0 then
		text ..= "\nAt " .. ctx.region.nodes[a.Node].name
	end
	local nextAt = a.RepairUntil or (not a.PauseRequested and a.NextDepartureAt)
	if nextAt then
		local left = math.ceil(nextAt-workspace:GetServerTimeNow())
		if left > 0 then text ..= ("\n%s ~%ds"):format(a.RepairUntil and "Repair" or "Next load",left) end
	end
	return text
end

local function formation(menu, ctx, leader)
	local size = leader:GetAttribute("CaravanSize") or 1
	local supports = size - 1
	local limit = ctx.tuning.caravanTechnology.maxSupports
	local editable = leader:GetAttribute("Status") == "Idle" and not leader:GetAttribute("RouteId")
		and not leader:GetAttribute("PendingRouteId") and not leader:GetAttribute("RedeployTo")
	menu:heading("Formation", ("FORMATION   •   %d/%d support vehicles"):format(supports, limit))
	if not editable then
		menu:row("FormationLocked", "Finish the current trip and unassign the caravan to change its formation.")
	elseif supports == 0 then
		menu:row("FormationRequired", "Add a support vehicle before assigning interregional freight.")
	end
	for _, cart in ctx.carts() do
		if cart:GetAttribute("VehicleType") == "caravan" then continue end
		local callsign = cart:GetAttribute("Callsign")
		local membership = cart:GetAttribute("CaravanLeaderId")
		local member = membership == leader.Name
		local reason
		if member then
			if not editable then reason = "In formation" end
		elseif editable and membership then
			local other = ctx.fleet:FindFirstChild(membership)
			reason = other and ("Supporting " .. other:GetAttribute("Callsign")) or "In another caravan"
		elseif editable and (cart:GetAttribute("Status") ~= "Idle" or cart:GetAttribute("RouteId")
			or cart:GetAttribute("PendingRouteId") or cart:GetAttribute("RedeployTo")) then
			reason = "Requires an idle, unassigned vehicle"
		elseif editable and supports >= limit then
			reason = "Formation is full"
		elseif not editable then
			continue
		end
		local rowId = "Formation_" .. cart.Name
		if reason then
			menu:row(rowId, callsign .. " • " .. reason)
		else
			menu:row(rowId, (member and "Remove " or "Add ") .. callsign, function()
				ctx.send(member and "RemoveSupport" or "AddSupport", leader.Name, cart.Name)
			end)
		end
	end
end

local function preview(item,model)
	if item:FindFirstChild("Preview") or not model then return end
	local view = Instance.new("ViewportFrame")
	view.Name = "Preview"
	view.Size, view.Position = UDim2.fromOffset(82,60), UDim2.new(0,-86,0.5,-30)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(215,215,215)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 34
	camera.CFrame = CFrame.lookAt(Vector3.new(25,13,-19),Vector3.new(0,3,-4))
	camera.Parent, view.CurrentCamera = view,camera
	local copy = model:Clone()
	copy:PivotTo(CFrame.identity)
	copy.Parent = view
	item.UIPadding.PaddingLeft = UDim.new(0,92)
	view.Parent = item
end

function Panels.Vehicles(menu,ctx)
	local selected = menu.inspect and ctx.fleet:FindFirstChild(menu.inspect)
	local function inspect(id) ctx.open("Vehicles",id) end
	if selected then
		local id, status = selected.Name,selected:GetAttribute("Status")
		local leader = selected:GetAttribute("VehicleType") == "caravan"
		local membership = selected:GetAttribute("CaravanLeaderId")
		menu:row("Inspection",description(ctx,selected))
		if membership then
			menu:row("FormationLink","Manage caravan formation",function() inspect(membership) end)
		else
			menu:row("RouteLink","Manage assignment in Routes",function() ctx.open("Routes",id) end)
		end
		if not leader and not membership and status == "Idle" and selected:GetAttribute("Node") and selected:GetAttribute("Node") ~= "ridge_depot"
			and ctx.player:GetAttribute("RegionalDepotReady") then
			menu:row("Deploy","Deploy to Ridge Depot",function() ctx.send("Deploy",id,"ridge_depot") end)
		end
		if status == "Disrupted" then
			menu:row("RepairVehicle","Accelerate repair nearby • " .. ctx.tuning.disruption.price .. " cr",function() ctx.send("Repair",id) end)
		end
		if not leader and selected:GetAttribute("RouteId") and status ~= "Idle" and status ~= "Paused" then
			menu:row("VisitVehicle","Travel and ride from HQ",function() ctx.open("Travel",id) end)
		end
		menu:row("Locate","Observe on Map",function() ctx.open("Map",id) end)
		menu:row("RenameVehicle",leader and "Rename caravan" or "Rename vehicle",function() ctx.open("Rename",id) end)
		if leader then formation(menu,ctx,selected) end
	end
	menu:heading("Owned","OWNED VEHICLES   •   Select to inspect")
	for _,cart in ctx.carts() do
		menu:row("Owned_" .. cart.Name,description(ctx,cart),function() inspect(cart.Name) end,cart == selected and "selected" or nil)
	end
	menu:heading("Available","AVAILABLE VEHICLES")
	for _,vehicle in vehicleTypes do
		local kind = vehicle.id
		local spec = ctx.tuning.vehicles[kind]
		local locked = vehicle.unlock and not ctx.player:GetAttribute(vehicle.unlock)
		local item = menu:row("Spec_" .. kind,("%s   •   %d credits\n%d units  /  %d studs/s\n%d cr per round trip"):format(
			spec.name,spec.price,spec.capacity,spec.speed,spec.tripCost))
		preview(item,ctx.catalog:FindFirstChild(kind))
		menu:row("Buy_" .. kind,locked and ("Requires " .. vehicle.technology .. " • Technology") or ("Buy " .. spec.name .. " • " .. spec.price .. " cr"),function()
			if locked then ctx.open("Technology") else ctx.send(vehicle.purchase) end
		end)
	end
end

local function corridors(ctx,route)
	local lines = {}
	for _,id in route.links do
		if ctx.discovery(id) == 0 then
			table.insert(lines, "Undiscovered road")
			continue
		end
		local road = ctx.world[id]
		local count,limit = road:GetAttribute("Assigned") or 0,Roads.capacity(ctx.tuning,road)
		local link = ctx.region.links[id]
		local quality = road:GetAttribute("Quality") or "unimproved"
		if road:GetAttribute("State") == "Building" then
			quality ..= " → " .. (road:GetAttribute("TargetQuality") or "graded")
		end
		local terrain = link.terrain and (" • %s (%g×)"):format(link.terrain,ctx.tuning.terrain[link.terrain]) or ""
		table.insert(lines,("%s • %s%s • %d/%d%s"):format(link.name,quality,terrain,count,limit,
			count > limit and " OVER LIMIT" or (" • %d free"):format(limit-count)))
	end
	return table.concat(lines,"\n")
end

local function routeLock(ctx, route)
	local access, reason = Roads.routeAccess(ctx.tuning,ctx.world,route)
	if not access then return reason end
	if route.requiresGrowth and not ctx.world[route.requiresGrowth]:GetAttribute("Expanded") then
		return "Grow " .. ctx.region.nodes[route.requiresGrowth].name .. " to open this market"
	end
end

local function assignmentLock(ctx, route, cart)
	if cart:GetAttribute("VehicleType") ~= "caravan" then return nil end
	if not route.interregional then return "Caravans carry interregional freight. Select a route between regions." end
	local slots = cart:GetAttribute("CaravanSize") or 1
	if slots < 2 then return "Add a support vehicle in Vehicles before dispatching this caravan." end
	local current = ctx.routes[cart:GetAttribute("RouteId")]
	local pending = ctx.routes[cart:GetAttribute("PendingRouteId")]
	for _, id in route.links do
		if (current and table.find(current.links, id)) or (pending and table.find(pending.links, id)) then continue end
		local road = ctx.world[id]
		local free = Roads.capacity(ctx.tuning, road) - (road:GetAttribute("Assigned") or 0)
		if free < slots then
			return ("%s has %d free slots. This formation needs %d."):format(ctx.region.links[id].name, math.max(free, 0), slots)
		end
	end
end

local function routeDetail(menu,ctx,route,cart)
	local spec = vehicleSpec(ctx, cart)
	local load, duration, revenue, net = estimate(ctx,route,spec)
	local locked = routeLock(ctx,route) or assignmentLock(ctx,route,cart)
	menu:row("Estimate",title(ctx,route) .. "\n" .. corridors(ctx,route) .. (not locked and
		("\n%s • ~%ds round trip • load %d/%d now\n%d revenue / %d cost • ~%.1f profit/min alone"):format(
			spec.name,math.round(duration),load,spec.capacity,revenue,spec.tripCost,net) or "\n" .. locked))
	if not locked and not cart:GetAttribute("RedeployTo") then
		local same = cart:GetAttribute("RouteId") == route.id
		if not same or cart:GetAttribute("Removing") or cart:GetAttribute("PendingRouteId") then
			menu:row("Assign",same and "Cancel pending change" or "Assign " .. cart:GetAttribute("Callsign"),function()
				ctx.send("Assign",cart.Name,route.id)
			end)
		end
	end
	for _,id in route.links do
		if ctx.discovery(id) > 0 then
			menu:row("Road_"..id,"Map   →   " .. ctx.region.links[id].name,function() ctx.open("Map",id) end)
		end
	end
	if ctx.discovery(route.to) > 0 then
		menu:row("Destination","Map   →   " .. ctx.region.nodes[route.to].name,function() ctx.open("Map",route.to) end)
	end
end

function Panels.Routes(menu,ctx)
	local contract = ctx.freight.Contract:GetAttributes()
	local service = ctx.freight:FindFirstChild("StarterService")
	local carts = {}
	for _, cart in ctx.carts() do
		if not cart:GetAttribute("CaravanLeaderId") then table.insert(carts, cart) end
	end
	local selected = menu.selected
	local membership = selected and selected:GetAttribute("CaravanLeaderId")
	if membership then selected = ctx.fleet:FindFirstChild(membership) end
	if not table.find(carts, selected) then selected = carts[1] end
	local function choose(id)
		menu.route = id
		menu:top()
	end
	menu:heading("Contracts","CONTRACTS")
	menu:row("GrainContract",("%s   •   %d/%d %s   •   +%d cr\n%s → %s"):format(contract.Complete and "Complete" or "In progress",
		contract.Delivered,contract.Required,contract.Commodity,contract.Reward,ctx.region.nodes[contract.Origin].name,
		ctx.region.nodes[contract.Destination].name),function() choose("grain_shortcut") end)
	if not selected then return end
	menu:heading("Dispatching","ASSIGNMENT   •   Tap vehicle to switch")
	menu:row("Selected",description(ctx,selected),function()
		menu.selected = carts[table.find(carts,selected) % #carts + 1]
		menu:refresh()
	end,"selected")
	local route = ctx.routes[menu.route]
	if route and ctx.discovery(route.id) > 0 then routeDetail(menu,ctx,route,selected) end
	if selected:GetAttribute("RouteId") and not selected:GetAttribute("Removing") then
		local paused = selected:GetAttribute("PauseRequested")
		menu:row("Pause",paused and "Resume current assignment" or "Pause at pickup",function() ctx.send("Pause",selected.Name,not paused) end)
		menu:row("Unassign","Remove from current route",function() ctx.send("Unassign",selected.Name) end)
	end
	menu:row("MarketsLink","Browse market opportunities ↓",function()
		local scroll = menu.scroll
		local y = menu.rows.Opportunities.item.AbsolutePosition.Y - scroll.AbsolutePosition.Y
		scroll.CanvasPosition = Vector2.new(0,scroll.CanvasPosition.Y+y)
	end)
	menu:row("VehiclesLink","Inspect in Vehicles",function() ctx.open("Vehicles",selected.Name) end)
	menu:heading("Active","ACTIVE SERVICES   •   Select to manage")
	if service then
		menu:row("GrainService",("Rivercross grain service established\nRecurring revenue %d   •   Expenses %d"):format(
			service:GetAttribute("Revenue"),service:GetAttribute("Expenses")))
	end
	local _, profits = Panels.project(ctx)
	local session = ctx.freight.Session
	local elapsed = workspace:GetServerTimeNow() - (session:GetAttribute("StartedAt") or workspace:GetServerTimeNow())
	local durationByRoute = {}
	local active = 0
	for _,route in ctx.region.freight do
		if ctx.discovery(route.id) == 0 then continue end
		local names,capacity = {},0
		for _,cart in carts do
			if cart:GetAttribute("RouteId") ~= route.id then continue end
			local spec = vehicleSpec(ctx, cart)
			local key = estimateKey(cart, route)
			if not durationByRoute[key] then
				local _,seconds = estimate(ctx,route,spec)
				durationByRoute[key] = seconds
			end
			local seconds = durationByRoute[key]
			table.insert(names,("%s • %s • ~%ds"):format(cart:GetAttribute("Callsign"),cart:GetAttribute("Status"),math.round(seconds)))
			if not cart:GetAttribute("PauseRequested") then capacity += spec.capacity end
		end
		if #names == 0 then continue end
		local actual = session:GetAttribute("Profit_" .. route.id) or 0
		local realized = ("Session profit %d cr"):format(actual)
		if elapsed >= 60 then realized ..= (" • %.1f/min since join"):format(actual * 60 / elapsed) end
		active += 1
		local intro = route.from == contract.Origin and route.to == contract.Destination and route.cargo == contract.Commodity and not service
		menu:row("Service_"..route.id,(intro and "Contract run • " or "") .. title(ctx,route) .. "\n" .. table.concat(names,"\n")
			.. ("\n%d units/cycle • ~%.1f profit/min before queues\n%s\n"):format(capacity,profits[route.id] or 0,realized)
			.. corridors(ctx,route),function() choose(route.id) end)
	end
	if active == 0 then menu:row("Empty","Assign a vehicle to start hauling. Grain repeats automatically after the contract.") end
	menu:heading("Opportunities","MARKET OPPORTUNITIES   •   Select a route")
	local hidden = 0
	for _,route in ctx.region.freight do
		if ctx.discovery(route.id) == 0 then
			hidden += 1
			continue
		end
		local supply, demand = ctx.freight[route.from][route.cargo],ctx.freight[route.to][route.cargo]
		local _,seconds,_,net = estimate(ctx,route,vehicleSpec(ctx,selected))
		local text = routeLock(ctx,route) or assignmentLock(ctx,route,selected) or
			("Stock %d • Demand %d (+%g/min)\n~%ds • ~%.1f profit/min alone"):format(supply:GetAttribute("Available"),
				demand:GetAttribute("Available"),demand:GetAttribute("UnitsPerMinute"),math.round(seconds),net)
		menu:row(route.id,title(ctx,route) .. "\n" .. text .. "\n" .. corridors(ctx,route),function() choose(route.id) end,
			menu.route == route.id and "selected" or nil)
	end
	if hidden > 0 then
		menu:row("DiscoveryHint",("%d opportunities still undiscovered. Explore or ask local contacts for leads."):format(hidden))
	end
end

return Panels
