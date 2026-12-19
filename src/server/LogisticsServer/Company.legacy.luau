local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local shared = ReplicatedStorage:WaitForChild("LogisticsShared")
local region = require(shared:WaitForChild("Region"))
local tuning = require(shared:WaitForChild("Tuning"))
local Clock = require(shared:WaitForChild("WorldClock"))
local landscape = require(script.Parent:WaitForChild("Landscape"))
local Weather = require(script.Parent:WaitForChild("Weather"))
local Fleet = require(script.Parent:WaitForChild("Fleet"))
local Economy = require(script.Parent:WaitForChild("FreightEconomy"))
local FreightConfig = require(script.Parent:WaitForChild("FreightConfig"))
local Data = require(script.Parent:WaitForChild("CompanyData"))
local Storage = require(script.Parent:WaitForChild("CompanyStorage"))
local Progression = require(script.Parent:WaitForChild("Progression"))
local Companions = require(script.Parent:WaitForChild("Companions"))
local Journey = require(script.Parent:WaitForChild("Journey"))
local NPC = require(script.Parent:WaitForChild("JourneyNPC"))
local PlayerOperations = require(script.Parent:WaitForChild("PlayerOperations"))

landscape.generate(region)
local world = workspace.LogisticsRegion
local weather = Weather.new(world, workspace:GetServerTimeNow())
local fleet = Fleet.new(region, tuning, world, landscape)
-- Static shop previews use the same geometry as the vehicles in the world.
local catalog = Instance.new("Folder")
catalog.Name = "Catalog"
local ox = fleet.template:Clone()
ox.Name, ox.Parent = "ox", catalog
landscape.horseWagon(catalog, Vector3.zero).Name = "horse"
catalog.Parent = shared
local projects = {}
local active
local shuttingDown = false
local cloud = game.GameId > 0 and script:GetAttribute("CloudUniverseId") == game.GameId
	and (not RunService:IsStudio() or script:GetAttribute("AllowStudioCloudTest") == true)
local testScope = RunService:IsStudio() and script:GetAttribute("TestDataStoreScope") or nil
local storage = Storage.new(cloud and Storage.cloudAdapter(testScope) or Storage.localAdapter(), {
	attempts = 3, retryDelay = 1, leaseSeconds = 150,
})
local request = Instance.new("RemoteEvent")
request.Name = "CompanyRequest"
local delivery = Instance.new("RemoteEvent")
delivery.Name = "FreightDelivered"
local milestone = Instance.new("RemoteEvent")
milestone.Name = "CompanyMilestone"
local function currentCompany(player)
	if active and active.player == player and active.company and not active.closing and not active.frozen
		and active.session.expires > os.time() + 2 then return active.company end
	return nil
end
local operations = PlayerOperations.new(world, region, tuning, currentCompany, function(player, ...)
	milestone:FireClient(player, ...)
end)

NPC.place(world,region,currentCompany)

local function sectionsFor(id, alignment)
	world[id]:SetAttribute("Alignment", alignment)
	local points = fleet:path(region.links[id].from, {id})
	-- The routing path rides just above the surface. Construction uses the ground alignment.
	for i, point in points do points[i] = point - Vector3.yAxis * 0.2 end
	return points, landscape.beginRoad(world[id], points, region.links[id].bridgeSegment)
end

