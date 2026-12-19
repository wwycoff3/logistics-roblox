local Dispatch = {}
Dispatch.__index = Dispatch

function Dispatch.new(gui, player, region, world, tuning, colors, send, navigate)
	local self = setmetatable({player = player, region = region, world = world, tuning = tuning,
		send = send, navigate = navigate, colors = colors, vehicleRows = {}}, Dispatch)
	local panel = Instance.new("Frame")
	panel.Name = "DispatchBoard"
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, 106)
	panel.Size = UDim2.new(0.92, 0, 1, -121)
	panel.BackgroundColor3 = colors.ink
	panel.ZIndex = 13
	panel.Visible = false
	panel.Parent = gui
	Instance.new("UICorner", panel)
	Instance.new("UISizeConstraint", panel).MaxSize = Vector2.new(424, 560)
	self.panel = panel

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "DispatchList"
	scroll.Position = UDim2.fromOffset(8, 7)
	scroll.Size = UDim2.new(1, -16, 1, -14)
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 4
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ZIndex = 14
	scroll.Parent = panel
	self.scroll = scroll
	local list = Instance.new("UIListLayout", scroll)
	list.Padding = UDim.new(0, 4)
	list.SortOrder = Enum.SortOrder.LayoutOrder

	self:row("CloseDispatch", "Close dispatch", 1, function() self:close() end)
	self.heading = self:row("CompanyHeading", "", 2)
	self.summary = self:row("ServiceSummary", "", 3)
	self:row("StrategicMap", "Strategic map", 4, function() navigate("map") end)
	self:row("Fleet", "Fleet and freight estimates", 5, function() navigate("fleet") end)
	self:row("Rivercross", "Travel to Rivercross", 6, function() navigate("travel", "rivercross") end)
	self:row("Kingston", "Travel to Kingston", 7, function() navigate("travel", "kingston") end)
	self:row("Road", "Inspect grain road", 8, function() navigate("road", "grain") end)
	self.details = self:row("Inspection", "", 9)
	self.travel = self:row("VisitVehicle", "Travel and ride from HQ", 10, function()
		if self.selected then navigate("travel", self.selected.Name) end
	end)
	self.repair = self:row("RepairVehicle", ("Accelerate repair · %d credits"):format(tuning.disruption.price), 11, function()
		if self.selected then send("Repair", self.selected.Name) end
	end)
	self.nameTarget = self:row("NameTarget", "Rename company", 12, function()
		self.renameCompany = not self.renameCompany
		self:refresh()
	end)
	local name = self:row("NameInput", "", 13, nil, "TextBox")
	name.PlaceholderText = "Enter a name"
	name.ClearTextOnFocus = false
	name.BackgroundTransparency = 0
	self.nameInput = name
	self:row("SubmitName", "Save name", 14, function()
		send("Rename", not self.renameCompany and self.selected and self.selected.Name or "company", name.Text)
		name.Text = ""
	end)
	self:refresh()
	return self
end

function Dispatch:row(name, text, order, action, class)
	local control = Instance.new(class or (action and "TextButton" or "TextLabel"))
	control.Name = name
	control.Text = text
	control.LayoutOrder = order
	control.Size = UDim2.new(1, -6, 0, 46)
	control.Font = Enum.Font.GothamBold
	control.TextSize = 14
	control.TextWrapped = true
	control.TextColor3 = Color3.new(1, 1, 1)
	control.BackgroundColor3 = self.colors.teal
	control.BackgroundTransparency = action and 0 or 1
	control.ZIndex = 15
	control.Parent = self.scroll
	Instance.new("UICorner", control)
	if action then control.Activated:Connect(action) end
	return control
end

function Dispatch:close()
	self.nameInput:ReleaseFocus()
	self.panel.Visible = false
end

function Dispatch:open(vehicleId)
	self.selected = vehicleId and self.player.Fleet:FindFirstChild(vehicleId) or nil
	self.renameCompany = false
	self.panel.Visible = true
	self.scroll.CanvasPosition = Vector2.zero
	self:refresh()
end

function Dispatch:refresh()
	local player, world = self.player, self.world
	self.heading.Text = (player:GetAttribute("CompanyName") or self.tuning.defaultCompanyName) .. " · Dispatch"
	local service = player.Freight:FindFirstChild("StarterService")
	local road = world.grain:GetAttribute("State")
	local opportunity = world.kingston:GetAttribute("Expanded") and "New grain market in Kingston" or "Grow Kingston to open its grain market"
	self.summary.Text = (service and "Grain service established" or "Opportunity: first grain contract")
		.. " · Road " .. string.lower(road) .. "\n" .. opportunity
	for _, cart in player.Fleet:GetChildren() do
		local name = cart:GetAttribute("Callsign")
		local status = cart:GetAttribute("Status")
		local row = self.vehicleRows[cart]
		if not row then
			row = self:row(cart.Name, "", 100 + cart:GetAttribute("Number"), function()
				self.selected = cart
				self.renameCompany = false
				self.scroll.CanvasPosition = Vector2.zero
				self:refresh()
			end)
			self.vehicleRows[cart] = row
		end
		local routeName = cart:GetAttribute("RouteId")
		local route = routeName and self:routeLabel(routeName) or "Unassigned"
		row.Text = (name or cart.Name) .. " · " .. status .. "\n" .. route
	end
	local selected = self.selected
	local status = selected and selected:GetAttribute("Status")
	self.details.Visible = selected ~= nil
	if selected then
		self.details.Text = self.vehicleRows[selected].Text
		local resume = selected:GetAttribute("RepairUntil")
		if resume then self.details.Text ..= (" · %ds"):format(math.max(0, resume - workspace:GetServerTimeNow())) end
	end
	self.travel.Visible = selected ~= nil and status ~= "Idle" and status ~= "Paused"
	self.repair.Visible = status == "Disrupted"
	self.nameTarget.Text = selected and (self.renameCompany and "Naming company · Switch to vehicle" or "Naming vehicle · Switch to company")
		or "Rename company"
end

function Dispatch:routeLabel(routeId)
	for _, route in self.region.freight do
		if route.id == routeId then
			return route.cargo .. " to " .. self.region.nodes[route.to].name
		end
	end
	return "Unassigned"
end

return Dispatch
