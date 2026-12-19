local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage:WaitForChild("LogisticsShared")
local region = require(shared:WaitForChild("Region"))
local tuning = require(shared:WaitForChild("Tuning"))
local landscape = require(script.Parent:WaitForChild("Landscape"))
local Fleet = require(script.Parent:WaitForChild("Fleet"))
local Economy = require(script.Parent:WaitForChild("FreightEconomy"))

landscape.generate(region)
local world = workspace.LogisticsRegion
local fleet = Fleet.new(region, tuning, world, landscape)
local companies = {}
local projects = {}
local request = Instance.new("RemoteEvent")
request.Name = "CompanyRequest"
local delivery = Instance.new("RemoteEvent")
delivery.Name = "FreightDelivered"

local function initialize(player)
	if companies[player] then return end
	local start = region.start
	local company = {
		id = "company_" .. player.UserId,
		ownerId = player.UserId,
		credits = start.credits,
		depot = start.depot,
		fleet = {},
		cartsById = {},
		nextRequest = 0,
		lastRequestId = 0,
	}
	companies[player] = company
	company.economy = Economy.new(company, player, workspace:GetServerTimeNow(), function(quantity, cargo, payment, reward, repaid)
		delivery:FireClient(player, quantity, cargo, payment, reward, repaid)
	end)
	fleet:initialize(company, player)
	player:SetAttribute("CompanyId", company.id)
	player:SetAttribute("Era", start.era)
	player:SetAttribute("FleetCount", #company.fleet)
end

local function commission(company, id, now)
	local link = region.links[id]
	if not link or not link.planned then return "Select an available road corridor." end
	local road = world[id]
	if road:GetAttribute("State") ~= "Available" then return "This road has already been commissioned." end
	if not company.economy:canInvest(tuning.roadCost) then return "Not enough available credits to commission this road." end

	local points = fleet:path(link.from, {id})
	-- The routing path rides just above the surface. Construction uses the ground alignment.
	for i, point in points do points[i] = point - Vector3.yAxis * 0.2 end
	local sections = landscape.beginRoad(road, points)
	local direction = (points[3] - points[2]).Unit
	local site, post = landscape.workPost(road, points[2] + direction:Cross(Vector3.yAxis) * 8)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Help build"
	prompt.ObjectText = "Road works"
	prompt.HoldDuration = 0.45
	prompt.MaxActivationDistance = tuning.assistRange
	prompt.RequiresLineOfSight = false
	prompt.Parent = post

	local project = {
		road = road, ownerId = company.ownerId, sections = sections, paved = 0, site = site,
		started = now, finish = now + tuning.roadBuildSeconds, saved = 0, nextAssist = now,
	}
	projects[id] = project
	road:SetAttribute("FinishAt", project.finish)
	road:SetAttribute("SavedSeconds", 0)
	road:SetAttribute("State", "Building")
	company.economy:invest(tuning.roadCost)

	prompt.Triggered:Connect(function(worker)
		local workerCompany = companies[worker]
		if not workerCompany or workerCompany.ownerId ~= project.ownerId or projects[id] ~= project then return end
		local character = worker.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 then return end
		if (root.Position - post.Position).Magnitude > tuning.assistRange then return end

		local time = workspace:GetServerTimeNow()
		if time < project.nextAssist or time >= project.finish then return end
		local cap = tuning.roadBuildSeconds * tuning.maxAssistFraction
		local saved = math.min(tuning.assistSeconds, cap - project.saved, project.finish - time)
		if saved <= 0 then return end

		project.nextAssist = time + tuning.assistCooldown
		project.saved += saved
		project.finish -= saved
		road:SetAttribute("FinishAt", project.finish)
		road:SetAttribute("SavedSeconds", project.saved)
		if project.saved >= cap then prompt.Enabled = false end
	end)

	return "Road construction commissioned."
end

request.OnServerEvent:Connect(function(player, action, target, value, requestId)
	local company = companies[player]
	if not company or company.ownerId ~= player.UserId then return end
	if type(requestId) ~= "number" or requestId % 1 ~= 0 or requestId > 2^53 - 1
		or requestId <= company.lastRequestId then return end
	company.lastRequestId = requestId
	local now = workspace:GetServerTimeNow()
	if now < company.nextRequest then return end
	company.nextRequest = now + 0.2

	local message
	if action == "Commission" and type(target) == "string" and value == nil then
		message = commission(company, target, now)
	elseif action == "BuyCart" and target == nil and value == nil then
		if not company.economy:canInvest(tuning.cartCost) then
			message = "Not enough available credits to buy an ox cart."
		else
			fleet:addCart(company)
			company.economy:invest(tuning.cartCost)
			player:SetAttribute("FleetCount", #company.fleet)
			message = "Ox cart purchased."
		end
	elseif action == "Assign" and type(target) == "string" and type(value) == "string" then
		message = fleet:assign(company, target, value, now)
	elseif action == "Pause" and type(target) == "string" and type(value) == "boolean" then
		message = fleet:pause(company, target, value, now)
	elseif action == "Recover" and target == nil and value == nil then
		message = company.economy:recover()
	else
		message = "Invalid company request."
	end
	request:FireClient(player, message)
end)

Players.PlayerAdded:Connect(initialize)
Players.PlayerRemoving:Connect(function(player)
	local company = companies[player]
	if company then
		fleet:remove(company)
		companies[player] = nil
	end
end)
for _, player in Players:GetPlayers() do initialize(player) end
request.Parent = shared
delivery.Parent = shared

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.05 then return end
	local now = workspace:GetServerTimeNow()
	for id, project in projects do
		local progress = math.clamp(1 - (project.finish - now) / tuning.roadBuildSeconds, 0, 1)
		local sectionCount = math.floor(progress * #project.sections)
		for i = project.paved + 1, sectionCount do
			landscape.finishSection(project.sections[i])
		end
		project.paved = sectionCount
		if now >= project.finish then
			project.site:Destroy()
			project.road:SetAttribute("State", "Open")
			projects[id] = nil
		end
	end
	for _, company in companies do
		company.economy:update(now)
		for _, cart in company.fleet do fleet:step(cart, now, elapsed) end
	end
	elapsed = 0
end)
