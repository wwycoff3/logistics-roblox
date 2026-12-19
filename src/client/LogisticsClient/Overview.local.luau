local Players = game:GetService("Players")
local guiService = game:GetService("GuiService")
local input = game:GetService("UserInputService")
local actions = game:GetService("ContextActionService")
local run = game:GetService("RunService")
local player = Players.LocalPlayer
local shared = game:GetService("ReplicatedStorage"):WaitForChild("LogisticsShared")
local region = require(shared:WaitForChild("Region"))
local tuning = require(shared:WaitForChild("Tuning"))
local Roads = require(shared:WaitForChild("RoadNetwork"))
local Clock = require(shared:WaitForChild("WorldClock"))
local request = shared:WaitForChild("CompanyRequest")
local delivery = shared:WaitForChild("FreightDelivered")
local milestone = shared:WaitForChild("CompanyMilestone")
local gui = Instance.new("ScreenGui")
gui.Name = "Logistics"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local ink = Color3.fromHex("163344")
local teal = Color3.fromHex("116960")
local gold = Color3.fromHex("FFCA57")

local function widget(name, label, width, height, position, button)
	local item = Instance.new(button and "TextButton" or "TextLabel")
	item.Name = name
	item.Text = label
	item.Font = Enum.Font.GothamBold
	item.TextSize = 14
	item.TextColor3 = Color3.new(1,1,1)
	item.BackgroundColor3 = button and teal or ink
	item.Size = UDim2.fromOffset(width,height)
	item.AnchorPoint = Vector2.new(0.5,0.5)
	item.Position = position
	item.ZIndex = 5
	item.Parent = gui
	Instance.new("UICorner",item).CornerRadius = UDim.new(0,8)
	return item
end

if not player:GetAttribute("CompanyReady") then
	local loading = widget("LoadingCompany", "", 380, 72, UDim2.fromScale(0.5, 0.5))
	loading.Size = UDim2.new(0.9, 0, 0, 72)
	loading.TextWrapped = true
	Instance.new("UISizeConstraint", loading).MaxSize = Vector2.new(380, 72)
	local function refreshLoading()
		loading.Text = player:GetAttribute("CompanyStatus") or "Loading your company…"
	end
	local connection = player:GetAttributeChangedSignal("CompanyStatus"):Connect(refreshLoading)
	refreshLoading()
	while not player:GetAttribute("CompanyReady") do player:GetAttributeChangedSignal("CompanyReady"):Wait() end
	connection:Disconnect()
	loading:Destroy()
end
local freight = player:WaitForChild("Freight")
local contract = freight:WaitForChild("Contract")
local fleet = player:WaitForChild("Fleet")
local world = workspace:WaitForChild("LogisticsRegion")
for id in region.links do world:WaitForChild(id) end
for id in region.nodes do world:WaitForChild(id) end

local sequence = 0
local function send(action, target, value)
	sequence += 1
	request:FireServer(action, target, value, sequence)
end

local hud = widget("Company","",448,50,UDim2.new(0.5,0,0,27))
hud.TextWrapped = true
local objective = widget("Objective","",448,40,UDim2.new(0.5,0,0,75),true)
objective.TextWrapped = true
objective.TextSize = 13
local function balance(key)
	return player:GetAttribute(key) or 0
end
local objectiveAction
local clockText = "08:00"

