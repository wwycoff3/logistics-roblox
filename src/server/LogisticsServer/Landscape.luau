local V = Vector3.new
local JourneyConfig = require(game.ReplicatedStorage.LogisticsShared.JourneyConfig)
local wood, dark, cream = "995735", "523935", "FFE6AC"
local function block(parent, name, pos, size, color, rotation, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Color3.fromHex(color)
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = CFrame.new(pos) * (rotation or CFrame.identity)
	p.Parent = parent
	return p
end

local function model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

local function signText(part, text, face)
	local board = Instance.new("SurfaceGui")
	board.Name, board.Face = "Sign", face or Enum.NormalId.Back
	board.SizingMode, board.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 42
	board.LightInfluence, board.MaxDistance, board.Parent = 0.15, 145, part
	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(0.93,0.80)
	title.Position = UDim2.fromScale(0.035,0.1)
	title.BackgroundColor3, title.TextColor3 = Color3.fromHex("163344"),Color3.fromHex(cream)
	title.BorderSizePixel, title.TextScaled = 0,true
	title.Font, title.Text, title.Parent = Enum.Font.GothamBold,text,board
end

local function plaque(parent, position, text)
	local part = block(parent,"Nameplate",position,V(16,2.6,0.3),"E5A94D")
	part.CanCollide = false
	signText(part,text)
end

local function house(parent, pos, color, roof, name)
	block(parent,"Walls",pos+V(0,6,0),V(18,12,14),color)
	for _,s in {-1,1} do
		block(parent,"Roof",pos+V(s*5,14,0),V(12,1.5,17),roof,CFrame.Angles(0,0,-s*0.42))
		block(parent,"Window",pos+V(s*5,7,7),V(3,4,0.4),"47748A")
	end
	block(parent,"Loft",pos+V(0,13,0),V(9,3,14),color)
	block(parent,"Door",pos+V(0,4,7),V(4,8,0.6),dark)
	if name then plaque(parent,pos+V(0,10.45,7.16),name) end
	block(parent,"Chimney",pos+V(6,15,-3),V(3,7,3),wood)
end

local function cart(parent, pos)
	local m = model(parent,"cart_01")
	local function piece(name,x,y,z,w,h,d,c,rot,shape)
		return block(m,name,pos+V(x,y,z),V(w,h,d),c,rot,shape)
	end
	piece("Bed",0,2,0,6,1,8,wood)
	for _,s in {-1,1} do
		piece("Wheel",s*3.3,2,0,0.7,4,4,dark,nil,Enum.PartType.Cylinder)
		piece("Hub",s*3.7,2,0,0.4,1,1,cream,nil,Enum.PartType.Cylinder)
		for j=1,3 do piece("Plank",s*2.8,2+j,0,0.45,0.85,8,"D08B44") end
		piece("Shaft",s*2,2.5,-7,0.4,0.4,9,wood)
		for _,z in {-7,-10} do piece("Hoof",s,1.2,z,0.8,2.4,0.8,dark) end
		piece("Horn",s*1.65,5,-12,1.8,0.55,0.6,cream,CFrame.Angles(0,0,s*0.55))
		piece("Eye",s*0.75,4.3,-13,0.3,0.3,0.3,dark)
	end
	piece("Ox",0,3.4,-8.5,3.4,3,5,"AD6036")
	piece("Yoke",0,4.7,-10,5,0.6,1,dark)
	piece("Head",0,4,-12,2.7,2.5,2,wood)
	piece("Muzzle",0,3.4,-13,2,1,1,"EAB384")
	m.WorldPivot = CFrame.new(pos)
end

local Landscape = {}

local function label(part, name, size, offset, distance)
	local board = Instance.new("BillboardGui")
	board.Name = name
	board.Size = UDim2.fromOffset(size.X, size.Y)
	board.StudsOffsetWorldSpace = offset
	board.MaxDistance = distance
	board.Parent = part
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundColor3 = Color3.fromHex("163344")
	text.BackgroundTransparency = 0.18
	text.TextColor3 = Color3.new(1, 1, 1)
	text.Font = Enum.Font.GothamBold
	text.TextSize = 13
	text.TextWrapped = true
	text.Parent = board
	Instance.new("UICorner", text)
	return text
end

function Landscape.vehicleIndicator(vehicle)
	local part = vehicle:FindFirstChildWhichIsA("BasePart")
	return label(part, "VehicleStatus", Vector2.new(158, 38), V(0,7,0), 78)
end

function Landscape.updateVehicleIndicator(text, status, name)
	text.Text = name .. "\n" .. status
	text.TextColor3 = (status == "Disrupted" or status == "Repairing") and Color3.fromHex("FFCF6D") or Color3.new(1, 1, 1)
end

local function headquarters(parent, center)
	local hq = model(parent, "Headquarters")
	block(hq,"Floor",center,V(24,0.6,22),wood)
	block(hq,"Back wall",center+V(0,5,-11),V(24,10,1),cream)
	for _, side in {-1,1} do
		block(hq,"Side wall",center+V(side*12,5,0),V(1,10,22),cream)
		block(hq,"Front wall",center+V(side*8,5,11),V(8,10,1),cream)
	end
	block(hq,"Lintel",center+V(0,9,11),V(8,2,1),wood)
	block(hq,"Roof",center+V(0,10.5,0),V(27,1.4,25),"217D7B")
	local sign = block(hq,"CompanySign",center+V(0,8.6,11.62),V(14,2.3,0.24),dark)
	sign.Color = Color3.fromHex("E5A94D")
	signText(sign,"Regional Freight")
	local desk = block(hq,"DispatchMap",center+V(0,1.8,-4),V(9,3,5),wood)
	signText(desk,"Dispatch map")
	block(hq,"MapSheet",center+V(0,3.36,-4),V(7.5,0.1,4.1),"EBD196")
	for _, x in {-2.4,0,2.4} do
		block(hq,"MapMarker",center+V(x,3.5,-4+x/3),V(0.8,0.2,0.8),"217D7B")
	end
end

function Landscape.horseWagon(parent, pos)
	local wagon = model(parent, "HorseWagon")
	local function piece(name, x, y, z, w, h, d, color, rotation, shape)
		return block(wagon, name, pos + V(x, y, z), V(w, h, d), color, rotation, shape)
	end
	piece("FreightBed", 0, 2.6, 1.9, 7.7, 0.65, 10.5, "92613D")
	piece("Bench", 0, 4.5, -2.5, 7, 0.6, 1.8, "2D716C")
	piece("Tailgate", 0, 4.25, 7.1, 7.4, 2.4, 0.65, "23827B")
	for _, side in {-1, 1} do
		piece("Sideboard", side * 3.65, 4.25, 2.8, 0.55, 2.4, 9.1, "23827B")
		piece("Shaft", side * 1.8, 2.65, -6.7, 0.42, 0.43, 8, dark)
		piece("Ear", side * 0.56, 7.7, -12.25, 0.44, 1.45, 0.55, dark, CFrame.Angles(0, 0, side * -0.18))
		for _, axle in {-1.5, 5.3} do
			piece("Wheel", side * 4, 2, axle, 0.65, 3.95, 3.95, dark, nil, Enum.PartType.Cylinder)
			piece("Hub", side * 4.4, 2, axle, 0.25, 1.15, 1.15, "E7AB52", nil, Enum.PartType.Cylinder)
		end
		for _, hoof in {-7.4, -10.4} do
			piece("HorseLeg", side * 0.85, 1.65, hoof, 0.72, 3.3, 0.8, "633F34")
		end
	end
	piece("HorseBody", 0, 4.05, -8.8, 2.8, 2.6, 5.2, "B56C43", nil, Enum.PartType.Ball)
	piece("HorseNeck", 0, 5.65, -10.9, 1.75, 3.6, 1.65, "B56C43", CFrame.Angles(0.32, 0, 0))
	piece("Mane", 0, 5.9, -10.05, 0.75, 2.8, 0.6, dark, CFrame.Angles(0.32, 0, 0))
	piece("HorseHead", 0, 6.65, -12.1, 1.55, 1.7, 2.5, "B56C43", CFrame.Angles(-0.27, 0, 0))
	piece("Muzzle", 0, 6.35, -13.15, 1.35, 0.95, 1, "E7B384")
	piece("Tail", 0, 2.8, -6.15, 0.66, 2.6, 0.7, dark, CFrame.Angles(0.42, 0, 0))
	wagon.WorldPivot = CFrame.new(pos)
	return wagon
end

function Landscape.caravanLeader(parent, pos)
	local wagon = Landscape.horseWagon(parent, pos)
	wagon.Name = "CaravanLeader"
	for _, name in {"Bench", "Tailgate"} do wagon[name].Color = Color3.fromHex("77432F") end
	for _, x in {-3.6, 3.6} do
		for _, z in {-1, 6.5} do
			block(wagon, "Canopy post", pos + V(x, 5, z), V(0.38, 5.1, 0.38), dark)
		end
	end
	block(wagon, "Saffron canvas", pos + V(0, 7.7, 2.7), V(8.2, 0.6, 8.4), "DCAD59")
	block(wagon, "Penant mast", pos + V(3.4, 8.1, -1), V(0.22, 5.2, 0.22), dark)
	block(wagon, "Caravan pennant", pos + V(3.4, 9.8, 0.2), V(0.15, 1.4, 2.3), "A04132")
	return wagon
end

function Landscape.growTown(town, pos, id)
	if town:FindFirstChild("FreightMarket") then return end
	local market = model(town, "FreightMarket")
	local side = id == "kingston" and 1 or -1
	if id == "highridge" then
		-- The pass approaches west of town. Keep the market on the northern shelf.
		house(market, pos + V(-41, 0, -82), "D2C5A9", "24786A", "Freight Market")
		return
	end
	house(market, pos + V(side * 51, 0, -57), "E9BC79", "24786A", "Freight Market")
	local stall = pos + V(side * 51, 0, -44)
	block(market, "MarketCounter", stall + V(0, 2, 0), V(10, 2.4, 4), wood)
	for _, x in {-4.5, 4.5} do
		block(market, "CanopyPost", stall + V(x, 3, 0), V(0.6, 6, 0.6), dark)
	end
	for i = -2, 2 do
		block(market, "Canopy", stall + V(i * 2, 6, 0), V(2, 0.35, 6), i % 2 == 0 and cream or "BA4A36")
	end
end

function Landscape.wagonFacilities(town, pos)
	if town:FindFirstChild("WagonFreightStand") then return end
	local stand = model(town, "WagonFreightStand")
	local center = pos + V(0, 0, 29)
	block(stand, "LoadingPlatform", center + V(0, 1, 0), V(20, 2, 11), wood)
	for _, side in {-1, 1} do
		block(stand, "Post", center + V(side * 9, 5, 0), V(1, 9, 1), dark)
		block(stand, "Roof", center + V(side * 5, 10.5, 0), V(12, 1, 13),
			"1B6D66", CFrame.Angles(0, 0, side * -0.27))
	end
	block(stand, "WagonSign", center + V(0, 8, 5.8), V(12, 2.7, 0.4), cream)
	for _, side in {-1, 1} do
		block(stand, "WagonEmblemWheel", center + V(side * 1.5, 7.6, 6.08), V(0.22, 0.65, 0.65),
			dark, CFrame.Angles(0, math.pi / 2, 0), Enum.PartType.Cylinder)
	end
	block(stand, "WagonEmblemBed", center + V(0, 8.25, 6.1), V(4.5, 0.65, 0.22), "1B6D66")
end

-- The pass climbs east on a plane. Right and up must follow that plane,
-- including where the road crosses it diagonally.
local function roadFrame(a,b,onPass)
	local up = Vector3.yAxis
	local delta = b-a
	if onPass and math.abs(delta.Y)>0.001 and math.abs(delta.X)>0.001 then
		up = V(-delta.Y/delta.X,1,0).Unit
	end
	return CFrame.lookAt((a+b)/2,b,up)
end

local function mountainGround(world, region)
	local district = region.regions.mountain
	local start, summit = region.mountainGround.foothillStart, region.mountainGround.ridgeStart
	local height = district.max.Y
	local base = 10
	block(world,"Foothills",V((360+start)/2,base/2,0),V(start-360,base,540),"8BB76C")

	-- Use a continuous walkable surface whose top face follows the road elevations.
	local a, b = V(start,base,0), V(summit,height,0)
	local slope = CFrame.lookAt((a+b)/2,b)
	local thickness = 9
	local ramp = block(world,"Pass slope",slope.Position-slope.UpVector*(thickness/2),
		V(540,thickness,(b-a).Magnitude+0.04),"819D6E",slope.Rotation)
	ramp.Material = Enum.Material.Ground
	local plateau = block(world,"Mountain shelf",
		V((summit+district.max.X)/2,height/2,(district.min.Z+district.max.Z)/2),
		V(district.max.X-summit,height,district.max.Z-district.min.Z),"718566")
	plateau.Material = Enum.Material.Ground

	local approach = region.links.pass.via[1]
	local trailhead = model(world,"Mountain Pass trailhead")
	block(trailhead,"Post",approach+V(0,3,-14),V(0.9,6,0.9),wood)
	local board = block(trailhead,"Sign",approach+V(0,6,-14),V(13,2.3,0.4),"D9A956")
	signText(board,region.links.pass.name)

	local heights = {
		{690,-290,116,128,100}, {794,-317,155,110,84}, {883,-320,118,82,72},
		{715,210,140,105,118}, {805,222,180,119,105}, {1028,224,121,60,90},
		{1060,231,160,145,95}, {1140,196,134,78,102},
	}
	for i, peak in heights do
		local x,z,h,w,d = table.unpack(peak)
		local rotation = CFrame.Angles(0,i*0.47,(i%2==0 and 1 or -1)*0.16)
		local rock = block(world,"Mountain crag",V(x,height+h*0.18,z),V(w,h,d),"657076",rotation,Enum.PartType.Ball)
		rock.Material = Enum.Material.Rock
		local upper = block(world,"Upper scree",V(x,height+h*0.46,z),V(w*0.62,h*0.55,d*0.65),
			i%2==0 and "B4B6AD" or "899196",rotation,Enum.PartType.Ball)
		upper.Material = Enum.Material.Rock
	end

	local summitMarker = JourneyConfig.geography.ridge_overlook
	local outlook = model(world,"ridge_overlook")
	local p = summitMarker.position
	block(outlook,"Lookout platform",p,V(14,0.4,13),"9B937E")
	local marker = block(outlook,"Trail sign",p+V(0,3,-4),V(12,2,0.45),"D9A956")
	signText(marker,summitMarker.name)
	signText(marker,summitMarker.name,Enum.NormalId.Front)
	block(outlook,"Sign post",p+V(0,1.4,-4),V(0.8,2.8,0.8),wood)
end

function Landscape.generate(region)
	if workspace:FindFirstChild("LogisticsRegion") then return end
	local world = model(workspace,"LogisticsRegion")
	world.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local spawnPad = workspace.SpawnLocation
	spawnPad.Size = V(5,1,5)
	spawnPad.Position = region.nodes.depot.pos + V(0,0.5,17)
	spawnPad.Transparency = 1
	spawnPad.Duration = 0
	for _,child in spawnPad:GetChildren() do
		if child:IsA("Decal") then child.Transparency = 1 end
	end
	block(world,"Sea",V(256,3,0),V(2560,5.9,2048),"339FBD")
	block(world,"Meadow",V(-135,5,0),V(450,10,540),"92C960")
	block(world,"Pasture",V(240,5,0),V(240,10,540),"91C860")
	block(world,"River",V(105,3,0),V(30,6,540),"39BFD2")
	for _,x in {90,120} do
		block(world,"Bank",V(x,7,0),V(9,2,540),"ECD48B",CFrame.Angles(0,0,x==90 and -0.48 or 0.48))
	end
	mountainGround(world,region)

	local paths = {}
	local function trace(link, route, via, tint)
		local parent = route.SurveyLines
		local a = region.nodes[link.from].pos
		local points = table.clone(via)
		table.insert(points,region.nodes[link.to].pos)
		for i,b in points do
			local length = (b-a).Magnitude
			local cf = roadFrame(a,b,route.Name=="pass")
			table.insert(paths,{a,b})
			if tint then
				local count = math.floor(length/13)
				for k=1,count do
					local dash = block(parent,"Survey",a:Lerp(b,(k-0.5)/count)+V(0,0.24,0),V(3,0.1,7),tint,cf.Rotation)
					dash.CanCollide = false
				end
			elseif i == link.bridgeSegment then
				local parent = route -- Keep the crossing when survey markings are removed.
				block(parent,"Bridge",cf.Position-V(0,0.8,0),V(26,2,length),wood,cf.Rotation)
				for _,side in {-1,1} do
					block(parent,"Rail",cf*V(side*12.5,3,0),V(1,1,length),dark,cf.Rotation)
					for z=-15,15,10 do
						block(parent,"Pier",cf*V(side*12.5,-1,z),V(1.5,10,1.5),dark)
					end
				end
			else
				for _, side in {-1, 1} do
					local rut = block(parent,"Trail",cf*V(side*6.5,0.055,0),V(4.2,0.045,length+1),"AA8053",cf.Rotation)
					rut.Material = Enum.Material.Ground
					rut.CanCollide = false
				end
			end
			a = b
		end
	end
	for id,link in region.links do
		local route = model(world,id)
		route:SetAttribute("State", "Available")
		route:SetAttribute("Quality", "unimproved")
		model(route,"SurveyLines")
		trace(link,route,link.via)
		if link.alternate then trace(link,route,link.alternate,"FFF6DF") end
	end

	for id,node in region.nodes do
		local site = model(world,id)
		local p = node.pos
		block(site,"Yard",p,V(38,0.36,34),"EDC888")
		if id=="depot" then
			headquarters(site,p+V(21,0,-13))
			cart(site,p+V(6,0,5))
		elseif id=="farm" then
			house(site,p+V(-27,0,-13),"D95842",dark,node.name)
			for i=1,9 do
				block(site,"Grain",p+V(-38+i*4,1,25),V(3,2,30),"FFCC42")
			end
		elseif id=="mill" then
			house(site,p+V(-18,0,16),wood,"345761",node.name)
			local back = block(site,"Nameplate",p+V(-18,10.45,8.84),V(16,2.6,0.3),"E5A94D")
			signText(back,node.name,Enum.NormalId.Front)
			for i=1,5 do
				block(site,"Log",p+V(-25,1.5,-i*4),V(19,3,3),"B67341",nil,Enum.PartType.Cylinder)
			end
		elseif id=="mine" or id=="northmine" then
			for i=-2,2 do
				block(site,"Rock",p+V(i*10,2,24),V(16,38-math.abs(i)*9,21),"687182",CFrame.Angles(0,0,i*-0.19))
			end
			block(site,"Tunnel",p+V(0,5,13),V(12,10,2),"292736")
			for _,s in {-1,1} do block(site,"Post",p+V(s*6,5,11),V(2,11,2),wood) end
			local beam = block(site,"Lintel",p+V(0,11,11),V(16,2.6,3),"E5A94D")
			signText(beam,node.name,Enum.NormalId.Front)
		elseif id=="quarry" then
			local face = p + V(0,0,-32)
			for i = -2,2 do
				local h = 17 - math.abs(i)*3
				local ledge = block(site,"Quarry face",face+V(i*9,h/2,0),V(9,h,18),"858579")
				ledge.Material = Enum.Material.Slate
				block(site,"Cut stone stack",p+V(15,1.5,-14+i*3),V(6,3,2.6),"B4A894")
			end
			plaque(site,face+V(0,11,9.25),node.name)
		elseif id=="rivercross" or id=="kingston" or id=="highridge" then
			for i=-1,1 do
				local roof = if id=="highridge" then "586676" elseif id=="kingston" then "386799" else "C44F36"
				house(site,p+V(i*24,0,id=="highridge" and -54 or -42),cream,roof,i==0 and node.name or nil)
			end
			if id~="highridge" then house(site,p+V(id=="kingston" and -25 or 39,0,14),"FFBB69",dark) end
			local arrival = p + V(0,0,16)
			local postOffset = id=="highridge" and -10 or 4
			local post = block(site,"TravelPost",arrival+V(postOffset,2,0),V(1,4,1),wood)
			local panel = block(site,"Wayfinder",arrival+V(postOffset,4.6,0),V(8,1.8,0.4),"E5A94D")
			panel.CanCollide = false
			signText(panel,"Return to HQ")
			signText(panel,"Return to HQ",Enum.NormalId.Front)
		end
	end

	local rng = Random.new(416)
	local function clear(p,r)
		if math.abs(p.X-105)<20+r then return false end
		for id,node in region.nodes do
			if (node.pos-p).Magnitude<48+r then return false end
			-- Leave the working yards and access lanes free of hills and trees.
			local lot = region.parking[id]
			local d = p - node.pos
			local x,z = d.X*math.sign(lot.stride), d.Z*math.sign(lot.depth)
			local width = lot.access or 100
			local depth = (lot.aisle or 0) + (lot.columns and 4 or 1)*math.abs(lot.depth)
			if x > -r and x < width+7+r and z > -r and z < depth+12+r then return false end
		end
		for _,edge in paths do
			local delta = edge[2]-edge[1]
			local t = math.clamp((p-edge[1]):Dot(delta)/delta:Dot(delta),0,1)
			if (p-edge[1]-delta*t).Magnitude<10+r then return false end
		end
		return true
	end
	local surface = {world.Meadow, world.Pasture}
	for _=1,100 do
		local p = V(rng:NextInteger(-345,345),10,rng:NextInteger(-255,255))
		if clear(p,34) then
			table.insert(surface, block(world,"Hill",p-V(0,5,0),V(68,rng:NextInteger(24,49),62),
				"77B956",nil,Enum.PartType.Ball))
		end
	end
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	ray.FilterDescendantsInstances = surface
	local planted = {}
	for i=1,320 do
		local p = V(rng:NextInteger(-345,345),10,rng:NextInteger(-255,255))
		local key = math.floor(p.X / 8) .. "," .. math.floor(p.Z / 8)
		local hit = clear(p,6) and not planted[key] and workspace:Raycast(p+V(0,80,0),V(0,-85,0),ray)
		if hit and hit.Normal.Y >= 0.52 then
			planted[key] = true
			local h = rng:NextInteger(9,17)
			local base = hit.Position
			local trunk = block(world,"Trunk",base+V(0,h*0.35-0.4,0),V(2,h*0.7,2),wood)
			trunk.CanCollide = false
			local crown = block(world,"Crown",base+V(0,h*0.74,0),V(10,h,10),
				i%2==0 and "308858" or "55A348",CFrame.Angles(0,i,0.18))
			crown.CanCollide = false
		end
	end
end

function Landscape.beginRoad(parent, points, bridgeSegment)
	local sections = {}
	for i = 2, #points do
		if i - 1 == bridgeSegment then continue end
		local from, to = points[i - 1], points[i]
		local count = math.ceil((to - from).Magnitude / 14)
		for j = 1, count do
			local a, b = from:Lerp(to, (j - 1) / count), from:Lerp(to, j / count)
			local cf = roadFrame(a,b,parent.Name=="pass")
			local part = block(parent, "Surveyed ground", cf*V(0,0.025,0),
				V(24, 0.06, (b - a).Magnitude + 0.7), "AC825B", cf.Rotation)
			part.CanCollide = false
			part.Transparency = 0.55
			table.insert(sections, part)
		end
	end
	parent.SurveyLines:Destroy()
	return sections
end

function Landscape.finishSection(part, quality)
	local gravel = quality == "gravel"
	part.Name = gravel and "Gravel" or "Dirt"
	part.Color = Color3.fromHex(gravel and "96958B" or "DFA965")
	part.Material = gravel and Enum.Material.Pebble or Enum.Material.SmoothPlastic
	part.Size = V(part.Size.X, 0.22, part.Size.Z)
	part.Transparency = 0
	part.CanCollide = true
	if part.Parent.Name=="pass" then
		for _,side in {-1,1} do
			local name = side<0 and "Left track" or "Right track"
			local track = part:FindFirstChild(name) or block(part,name,part.CFrame*V(side*6.5,0.125,0),
				V(4.2,0.02,part.Size.Z), "BD8D57",part.CFrame.Rotation)
			track.CanCollide, track.CanTouch, track.CanQuery = false,false,false
			track.Color = Color3.fromHex(gravel and "777870" or "BD8D57")
		end
	end
end

function Landscape.workPost(parent, position)
	local site = model(parent, "WorkSite")
	local post = block(site, "WorkPost", position + V(0, 2.25, 0), V(0.7, 4.5, 0.7), wood)
	block(site, "Flag", position + V(1.2, 4, 0), V(2.5, 1.3, 0.35), "FFBE25")
	block(site, "ToolCrate", position + V(1.5, 0.6, 1.5), V(2, 1.2, 2), dark)
	return site, post
end

function Landscape.loadCargo(cartModel, cargo, quantity, kind)
	if kind == "caravan" then kind = "horse" end
	local load = model(cartModel, "Cargo")
	load.WorldPivot = cartModel:GetPivot()
	for i = 1, quantity do
		local column = kind == "horse" and ((i - 1) % 2 + 1) or i
		local columns = kind == "horse" and math.min(quantity, 2) or quantity
		local offset = columns == 1 and 0 or (-1.25 + (column - 1) * 2.5 / (columns - 1))
		local row = kind == "horse" and math.floor((i - 1) / 2) * 3.6 + 0.3 or 0
		local size, color, shape = V(2.3, 2.8, 3.3), "FFE6AC", Enum.PartType.Ball
		if cargo == "Timber" then
			size, color, shape = V(5.8, 1.8, 1.8), "B37641", Enum.PartType.Cylinder
		elseif cargo == "Iron ore" then
			size, color, shape = V(2.4, 2.3, 2.8), "64748A", Enum.PartType.Block
		elseif cargo == "Cut stone" then
			size, color, shape = V(2.5, 2, 3.1), "ABA08E", Enum.PartType.Block
		end
		local localPosition = cargo == "Timber" and V(offset, 3.5, row) or V(offset, 3.8, row)
		local rotation = cargo == "Timber" and CFrame.Angles(0, math.pi / 2, 0) or CFrame.Angles(0, i * 0.28, 0)
		local cf = cartModel:GetPivot() * CFrame.new(localPosition) * rotation
		local part = block(load, cargo, cf.Position, size, color, cf.Rotation, shape)
		part.CanCollide = false
	end
	return load
end

return Landscape
