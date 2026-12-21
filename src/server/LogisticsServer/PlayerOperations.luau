local TextService = game:GetService("TextService")
local Config = require(game.ReplicatedStorage.LogisticsShared.JourneyConfig)
local Geography = require(game.ReplicatedStorage.LogisticsShared.Geography)
local Overland = require(script.Parent.Overland)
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

function Ops.new(world, region, tuning, getCompany, notify)
	local hq = world[region.start.depot].Headquarters
	local self = setmetatable({world = world, region = region, tuning = tuning, desk = hq.DispatchMap,
		sign = hq.CompanySign.Sign:FindFirstChildOfClass("TextLabel")}, Ops)
	prompt(self.desk, "Open dispatch map", function(player)
		local company = getCompany(player)
		if company and self:atHeadquarters(player) then notify(player, "", "dispatch") end
	end)
	for _, id in Config.towns do
		local post = world[id].TravelPost
		prompt(post, "Return to headquarters", function(player)
			local company = getCompany(player)
			local root = rootOf(player)
			if company and root and (root.Position - post.Position).Magnitude <= 15 then self:returnHome(company) end
		end)
	end
	local overland = Overland.place(world, region, function(player, gateId, source)
		local company = getCompany(player)
		if company then self:crossGateway(company, gateId, source, getCompany) end
	end)
	world.Destroying:Connect(function() overland:Destroy() end)
	world:SetAttribute("ClockEpoch", workspace:GetServerTimeNow())
	return self
end

function Ops:atHeadquarters(player)
	local root = rootOf(player)
	if not root then return false end
	local d = root.Position - self.desk.Position
	return math.abs(d.X) < 11.6 and d.Z > -6.5 and d.Z < 14.4 and math.abs(d.Y) < 7
end

function Ops:setCompanyName(company, name)
	company.name = name
	company.player:SetAttribute("CompanyName", name)
	self.sign.Text = name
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
	if rider.root.Parent then
		if placeBeside and player.Character == rider.root.Parent and rider.cart.model.Parent then
			player.Character:PivotTo(rider.cart.model:GetPivot() * CFrame.new(6, 3.5, 1))
		end
		rider.root.Anchored = false
	end
	self:setRunning(company, false)
end

local function teleport(player, position)
	local root = rootOf(player)
	if not root then return false end
	player.Character:PivotTo(CFrame.new(position))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	return true
end

function Ops:setGeography(company, origin)
	company.overlandOrigin = origin
	company.player:SetAttribute("OverlandOrigin", origin)
end

function Ops:crossGateway(company, gateId, source, getCompany)
	local player = company.player
	local root, humanoid = rootOf(player)
	local scale = company.overlandOrigin and Geography.scale.overland or Geography.scale.localWorld
	if not root or humanoid.SeatPart or company.rider or company.crossing or source ~= scale then return false end
	local position, destination = Geography.destination(scale, company.overlandOrigin, gateId, root.Position)
	if not position then return false end

	company.crossing = true
	if workspace.StreamingEnabled and getCompany then
		pcall(function() player:RequestStreamAroundAsync(position, 2) end)
	end
	company.crossing = nil
	if getCompany and getCompany(player) ~= company then return false end
	if rootOf(player) ~= root or company.rider or humanoid.SeatPart
		or scale ~= (company.overlandOrigin and Geography.scale.overland or Geography.scale.localWorld)
		or not Geography.destination(scale, company.overlandOrigin, gateId, root.Position) then return false end
	if not teleport(player, position) then return false end

	company.travelCharacter = player.Character
	self:setGeography(company, if destination == Geography.scale.overland then gateId else nil)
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
	if not teleport(company.player, self.desk.Position + Vector3.new(1, 1.8, 6)) then return false end
	self:setGeography(company, nil)
	return true
end

function Ops:travel(company, target)
	local fromHQ = self:atHeadquarters(company.player)
	if table.find(Config.towns,target) or target == self.tuning.regionalDepot.id then
		if company.rider then return "Dismount before fast travel." end
		if not company.journey:travelAllowed(target) then return "Visit this town on foot to unlock travel." end
		if not fromHQ and not self:atTravelStop(company) then
			return "Start town travel from headquarters, an explored town's return post, or Ridge Depot."
		end
		if teleport(company.player, self.region.nodes[target].pos + Vector3.new(0, 3.3, 16)) then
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
	if not root or not cart or not cart.route or cart.status == "Idle" or cart.status == "Paused" then
		return "Choose an active vehicle."
	end
	self:dismount(company, false)
	company.rider = {root = root, cart = cart}
	company.excursion = true
	company.player:SetAttribute("RidingVehicle", cart.id)
	company.player:SetAttribute("ReturnAvailable", true)
	self:setRunning(company, false)
	root.Anchored = true
	self:step(company)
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
	local depot = self.tuning.regionalDepot.id
	return company.journey:travelAllowed(depot)
		and (root.Position-self.region.nodes[depot].pos).Magnitude<=25
end

function Ops:step(company)
	local player = company.player
	if company.overlandOrigin and (player.Character ~= company.travelCharacter or not rootOf(player)) then
		self:setGeography(company, nil)
	end
	local rider = company.rider
	if not rider then return end
	local root = rootOf(company.player)
	if root ~= rider.root or not rider.cart.model.Parent then
		self:dismount(company, false)
	elseif rider.cart.status == "Idle" or rider.cart.status == "Paused" then
		self:dismount(company, true)
	else
		company.player.Character:PivotTo(rider.cart.model:GetPivot() * CFrame.new(0, 5.4, 1.7))
	end
end

function Ops:nearVehicle(company, cart)
	local root = rootOf(company.player)
	return root and (root.Position - cart.model:GetPivot().Position).Magnitude <= self.tuning.disruption.range
end

return Ops
