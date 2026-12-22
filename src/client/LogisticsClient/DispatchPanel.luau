local JourneyConfig = require(game:GetService("ReplicatedStorage").LogisticsShared.JourneyConfig)
local Region = require(game:GetService("ReplicatedStorage").LogisticsShared.Region)

local Dispatch = {}
Dispatch.__index = Dispatch

local function project(pos, regionId)
	local valley, mountain = Region.regions.starting, Region.regions.mountain
	local area = regionId and Region.regions[regionId]
	local minimum = area and area.min or valley.min:Min(mountain.min)
	local maximum = area and area.max or valley.max:Max(mountain.max)
	return Vector2.new(0.04 + 0.92*(pos.X-minimum.X)/(maximum.X-minimum.X),
		0.08 + 0.84*(pos.Z-minimum.Z)/(maximum.Z-minimum.Z))
end

local function inRegion(ctx, id, regionId)
	return not regionId or (ctx.region.nodes[id] and (ctx.region.nodes[id].region or "starting") == regionId)
end

local function includesRoute(ctx, route, regionId)
	return route and (inRegion(ctx, route.from, regionId) or inRegion(ctx, route.to, regionId))
end

local function pin(ctx,map,label,pos,page,id)
	local item = Instance.new("TextButton")
	item.Name, item.Text = id,label
	item.Size = UDim2.fromOffset(30,30)
	item.AnchorPoint = Vector2.new(0.5,0.5)
	item.Position = UDim2.fromScale(pos.X,pos.Y)
	item.TextSize, item.Font = 12,Enum.Font.GothamBold
	item.BackgroundColor3, item.TextColor3 = ctx.teal,Color3.new(1,1,1)
	item.ZIndex, item.Parent = 3,map
	item.Visible = false
	Instance.new("UICorner",item)
	item.Activated:Connect(function() ctx.open(page,id) end)
	return item
end

local function makeMap(ctx,parent)
	local map = Instance.new("Frame")
	map.Name, map.LayoutOrder = "OperationsMap",2
	map.Size, map.BackgroundColor3 = UDim2.new(1,-7,0,180),Color3.fromHex("EBD9A8")
	map.ClipsDescendants = true
	map.Parent = parent
	Instance.new("UICorner",map)
	local river = Instance.new("Frame")
	river.BorderSizePixel = 0
	local riverWest = project(Vector3.new(90,0,0)).X
	local riverEast = project(Vector3.new(120,0,0)).X
	river.Size,river.Position = UDim2.fromScale(riverEast-riverWest,1),UDim2.fromScale(riverWest,0)
	river.BackgroundColor3, river.Parent = Color3.fromHex("4F9EB9"),map
	local labels = {depot="HQ",rivercross="RC",kingston="K",mill="M",mine="I",farm="F",
		highridge="HR",northmine="N",quarry="Q",ridge_depot="RD"}
	local locations = {}
	for id,node in ctx.region.nodes do
		locations[id] = pin(ctx,map,labels[id],project(node.pos),"Map",id)
	end
	locations.survey = pin(ctx,map,"S",project(JourneyConfig.surveyPosition),"Map","survey")
	local overlook = JourneyConfig.geography.ridge_overlook
	locations.ridge_overlook = pin(ctx,map,"O",project(overlook.position),"Map","ridge_overlook")
	return {frame = map, river = river, locations = locations, links = {}, dots = {}}
end