local function beginProject(company, id, alignment, now, remaining, savedSeconds)
	local road = world[id]
	local points, sections = sectionsFor(id, alignment)
	local paved = math.floor(math.clamp(1 - remaining / tuning.roadQuality.graded.seconds, 0, 1) * #sections)
	for i = 1, paved do landscape.finishSection(sections[i]) end
	local direction = (points[3] - points[2]).Unit
	local site, post = landscape.workPost(road, points[2] + direction:Cross(Vector3.yAxis) * 15)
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
	prompt.Enabled = savedSeconds < tuning.roadQuality.graded.seconds * tuning.maxAssistFraction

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
		local cap = tuning.roadQuality.graded.seconds * tuning.maxAssistFraction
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
			world[id]:SetAttribute("Quality", "graded")
			world[id]:SetAttribute("State", "Open")
		else
			beginProject(company, id, alignment, now, saved.remaining, saved.saved)
		end
	end
end

local function commission(company, id, alignment, now)
	local link = region.links[id]
	if not link then return "Select an available road corridor." end
	if world[id]:GetAttribute("State") ~= "Available" then return "This road has already been commissioned." end
	local option = tuning.roadAlignments[alignment]
	if not option or (alignment == "western" and not link.alternate) then return "Select a valid alignment." end
	local grade = tuning.roadQuality.graded
	if not grade.available or (grade.technology and not company[grade.technology]) then return "This upgrade is locked." end
	local cost = option.cost or grade.cost
	if not company.economy:canInvest(cost) then return "Not enough available credits to commission this road." end
	beginProject(company, id, alignment, now, grade.seconds, 0)
	company.economy:invest(cost, "Roads")
	return option.name .. " road commissioned."
end

local function resetWorld()
	world:Destroy()
	table.clear(projects)
	if shuttingDown then return end
	landscape.generate(region)
	world = workspace.LogisticsRegion
	weather = Weather.new(world, workspace:GetServerTimeNow())
	fleet = Fleet.new(region, tuning, world, landscape)
	NPC.place(world,region,currentCompany)
	operations = PlayerOperations.new(world, region, tuning, currentCompany, function(player, ...)
		milestone:FireClient(player, ...)
	end)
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
	end, function(record)
		Data.migrate(record, region)
	end)
	if not data then
		player:SetAttribute("CompanyStatus", loadMessages[reason] or loadMessages.unavailable)
		active = nil
		return
	end
	-- Only show saved text after re-filtering it for the current session.
	-- Keep the original saved value on a filter outage so progress is not erased.
	local function check(name)
		if name then return PlayerOperations.filterName(player,name,tuning.maxNameLength) end
	end
	local displayName, petName = check(data.name), check(data.companion.name)
	local vehicles = {}
	for index, record in data.vehicles do
		local vehicle = table.clone(record)
		vehicle.name = check(record.name)
		if not vehicle.name then vehicle.savedName = record.name end
		vehicles[index] = vehicle
	end
	if slot.closing or shuttingDown or player.Parent ~= Players then
		storage:save(session, data, true)
		active = nil
		return
	end
	local company = {
		id = "company_" .. userId, ownerId = userId, player = player, credits = data.credits,
		companion = data.companion,
		depot = region.start.depot, fleet = {}, cartsById = {}, nextRequest = 0, lastRequestId = 0,
		revenueNotified = data.economy.revenue >= tuning.notifications.revenueMilestone,
		horse = data.horse, deliveredByTown = data.deliveredByTown, grownTowns = data.grownTowns,
		landscape = landscape, notify = function(...) milestone:FireClient(player, ...) end,
	}
	local now = workspace:GetServerTimeNow()
	local ok, err = pcall(function()
		restoreRoads(company, data.roads, now)
		company.economy = Economy.new(company, player, now, function(...)
			delivery:FireClient(player, ...)
		end, data.economy, tuning.vehicles.ox.tripCost, function(id, quantity)
			company.progression:record(id, quantity)
			if company.journey then company.journey:refresh(false) end
			local threshold = tuning.notifications.revenueMilestone
			if company.economy.freightRevenue >= threshold and not company.revenueNotified then
				company.revenueNotified = true
				company.notify(("%d freight credits earned"):format(threshold), "finance")
			end
		end)
		company.progression = Progression.new(region, tuning, world, landscape, company, player, company.notify)
		fleet:initialize(company, player, vehicles)
		fleet:restore(company, data.vehicles, now)
		company.journey = Journey.new(company,region,world,data.journey)
		operations:setCompanyName(company, displayName or tuning.defaultCompanyName)
		if not displayName then company.savedName = data.name end
		Companions.publish(company, tuning, petName)
		operations:setRunning(company, false)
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
	company.economy:invest(vehicle.price, "Vehicles")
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
	if action == "Run" and type(value) == "boolean" and target == nil then
		operations:setRunning(company, value)
		return
	end
	local now = workspace:GetServerTimeNow()
	if now < company.nextRequest then return end
	company.nextRequest = now + 0.2

	local message
	if action == "Commission" and type(target) == "string" and (value == nil or type(value) == "string") then
		message = company.journey:level(target)>0 and commission(company,target,value or "direct",now)
			or "Discover this corridor first."
	elseif action == "BuyCart" and target == nil and value == nil then
		message = buyVehicle(company, "ox")
	elseif action == "BuyWagon" and target == nil and value == nil then
		message = buyVehicle(company, "horse")
	elseif action == "UnlockHorse" and target == nil and value == nil then
		message = company.progression:unlockHorse()
	elseif action == "Assign" and type(target) == "string" and type(value) == "string" then
		message = company.journey:level(value)>0 and fleet:assign(company,target,value,now)
			or "Discover this freight opportunity first."
	elseif action == "Unassign" and type(target) == "string" and value == nil then
		message = fleet:unassign(company, target)
	elseif action == "Pause" and type(target) == "string" and type(value) == "boolean" then
		message = fleet:pause(company, target, value, now)
	elseif action == "Recover" and target == nil and value == nil then
		message = company.economy:recover()
	elseif action == "Travel" and type(target) == "string" and value == nil then
		message = operations:travel(company, target)
	elseif action == "OpenDispatch" and target == nil and value == nil then
		if operations:atHeadquarters(player) then milestone:FireClient(player, "", "dispatch") end
		return
	elseif action == "ReturnHQ" and target == nil and value == nil and company.excursion then
		operations:returnHome(company)
		message = "Returned to headquarters."
	elseif action == "Dismount" and target == nil and value == nil and company.rider then
		operations:dismount(company, true)
		message = "Dismounted."
	elseif action == "Repair" and type(target) == "string" and value == nil then
		local cart = company.cartsById[target]
		message = cart and operations:nearVehicle(company, cart) and fleet:repair(cart, now)
			or "Move closer to your vehicle to repair it."
	elseif action == "NPCChoice" and type(target) == "string" and type(value) == "string" then
		message = NPC.choose(company,region,target,value)
	elseif action == "Adopt" and type(target) == "string" and value == nil then
		message = Companions.adopt(company,player,target,region,tuning)
	elseif action == "Rename" and type(target) == "string" and type(value) == "string" then
		local cart = company.cartsById[target]
		local pet = Companions.owns(company,player,target)
		if target ~= "company" and not cart and not pet then return end
		if now < (company.nextName or 0) then
			request:FireClient(player, ("Try renaming again in %ds."):format(math.ceil(company.nextName-now)))
			return
		end
		company.nextName = now + tuning.nameCooldown
		local name = PlayerOperations.filterName(player, value, tuning.maxNameLength)
		if currentCompany(player) ~= company then return end
		if not name then
			message = "That name could not be accepted. Try another."
		elseif pet then
			company.companion.name = name
			Companions.publish(company,tuning,name)
			message = "Companion renamed."
		elseif cart then
			fleet:nameCart(cart, name)
			message = "Vehicle renamed."
		else
			company.savedName = nil
			operations:setCompanyName(company, name)
			message = "Company renamed."
		end
	else
		message = "Invalid company request."
	end
	company.journey:refresh(false)
	request:FireClient(player, message)
end)