local function refresh()
	if not world.Parent or not world:FindFirstChild("grain") then return end
	hud.Text = string.format("%s  ·  %d credits  ·  %s\nRevenue %d  ·  Expenses %d  ·  Est. op. profit %d",
		clockText, balance("Treasury"), player:GetAttribute("Era") or "Ox Cart",
		balance("GrossRevenue"), balance("OperatingExpenses"), balance("EstimatedOperatingProfit"))
	local status = player:GetAttribute("CompanyStatus")
	objectiveAction = nil
	if status then
		objective.Text = status
	elseif player:GetAttribute("CanRecover") then
		objective.Text = "Request a dispatch advance in Fleet"
		objectiveAction = "fleet"
	elseif contract:GetAttribute("Complete") then
		local delivered = balance("DeliveredUnits")
		local tech = tuning.horseTechnology
		if player:GetAttribute("HorseUnlocked") then
			objective.Text = "Horse Wagon unlocked · View Fleet"
			objectiveAction = "fleet"
		elseif delivered >= tech.deliveries then
			objective.Text = "Open Fleet → Technology to review Horse Wagon"
			objectiveAction = "fleet"
		else
			objective.Text = ("Grain service established · Horse Wagon %d/%d units"):format(delivered, tech.deliveries)
			objectiveAction = "fleet"
		end
	else
		local started = false
		for _, cart in fleet:GetChildren() do
			local routeId = cart:GetAttribute("RouteId")
			if (routeId == "grain_via_depot" or routeId == "grain_shortcut") and not cart:GetAttribute("PauseRequested") then
				started = true
				break
			end
		end
		if started then
			objective.Text = ("Deliver grain to Rivercross · %d/%d"):format(
				contract:GetAttribute("Delivered"), contract:GetAttribute("Required"))
		elseif world.grain:GetAttribute("State") == "Available" then
			objective.Text = "Preview your first road · Or haul grain via depot in Fleet"
			objectiveAction = "road"
		else
			objective.Text = world.grain:GetAttribute("State") == "Building"
				and "Road building · Haul grain via depot in Fleet"
				or "Road open · Assign a cart to grain in Fleet"
			objectiveAction = "fleet"
		end
	end
	objective.BackgroundColor3 = objectiveAction and teal or ink
	objective.AutoButtonColor = objectiveAction ~= nil
end
for _,key in {"Treasury","Era","GrossRevenue","OperatingExpenses","EstimatedOperatingProfit","CanRecover",
	"CompanyStatus","DeliveredUnits","HorseUnlocked"} do
	player:GetAttributeChangedSignal(key):Connect(refresh)
end
contract.AttributeChanged:Connect(refresh)
world.grain:GetAttributeChangedSignal("State"):Connect(refresh)
local function watchCart(cart)
	cart:GetAttributeChangedSignal("RouteId"):Connect(refresh)
	cart:GetAttributeChangedSignal("PauseRequested"):Connect(refresh)
	refresh()
end
fleet.ChildAdded:Connect(watchCart)
for _, cart in fleet:GetChildren() do watchCart(cart) end
refresh()

local toggle = widget("Mode","Map  [M]",110,44,UDim2.new(1,-66,1,-34),true)
local detail = widget("Selection","",482,58,UDim2.new(0.5,0,1,-87))
detail.TextWrapped = true
detail.TextSize = 13
local help = widget("Controls","WASD  Pan   /   Wheel  Zoom",258,34,UDim2.new(0.5,0,1,-33))
local commission = widget("Commission","Commission road",164,44,UDim2.new(0.5,0,1,-143),true)
commission.Visible = false
local alignmentButtons = {
	direct = widget("DirectAlignment", "", 126, 44, UDim2.new(0.5,-66,1,-191),true),
	western = widget("WesternAlignment", "", 126, 44, UDim2.new(0.5,66,1,-191),true),
}
for id, button in alignmentButtons do
	local spec = tuning.roadAlignments[id]
	button.Text = ("%s · %d cr"):format(spec.name, spec.cost)
	button.Visible = false
