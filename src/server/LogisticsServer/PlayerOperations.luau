local TextService = game:GetService("TextService")
local ServerStorage = game:GetService("ServerStorage")
local Config = require(game.ReplicatedStorage.LogisticsShared.JourneyConfig)
local Geography = require(game.ReplicatedStorage.LogisticsShared.Geography)
local Overland = require(script.Parent.Overland)
local OverlandVehicles = require(script.Parent.OverlandVehicles)
local Office = require(script.Parent.CompanyOffice)
local NPC = require(script.Parent.JourneyNPC)
local OverlandJourney = require(script.Parent.OverlandJourney)
local Ops = {}
Ops.__index = Ops

local function rootOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return nil end
	return character:FindFirstChild("HumanoidRootPart"), humanoid
end

local function prompt(part, action, callback)
	local trigger = Instance.new("ProximityPrompt")
	trigger.ActionText = action
	trigger.MaxActivationDistance = 13
	trigger.RequiresLineOfSight = false
	trigger.Parent = part
	trigger.Triggered:Connect(callback)
end

function Ops.new(world, region, tuning, getCompany)
	local hq = world[region.start.depot].Headquarters
	local self = setmetatable({world = world, region = region, tuning = tuning, desk = hq.DispatchMap,
		headquarters = hq}, Ops)
	Office.bind(hq, getCompany, {
		open = function(company, regionId) company.notify("", "dispatch", regionId) end,
		rename = function(company) company.notify("", "journeyLink", "Rename", "company") end,
	})
	for _, id in Config.towns do
		local post = world[id].TravelPost
		prompt(post, "Return to headquarters", function(player)
			local company = getCompany(player)
			local root = rootOf(player)
			if company and root and (root.Position - post.Position).Magnitude <= 15 then self:returnHome(company) end
		end)
	end
	local overland, development = Overland.place(world, region, function(player, gateId, source)
		local company = getCompany(player)
		if company then self:crossGateway(company, gateId, source, getCompany) end
	end)
	self.overland, self.overlandDevelopment = overland, development
	overland.Parent = ServerStorage
	NPC.placeOverland(overland, region, getCompany)
	self.overlandVehicles = OverlandVehicles.new(overland, region, world, tuning, function(player, cart)
		local company = getCompany(player)
		if company then self:boardOverland(company, cart) end
	end)
	world.Destroying:Connect(function() overland:Destroy() end)
	world:SetAttribute("ClockEpoch", workspace:GetServerTimeNow())
	return self
end

function Ops:atHeadquarters(player)
	local root = rootOf(player)
	return root ~= nil and Office.contains(self.desk, root.Position)
end

function Ops:regionalOffice(company)
	local id = self.tuning.regionalDepot.id
	if not company.journey:travelAllowed(id) then return nil end
	local yard = self.world:FindFirstChild(id)
	return yard and yard:FindFirstChild("RegionalDepot")
end

function Ops:dispatchRegion(company)
	if self.headquarters and Office.canUse(self.headquarters, company) then return "starting" end
	local office = self:regionalOffice(company)
	if office and Office.canUse(office, company) then return "mountain" end
end

function Ops:setCompanyName(company, name)
	company.name = name
	company.player:SetAttribute("CompanyName", name)
	Office.setSign(self.headquarters, name)
end

function Ops.filterName(player, raw, length)
	if #raw > length * 4 or not utf8.len(raw) or raw:find("%c") then return nil end
	local clean = raw:match("^%s*(.-)%s*$")
	if not clean or clean == "" or utf8.len(clean) > length then return nil end
	local ok, filtered = pcall(function()
		local result = TextService:FilterStringAsync(clean, player.UserId, Enum.TextFilterContext.PublicChat)
		return result:GetNonChatStringForBroadcastAsync()
	end)
	if ok and filtered ~= "" and not filtered:match("^[#%s]+$") then return filtered end
	return nil
end

function Ops:setRunning(company, requested)
	local root, humanoid = rootOf(company.player)
	if not root then return end
	local spec = self.tuning.avatar
	humanoid.WalkSpeed = spec.walkSpeed * (requested and not company.rider and spec.runMultiplier or 1)
end

function Ops:dismount(company, placeBeside)
	local rider = company.rider
	if not rider then return end
	company.rider = nil
	local player = company.player
	player:SetAttribute("RidingVehicle", nil)
	player:SetAttribute("CaravanDestination", nil)
	player:SetAttribute("CaravanProgress", nil)
	player:SetAttribute("CaravanStatus", nil)
	player:SetAttribute("CaravanETA", nil)
	if rider.root.Parent then
		if placeBeside and player.Character == rider.root.Parent then
			if rider.overland and rider.landing then
				player.Character:PivotTo(CFrame.new(rider.landing))
			elseif not rider.overland and rider.cart.model.Parent then
				player.Character:PivotTo(rider.cart.model:GetPivot() * CFrame.new(6, 3.5, 1))
			end
		end
		rider.root.Anchored = false
	end
	self:setRunning(company, false)