local function update(ctx,board,regionId)
	if board.regionId ~= regionId then
		for _, parts in board.links do
			for _, segment in parts.lines do segment.part:Destroy() end
		end
		table.clear(board.links)
		board.regionId = regionId
	end
	board.river.Visible = not regionId
	for id,item in board.locations do
		local discovery = ctx.discovery(id)
		local spec = JourneyConfig.geography[id]
		local belongs = inRegion(ctx,id,regionId) or (spec and spec.parent == regionId)
		item.Visible = discovery > 0 and belongs
		if item.Visible then
			local position = ctx.region.nodes[id] and ctx.region.nodes[id].pos or (spec and spec.position)
				or JourneyConfig.surveyPosition
			local point = project(position,regionId)
			item.Position = UDim2.fromScale(point.X,point.Y)
		end
		item.BackgroundColor3 = discovery == 1 and ctx.known or ctx.teal
	end
	for id,link in ctx.region.links do
		if ctx.discovery(id) == 0 or not includesRoute(ctx,link,regionId) then continue end
		local road = ctx.world[id]
		local alignment = road:GetAttribute("Alignment") or "direct"
		local parts = board.links[id]
		if not parts or parts.alignment ~= alignment then
			if parts then for _,line in parts.lines do line.part:Destroy() end end
			parts = {alignment = alignment,lines = {}}
			board.links[id] = parts
			local points = table.clone(alignment == "western" and link.alternate or link.via)
			table.insert(points,ctx.region.nodes[link.to].pos)
			local a = project(ctx.region.nodes[link.from].pos,regionId)
			for _,pos in points do
				local b = project(pos,regionId)
				local line = Instance.new("Frame")
				line.AnchorPoint, line.BorderSizePixel = Vector2.new(0.5,0.5),0
				line.Position = UDim2.fromScale((a.X+b.X)/2,(a.Y+b.Y)/2)
				line.Parent = board.frame
				table.insert(parts.lines,{part=line,delta=b-a})
				a = b
			end
		end
		for _,segment in parts.lines do
			local line = segment.part
			local delta = segment.delta * board.frame.AbsoluteSize
			local quality = road:GetAttribute("Quality")
			line.Size = UDim2.fromOffset(delta.Magnitude+1,quality == "gravel" and 8 or quality == "graded" and 6 or 3)
			line.Rotation = math.deg(math.atan2(delta.Y,delta.X))
			line.BackgroundColor3 = road:GetAttribute("State") == "Building" and Color3.fromHex("C15928")
				or (road:GetAttribute("Assigned") or 0) > 0 and ctx.teal or Color3.fromHex("95714E")
		end
	end
	for cart,asset in ctx.assets do
		local point = project(asset:GetPivot().Position,regionId)
		local dot = board.dots[cart]
		if cart:GetAttribute("CaravanLeaderId") or point.X < 0 or point.X > 1 or point.Y < 0 or point.Y > 1 then
			if dot then dot.Visible = false end
			continue
		end
		if not dot then
			dot = pin(ctx,board.frame,"",point,"Vehicles",cart.Name)
			dot.Size, dot.ZIndex = UDim2.fromOffset(18,18),4
			board.dots[cart] = dot
		end
		dot.Text = tostring(cart:GetAttribute("Number"))
		dot.Visible = true
		dot.BackgroundColor3 = cart:GetAttribute("Status") == "Disrupted" and Color3.fromHex("BB412D") or ctx.ink
		-- Offset markers at yards so the place pins remain tappable.
		local offset = 0
		for id,node in ctx.region.nodes do
			if ctx.discovery(id) == 0 then continue end
			local delta = (point-project(node.pos,regionId))*board.frame.AbsoluteSize
			if delta.Magnitude < 20 then
				offset = (point.Y > 0.82 and -1 or 1)*(20-delta.Magnitude)
				break
			end
		end
		dot.Position = UDim2.new(point.X,0,point.Y,offset)
	end
	for cart,dot in board.dots do
		if not ctx.assets[cart] then
			dot:Destroy()
			board.dots[cart] = nil
		end
	end
end

function Dispatch.new(ctx,scroll)
	local board = makeMap(ctx,scroll)
	local panel = Instance.new("SurfaceGui")
	panel.Name, panel.Face = "Operations",Enum.NormalId.Back
	panel.CanvasSize, panel.LightInfluence = Vector2.new(760,360),0
	panel.Adornee, panel.Active, panel.ResetOnSpawn = ctx.world[ctx.region.start.depot].Headquarters["Back wall"],true,false
	panel.Parent = ctx.gui.Parent
	local wall = makeMap(ctx,panel)
	wall.frame.Size, wall.frame.Position = UDim2.fromOffset(405,240),UDim2.fromOffset(30,40)
	local summary = Instance.new("TextLabel")
	summary.Size, summary.Position = UDim2.fromOffset(285,240),UDim2.fromOffset(440,40)
	summary.BackgroundColor3, summary.TextColor3 = ctx.ink,ctx.gold
	summary.TextWrapped, summary.TextSize, summary.Font = true,20,Enum.Font.GothamBold
	summary.Parent = panel
	return setmetatable({ctx=ctx, board=board, map=board.frame, wall=wall, summary=summary},Dispatch)
end

function Dispatch:status(regionId)
	local ctx = self.ctx
	local active,idle,disrupted,projects,count = 0,0,0,0,0
	local services = {}
	for _,cart in ctx.fleet:GetChildren() do
		if cart:GetAttribute("CaravanLeaderId") then continue end
		local state, route = cart:GetAttribute("Status"),cart:GetAttribute("RouteId")
		if regionId and not (includesRoute(ctx,ctx.routes[route],regionId)
			or (not route and inRegion(ctx,cart:GetAttribute("RedeployTo") or cart:GetAttribute("Node"),regionId))) then continue end
		if state == "Idle" or state == "Paused" then idle += 1
		elseif state == "Disrupted" or state == "Repairing" then disrupted += 1
		else active += 1 end
		if route and state ~= "Paused" and not services[route] then
			services[route] = true
			count += 1
		end
	end
	for id, link in ctx.region.links do
		if includesRoute(ctx,link,regionId) and ctx.world[id]:GetAttribute("State") == "Building" then projects += 1 end
	end
	local a = ctx.player:GetAttributes()
	if regionId then
		return ("%s\n%s\n%d active services • %d units in operation\n%d disrupted • %d idle/paused\n%d road projects • %d company credits available"):format(
			a.CompanyName, ctx.region.regions[regionId].name, count, active, disrupted, idle, projects, a.AvailableCredits)
	end
	return ("%s\n%d available credits\nFreight %d   •   Op. profit %d\n%d routes   •   %d active units\n%d disrupted   •   %d idle/paused\n%d road projects"):format(
		a.CompanyName,a.AvailableCredits,a.FreightRevenue,a.OperatingProfit,count,active,disrupted,idle,projects)