end
local feedback = widget("CompanyMessage","",380,36,UDim2.new(0.5,0,0,112))
feedback.TextWrapped = true
feedback.Visible = false
feedback.ZIndex = 11
local freightToast = widget("FreightToast","",380,48,UDim2.new(0.5,0,0,153))
freightToast.TextWrapped = true
freightToast.Visible = false
freightToast.ZIndex = 11
local milestoneToast = widget("MilestoneToast", "",380,52,UDim2.new(0.5,0,0,216),true)
milestoneToast.BackgroundColor3 = gold
milestoneToast.TextColor3 = ink
milestoneToast.TextWrapped = true
milestoneToast.ZIndex = 12
milestoneToast.Visible = false
local fleetToggle = widget("FleetToggle","Fleet",108,44,UDim2.new(1,-66,0,27),true)
local runToggle = widget("RunToggle","Run",88,44,UDim2.fromOffset(59,164),true)
local headquartersButton = widget("HeadquartersMap","Dispatch map",116,44,UDim2.new(0.5,0,1,-35),true)
local returnButton = widget("ReturnHQ","Return to HQ",116,44,UDim2.new(1,-68,1,-87),true)
local vehicleButton = widget("VehicleActions","Vehicle",116,44,UDim2.new(1,-68,1,-138),true)
local dismountButton = widget("Dismount","Dismount",116,44,UDim2.new(1,-68,1,-189),true)
local playerMarker = widget("PlayerMarker","▲",28,28,UDim2.new())
playerMarker.TextSize = 22
playerMarker.BackgroundColor3 = Color3.fromHex("633ABA")
playerMarker.ZIndex = 4
playerMarker.Visible = false
headquartersButton.Visible = false
returnButton.Visible = false
vehicleButton.Visible = false
dismountButton.Visible = false
local dispatch
local vehicleMarkers = {}
local fleetPanel, refreshFleet = require(script.Parent:WaitForChild("FleetPanel")).mount(
	gui, player, region, tuning, send, world, freight, {ink = ink, teal = teal, gold = gold}
)
local function refreshFleetToggle()
	fleetToggle.Text = fleetPanel.Visible and "Close fleet" or ("Fleet (%d)"):format(balance("FleetCount"))
end
player:GetAttributeChangedSignal("FleetCount"):Connect(refreshFleetToggle)
refreshFleetToggle()
local function showFleet(visible)
	if visible and dispatch then dispatch:close() end
	fleetPanel.Visible = visible
	refreshFleetToggle()
	refreshFleet()
end
fleetToggle.Activated:Connect(function()
	showFleet(not fleetPanel.Visible)
end)
local feedbackUntil = 0
local toastUntil = 0
local milestoneUntil = 0
local celebrationUntil = 0
local notifyKind, notifyId
local firstDeliveryShown = balance("DeliveredUnits") > 0
request.OnClientEvent:Connect(function(message)
	feedback.Text = message
	feedback.Visible = true
	feedbackUntil = time() + 4
end)
milestone.OnClientEvent:Connect(function(message, kind, id)
	if kind == "dispatch" then
		if dispatch then
			showFleet(false)
			dispatch:open()
		end
		return
	end
	notifyKind, notifyId = kind, id
	milestoneToast.Text = message
	milestoneToast.Visible = true
	milestoneUntil = time() + 6
end)
delivery.OnClientEvent:Connect(function(quantity, cargo, payment, reward, repaid)
	if not reward and firstDeliveryShown and repaid == 0 then return end
	if not reward and time() < celebrationUntil then return end
	firstDeliveryShown = true
	local text = string.format("%d %s delivered  ·  +%d credits", quantity, string.lower(cargo), payment)
	if repaid > 0 then text ..= string.format("\nDispatch advance repaid: %d", repaid) end
	if reward then
		text ..= string.format("\nContract complete  ·  +%d bonus", reward)
		celebrationUntil = time() + 6
		notifyKind, notifyId = "fleet", nil
		milestoneToast.Text = "Grain service established · Inspect Fleet"
		milestoneToast.Visible = true
		milestoneUntil = time() + 7
	end
	freightToast.Text = text
	freightToast.BackgroundColor3 = reward and gold or teal
	freightToast.TextColor3 = reward and ink or Color3.new(1, 1, 1)
	freightToast.Size = UDim2.new(freightToast.Size.X.Scale, freightToast.Size.X.Offset, 0, 56)
	freightToast.Visible = true
	toastUntil = time() + (reward and 6 or 3.5)
end)
local markers = {}
local selected
local alignment = "direct"
local strategic = false
local modeInitialized = false
local running = false
local touchRun = false
local function setRun(enabled)
	if running == enabled then return end
	running = enabled
	runToggle.Text = enabled and "Walk" or "Run"
	send("Run", nil, enabled)
