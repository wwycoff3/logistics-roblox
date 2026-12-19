local Players = game:GetService("Players")
local guiService = game:GetService("GuiService")
local input = game:GetService("UserInputService")
local actions = game:GetService("ContextActionService")
local run = game:GetService("RunService")
local player = Players.LocalPlayer
local shared = game:GetService("ReplicatedStorage"):WaitForChild("LogisticsShared")
local region = require(shared:WaitForChild("Region"))
local JourneyConfig = require(shared:WaitForChild("JourneyConfig"))
local tuning = require(shared:WaitForChild("Tuning"))
local Roads = require(shared:WaitForChild("RoadNetwork"))
local Clock = require(shared:WaitForChild("WorldClock"))
local request = shared:WaitForChild("CompanyRequest")
local delivery = shared:WaitForChild("FreightDelivered")
local milestone = shared:WaitForChild("CompanyMilestone")
local gui = Instance.new("ScreenGui")
gui.Name = "Logistics"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
local ink = Color3.fromHex("163344")
local teal = Color3.fromHex("116960")
local gold = Color3.fromHex("FFCA57")
local known = Color3.fromHex("305F86")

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
freight:WaitForChild("Contract")
local fleet = player:WaitForChild("Fleet")
local journey = player:WaitForChild("Journey")
local world = workspace:WaitForChild("LogisticsRegion")
for id in region.links do world:WaitForChild(id) end
for id in region.nodes do world:WaitForChild(id) end

local sequence = 0
local function send(action, target, value)
	sequence += 1
	request:FireServer(action, target, value, sequence)
end

local ctx = {gui=gui, player=player, world=world, region=region, tuning=tuning, fleet=fleet, journey=journey, known=known,
	freight=freight, ink=ink, teal=teal, gold=gold, send=send, assets={}, routes={}, catalog=shared:WaitForChild("Catalog")}
function ctx.discovery(id)
	return id == region.start.depot and 2 or journey:GetAttribute("D_" .. id) or 0
end
function ctx.travelAllowed(id)
	return journey:GetAttribute("T_" .. id) == true
end
function ctx.carts()
	local carts = fleet:GetChildren()
	table.sort(carts,function(a,b) return a:GetAttribute("Number") < b:GetAttribute("Number") end)
	return carts
end
for _,route in region.freight do
	ctx.routes[route.id] = route
	freight:WaitForChild(route.from):WaitForChild(route.cargo)
	freight:WaitForChild(route.to):WaitForChild(route.cargo)
