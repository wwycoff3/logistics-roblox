local FleetPanel = {}

function FleetPanel.mount(gui, player, region, tuning, request, world, colors)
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

	local buy = row("BuyCart", "Buy ox cart  /  " .. tuning.cartCost .. " credits", 38, true)
	buy.Activated:Connect(function() request:FireServer("BuyCart") end)
	local assignment = row("Assignment", "", 42, false)
	assignment.LayoutOrder = 10000

	local fleet = player:WaitForChild("Fleet")
	local selected
	local carts = {}
	local routes = {}
	for i, route in region.freight do
		local from, to = region.nodes[route.from].name, region.nodes[route.to].name
		local label = string.format("%s  |  %s to %s%s", route.cargo, from, to,
			route.viaDepot and " via depot" or (route.id == "grain_shortcut" and " shortcut" or ""))
		local button = row(route.id, label, 43, true)
		button.LayoutOrder = 10000 + i
		button.Activated:Connect(function()
			if selected then request:FireServer("Assign", selected.Name, route.id) end
		end)
		routes[route.id] = {data = route, button = button, label = label}
	end

	local function refresh()
		for cart, item in carts do
			local active, pending = routes[cart:GetAttribute("RouteId")], routes[cart:GetAttribute("PendingRouteId")]
			local status = cart:GetAttribute("Status")
			local number = cart:GetAttribute("Number")
			item.Text = string.format("Ox cart %02d  /  %s\n%s%s", number, status,
				active and active.label or "Unassigned", pending and ("\nNext: " .. pending.label) or "")
			item.Size = UDim2.new(1, -7, 0, pending and 78 or 56)
			item.BackgroundColor3 = cart == selected and colors.gold or colors.teal
			item.TextColor3 = cart == selected and colors.ink or Color3.new(1, 1, 1)
		end
		assignment.Text = selected and ("Assign ox cart %02d"):format(selected:GetAttribute("Number"))
			or "Select an ox cart to assign a route"
		for _, route in routes do
			local open = true
			for _, id in route.data.links do
				if world[id]:GetAttribute("State") ~= "Open" then open = false end
			end
			route.button.Text = route.label .. (open and "" or "\nRoad required")
			route.button.BackgroundColor3 = open and colors.teal or Color3.fromHex("44535A")
		end
	end

	local function addCart(cart)
		if carts[cart] then return end
		local item = row(cart.Name, "", 56, true)
		item.LayoutOrder = cart:GetAttribute("Number")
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
	refresh()

	return panel
end

return FleetPanel