end

function Ops:startRide(company, cart, root, overland)
	company.rider = {root = root, cart = cart, overland = overland, route = cart.route}
	company.player:SetAttribute("RidingVehicle", cart.id)
	self:setRunning(company, false)
	root.Anchored = true
	self:stepRider(company)
end

function Ops:boardOverland(company, cart)
	if not company.overlandOrigin or company.rider or company.crossing or cart.company ~= company
		or company.cartsById[cart.id] ~= cart then return false end
	local root, humanoid = rootOf(company.player)
	local formation = self.overlandVehicles.formations[cart]
	if not root or humanoid.SeatPart or not formation or not formation.canRide or formation.route ~= cart.route
		or cart.removing or cart.paused or cart.pending or cart.status == "Disrupted" or cart.status == "Repairing"
		or (root.Position - formation.frame.Position).Magnitude > OverlandVehicles.boardRange then return false end
	self:startRide(company, cart, root, true)
	return true
end

local function teleport(player, position, direction)
	local root = rootOf(player)
	if not root then return false end
	player.Character:PivotTo(if direction then CFrame.lookAt(position, position + direction) else CFrame.new(position))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	return true
end

function Ops:setGeography(company, origin)
	company.overlandOrigin = origin
	company.player:SetAttribute("OverlandOrigin", origin)
	if self.overland then self.overland.Parent = if origin then self.world.Parent else ServerStorage end
end

function Ops:refreshOverland(company, quiet)
	self.overlandDevelopment:setDeveloped(OverlandJourney.developed(company, quiet))
end

function Ops:crossGateway(company, gateId, source, getCompany)
	local player = company.player
	local root, humanoid = rootOf(player)
	local scale = company.overlandOrigin and Geography.scale.overland or Geography.scale.localWorld
	if not root or humanoid.SeatPart or company.rider or company.crossing or source ~= scale then return false end
	local position, destination = Geography.destination(scale, company.overlandOrigin, gateId, root.Position)
	if not position then return false end

	company.crossing = true
	if destination == Geography.scale.overland and self.overland then self.overland.Parent = self.world.Parent end
	if workspace.StreamingEnabled and getCompany then
		pcall(function() player:RequestStreamAroundAsync(position, 2) end)
	end
	company.crossing = nil
	if (getCompany and getCompany(player) ~= company) or rootOf(player) ~= root or company.rider or humanoid.SeatPart
		or scale ~= (company.overlandOrigin and Geography.scale.overland or Geography.scale.localWorld)
		or not Geography.destination(scale, company.overlandOrigin, gateId, root.Position) then
		if self.overland and self.overland.Parent and not company.overlandOrigin then self.overland.Parent = ServerStorage end
		return false
	end
	local intoOverland = destination == Geography.scale.overland
	local east = (gateId == "starting") == intoOverland
	if not teleport(player, position, east and Vector3.xAxis or -Vector3.xAxis) then return false end

	company.travelCharacter = player.Character
	self:setGeography(company, if intoOverland then gateId else nil)
	if company.journey then
		company.journey:discover(Geography.corridor, 2, "visit")
		if destination == Geography.scale.localWorld then company.journey:visit(position) end
	end
	return true
end

function Ops:returnHome(company)
	self:dismount(company, false)
	company.excursion = nil
	company.player:SetAttribute("ReturnAvailable", nil)
	local arrival = self.headquarters and Office.arrival(self.headquarters) or self.desk.Position + Vector3.new(1, 1.8, 6)
	if not teleport(company.player, arrival) then return false end
	self:setGeography(company, nil)
	return true
end