end
local center = Vector3.new(0,10,0)
local height = 500
local function shortView()
	return gui.AbsoluteSize.Y < 430
end
local zoomIn = widget("ZoomIn","+",44,44,UDim2.new(0,34,1,-33),true)
local zoomOut = widget("ZoomOut","−",44,44,UDim2.new(0,84,1,-33),true)
local function zoom(steps)
	height = math.clamp(height * 0.87^steps, 120, 800)
end
zoomIn.Activated:Connect(function() zoom(1) end)
zoomOut.Activated:Connect(function() zoom(-1) end)
local previous
local keys = Enum.KeyCode
local preview = Instance.new("Folder")
preview.Name = "RoadPreview"
local previewKey

local function showPreview(id)
	local key = id and id .. alignment
	if previewKey == key then return end
	previewKey = key
	preview:ClearAllChildren()
	preview.Parent = id and workspace or nil
	if not id then return end

	local link = region.links[id]
	local points = table.clone(alignment == "western" and link.alternate or link.via)
	table.insert(points, region.nodes[link.to].pos)
	local from = region.nodes[link.from].pos
	for _, to in points do
		local part = Instance.new("Part")
		part.Name = "ProposedRoad"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = alignment == "western" and Color3.fromHex("FFF6DF") or gold
		part.Transparency = 0.44
		part.Size = Vector3.new(13, 0.12, (to - from).Magnitude + 1)
		local midpoint = (from + to) / 2 + Vector3.yAxis * 0.36
		part.CFrame = CFrame.lookAt(midpoint, to + Vector3.yAxis * 0.36)
		part.Parent = preview
		from = to
	end
end

local function updateSelection()
	local id = strategic and selected or nil
	local visible = strategic and not fleetPanel.Visible
	detail.Visible = visible and (id ~= nil or not shortView())
	local link = id and region.links[id]
	local planned = link and link.planned
	local state = planned and world[id]:GetAttribute("State")
	commission.Visible = visible and state == "Available"
	for key, button in alignmentButtons do
		button.Visible = commission.Visible and link.alternate ~= nil
		button.BackgroundColor3 = key == alignment and gold or teal
		button.TextColor3 = key == alignment and ink or Color3.new(1, 1, 1)
	end
	showPreview(commission.Visible and id or nil)
	if not id then return end

	local markerData = markers[id]
	if state == "Available" then
		local spec = tuning.roadAlignments[alignment]
		local points = table.clone(alignment == "western" and link.alternate or link.via)
		table.insert(points, region.nodes[link.to].pos)
		local distance = 0
		local from = region.nodes[link.from].pos
		for _, to in points do distance += (to - from).Magnitude from = to end
		local ox = tuning.vehicles.ox
		local supply, demand = freight[link.from].Grain, freight[link.to].Grain
		local baseDistance = (link.via[1] - region.nodes[link.from].pos).Magnitude
			+ (region.nodes[link.to].pos - link.via[1]).Magnitude
		local _, before, _, currentNet = Roads.estimate(tuning, ox, baseDistance / (ox.speed * tuning.roadQuality.unimproved.speed), supply, demand)
		local load, after, revenue, improvedNet = Roads.estimate(tuning, ox, distance / ox.speed, supply, demand)
		detail.Text = ("%s · %s\n%d studs · ~%ds now → %ds graded · %ds build\nEst. %d/%d loaded · %d revenue / %d cost · %+.1f net/min"):format(
			markerData.info, spec.name, math.round(distance), math.round(before), math.round(after),
			tuning.roadQuality.graded.seconds, load, ox.capacity, revenue, ox.tripCost, improvedNet - currentNet)
		commission.Text = ("Build · %d credits"):format(spec.cost)
	elseif state == "Building" then
		local remaining = math.max(0, math.ceil((world[id]:GetAttribute("FinishAt") or 0) - workspace:GetServerTimeNow()))
		local saved = world[id]:GetAttribute("SavedSeconds") or 0
		local name = tuning.roadAlignments[world[id]:GetAttribute("Alignment") or "direct"].name
		detail.Text = string.format("%s\n%s · %ds left · %ds saved by help",
			markerData.info, name, remaining, math.floor(saved + 0.01))
	elseif not link and freight:FindFirstChild(id) then
		local title = region.nodes[id].name
		local site = world[id]
		if site:GetAttribute("Expanded") then
			title ..= " · Freight market"
		elseif id == "rivercross" or id == "kingston" then
			title ..= (" · %d/%d delivered"):format(site:GetAttribute("DeliveredUnits") or 0, tuning.townGrowthUnits)
		end
		local lines = {title}
		for _, stock in freight[id]:GetChildren() do
			local kind = stock:GetAttribute("Kind")
			table.insert(lines, string.format("%s %d/%d %s  ·  +%g/min", kind,
				stock:GetAttribute("Available"), stock:GetAttribute("Capacity"),
				string.lower(stock.Name), stock:GetAttribute("UnitsPerMinute")))
		end
		detail.Text = table.concat(lines, "\n")
	else
		detail.Text = markerData.info .. (link and "  /  Open" or "")
	end