end
freight:WaitForChild("Session")
freight:WaitForChild("Lifetime")
local objective = widget("Objective","",300,40,UDim2.new(0.5,0,0,27),true)
objective.TextWrapped, objective.TextSize = true,13
objective.BackgroundTransparency = 0.12
objective.Visible = false
local closeMap = widget("CloseMap","×",42,42,UDim2.fromOffset(32,26),true)
closeMap.TextSize = 24
local mapHistory = widget("MapHistory","Log",54,42,UDim2.fromOffset(87,26),true)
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
local vehicleMarkers = {}
ctx.hud = require(script.Parent:WaitForChild("Hud")).new(ctx,widget)
local menu = require(script.Parent:WaitForChild("Management")).new(ctx,widget)
local markers = {}
local selected
local pendingSelection
local alignment = "direct"
local strategic = false
local following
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
	local discovery = id and ctx.discovery(id) or 0
	if discovery == 0 then id = nil end
	detail.Visible = strategic and not following
	local link = id and region.links[id]
	local state = link and world[id]:GetAttribute("State")
	commission.Visible = strategic and state == "Available"
	for key, button in alignmentButtons do
		button.Visible = commission.Visible and link.alternate ~= nil
		button.BackgroundColor3 = key == alignment and gold or teal
		button.TextColor3 = key == alignment and ink or Color3.new(1, 1, 1)
	end
	showPreview(commission.Visible and id or nil)
	if not id then
		local hidden = 0
		for key in markers do
			if ctx.discovery(key) == 0 then hidden += 1 end
		end
		detail.Text = hidden > 0
			and ("%d places or roads still undiscovered\nBlue pins are known • green pins are explored"):format(hidden)
			or "All places and roads discovered\nBlue pins are known • green pins are explored"
		return
	end

	local markerData = markers[id]
	local info = markerData.info
	if link then
		local from = ctx.discovery(link.from) > 0 and region.nodes[link.from].name or "Undiscovered location"
		local to = ctx.discovery(link.to) > 0 and region.nodes[link.to].name or "Undiscovered location"
		info = markerData.title .. " • " .. from .. " → " .. to
	end
	if state == "Available" then
		local spec = tuning.roadAlignments[alignment]
		local points = table.clone(alignment == "western" and link.alternate or link.via)
		table.insert(points, region.nodes[link.to].pos)
		local distance = 0
		local from = region.nodes[link.from].pos
		for _, to in points do distance += (to - from).Magnitude from = to end
		local ox = tuning.vehicles.ox
		local a, b = Roads.path(region,world,link.from,{id})
		local before = Roads.seconds(tuning,ox.speed,a,b)
		local after = distance / (ox.speed*tuning.roadQuality.graded.speed)
		local impact = ""
		for _,route in region.freight do
			if ctx.discovery(route.id) == 0 or not table.find(route.links,id)
				or (route.requiresGrowth and not world[route.requiresGrowth]:GetAttribute("Expanded")) then continue end
			local points,segments = Roads.path(region,world,route.from,route.links)
			local travel = Roads.seconds(tuning,ox.speed,points,segments)
			local supply,demand = freight[route.from][route.cargo],freight[route.to][route.cargo]
			local _,nowTrip,_,net = Roads.estimate(tuning,ox,travel,supply,demand)
			local _,thenTrip,_,projected = Roads.estimate(tuning,ox,travel-before+after,supply,demand)
			impact = ("\n%s ox cycle ~%ds → %ds • %+.1f profit/min"):format(
				route.cargo,math.round(nowTrip),math.round(thenTrip),projected-net)
			break
		end
		detail.Text = ("%s • %s\n%d studs • %ds build • %d → %d slots"):format(
			info,spec.name,math.round(distance),tuning.roadQuality.graded.seconds,
			tuning.roadQuality.unimproved.capacity,tuning.roadQuality.graded.capacity) .. impact
		commission.Text = ("Build · %d credits"):format(spec.cost)
	elseif state == "Building" then
		local remaining = math.max(0, math.ceil((world[id]:GetAttribute("FinishAt") or 0) - workspace:GetServerTimeNow()))
		local saved = world[id]:GetAttribute("SavedSeconds") or 0
		local name = tuning.roadAlignments[world[id]:GetAttribute("Alignment") or "direct"].name
		detail.Text = string.format("%s\n%s · %ds left · %ds saved by help",
			info, name, remaining, math.floor(saved + 0.01))
	elseif not link and discovery == 1 then
		detail.Text = markerData.title .. " • Known\nVisit in person to explore the location."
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
		detail.Text = info .. (link and "  /  Open" or "")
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


local function marker(id,pos,title,label,info,route)
	local item = widget(id,label,route and 76 or 174,route and 30 or 44,UDim2.new(),true)
	item.TextSize = route and 12 or 14
	item.ZIndex = route and 1 or 2
	item.Visible = false
	item.Activated:Connect(function()
		if strategic and ctx.discovery(id) > 0 then
			selected = id
			pendingSelection = nil
			following = nil
			alignment = "direct"
			updateSelection()
		end
	end)
	markers[id] = {item=item,pos=pos,route=route,info=info,label=label,title=title}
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
	local size = gui.AbsoluteSize
	local compact = size.X < 700 or shortView()
	local touch = input.PreferredInput == Enum.PreferredInput.Touch
	ctx.hud:layout()
	menu:layout()
	local free = size.X - ctx.hud.width
	objective.Size = UDim2.fromOffset(math.clamp(free-20,140,308),44)
	objective.Position = UDim2.fromOffset(math.min(size.X/2,free-objective.Size.X.Offset/2),27)
	local mid = (size.X-85)/2
	detail.Size = UDim2.fromOffset(math.min(482,size.X-90),compact and 86 or 74)
	detail.Position = UDim2.new(0,mid,1,compact and -48 or -93)
	detail.TextSize = compact and 12 or 13
	detail.TextScaled = compact
	if not detail:FindFirstChildOfClass("UITextSizeConstraint") then
		Instance.new("UITextSizeConstraint",detail).MaxTextSize = 13
	end
	commission.Position = UDim2.new(0,mid,1,compact and -117 or -156)
	for key,button in alignmentButtons do
		button.Size = UDim2.fromOffset(math.min(126,mid-6),42)
		button.Position = UDim2.new(0,mid+(key=="direct" and -1 or 1)*(button.Size.X.Offset/2+3),1,compact and -164 or -204)
	end
	closeMap.Visible, mapHistory.Visible = strategic,strategic
	help.Text = touch and "Drag map to pan" or "Drag or WASD to pan  •  Wheel to zoom"
	help.Visible = strategic and not compact
	zoomIn.Visible, zoomOut.Visible = strategic and (touch or compact),strategic and (touch or compact)
	zoomIn.Position, zoomOut.Position = UDim2.fromOffset(32,77),UDim2.fromOffset(84,77)
	runToggle.Visible = touch and not ctx.page and not player:GetAttribute("RidingVehicle")
	runToggle.Size = UDim2.fromOffset(64,42)
	runToggle.Position = UDim2.new(0,42,0.30,0)
	for i,button in {returnButton,dismountButton,vehicleButton} do
		button.Size = UDim2.fromOffset(106,42)
		button.Position = UDim2.new(0.5,0,1,-30-(i-1)*46)
	end
	for _, data in markers do
		data.item.Size = UDim2.fromOffset(data.route and 72 or (compact and 112 or 160),42)
		data.item.TextSize = compact and 12 or 13
		data.item.TextWrapped = true
	end
