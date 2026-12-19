local Roads = require(game:GetService("ReplicatedStorage").LogisticsShared.RoadNetwork)
local FleetPanel = {}

function FleetPanel.mount(gui, player, region, tuning, send, world, freight, colors)
	local panel = Instance.new("Frame")
	panel.Name = "FleetPanel"
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Position = UDim2.new(1, -14, 0, 68)
	panel.Size = UDim2.new(0.9, 0, 0.72, 0)
	panel.BackgroundColor3 = colors.ink
	panel.ZIndex = 7
	panel.Visible = false
	panel.Parent = gui
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)
	local limit = Instance.new("UISizeConstraint", panel)
	limit.MaxSize = Vector2.new(318, 540)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "FleetList"
	scroll.Position = UDim2.fromOffset(10, 10)
	scroll.Size = UDim2.new(1, -20, 1, -20)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.ScrollBarThickness = 4
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ZIndex = 8
	scroll.Parent = panel

	local list = Instance.new("UIListLayout", scroll)
	list.Padding = UDim.new(0, 5)
	list.SortOrder = Enum.SortOrder.LayoutOrder

	local function row(name, text, height, button)
		local item = Instance.new(button and "TextButton" or "TextLabel")
		item.Name = name
		item.Text = text
		item.Size = UDim2.new(1, -7, 0, height)
		item.Font = Enum.Font.GothamBold
		item.TextSize = 13
		item.TextWrapped = true
		item.TextColor3 = Color3.new(1, 1, 1)
		item.BackgroundColor3 = colors.teal
		item.BackgroundTransparency = button and 0 or 1
		item.ZIndex = 9
		Instance.new("UICorner", item).CornerRadius = UDim.new(0, 6)
		item.Parent = scroll
		return item
	end

	local contract = freight:WaitForChild("Contract")
	local contractRow = row("Contract", "", 70, false)
	contractRow.LayoutOrder = 1
	local serviceRow = row("Service", "", 58, false)
	serviceRow.LayoutOrder = 2
	local recover = row("Recover", "Request dispatch advance", 44, true)
	recover.LayoutOrder = 3
	recover.Activated:Connect(function() send("Recover") end)
	local techToggle = row("TechnologyToggle", "Technology", 44, true)
	techToggle.LayoutOrder = 4
	local techInfo = row("TechnologyProgress", "", 108, false)
	techInfo.LayoutOrder = 5
	local unlock = row("UnlockHorse", "", 44, true)
	unlock.LayoutOrder = 6
	unlock.Activated:Connect(function() send("UnlockHorse") end)
	local techOpen = false
	local buy = row("BuyCart", "Buy ox cart  /  " .. tuning.vehicles.ox.price .. " credits", 44, true)
	buy.LayoutOrder = 10010
	buy.Activated:Connect(function() send("BuyCart") end)
	local finances = row("Finances", "", 44, false)
	finances.LayoutOrder = 10012
	local wagon = row("BuyWagon", "Buy horse wagon  /  " .. tuning.vehicles.horse.price .. " credits", 44, true)
	wagon.LayoutOrder = 10011
	wagon.Activated:Connect(function() send("BuyWagon") end)
	local pause = row("PauseCart", "", 44, true)
	pause.LayoutOrder = 9999
	local assignment = row("Assignment", "", 30, false)
	assignment.LayoutOrder = 10000

	local fleet = player:WaitForChild("Fleet")
	local selected
	local carts = {}
	local routes = {}
	pause.Activated:Connect(function()
		if selected and selected:GetAttribute("RouteId") then
			send("Pause", selected.Name, not selected:GetAttribute("PauseRequested"))
		end
	end)

	local function vehicleName(cart)
		return cart:GetAttribute("Callsign") or cart.Name
	end
	for i, route in region.freight do
		local from, to = region.nodes[route.from].name, region.nodes[route.to].name
		local label = string.format("%s  |  %s to %s%s", route.cargo, from, to,
			route.viaDepot and " via depot" or (route.id == "grain_shortcut" and " shortcut" or ""))
		local button = row(route.id, label, 88, true)
		button.LayoutOrder = 10000 + i
		button.Activated:Connect(function()
			if selected then send("Assign", selected.Name, route.id) end
		end)
		routes[route.id] = {
			data = route, button = button, label = label,
			supply = freight:WaitForChild(route.from):WaitForChild(route.cargo),
			demand = freight:WaitForChild(route.to):WaitForChild(route.cargo),
		}
	end

	local function refresh()
		if not world.Parent then return end
		local origin, destination = contract:GetAttribute("Origin"), contract:GetAttribute("Destination")
		local commodity = contract:GetAttribute("Commodity")
		local complete = contract:GetAttribute("Complete")
		local service = freight:FindFirstChild("StarterService")
		local unlocked = player:GetAttribute("HorseUnlocked") == true
		local delivered = player:GetAttribute("DeliveredUnits") or 0
		local available = player:GetAttribute("AvailableCredits") or 0
		local tech, ox, horse = tuning.horseTechnology, tuning.vehicles.ox, tuning.vehicles.horse
		local serviceCount = service and 1 or 0
		local eligible = serviceCount >= tech.services and delivered >= tech.deliveries and available >= tech.price
		techToggle.Text = techOpen and "Close technology" or (unlocked and "Technology · Horse Wagon" or "Technology · Next: Horse Wagon")
		techInfo.Visible = techOpen
		unlock.Visible = techOpen and not unlocked
		wagon.Visible = unlocked
		if unlocked then
			techInfo.Text = ("Current capabilities\nOx cart · %d units · %d/trip\nHorse wagon · %d units · %d/trip · %.1f× speed"):format(
				ox.capacity, ox.tripCost, horse.capacity, horse.tripCost, horse.speed / ox.speed)
		else
			techInfo.Text = ("Ox cart · %d units · %d/trip\nNext: Horse Wagon · %d units · %d/trip · %.1f× speed\n%d/%d services  ·  %d/%d delivered\n%d credits available  ·  %d to unlock"):format(
				ox.capacity, ox.tripCost, horse.capacity, horse.tripCost, horse.speed / ox.speed,
				serviceCount, tech.services, delivered, tech.deliveries, math.floor(available), tech.price)
		end
		unlock.Text = ("Unlock Horse Wagon  /  %d credits"):format(tech.price)
		unlock.Active = eligible
		unlock.AutoButtonColor = eligible
		unlock.BackgroundColor3 = eligible and colors.teal or Color3.fromHex("44535A")
		local assigned = 0
		contractRow.Text = string.format("%s\n%s → %s\n%d/%d %s  ·  %d-credit bonus",
			complete and "Contract complete" or "First freight contract",
			region.nodes[origin].name, region.nodes[destination].name,
			contract:GetAttribute("Delivered"), contract:GetAttribute("Required"),
			string.lower(commodity), contract:GetAttribute("Reward"))
		contractRow.TextColor3 = complete and colors.gold or Color3.new(1, 1, 1)
		recover.Visible = player:GetAttribute("CanRecover") == true
		finances.Text = ("Operating profit %d  ·  Net profit %d\nNet profit includes contract bonuses"):format(
			player:GetAttribute("OperatingProfit") or 0, player:GetAttribute("NetProfit") or 0)

		for cart, item in carts do
			local active, pending = routes[cart:GetAttribute("RouteId")], routes[cart:GetAttribute("PendingRouteId")]
			local status = cart:GetAttribute("Status")
			if service and active and active.data.from == origin and active.data.to == destination
				and active.data.cargo == commodity then
				assigned += 1
			end
			if status == "Outbound" then status = "Operating" end
			local nextAt = cart:GetAttribute("NextDepartureAt")
			local paused = cart:GetAttribute("PauseRequested")
			local rows = {vehicleName(cart) .. "  /  " .. status, active and active.label or "Unassigned"}
			if pending then table.insert(rows, "Next: " .. pending.label) end
			local repair = cart:GetAttribute("RepairUntil")
			if repair then
				table.insert(rows, ("Resumes in ~%ds"):format(math.max(1, math.ceil(repair - workspace:GetServerTimeNow()))))
			elseif paused and status ~= "Paused" then
				table.insert(rows, "Pausing at pickup yard")
			elseif nextAt and not paused then
				table.insert(rows, ("Next load in ~%ds"):format(math.max(1, math.ceil(nextAt - workspace:GetServerTimeNow()))))
			end
			item.Text = table.concat(rows, "\n")
			item.Size = UDim2.new(1, -7, 0, 30 + #rows * 16)
			item.BackgroundColor3 = cart == selected and colors.gold or colors.teal
			item.TextColor3 = cart == selected and colors.ink or Color3.new(1, 1, 1)
		end
		serviceRow.Visible = service ~= nil
		if service then
			local cartCount = assigned == 1 and "1 cart assigned" or ("%d carts assigned"):format(assigned)
			serviceRow.Text = string.format("Established grain service\n%s  ·  Revenue %d  ·  Costs %d",
				assigned > 0 and cartCount or "Awaiting a cart", service:GetAttribute("Revenue"), service:GetAttribute("Expenses"))
			serviceRow.TextColor3 = colors.gold
		end
		pause.Visible = selected ~= nil and selected:GetAttribute("RouteId") ~= nil
		if pause.Visible then
			pause.Text = selected:GetAttribute("PauseRequested") and "Resume selected cart" or "Pause selected cart"
		end
		assignment.Text = selected and ("Assign " .. vehicleName(selected)) or "Select a vehicle to assign a route"
		for _, route in routes do
			local unimproved = false
			for _, id in route.data.links do
				if world[id]:GetAttribute("Quality") == "unimproved" then unimproved = true end
			end
			local supply, demand = route.supply, route.demand
			local gate = route.data.requiresGrowth
			local open = not gate or world[gate]:GetAttribute("Expanded")
			local vehicle = selected and tuning.vehicles[selected:GetAttribute("VehicleType")] or tuning.vehicles.ox
			local points, segments = Roads.path(region, world, route.data.from, route.data.links)
			local seconds = Roads.seconds(tuning, vehicle.speed, points, segments)
			local load, trip, revenue, net = Roads.estimate(tuning, vehicle, seconds, supply, demand)
			route.button.Text = route.label .. (open and ("\n%s · ~%ds round trip · Load %d/%d now\nEst. %d revenue / %d cost per trip · ~%.1f net/min"):format(
				unimproved and "Unimproved" or "Graded", math.round(trip), load, vehicle.capacity,
				revenue, vehicle.tripCost, net) or "\nOpens when the town grows")
			route.button.BackgroundColor3 = open and colors.teal or Color3.fromHex("44535A")
		end
	end

	techToggle.Activated:Connect(function()
		techOpen = not techOpen
		refresh()
	end)
	local function addCart(cart)
		if carts[cart] then return end
		local item = row(cart.Name, "", 56, true)
		item.LayoutOrder = 10 + cart:GetAttribute("Number")
		carts[cart] = item
		if not selected then selected = cart end
		item.Activated:Connect(function()
			selected = cart
			refresh()
		end)
		cart.AttributeChanged:Connect(refresh)
		refresh()
	end

	fleet.ChildAdded:Connect(addCart)
	for _, cart in fleet:GetChildren() do addCart(cart) end
	for id, link in region.links do
		if link.planned then world[id]:GetAttributeChangedSignal("State"):Connect(refresh) end
	end
	contract.AttributeChanged:Connect(refresh)
	player:GetAttributeChangedSignal("CanRecover"):Connect(refresh)
	for _, key in {"HorseUnlocked", "DeliveredUnits", "AvailableCredits"} do
		player:GetAttributeChangedSignal(key):Connect(refresh)
	end
	freight.ChildAdded:Connect(refresh)
	refresh()

	return panel, refresh
end

return FleetPanel