end

commission.Activated:Connect(function()
	if strategic and commission.Visible then send("Commission", selected, alignment) end
end)
for id, button in alignmentButtons do
	button.Activated:Connect(function()
		alignment = id
		updateSelection()
	end)
end
fleetPanel:GetPropertyChangedSignal("Visible"):Connect(updateSelection)

local function marker(id,pos,label,info,route)
	local item = widget(id,label,route and 76 or 174,route and 30 or 44,UDim2.new(),true)
	item.TextSize = route and 12 or 14
	item.ZIndex = route and 1 or 2
	item.Visible = false
	item.Activated:Connect(function()
		if strategic then
			selected = id
			alignment = "direct"
			updateSelection()
		end
	end)
	markers[id] = {item=item,pos=pos,route=route,info=info}
end

for _, location in freight:GetChildren() do
	if region.nodes[location.Name] then
		local site = world[location.Name]
		for _, key in {"DeliveredUnits", "Expanded"} do
			site:GetAttributeChangedSignal(key):Connect(function()
				if selected == location.Name then updateSelection() end
			end)
		end
		for _, stock in location:GetChildren() do
			stock:GetAttributeChangedSignal("Available"):Connect(function()
				if selected == location.Name then updateSelection() end
			end)
		end
	end
end

local function layout()
	local width = gui.AbsoluteSize.X
	local compact = width < 700
	local smallMarkers = compact or shortView()
	local usableWidth = math.max(0, width - 24)
	local touch = input.PreferredInput == Enum.PreferredInput.Touch
	hud.Size = UDim2.fromOffset(math.min(448, usableWidth), 50)
	hud.TextSize = compact and 13 or 14
	objective.Size = UDim2.fromOffset(math.min(448, usableWidth), 40)
	detail.Size = UDim2.fromOffset(math.min(482, usableWidth), 66)
	detail.Visible = strategic and not fleetPanel.Visible and (selected ~= nil or not shortView())
	feedback.Size = UDim2.fromOffset(math.min(380, usableWidth), 36)
	freightToast.Size = UDim2.fromOffset(math.min(380, usableWidth), 56)
	milestoneToast.Size = UDim2.fromOffset(math.min(380, usableWidth), 52)
	toggle.Position = touch and UDim2.fromOffset(66, 114) or UDim2.new(1, -66, 1, -34)
	fleetToggle.Position = UDim2.new(1, -66, 0, compact and 114 or 27)
	local panelTop = compact and 140 or (width < 1120 and 96 or 57)
	fleetPanel.Position = UDim2.new(1, -12, 0, panelTop)
	fleetPanel.Size = UDim2.new(0.92, 0, 1, -panelTop - (touch and 65 or 56))
	feedback.Position = UDim2.new(0.5, 0, 0, compact and 162 or 112)
	freightToast.Position = UDim2.new(0.5, 0, 0, compact and 210 or 160)
	milestoneToast.Position = UDim2.new(0.5, 0, 0, compact and 266 or 216)
	toggle.Text = (strategic and "Explore" or "Map") .. (touch and "" or "  [M]")
	help.Text = touch and "Drag map to pan" or "WASD  Pan  /  Wheel  Zoom"
	help.Visible = strategic and not compact
	help.Size = UDim2.fromOffset(compact and 170 or 258, 34)
	zoomIn.Visible = strategic and (touch or compact)
	zoomOut.Visible = zoomIn.Visible
	runToggle.Visible = touch and not strategic
	for _, markerData in markers do
		markerData.item.Size = UDim2.fromOffset(
			markerData.route and 76 or (smallMarkers and 122 or 174), 44)
		markerData.item.TextSize = smallMarkers and 12 or 14
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
input:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
for id,node in region.nodes do
	marker(id,node.pos+Vector3.yAxis*14,node.name.."\n"..node.role,node.name.."  /  "..node.role,false)