end
ctx.resize = layout
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
input:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
for id,node in region.nodes do
	marker(id,node.pos+Vector3.yAxis*14,node.name,node.name.."\n"..node.role,node.name.."  /  "..node.role,false)
end
local survey = JourneyConfig.geography.survey
marker("survey",JourneyConfig.surveyPosition + Vector3.yAxis*8,survey.name,survey.name,survey.name.."  /  "..survey.kind,false)
for id,link in region.links do
	local pos = link.via[1]
	if link.bridgeSegment then pos = link.via[2]:Lerp(link.via[3],0.5) end
	marker(id,pos,link.name,"Trail",link.name,true)
	local function roadChanged()
		local state = world[id]:GetAttribute("State")
		markers[id].label = state == "Open" and "Graded" or state == "Building" and "Building" or "Trail"
		updateSelection()
	end
	world[id]:GetAttributeChangedSignal("State"):Connect(roadChanged)
	roadChanged()
end
journey.AttributeChanged:Connect(function(attribute)
	if not strategic or attribute:sub(1,2) ~= "D_" then return end
	if pendingSelection and attribute == "D_" .. pendingSelection and ctx.discovery(pendingSelection) > 0 then
		selected, pendingSelection = pendingSelection, nil
		center, height = markers[selected].pos, 320
	end
	updateSelection()
end)

local function setMode(enabled)
	if modeInitialized and strategic == enabled then return end
	modeInitialized = true
	setRun(false)
	touchRun = false
	strategic = enabled
	local camera = workspace.CurrentCamera
	detail.Visible = enabled
	if enabled then
		selected = nil
		previous = {camera.CFrame,camera.Focus,camera.CameraType,guiService.TouchControlsEnabled}
		center = Vector3.new(0, 10, shortView() and -40 or 0)
		height = math.clamp(560 * camera.ViewportSize.Y / math.max(1,camera.ViewportSize.X) + 125, 475, 760)
		camera.CameraType = Enum.CameraType.Scriptable
		guiService.TouchControlsEnabled = false
		actions:BindActionAtPriority("LogisticsPan",function()
			return Enum.ContextActionResult.Sink
		end,false,4000,keys.W,keys.A,keys.S,keys.D,keys.Space,keys.Up,keys.Down,keys.Left,keys.Right)
	elseif previous then
		for _, markerData in markers do markerData.item.Visible = false end
		for _, marker in vehicleMarkers do marker.button.Visible = false end
		playerMarker.Visible = false
		actions:UnbindAction("LogisticsPan")
		guiService.TouchControlsEnabled = previous[4]
		camera.CFrame = previous[1]
		camera.Focus = previous[2]
		camera.CameraType = previous[3]
	end
	layout()
	updateSelection()
end

function ctx.open(page,id)
	if not world.Parent then return end
	if page == "Travel" and region.nodes[id] and not ctx.travelAllowed(id) then return end
	ctx.page = if page == "Travel" then nil else page
	following = nil
	pendingSelection = nil
	setMode(page == "Map")
	if page == "Map" then
		following = id and fleet:FindFirstChild(id)
		selected = id and markers[id] and ctx.discovery(id) > 0 and id or nil
		pendingSelection = id and markers[id] and not selected and id or nil
		alignment = "direct"
		if selected then
			center = markers[id].pos
			height = 320
		end
		if following then height = 145 end
		updateSelection()
	end
	menu:show(ctx.page,id)
	ctx.hud:refresh()
	if ctx.refreshObjective then ctx.refreshObjective() end
	layout()
	if page == "Travel" then send("Travel",id) end
end
function ctx.toggle(page)
	if ctx.page == page then ctx.open(nil) else ctx.open(page) end