function Ops:travel(company, target)
	local fromHQ = self:atHeadquarters(company.player)
	if target == self.region.start.depot then
		if company.rider or company.crossing then return "Finish the current journey before fast travel." end
		if not fromHQ and not self:atTravelStop(company) then return "Start fast travel from a company office or travel post." end
		return self:returnHome(company) and "Returned to headquarters." or "Wait for your character to respawn."
	end
	if table.find(Config.towns,target) or target == self.tuning.regionalDepot.id then
		if company.rider then return "Dismount before fast travel." end
		if company.crossing then return "Finish the current journey before fast travel." end
		if not company.journey:travelAllowed(target) then return "Visit this town on foot to unlock travel." end
		if not fromHQ and not self:atTravelStop(company) then
			return "Start town travel from headquarters, an explored town's return post, or Ridge Depot."
		end
		local office = target == self.tuning.regionalDepot.id and self:regionalOffice(company)
		local arrival = office and Office.arrival(office) or self.region.nodes[target].pos + Vector3.new(0, 3.3, 16)
		if teleport(company.player, arrival) then
			self:setGeography(company, nil)
			company.excursion = true
			company.player:SetAttribute("ReturnAvailable", true)
			return "Arrived at " .. self.region.nodes[target].name .. ". Use the return post to go back."
		end
		return "Wait for your character to respawn."
	end
	if not fromHQ then return "Start a vehicle ride from headquarters." end
	local cart = company.cartsById[target]
	local root = rootOf(company.player)
	if not root or not cart or cart.caravanLeader or not cart.route or cart.status == "Idle" or cart.status == "Paused" then
		return "Choose an active vehicle."
	end
	if cart.kind == "caravan" and (cart.status == "Disrupted" or cart.status == "Repairing"
		or cart.removing or cart.pending or cart.paused) then
		return "This caravan is unavailable for riding."
	end
	self:dismount(company, false)
	company.excursion = true
	company.player:SetAttribute("ReturnAvailable", true)
	self:startRide(company, cart, root, false)
	return "Riding " .. cart.display:GetAttribute("Callsign") .. ". Return to headquarters at any time."
end

function Ops:atTravelStop(company)
	local root = rootOf(company.player)
	if not root or company.rider then return false end
	if company.overlandOrigin then
		for _, gate in Geography.gates do
			if company.journey:travelAllowed(gate.place) and (root.Position - gate.miniature).Magnitude <= Geography.gateRange then
				return true
			end
		end
		return false
	end
	for _,id in Config.towns do
		if company.journey:travelAllowed(id) and (root.Position-self.world[id].TravelPost.Position).Magnitude<=15 then
			return true
		end
	end
	local office = self:regionalOffice(company)
	if office and Office.canTravel(office, company) then return true end
	local depot = self.tuning.regionalDepot.id
	return company.journey:travelAllowed(depot)
		and (root.Position-self.region.nodes[depot].pos).Magnitude<=25
end

function Ops:step(company)
	local player = company.player
	if company.overlandOrigin and (player.Character ~= company.travelCharacter or not rootOf(player)) then
		self:setGeography(company, nil)
	end
	if self.overlandVehicles then self.overlandVehicles:step(company) end
	self:stepRider(company)
end

function Ops:stepRider(company)
	local rider = company.rider
	if not rider then return end
	local player = company.player
	local root = rootOf(player)
	if root ~= rider.root or not rider.cart.model.Parent then
		self:dismount(company, false)
		return
	end
	if rider.overland then
		local formation = self.overlandVehicles.formations[rider.cart]
		if not formation or not formation.canRide or rider.route ~= formation.route then
			self:dismount(company, true)
			return
		end
		local frame = formation.frame
		local gate = Geography.gates[formation.destination]
		local endpoint = if formation.progress >= 97 then gate
			elseif formation.progress <= 3 then Geography.gates[gate.other] else nil
		rider.landing = if endpoint then endpoint.miniature:Lerp(endpoint.overlandArrival, 0.45) + Vector3.yAxis * 3.3
			else (frame * CFrame.new(7, 2.8, 0)).Position
		player.Character:PivotTo(frame * CFrame.new(0, 3.42, 1.75))
		player:SetAttribute("CaravanDestination", formation.destination)
		player:SetAttribute("CaravanProgress", formation.progress)
		player:SetAttribute("CaravanStatus", formation.status)
		player:SetAttribute("CaravanETA", formation.eta)
		return
	end
	local cart = rider.cart
	if cart.status == "Idle" or cart.status == "Paused"
		or (cart.kind == "caravan" and (cart.status == "Disrupted" or cart.status == "Repairing"
			or cart.removing or cart.pending or cart.paused or rider.route ~= cart.route)) then
		self:dismount(company, true)
	else
		player.Character:PivotTo(cart.model:GetPivot() * CFrame.new(0, 5.4, 1.7))
	end
end

function Ops:nearVehicle(company, cart)
	local root = rootOf(company.player)
	if not root then return false end
	local formation = company.overlandOrigin and self.overlandVehicles.formations[cart]
	local position = if formation then formation.frame.Position else cart.model:GetPivot().Position
	return (root.Position - position).Magnitude <= self.tuning.disruption.range
end

return Ops
