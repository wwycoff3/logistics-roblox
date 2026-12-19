local Players = game:GetService("Players")
local input = game:GetService("UserInputService")
local actions = game:GetService("ContextActionService")
local run = game:GetService("RunService")
local player = Players.LocalPlayer
local region = require(game.ReplicatedStorage.LogisticsShared:WaitForChild("Region"))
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
local detail = widget("Selection","",440,40,UDim2.new(0.5,0,1,-78))
local help = widget("Controls","WASD   Pan     /     Wheel   Zoom     /     Click a marker",408,34,UDim2.new(0.5,0,1,-33))
local markers = {}
local selected
local strategic = false
local center = Vector3.new(0,10,0)
local height = 500
local previous
local keys = Enum.KeyCode

local function marker(id,pos,label,info,route)
	local item = widget(id,label,route and 76 or 174,route and 30 or 44,UDim2.new(),true)
	item.TextSize = route and 12 or 14
	item.ZIndex = route and 1 or 2
	item.Visible = false
	item.Activated:Connect(function()
		if strategic then
			selected = id
			detail.Text = info
		end
	end)
	markers[id] = {item=item,pos=pos,route=route}
end
for id,node in region.nodes do
	marker(id,node.pos+Vector3.yAxis*14,node.name.."\n"..node.role,node.name.."  /  "..node.role,false)
end
for id,link in region.links do
	local endpoints = region.nodes[link.from].name.."  -  "..region.nodes[link.to].name
	local pos = link.via[1]
	if link.bridgeSegment then pos = link.via[2]:Lerp(link.via[3],0.5) end
	marker(id,pos,link.planned and "Future" or (link.bridgeSegment and "Bridge" or "Road"),
		endpoints..(link.planned and "  /  Planned" or "  /  Open"),true)
end

local function setMode(enabled)
	strategic = enabled
	local camera = workspace.CurrentCamera
	toggle.Text = enabled and "Explore  [M]" or "Map  [M]"
	help.Visible = enabled
	detail.Visible = enabled
	if enabled then
		detail.Text = "Future road     /     Gold: main     •     White: alternate"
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
	if strategic then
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
		item.BackgroundColor3 = (active or id=="grain") and gold or (m.route and ink or teal)
		item.TextColor3 = (active or id=="grain") and ink or Color3.new(1,1,1)
	end
end)