end
mapHistory.Activated:Connect(function() ctx.open("MapLog") end)
closeMap.Activated:Connect(function() ctx.open(nil) end)
ctx.refreshObjective = require(script.Parent:WaitForChild("JourneyUI")).bind(ctx,objective)
ctx.open(nil)
require(script.Parent:WaitForChild("WorldAssets")).new(ctx)
require(script.Parent:WaitForChild("WeatherView")).start(ctx)
require(script.Parent:WaitForChild("CompanionView")).start(ctx)
local hud = ctx.hud
local firstDeliveryShown = (player:GetAttribute("DeliveredUnits") or 0) > 0
request.OnClientEvent:Connect(function(message)
	hud:push(message)
end)
milestone.OnClientEvent:Connect(function(message,kind,id,target)
	if kind == "dispatch" then ctx.open("Dispatch")
	elseif kind == "unlock" then hud:push(message,"Vehicles")
	elseif kind == "technology" then hud:push(message,"Technology")
	elseif kind == "road" then hud:push(message,"Map",id)
	elseif kind == "npc" then ctx.open("NPC",id)
	elseif kind == "journeyLink" then ctx.open(id,target)
	elseif kind == "discovery" then hud:push(message,"Map",id)
	elseif kind == "achievement" then hud:push(message)
	elseif kind == "service" then hud:push(message,"Routes",id)
	elseif kind == "town" then hud:push(message,"Routes",id == "kingston" and "grain_to_kingston" or "grain_shortcut")
	elseif kind == "finance" then hud:push(message,"Finances")
	elseif kind == "funds" then hud:push(message,"Finances",id,kind)
	else hud:push(message,"Vehicles",id,kind) end
end)
delivery.OnClientEvent:Connect(function(quantity,cargo,payment,reward,repaid)
	if reward then
		hud:push(("Contract complete • +%d bonus\nRivercross grain service established"):format(reward),"Routes","grain_shortcut")
	elseif not firstDeliveryShown or repaid > 0 then
		hud:push(("%d %s delivered • +%d credits"):format(quantity,cargo,payment)
			.. (repaid > 0 and " • Repaid " .. repaid or ""))
	end
	firstDeliveryShown = true
end)
for id,link in region.links do
	local road = world[id]
	if ctx.discovery(id) > 0 and (road:GetAttribute("Assigned") or 0) > Roads.capacity(tuning,road) then
		hud:push(link.name .. " over limit. Existing assignments kept.","Routes")
	end