end

function Dispatch:refreshWall()
	update(self.ctx,self.wall)
	self.summary.Text = self:status()
end

function Dispatch:refresh(menu,regionId)
	local ctx = self.ctx
	local title = regionId and ctx.region.regions[regionId].name or "Network"
	menu:heading("BoardTitle",title:upper() .. "   •   Tap a town or vehicle number")
	menu.index += 1
	update(ctx,self.board,regionId)
	menu:row("CompanySummary",self:status(regionId))
	menu:row("Legend","Blue pins are known. Green pins are explored. Teal lines carry assignments. Thicker lines mark graded and gravel roads. Orange marks road work.")
	if regionId then
		menu:row("LocalMap","Open " .. title .. " map",function() ctx.open("Map",regionId) end)
	end
	menu:row("StrategicMap","Open regional map",function() ctx.open("Map","regions") end)
	if regionId and ctx.player:GetAttribute("RegionalDepotReady") then
		menu:row("TravelHeadquarters","Fast travel to headquarters",function()
			ctx.open(nil)
			ctx.send("Travel",ctx.region.start.depot)
		end)
	end
	local depot, canBuild = ctx.regionalDepot()
	if depot then
		local site = ctx.tuning.regionalDepot.id
		menu:row("RegionalDepot","Ridge Depot • " .. depot,function() ctx.open("Map",site) end)
		if canBuild then
			menu:row("BuildRegionalDepot","Build Ridge Depot",function() ctx.send("BuildDepot",site) end)
		elseif ctx.travelAllowed(site) and not regionId then
			menu:row("TravelRegionalDepot","Fast travel to Ridge Depot",function() ctx.open("Travel",site) end)
		end
	end
	if not regionId and ctx.discovery("grain_to_kingston") > 0 then
		menu:row("Market",ctx.world.kingston:GetAttribute("Expanded") and "Kingston now accepts grain  →  Routes"
			or "Grow Kingston to open grain demand  →  Routes",function() ctx.open("Routes","grain_to_kingston") end)
	end
	local locked = 0
	for _,id in JourneyConfig.towns do
		if ctx.travelAllowed(id) then
			menu:row("Travel_"..id,"Fast travel to " .. ctx.region.nodes[id].name,function() ctx.open("Travel",id) end)
		else
			locked += 1
			if ctx.discovery(id) > 0 then
				menu:row("TravelLocked_"..id,"Explore " .. ctx.region.nodes[id].name .. " to unlock fast travel")
			end
		end
	end
	if locked > 0 then menu:row("TravelHint","Visit towns in person to unlock them. Depart from HQ, an explored town's return post, or Ridge Depot.") end
	for _,cart in ctx.carts() do
		if cart:GetAttribute("CaravanLeaderId") then continue end
		local route = ctx.routes[cart:GetAttribute("RouteId")]
		if regionId and not (includesRoute(ctx,route,regionId)
			or (not route and inRegion(ctx,cart:GetAttribute("RedeployTo") or cart:GetAttribute("Node"),regionId))) then continue end
		local service = if not route then "Unassigned"
			elseif ctx.discovery(route.id) > 0 then route.cargo .. " → " .. ctx.region.nodes[route.to].name
			else "Assigned"
		local caravanSize = cart:GetAttribute("CaravanSize")
		if caravanSize then service ..= (" • %d vehicles"):format(caravanSize) end
		menu:row("Visit_"..cart.Name,("%d   •   %s   •   %s\n%s"):format(cart:GetAttribute("Number"),cart:GetAttribute("Callsign"),
			cart:GetAttribute("Status"),service),
			function() ctx.open("Vehicles",cart.Name) end)
	end
	if regionId then
		for _, page in {"Routes", "Vehicles", "Finances", "Technology"} do
			menu:row("Office_" .. page, page, function() ctx.open(page) end)
		end
	end
	menu:row("RenameHQ","Rename company",function() ctx.open("Rename","company") end)
end

return Dispatch