local function capture(slot)
	return Data.capture(slot.company, projects, world, region, slot.frozenAt or workspace:GetServerTimeNow(), fleet)
end

local function freeze(slot)
	if slot.frozen then return end
	slot.frozen = true
	operations:dismount(slot.company, true)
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
	operations:dismount(slot.company, false)
	while slot.saving do task.wait() end
	local ok = storage:save(slot.session, capture(slot), true)
	if not ok then
		warn("Could not confirm final company save for", slot.company.id)
		slot.player:SetAttribute("CompanyStatus", "Final save failed. Your last successful save was kept.")
	end
	resetWorld()
	active = nil
end

if cloud and RunService:IsStudio() and type(testScope) == "string" and testScope ~= "" and testScope ~= "global"
	and script:GetAttribute("DeveloperResetEnabled") == true then
	local reset = Instance.new("BindableFunction")
	reset.Name = "LogisticsDeveloperReset"
	local authorization = {}
	local allowed = script:GetAttribute("ResetDeveloperUserIds")
	if type(allowed) == "string" then
		for entry in string.gmatch(allowed, "[^,]+") do
			local id = entry:match("^%s*(%d+)%s*$")
			if id then authorization[tonumber(id)] = true end
		end
	end
	local challenges = {}
	reset.OnInvoke = function(operator, targetId, confirmation)
		if typeof(operator) ~= "Instance" or not operator:IsA("Player") or operator.Parent ~= Players
			or not authorization[operator.UserId] then return false, "Unauthorized." end
		local slot = active
		if type(targetId) ~= "number" or not slot or not currentCompany(slot.player) or slot.player.UserId ~= targetId then
			return false, "The target company must be loaded in this test server."
		end
		local now = os.clock()
		if confirmation == nil then
			local token = game:GetService("HttpService"):GenerateGUID(false)
			challenges[operator.UserId] = {token = token, session = slot, expires = now + 30}
			return false, token
		end
		local challenge = challenges[operator.UserId]
		challenges[operator.UserId] = nil
		if not challenge or challenge.session ~= slot or challenge.token ~= confirmation or now >= challenge.expires then
			return false, "Reset confirmation expired or did not match."
		end
		slot.closing = true
		operations:dismount(slot.company, false)
		while slot.saving do task.wait() end
		local ok = storage:save(slot.session, Data.new(targetId, region), true)
		if not ok then
			-- A failed acknowledgement may have committed. The old company must never save again.
			warn("Reset result unknown for company", targetId)
		end
		slot.player:Kick(ok and "Test company reset. Rejoin to start again." or "Reset could not be confirmed. Rejoin to check your save.")
		resetWorld()
		active = nil
		return ok, ok and "Company reset." or "Storage did not confirm the reset."
	end
	reset.Parent = game:GetService("ServerStorage")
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
local nextLighting = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.05 then return end
	local step = elapsed
	elapsed = 0
	local now = workspace:GetServerTimeNow()
	if world.Parent then weather:step(now) end
	local epoch = world.Parent and world:GetAttribute("ClockEpoch")
	if epoch and now >= nextLighting then
		nextLighting = now + 0.2
		local hour = Clock.hour(epoch, now, tuning.daySeconds)
		local sun = Clock.daylight(hour)
		Lighting.ClockTime = hour
		Lighting.Brightness = 1.45 + sun * 1.2
		Lighting.OutdoorAmbient = Color3.fromRGB(97, 107, 138):Lerp(Color3.fromRGB(164, 167, 165), sun)
	end
	local slot = active
	if not slot or not slot.company or slot.closing or slot.frozen then return end
	if slot.session.expires <= os.time() + 2 then
		if not slot.saving then freeze(slot) end
		return
	end
	for id, project in projects do
		local progress = math.clamp(1 - (project.finish - now) / tuning.roadQuality.graded.seconds, 0, 1)
		local sectionCount = math.floor(progress * #project.sections)
		for i = project.paved + 1, sectionCount do
			landscape.finishSection(project.sections[i])
		end
		project.paved = sectionCount
		if now >= project.finish then
			project.site:Destroy()
			project.road:SetAttribute("Quality", "graded")
			project.road:SetAttribute("State", "Open")
			for _, cart in slot.company.fleet do fleet:updateETA(cart, now) end
			slot.company.notify(region.links[id].name .. " graded", "road", id)
			projects[id] = nil
			slot.company.journey:refresh(false)
		end
	end
	local company = slot.company
	company.economy:update(now)
	for _, cart in company.fleet do fleet:step(cart, now, step) end
	operations:step(company)
	if now >= (slot.nextDiscoveryCheck or 0) then
		slot.nextDiscoveryCheck = now + 0.5
		local root = not company.rider and NPC.root(company.player)
		if root then company.journey:visit(root.Position) end
		if not company.horse and not company.techNotified and company.economy.service then
			local _,eligible = company.progression:horseRequirements()
			if eligible then
				company.techNotified = true
				company.notify("Horse Wagon technology is available", "technology")
			end
		end
	end
	if time() >= slot.nextSave and not slot.saving then autosave(slot) end
end)