end
for id,link in region.links do
	local endpoints = region.nodes[link.from].name.."  -  "..region.nodes[link.to].name
	local pos = link.via[1]
	if link.bridgeSegment then pos = link.via[2]:Lerp(link.via[3],0.5) end
	local label = link.planned and "Build road" or (link.bridgeSegment and "Bridge" or "Road")
	marker(id,pos,label,endpoints,true)
	if link.planned then
		world[id]:GetAttributeChangedSignal("State"):Connect(function()
			local state = world[id]:GetAttribute("State")
			markers[id].item.Text = if state == "Open" then "Road" elseif state == "Building" then "Building" else label
			updateSelection()
		end)
		local state = world[id]:GetAttribute("State")
		markers[id].item.Text = if state == "Open" then "Road" elseif state == "Building" then "Building" else label
	end
end

local function setMode(enabled)
	if modeInitialized and strategic == enabled then return end
	modeInitialized = true
	setRun(false)
	touchRun = false
	strategic = enabled
	local camera = workspace.CurrentCamera
	detail.Visible = enabled
	if enabled then
		detail.Text = "Select a road to compare alignments, or a location to inspect its market"
		selected = nil
		previous = {camera.CFrame,camera.Focus,camera.CameraType,guiService.TouchControlsEnabled}
		center = Vector3.new(0, 10, shortView() and -40 or 0)
		height = math.clamp(560 * camera.ViewportSize.Y / camera.ViewportSize.X + 125, 475, 760)
		camera.CameraType = Enum.CameraType.Scriptable
		guiService.TouchControlsEnabled = false
		actions:BindActionAtPriority("LogisticsPan",function()
			return Enum.ContextActionResult.Sink
		end,false,4000,keys.W,keys.A,keys.S,keys.D,keys.Space,keys.Up,keys.Down,keys.Left,keys.Right)
	elseif previous then
		actions:UnbindAction("LogisticsPan")
		guiService.TouchControlsEnabled = previous[4]
		camera.CFrame = previous[1]
		camera.Focus = previous[2]
		camera.CameraType = previous[3]
	end
	layout()
	updateSelection()
end

setMode(false)
local function navigate(kind, id)
	if dispatch then dispatch:close() end
	if kind == "travel" then
		setMode(false)
		send("Travel", id)
	elseif kind == "fleet" then
		showFleet(true)
	else
		showFleet(false)
		setMode(true)
		if id then
			selected = id
			alignment = "direct"
			updateSelection()
		end
	end
end
dispatch = require(script.Parent.DispatchPanel).new(gui, player, region, world, tuning,
	{ink = ink, teal = teal}, send, navigate)
