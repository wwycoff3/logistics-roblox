local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage:WaitForChild("LogisticsShared")
local region = require(shared:WaitForChild("Region"))
local tuning = require(shared:WaitForChild("Tuning"))
local landscape = require(script.Parent:WaitForChild("Landscape"))
local Fleet = require(script.Parent:WaitForChild("Fleet"))
local Economy = require(script.Parent:WaitForChild("FreightEconomy"))
local FreightConfig = require(script.Parent:WaitForChild("FreightConfig"))
local Data = require(script.Parent:WaitForChild("CompanyData"))
local Storage = require(script.Parent:WaitForChild("CompanyStorage"))
local Progression = require(script.Parent:WaitForChild("Progression"))

landscape.generate(region)
local world = workspace.LogisticsRegion
local fleet = Fleet.new(region, tuning, world, landscape)
local projects = {}
local active
local shuttingDown = false
local cloud = game.GameId > 0 and script:GetAttribute("CloudUniverseId") == game.GameId
	and (not RunService:IsStudio() or script:GetAttribute("AllowStudioCloudTest") == true)
local storage = Storage.new(cloud and Storage.cloudAdapter() or Storage.localAdapter(), {
	attempts = 3, retryDelay = 1, leaseSeconds = 150,
})
local request = Instance.new("RemoteEvent")
request.Name = "CompanyRequest"
local delivery = Instance.new("RemoteEvent")
delivery.Name = "FreightDelivered"
local milestone = Instance.new("RemoteEvent")
milestone.Name = "CompanyMilestone"

local function sectionsFor(id, alignment)
	world[id]:SetAttribute("Alignment", alignment)
	local points = fleet:path(region.links[id].from, {id})
	-- The routing path rides just above the surface. Construction uses the ground alignment.
	for i, point in points do points[i] = point - Vector3.yAxis * 0.2 end
	return points, landscape.beginRoad(world[id], points)
end

