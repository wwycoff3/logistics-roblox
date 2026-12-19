local V = Vector3.new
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

local function house(parent, pos, color, roof)
	block(parent,"Walls",pos+V(0,6,0),V(18,12,14),color)
	for _,s in {-1,1} do
		block(parent,"Roof",pos+V(s*5,14,0),V(12,1.5,17),roof,CFrame.Angles(0,0,-s*0.42))
		block(parent,"Window",pos+V(s*5,7,7),V(3,4,0.4),"47748A")
	end
	block(parent,"Loft",pos+V(0,13,0),V(9,3,14),color)
	block(parent,"Door",pos+V(0,4,7),V(4,8,0.6),dark)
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
	block(world,"Sea",V(0,3,0),V(2048,5.9,2048),"339FBD")
	block(world,"Meadow",V(-135,5,0),V(450,10,540),"92C960")
	block(world,"Pasture",V(240,5,0),V(240,10,540),"91C860")
	block(world,"River",V(105,3,0),V(30,6,540),"39BFD2")
	for _,x in {90,120} do
		block(world,"Bank",V(x,7,0),V(9,2,540),"ECD48B",CFrame.Angles(0,0,x==90 and -0.48 or 0.48))
	end

	local paths = {}
	local function trace(link, parent, via, tint)
		local a = region.nodes[link.from].pos
		local points = table.clone(via)
		table.insert(points,region.nodes[link.to].pos)
		for i,b in points do
			local length = (b-a).Magnitude
			local cf = CFrame.lookAt((a+b)/2,b)
			table.insert(paths,{a,b})
			if tint then
				local count = math.floor(length/13)
				for k=1,count do
					local dash = block(parent,"Survey",a:Lerp(b,(k-0.5)/count)+V(0,0.24,0),V(3,0.1,7),tint,cf.Rotation)
					dash.CanCollide = false
				end
			elseif i == link.bridgeSegment then
				block(parent,"Bridge",cf.Position-V(0,0.8,0),V(16,2,length),wood,cf.Rotation)
				for _,side in {-1,1} do
					block(parent,"Rail",cf*V(side*7.5,3,0),V(1,1,length),dark,cf.Rotation)
					for z=-15,15,10 do
						block(parent,"Pier",cf*V(side*7.5,-1,z),V(1.5,10,1.5),dark)
					end
				end
			else
				block(parent,"Dirt",cf.Position+V(0,i*0.01,0),V(13,0.22,length+2),"DFA965",cf.Rotation)
			end
			a = b
		end
	end
	for id,link in region.links do
		local route = model(world,id)
		route:SetAttribute("State", link.planned and "Available" or "Open")
		local survey = link.planned and model(route,"SurveyLines") or route
		trace(link,survey,link.via,link.planned and "FFBE25" or nil)
		if link.alternate then trace(link,survey,link.alternate,"FFF6DF") end
	end

	for id,node in region.nodes do
		local site = model(world,id)
		local p = node.pos
		block(site,"Yard",p,V(38,0.36,34),"EDC888")
		if id=="depot" then
			house(site,p+V(18,0,-13),cream,"217D7B")
			cart(site,p+V(6,0,5))
		elseif id=="farm" then
			house(site,p+V(-19,0,-13),"D95842",dark)
			for i=1,9 do
				block(site,"Grain",p+V(-38+i*4,1,25),V(3,2,30),"FFCC42")
			end
		elseif id=="mill" then
			house(site,p+V(-16,0,16),wood,"345761")
			for i=1,5 do
				block(site,"Log",p+V(12,1.5,i*4),V(19,3,3),"B67341",nil,Enum.PartType.Cylinder)
			end
		elseif id=="mine" then
			for i=-2,2 do
				block(site,"Rock",p+V(i*10,2,24),V(16,38-math.abs(i)*9,21),"687182",CFrame.Angles(0,0,i*-0.19))
			end
			block(site,"Tunnel",p+V(0,5,13),V(12,10,2),"292736")
			for _,s in {-1,1} do block(site,"Post",p+V(s*6,5,11),V(2,11,2),wood) end
			block(site,"Lintel",p+V(0,11,11),V(16,2,3),wood)
		else
			for i=-1,1 do
				house(site,p+V(i*24,0,-42),cream,id=="kingston" and "386799" or "C44F36")
			end
			house(site,p+V(id=="kingston" and -25 or 39,0,14),"FFBB69",dark)
		end
	end

	local rng = Random.new(416)
	local function clear(p,r)
		if math.abs(p.X-105)<20+r then return false end
		for _,node in region.nodes do
			if (node.pos-p).Magnitude<48+r then return false end
		end
		for _,edge in paths do
			local delta = edge[2]-edge[1]
			local t = math.clamp((p-edge[1]):Dot(delta)/delta:Dot(delta),0,1)
			if (p-edge[1]-delta*t).Magnitude<10+r then return false end
		end
		return true
	end
	for i=1,360 do
		local p = V(rng:NextInteger(-345,345),10,rng:NextInteger(-255,255))
		if i<=100 and clear(p,34) then
			block(world,"Hill",p-V(0,5,0),V(68,rng:NextInteger(24,49),62),"77B956",nil,Enum.PartType.Ball)
		elseif clear(p,6) then
			local h = rng:NextInteger(9,17)
			block(world,"Trunk",p+V(0,h/3,0),V(2,h*0.7,2),wood)
			block(world,"Crown",p+V(0,h,0),V(10,h,10),i%2==0 and "308858" or "55A348",CFrame.Angles(0,i,0.18))
		end
	end