milestoneToast.Activated:Connect(function()
	if notifyKind == "vehicle" then
		showFleet(false)
		dispatch:open(notifyId)
	elseif notifyKind then
		navigate(notifyKind, notifyId)
	end
	milestoneToast.Visible = false
end)
runToggle.Activated:Connect(function()
	if strategic or player:GetAttribute("RidingVehicle") then return end
	touchRun = not touchRun
	setRun(touchRun)
end)
headquartersButton.Activated:Connect(function() send("OpenDispatch") end)
returnButton.Activated:Connect(function()
	dispatch:close()
	setMode(false)
	send("ReturnHQ")
end)
dismountButton.Activated:Connect(function() send("Dismount") end)
local nearbyVehicle
vehicleButton.Activated:Connect(function()
	showFleet(false)
	dispatch:open(player:GetAttribute("RidingVehicle") or nearbyVehicle)
end)
player.CharacterAdded:Connect(function()
	touchRun = false
	setRun(false)
end)
player:GetAttributeChangedSignal("RidingVehicle"):Connect(function()
	touchRun = false
	setRun(false)
end)
input.TextBoxFocused:Connect(function()
	touchRun = false
	setRun(false)
end)
input.WindowFocusReleased:Connect(function()
	touchRun = false
	setRun(false)
end)
objective.Activated:Connect(function()
	if objectiveAction == "fleet" then
		showFleet(true)
	elseif objectiveAction == "road" then
		showFleet(false)
		if not strategic then setMode(true) end
		selected = "grain"
		alignment = "direct"
		updateSelection()
	end
end)
toggle.Activated:Connect(function() setMode(not strategic) end)
input.InputBegan:Connect(function(event,used)
	if not used and event.KeyCode == keys.M then setMode(not strategic) end
end)
actions:BindActionAtPriority("LogisticsRun", function(_, state, event)
	if state == Enum.UserInputState.Begin and not strategic and not input:GetFocusedTextBox() then
		setRun(true)
	elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
		local other = event.KeyCode == keys.LeftShift and keys.RightShift or keys.LeftShift
		if not input:IsKeyDown(other) then setRun(false) end
	end
	return input:GetFocusedTextBox() and Enum.ContextActionResult.Pass or Enum.ContextActionResult.Sink
end, false, 4000, keys.LeftShift, keys.RightShift)
input.InputChanged:Connect(function(event, processed)
	if strategic and not processed and event.UserInputType == Enum.UserInputType.MouseWheel then
		zoom(event.Position.Z)
	end
end)
local drag
input.TouchStarted:Connect(function(touch, processed)
	if strategic and not processed and not drag then drag = touch end
end)
input.TouchMoved:Connect(function(touch)
	if strategic and touch == drag then
		local scale = height * 1.4 / workspace.CurrentCamera.ViewportSize.Y
		center -= Vector3.new(touch.Delta.X, 0, touch.Delta.Y) * scale
	end
end)
input.TouchEnded:Connect(function(touch)
	if touch == drag then drag = nil end
end)
local function held(key, alternate)
	return (input:IsKeyDown(key) or input:IsKeyDown(alternate)) and 1 or 0