end
runToggle.Activated:Connect(function()
	if strategic or player:GetAttribute("RidingVehicle") then return end
	touchRun = not touchRun
	setRun(touchRun)
end)
headquartersButton.Activated:Connect(function() send("OpenDispatch") end)
returnButton.Activated:Connect(function()
	ctx.open(nil)
	send("ReturnHQ")
end)
dismountButton.Activated:Connect(function() send("Dismount") end)
local nearbyVehicle
vehicleButton.Activated:Connect(function()
	ctx.open("Vehicles",player:GetAttribute("RidingVehicle") or nearbyVehicle)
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
actions:BindActionAtPriority("LogisticsRun", function(_, state, event)
	if state == Enum.UserInputState.Begin and not strategic and not input:GetFocusedTextBox() then
		setRun(true)
	elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
		local other = event.KeyCode == keys.LeftShift and keys.RightShift or keys.LeftShift
		if not input:IsKeyDown(other) then setRun(false) end
	end
	return input:GetFocusedTextBox() and Enum.ContextActionResult.Pass or Enum.ContextActionResult.Sink
end, false, 4000, keys.LeftShift, keys.RightShift)
local drag
input.InputBegan:Connect(function(event, processed)
	if strategic and not processed and not drag
		and (event.UserInputType == Enum.UserInputType.Touch or event.UserInputType == Enum.UserInputType.MouseButton1) then
		drag = event
	end
end)
input.InputChanged:Connect(function(event, processed)
	if not strategic then return end
	if not processed and event.UserInputType == Enum.UserInputType.MouseWheel then
		zoom(event.Position.Z)
	elseif drag and (event == drag or (drag.UserInputType == Enum.UserInputType.MouseButton1
		and event.UserInputType == Enum.UserInputType.MouseMovement)) then
		local scale = height * 1.4 / math.max(1,workspace.CurrentCamera.ViewportSize.Y)
		pendingSelection = nil
		if following then
			following = nil
			updateSelection()
		end
		center -= Vector3.new(event.Delta.X, 0, event.Delta.Y) * scale
	end
end)
input.InputEnded:Connect(function(event)
	if event == drag then drag = nil end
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
	hud.clock.Text = shown
	if time() < nextRefresh then return end
	nextRefresh = time() + 0.5
	hud:refresh()
	menu:refresh()
	if strategic and selected then updateSelection() end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local rider = player:GetAttribute("RidingVehicle")
	nearbyVehicle = nil
	local hq = world[region.start.depot]:FindFirstChild("Headquarters")
	local delta = root and hq and root.Position - hq.DispatchMap.Position
	if delta and delta.Magnitude < 55 then menu.board:refreshWall() end
	ctx.nearDispatch = delta ~= nil and delta ~= false
		and math.abs(delta.X) < 11.6 and delta.Z > -6.5 and delta.Z < 14.4 and math.abs(delta.Y) < 7
	headquartersButton.Visible = not ctx.page and ctx.nearDispatch
	if ctx.refreshObjective then ctx.refreshObjective() end
	local nearest = tuning.avatar.interactionRange
	for cart,asset in ctx.assets do
		local icon = vehicleMarkers[cart]
		if not icon then
			local button = widget("Map_" .. cart.Name,tostring(cart:GetAttribute("Number")),32,32,UDim2.new(),true)
			button.ZIndex, button.Visible = 3,false
			button.Activated:Connect(function() ctx.open("Vehicles",cart.Name) end)
			icon = {button = button,asset = asset}
			vehicleMarkers[cart] = icon
		end
		icon.button.BackgroundColor3 = cart:GetAttribute("Status") == "Disrupted" and Color3.fromHex("9E4F28") or ink
		local distance = root and (root.Position-asset:GetPivot().Position).Magnitude
		if distance and distance <= nearest then nearest, nearbyVehicle = distance,cart.Name end
	end
	runToggle.Visible = input.PreferredInput == Enum.PreferredInput.Touch and not ctx.page and not rider
	returnButton.Visible = not ctx.page and player:GetAttribute("ReturnAvailable") == true
	dismountButton.Visible = not ctx.page and rider ~= nil
	vehicleButton.Visible = not ctx.page and (rider ~= nil or nearbyVehicle ~= nil)
	vehicleButton.Position = UDim2.new(0.5,0,1,rider and -122 or (returnButton.Visible or headquartersButton.Visible) and -76 or -30)
	headquartersButton.Visible = headquartersButton.Visible and not returnButton.Visible
end)
run:BindToRenderStep("LogisticsView",Enum.RenderPriority.Camera.Value+1,function(dt)
	if not world.Parent or not strategic then return end
	local camera = workspace.CurrentCamera
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not input:GetFocusedTextBox() then
		local move = Vector3.new(held(keys.D,keys.Right)-held(keys.A,keys.Left),0,
			held(keys.S,keys.Down)-held(keys.W,keys.Up))
		if move.Magnitude > 0 then
			pendingSelection = nil
			if following then
				following = nil
				updateSelection()
			end
		end
		if following and ctx.assets[following] then center = ctx.assets[following]:GetPivot().Position end
		center += move * height * dt * 0.65
		center = Vector3.new(math.clamp(center.X,-325,325),10,math.clamp(center.Z,-230,230))
	end
	camera.CFrame = CFrame.lookAt(center+Vector3.yAxis*height,center,-Vector3.zAxis)
	camera.Focus = CFrame.new(center)
	if root then
		local point, visible = camera:WorldToScreenPoint(root.Position + Vector3.yAxis*4)
		playerMarker.Visible = visible
		playerMarker.Position = UDim2.fromOffset(point.X, point.Y)
		local facing = root.CFrame.LookVector
		playerMarker.Rotation = math.deg(math.atan2(facing.X, -facing.Z))
	else
		playerMarker.Visible = false
	end
	for id,m in markers do
		local point,visible = camera:WorldToScreenPoint(m.pos)
		local item = m.item
		local discovery = ctx.discovery(id)
		item.Visible = visible and discovery > 0
		if item.Visible then
			item.Position = UDim2.fromOffset(point.X,point.Y)
			item.Text = m.route and m.label or (discovery == 1 and m.title or m.label)
			item.BackgroundColor3 = selected == id and gold or (discovery == 1 and known or teal)
			item.TextColor3 = selected == id and ink or Color3.new(1,1,1)
		end
	end
	for _, marker in vehicleMarkers do
		local point, visible = camera:WorldToScreenPoint(marker.asset:GetPivot().Position + Vector3.yAxis*5)
		marker.button.Visible = visible
		marker.button.Position = UDim2.fromOffset(point.X, point.Y)
	end
end)