end

function Landscape.beginRoad(parent, points)
	local sections = {}
	for i = 2, #points do
		local from, to = points[i - 1], points[i]
		local count = math.ceil((to - from).Magnitude / 14)
		for j = 1, count do
			local a, b = from:Lerp(to, (j - 1) / count), from:Lerp(to, j / count)
			local position = (a + b) / 2
			local rotation = CFrame.lookAt(position, b).Rotation
			local part = block(parent, "Surveyed ground", position + V(0, 0.025, 0),
				V(13, 0.06, (b - a).Magnitude + 0.7), "AC825B", rotation)
			part.CanCollide = false
			part.Transparency = 0.55
			table.insert(sections, part)
		end
	end
	parent.SurveyLines:Destroy()
	return sections
end

function Landscape.finishSection(part)
	part.Name = "Dirt"
	part.Color = Color3.fromHex("DFA965")
	part.Size = V(part.Size.X, 0.22, part.Size.Z)
	part.Transparency = 0
	part.CanCollide = true
end

function Landscape.workPost(parent, position)
	local site = model(parent, "WorkSite")
	local post = block(site, "WorkPost", position + V(0, 2.25, 0), V(0.7, 4.5, 0.7), wood)
	block(site, "Flag", position + V(1.2, 4, 0), V(2.5, 1.3, 0.35), "FFBE25")
	block(site, "ToolCrate", position + V(1.5, 0.6, 1.5), V(2, 1.2, 2), dark)
	return site, post
end

function Landscape.loadCargo(cartModel, cargo, quantity)
	local load = model(cartModel, "Cargo")
	load.WorldPivot = cartModel:GetPivot()
	for i = 1, quantity do
		local offset = quantity == 1 and 0 or (-1.25 + (i - 1) * 2.5 / (quantity - 1))
		local size, color, shape = V(2.3, 2.8, 3.3), "FFE6AC", Enum.PartType.Ball
		if cargo == "Timber" then
			size, color, shape = V(5.8, 1.8, 1.8), "B37641", Enum.PartType.Cylinder
		elseif cargo == "Iron ore" then
			size, color, shape = V(2.4, 2.3, 2.8), "64748A", Enum.PartType.Block
		end
		local localPosition = cargo == "Timber" and V(offset, 3.5, 0) or V(offset, 3.8, 0)
		local rotation = cargo == "Timber" and CFrame.Angles(0, math.pi / 2, 0) or CFrame.Angles(0, i * 0.28, 0)
		local cf = cartModel:GetPivot() * CFrame.new(localPosition) * rotation
		local part = block(load, cargo, cf.Position, size, color, cf.Rotation, shape)
		part.CanCollide = false
	end
	return load
end

return Landscape
