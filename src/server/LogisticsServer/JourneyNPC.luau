local Config = require(game.ReplicatedStorage.LogisticsShared.JourneyConfig)
local Overland = require(game.ReplicatedStorage.LogisticsShared.OverlandConfig)
local Relations = require(script.Parent.RegionalRelations)
local OverlandJourney = require(script.Parent.OverlandJourney)
local NPC = {}
local range = 13

local function piece(parent, name, pos, size, color)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Position, p.Color = name,size,pos,Color3.fromHex(color)
	p.Anchored, p.CanCollide, p.CanTouch = true,false,false
	p.Parent = parent
	return p
end

function NPC.position(region, spec)
	return spec.position or (region.nodes[spec.site].pos + spec.offset)
end

function NPC.root(player)
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	return humanoid and humanoid.Health>0 and char:FindFirstChild("HumanoidRootPart") or nil
end

local function nearby(company, region, spec)
	local root = NPC.root(company.player)
	return not company.rider and not company.crossing and root
		and (company.overlandOrigin ~= nil) == (spec.position ~= nil)
		and (root.Position-NPC.position(region,spec)).Magnitude<=range
end

local function guides(world)
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Guides",world
	return folder
end

local function placeGuide(folder,region,getCompany,id,spec)
	local model = Instance.new("Model")
	model.Name, model.Parent = spec.name,folder
	local p = NPC.position(region,spec)
	local shirt = id=="farmer" and "896843" or id=="merchant" and "237D77" or spec.position and "8A5F38" or "37689C"
	for _,x in {-0.52,0.52} do
		piece(model,"Boot",p+Vector3.new(x,0.85,0),Vector3.new(0.87,1.7,0.95),"453B34")
		piece(model,"Sleeve",p+Vector3.new(x*2.48,2.55,0),Vector3.new(0.55,1.75,0.67),shirt)
		piece(model,"Eye",p+Vector3.new(x*0.66,4,0.62),Vector3.new(0.16,0.17,0.08),"302826")
	end
	local body = piece(model,"Coat",p+Vector3.yAxis*2.58,Vector3.new(1.98,1.96,1.03),shirt)
	piece(model,"Head",p+Vector3.yAxis*3.89,Vector3.new(1.27,1.05,1.2),"D3A471")
	piece(model,"Hat",p+Vector3.yAxis*4.51,Vector3.new(1.65,0.38,1.44),shirt)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText, prompt.ActionText = spec.name.." • "..spec.role,"Talk"
	prompt.MaxActivationDistance, prompt.ClickablePrompt = range,true
	local marker = Instance.new("Attachment",body)
	marker.Position = Vector3.new(0,1.6,0)
	local prominent = spec.relationship or spec.position ~= nil
	prompt.RequiresLineOfSight, prompt.Parent = not prominent,marker
	local function talk(player)
		local company = getCompany(player)
		if company and nearby(company,region,spec) then company.notify("","npc",id) end
	end
	prompt.Triggered:Connect(talk)
	if prominent then
		local click = Instance.new("ClickDetector",model)
		click.MaxActivationDistance = range
		click.MouseClick:Connect(talk)
		local sign = Instance.new("BillboardGui", marker)
		sign.Size = UDim2.fromOffset(194, 24)
		sign.StudsOffsetWorldSpace = Vector3.yAxis*1.8
		sign.MaxDistance = 35
		local title = Instance.new("TextLabel", sign)
		title.Size, title.BackgroundTransparency = UDim2.fromScale(1,1),1
		title.Font, title.TextSize = Enum.Font.GothamBold,13
		title.TextColor3, title.TextStrokeTransparency = Color3.fromHex("FFF4CE"),0.25
		title.Text = spec.name.." • "..spec.role
	end
end

function NPC.place(world,region,getCompany)
	local folder = guides(world)
	local stone = piece(folder,"Old Survey Stone",Config.surveyPosition+Vector3.yAxis*2,Vector3.new(3,4,2),"768984")
	piece(stone,"Brass survey marker",stone.Position+Vector3.new(0,0.6,1.04),Vector3.new(2.2,0.8,0.1),"DEA759")
	for id,spec in Config.npcs do placeGuide(folder,region,getCompany,id,spec) end
end

function NPC.placeOverland(scene,region,getCompany,random)
	local folder = guides(scene)
	random = random or Random.new()
	for id, spec in Overland.encounters do
		if OverlandJourney.encounterAvailable(spec,random) then
			scene:SetAttribute("Encounter_" .. id,true)
			placeGuide(folder,region,getCompany,id,spec)
		end
	end
end

function NPC.choose(company, region, id, choiceId, scene)
	local encounter = Overland.encounters[id]
	if encounter then
		local root = NPC.root(company.player)
		if choiceId ~= "hear" or not root or not nearby(company,region,encounter) then return "Move closer to the traveler." end
		return OverlandJourney.meet(company,scene,id,root.Position)
	end
	local spec = Config.npcs[id]
	if not spec or not nearby(company,region,spec) then return "Move closer to the guide." end
	for _,choice in spec.choices do
		if choice.id~=choiceId then continue end
		if spec.relationship then
			if choice.tier == company.mountainRelationship then
				for _, lead in choice.leads or {} do company.journey:discover(lead,1,"npc:"..id) end
				company.journey:updateKnowledge()
			end
			local response = Relations.choose(company,choiceId)
			if choiceId == "accept" and company.mountainRelationship == "provisional" then
				company.notify("","journeyLink",choice.page,choice.target)
			end
			return response
		end
		for _,lead in choice.leads do company.journey:discover(lead,1,"npc:"..id) end
		company.journey:updateKnowledge()
		local target = choice.target
		if choiceId=="dog" then
			target = company.companion.town
			company.journey:discover(target,1,"npc:"..id)
			company.journey:updateKnowledge()
		end
		company.notify("","journeyLink",choice.page,target)
		return "Lead recorded in your company journal."
	end
	return "That conversation choice is unavailable."
end

return NPC
