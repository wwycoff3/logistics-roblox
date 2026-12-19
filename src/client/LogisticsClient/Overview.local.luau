local Players = game:GetService("Players")
local input = game:GetService("UserInputService")
local actions = game:GetService("ContextActionService")
local run = game:GetService("RunService")
local player = Players.LocalPlayer
local shared = game:GetService("ReplicatedStorage"):WaitForChild("LogisticsShared")
local region = require(shared:WaitForChild("Region"))
local tuning = require(shared:WaitForChild("Tuning"))
local request = shared:WaitForChild("CompanyRequest")
local world = workspace:WaitForChild("LogisticsRegion")
for id in region.links do world:WaitForChild(id) end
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

local hud = widget("Company","",360,40,UDim2.new(0.5,0,0,27))
local function refresh()
	hud.Text = string.format("%s credits    |    Era  %s    |    Fleet  %s",
		player:GetAttribute("Treasury") or "...",player:GetAttribute("Era") or "...",
		player:GetAttribute("FleetCount") or "...")
end
for _,key in {"Treasury","Era","FleetCount"} do
	player:GetAttributeChangedSignal(key):Connect(refresh)
end
refresh()

local toggle = widget("Mode","Map  [M]",124,42,UDim2.new(1,-76,1,-34),true)
local detail = widget("Selection","",482,48,UDim2.new(0.5,0,1,-82))
detail.TextWrapped = true
local help = widget("Controls","WASD   Pan     /     Wheel   Zoom     /     Click a marker",408,34,UDim2.new(0.5,0,1,-33))
local commission = widget("Commission","Commission road",164,36,UDim2.new(0.5,0,1,-132),true)
commission.Visible = false
local feedback = widget("CompanyMessage","",380,36,UDim2.new(0.5,0,0,73))
feedback.TextWrapped = true
feedback.Visible = false
local fleetToggle = widget("FleetToggle","Fleet",108,38,UDim2.new(1,-68,0,27),true)
local fleetPanel = require(script.Parent:WaitForChild("FleetPanel")).mount(
	gui, player, region, tuning, request, world, {ink = ink, teal = teal, gold = gold}
)
fleetToggle.Activated:Connect(function()
	fleetPanel.Visible = not fleetPanel.Visible
	fleetToggle.Text = fleetPanel.Visible and "Close fleet" or "Fleet"
end)
local feedbackUntil = 0
request.OnClientEvent:Connect(function(message)
	feedback.Text = message
	feedback.Visible = true
	feedbackUntil = time() + 4
end)
local markers = {}
local selected
local strategic = false
local center = Vector3.new(0,10,0)
local height = 500
local previous
local keys = Enum.KeyCode
local preview = Instance.new("Folder")
preview.Name = "RoadPreview"
local previewId

local function showPreview(id)
	if previewId == id then return end
	previewId = id
	preview:ClearAllChildren()
	preview.Parent = id and workspace or nil
	if not id then return end

	local link = region.links[id]
	local points = table.clone(link.via)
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
		part.Color = gold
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
	local link = id and region.links[id]
	local planned = link and link.planned
	local state = planned and world[id]:GetAttribute("State")
	commission.Visible = state == "Available"
	showPreview(state == "Available" and id or nil)
	if not id then return end

	local markerData = markers[id]
	if state == "Available" then
		detail.Text = string.format("%s\nGold alignment  /  %d credits  /  %d seconds",
			markerData.info, tuning.roadCost, tuning.roadBuildSeconds)
	elseif state == "Building" then
		local remaining = math.max(0, math.ceil((world[id]:GetAttribute("FinishAt") or 0) - workspace:GetServerTimeNow()))
		local saved = world[id]:GetAttribute("SavedSeconds") or 0
		detail.Text = string.format("%s\nBuilding  /  %ds left  /  %ds saved by help",
			markerData.info, remaining, math.floor(saved + 0.01))
	else
		detail.Text = markerData.info .. (link and "  /  Open" or "")
	end
end

commission.Activated:Connect(function()
	if strategic and commission.Visible then request:FireServer("Commission", selected) end
end)

local function marker(id,pos,label,info,route)
	local item = widget(id,label,route and 76 or 174,route and 30 or 44,UDim2.new(),true)
	item.TextSize = route and 12 or 14
	item.ZIndex = route and 1 or 2
	item.Visible = false
	item.Activated:Connect(function()
		if strategic then
			selected = id
			updateSelection()
		end
	end)
	markers[id] = {item=item,pos=pos,route=route,info=info}
end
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
	strategic = enabled
	local camera = workspace.CurrentCamera
	toggle.Text = enabled and "Explore  [M]" or "Map  [M]"
	help.Visible = enabled
	detail.Visible = enabled
	if enabled then
		detail.Text = "Select a road or location     /     Gold: buildable     /     White: surveyed alternate"
		selected = nil
		previous = {camera.CFrame,camera.Focus,camera.CameraType}
		center = Vector3.new(0,10,0)
		height = math.clamp(560*camera.ViewportSize.Y/camera.ViewportSize.X+125,400,760)
		camera.CameraType = Enum.CameraType.Scriptable
		actions:BindActionAtPriority("LogisticsPan",function()
			return Enum.ContextActionResult.Sink
		end,false,4000,keys.W,keys.A,keys.S,keys.D,keys.Space,keys.Up,keys.Down,keys.Left,keys.Right)
	elseif previous then
		actions:UnbindAction("LogisticsPan")
		camera.CFrame = previous[1]
		camera.Focus = previous[2]
		camera.CameraType = previous[3]
	end
	updateSelection()
end

setMode(false)
toggle.Activated:Connect(function() setMode(not strategic) end)
input.InputBegan:Connect(function(event,used)
	if not used and event.KeyCode == keys.M then setMode(not strategic) end
end)
input.InputChanged:Connect(function(event)
	if strategic and event.UserInputType == Enum.UserInputType.MouseWheel then
		height = math.clamp(height * 0.87^event.Position.Z,120,800)
	end
end)
local function held(key)
	return input:IsKeyDown(key) and 1 or 0
end
run:BindToRenderStep("LogisticsView",Enum.RenderPriority.Camera.Value+1,function(dt)
	local camera = workspace.CurrentCamera
	if feedback.Visible and time() >= feedbackUntil then feedback.Visible = false end
	if strategic then
		if selected and region.links[selected] and world[selected]:GetAttribute("State") == "Building" then
			updateSelection()
		end
		if not input:GetFocusedTextBox() then
			local move = Vector3.new(held(keys.D)-held(keys.A),0,held(keys.S)-held(keys.W))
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
end)