end
local nextRefresh = 0
local nextClock = 0
run.Heartbeat:Connect(function()
	if not world.Parent then return end
	local epoch = world:GetAttribute("ClockEpoch")
	if not epoch or time() < nextClock then return end
	nextClock = time() + .25
	local hour = Clock.hour(epoch, workspace:GetServerTimeNow(), tuning.daySeconds)
	local shown = ("%02d:%02d"):format(math.floor(hour), math.floor(hour % 1 * 60))
	if shown ~= clockText then
		clockText = shown
		refresh()
	end
end)
run:BindToRenderStep("LogisticsView",Enum.RenderPriority.Camera.Value+1,function(dt)
	if not world.Parent then return end
	local camera = workspace.CurrentCamera
	if feedback.Visible and time() >= feedbackUntil then feedback.Visible = false end
	if freightToast.Visible and time() >= toastUntil then freightToast.Visible = false end
	if milestoneToast.Visible and time() >= milestoneUntil then milestoneToast.Visible = false end
	if time() >= nextRefresh then
		nextRefresh = time() + 0.5
		if fleetPanel.Visible then refreshFleet() end
		if dispatch.panel.Visible then dispatch:refresh() end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local rider = player:GetAttribute("RidingVehicle")
		nearbyVehicle = nil
		local hq = world[region.start.depot]:FindFirstChild("Headquarters")
		local delta = root and hq and root.Position - hq.DispatchMap.Position
		headquartersButton.Visible = not strategic and delta ~= nil and delta ~= false
			and math.abs(delta.X) < 11.6 and delta.Z > -6.5 and delta.Z < 14.4 and math.abs(delta.Y) < 7
		if root then
			local worldFleet = world:FindFirstChild("Fleet")
			local models = worldFleet and worldFleet:FindFirstChild(player:GetAttribute("CompanyId") or "")
			for _, cart in fleet:GetChildren() do
				local asset = models and models:FindFirstChild(cart.Name) or world[region.start.depot]:FindFirstChild(cart.Name)
				if asset then
					local icon = vehicleMarkers[cart]
					if not icon then
						local button = widget("Map_" .. cart.Name, "■", 32, 32, UDim2.new(),true)
						button.ZIndex = 3
						button.Visible = false
						button.Activated:Connect(function()
							showFleet(false)
							dispatch:open(cart.Name)
						end)
						icon = {button = button}
						vehicleMarkers[cart] = icon
					end
					icon.asset = asset
					icon.button.BackgroundColor3 = cart:GetAttribute("Status") == "Disrupted" and Color3.fromHex("9E4F28") or ink
				end
				if asset and (root.Position - asset:GetPivot().Position).Magnitude <= tuning.disruption.range then
					nearbyVehicle = cart.Name
				end
			end
		end
		returnButton.Visible = player:GetAttribute("ReturnAvailable") == true
		dismountButton.Visible = rider ~= nil
		vehicleButton.Visible = rider ~= nil or nearbyVehicle ~= nil
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if strategic and root then
		local point, visible = camera:WorldToScreenPoint(root.Position + Vector3.yAxis*4)
		playerMarker.Visible = visible
		playerMarker.Position = UDim2.fromOffset(point.X, point.Y)
		local facing = root.CFrame.LookVector
		playerMarker.Rotation = math.deg(math.atan2(facing.X, -facing.Z))
	else
		playerMarker.Visible = false
	end
	if strategic then
		if selected and region.links[selected] and world[selected]:GetAttribute("State") == "Building" then
			updateSelection()
		end
		if not input:GetFocusedTextBox() then
			local move = Vector3.new(held(keys.D,keys.Right)-held(keys.A,keys.Left),0,
				held(keys.S,keys.Down)-held(keys.W,keys.Up))
			center += move * height * dt * 0.65
			center = Vector3.new(math.clamp(center.X,-325,325),10,math.clamp(center.Z,-230,230))
		end
		camera.CFrame = CFrame.lookAt(center+Vector3.yAxis*height,center,-Vector3.zAxis)
		camera.Focus = CFrame.new(center)
	end
	for id,m in markers do
		local point,visible = camera:WorldToScreenPoint(m.pos)
		local item = m.item
		item.Visible = visible and (strategic or (not m.route and point.Z<135))
		item.Active = strategic
		item.AutoButtonColor = strategic
		item.Position = UDim2.fromOffset(point.X,point.Y)
		local active = strategic and selected==id
		local buildable = m.route and world[id]:GetAttribute("State") ~= "Open"
		item.BackgroundColor3 = (active or buildable) and gold or (m.route and ink or teal)
		item.TextColor3 = (active or buildable) and ink or Color3.new(1,1,1)
	end
	for _, marker in vehicleMarkers do
		local point, visible = camera:WorldToScreenPoint(marker.asset:GetPivot().Position + Vector3.yAxis*5)
		marker.button.Visible = strategic and visible
		marker.button.Position = UDim2.fromOffset(point.X, point.Y)
	end
end)