local function beginProject(company, id, alignment, now, remaining, savedSeconds)
	local road = world[id]
	local points, sections = sectionsFor(id, alignment)
	local paved = math.floor(math.clamp(1 - remaining / tuning.roadBuildSeconds, 0, 1) * #sections)
	for i = 1, paved do landscape.finishSection(sections[i]) end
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
		road = road, ownerId = company.ownerId, sections = sections, paved = paved, site = site,
		finish = now + remaining, saved = savedSeconds, nextAssist = now,
	}
	projects[id] = project
	road:SetAttribute("FinishAt", project.finish)
	road:SetAttribute("SavedSeconds", savedSeconds)
	road:SetAttribute("State", "Building")
	prompt.Enabled = savedSeconds < tuning.roadBuildSeconds * tuning.maxAssistFraction

	prompt.Triggered:Connect(function(worker)
		if not active or active.player ~= worker or active.closing or active.frozen
			or active.company ~= company or active.session.expires <= os.time() + 2
			or projects[id] ~= project then return end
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
end

local function restoreRoads(company, roads, now)
	for id, saved in roads do
		local alignment = type(saved) == "table" and saved.alignment or "direct"
		if saved == true or saved.open or saved.remaining == 0 then
			local _, sections = sectionsFor(id, alignment)
			for _, section in sections do landscape.finishSection(section) end
			world[id]:SetAttribute("State", "Open")
		else
			beginProject(company, id, alignment, now, saved.remaining, saved.saved)
		end
	end
end

local function commission(company, id, alignment, now)
	local link = region.links[id]
	if not link or not link.planned then return "Select an available road corridor." end
	if world[id]:GetAttribute("State") ~= "Available" then return "This road has already been commissioned." end
	local option = tuning.roadAlignments[alignment]
	if not option or (alignment == "western" and not link.alternate) then return "Select a valid alignment." end
	if not company.economy:canInvest(option.cost) then return "Not enough available credits to commission this road." end
	beginProject(company, id, alignment, now, tuning.roadBuildSeconds, 0)
	company.economy:invest(option.cost)
	return option.name .. " road commissioned."
end

local function resetWorld()
	world:Destroy()
	table.clear(projects)
	if shuttingDown then return end
	landscape.generate(region)
	world = workspace.LogisticsRegion
	fleet = Fleet.new(region, tuning, world, landscape)
end

local loadMessages = {
	invalid = "This company save could not be read. Your saved data was kept.",
	busy = "This company is open in another server. Wait for it to close, then rejoin.",
	unavailable = "Could not load your company. Rejoin to try again.",
}

local function initialize(player)
	if shuttingDown or active then
		player:SetAttribute("CompanyStatus", "This region is already in use. Join a fresh server to open your company.")
		return
	end
	local slot = {player = player}
	active = slot
	player:SetAttribute("CompanyStatus", "Loading your company…")
	local userId = player.UserId
	local data, session, reason = storage:load(userId, function()
		return Data.new(userId, region)
	end, function(record)
		return Data.valid(record, userId, region, tuning, FreightConfig)
	end)
	if not data then
		player:SetAttribute("CompanyStatus", loadMessages[reason] or loadMessages.unavailable)
		active = nil
		return
	end
	if slot.closing or shuttingDown or player.Parent ~= Players then
		storage:save(session, data, true)
		active = nil
		return
	end
	local company = {
		id = "company_" .. userId, ownerId = userId, player = player, credits = data.credits,
		depot = region.start.depot, fleet = {}, cartsById = {}, nextRequest = 0, lastRequestId = 0,
		horse = data.horse, deliveredByTown = data.deliveredByTown, grownTowns = data.grownTowns,
	}
	local now = workspace:GetServerTimeNow()
	local ok, err = pcall(function()
		restoreRoads(company, data.roads, now)
		company.economy = Economy.new(company, player, now, function(...)
			delivery:FireClient(player, ...)
		end, data.economy, tuning.vehicles.ox.tripCost, function(id, quantity)
			company.progression:record(id, quantity)
		end)
		company.progression = Progression.new(region, tuning, world, landscape, company, player, function(message)
			milestone:FireClient(player, message)
		end)
		fleet:initialize(company, player, data.vehicles)
		fleet:restore(company, data.vehicles, now)
	end)
	if not ok then
		warn("Company restore failed", err)
		player:SetAttribute("CompanyStatus", loadMessages.invalid)
		-- Release the lease with the original payload, before any partial restore can be saved.
		storage:save(session, data, true)
		resetWorld()
		active = nil
		return
	end
	slot.session = session
	slot.company = company
	slot.nextSave = time() + 30
	player:SetAttribute("CompanyId", company.id)
	player:SetAttribute("FleetCount", #company.fleet)
	player:SetAttribute("CloudSaves", cloud)
	player:SetAttribute("CompanyReady", true)
	player:SetAttribute("CompanyStatus", nil)
end

local function buyVehicle(company, kind)
	local vehicle = tuning.vehicles[kind]
	if kind == "horse" and not company.horse then return "Unlock Horse Wagon technology first." end
	if not company.economy:canInvest(vehicle.price) then
		return "Not enough available credits for this vehicle."
	end
	fleet:addCart(company, kind)
	company.economy:invest(vehicle.price)
	company.player:SetAttribute("FleetCount", #company.fleet)
	return vehicle.name .. " purchased."
end

request.OnServerEvent:Connect(function(player, action, target, value, requestId)
	local slot = active
	if not slot or slot.player ~= player or slot.closing or slot.frozen or not slot.company
		or slot.session.expires <= os.time() + 2 then return end
	local company = slot.company
	if type(requestId) ~= "number" or requestId % 1 ~= 0 or requestId > 2^53 - 1
		or requestId <= company.lastRequestId then return end
	company.lastRequestId = requestId
	local now = workspace:GetServerTimeNow()
	if now < company.nextRequest then return end
	company.nextRequest = now + 0.2

	local message
	if action == "Commission" and type(target) == "string" and (value == nil or type(value) == "string") then
		message = commission(company, target, value or "direct", now)
	elseif action == "BuyCart" and target == nil and value == nil then
		message = buyVehicle(company, "ox")
	elseif action == "BuyWagon" and target == nil and value == nil then
		message = buyVehicle(company, "horse")
	elseif action == "UnlockHorse" and target == nil and value == nil then
		message = company.progression:unlockHorse()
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

local function capture(slot)
	return Data.capture(slot.company, projects, world, region, slot.frozenAt or workspace:GetServerTimeNow(), fleet)
end

local function freeze(slot)
	if slot.frozen then return end
	slot.frozen = true
	slot.frozenAt = workspace:GetServerTimeNow()
	slot.player:SetAttribute("CompanyStatus", "Saving stopped. Rejoin to reopen your company.")
end

local function autosave(slot)
	slot.saving = true
	local data = capture(slot)
	task.spawn(function()
		local ok, reason = storage:save(slot.session, data, false)
		slot.nextSave = time() + (ok and 30 or 10)
		slot.saving = false
		if slot.closing or slot.frozen then return end
		if reason == "lost" then
			freeze(slot)
		else
			slot.player:SetAttribute("CompanyStatus", if ok then nil else "Save failed. Retrying automatically…")
		end
	end)
end

local function close(slot)
	if slot.closing then return end
	slot.closing = true
	slot.frozenAt = slot.frozenAt or workspace:GetServerTimeNow()
	if not slot.company then return end -- The outstanding load releases its own lease.
	while slot.saving do task.wait() end
	local ok = storage:save(slot.session, capture(slot), true)
	if not ok then
		warn("Could not confirm final company save for", slot.company.id)
		slot.player:SetAttribute("CompanyStatus", "Final save failed. Your last successful save was kept.")
	end
	resetWorld()
	active = nil
end

request.Parent = shared
delivery.Parent = shared
milestone.Parent = shared
Players.PlayerAdded:Connect(initialize)
Players.PlayerRemoving:Connect(function(player)
	if active and active.player == player then close(active) end
end)
game:BindToClose(function()
	shuttingDown = true
	if active then task.spawn(close, active) end
	local deadline = time() + 25
	while active and time() < deadline do task.wait() end
end)
for _, player in Players:GetPlayers() do task.spawn(initialize, player) end

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.05 then return end
	local step = elapsed
	elapsed = 0
	local slot = active
	if not slot or not slot.company or slot.closing or slot.frozen then return end
	if slot.session.expires <= os.time() + 2 then
		if not slot.saving then freeze(slot) end
		return
	end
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
	local company = slot.company
	company.economy:update(now)
	for _, cart in company.fleet do fleet:step(cart, now, step) end
	if time() >= slot.nextSave and not slot.saving then autosave(slot) end
end)
