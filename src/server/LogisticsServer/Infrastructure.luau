local Infrastructure = {}
Infrastructure.__index = Infrastructure

function Infrastructure.new(region, tuning, world, landscape, fleet, currentCompany)
	return setmetatable({
		region = region, tuning = tuning, world = world, landscape = landscape,
		fleet = fleet, currentCompany = currentCompany, projects = {}, surfaces = {},
	}, Infrastructure)
end

-- Each alignment is built once. Further work resurfaces the same ordered parts,
-- leaving the bridge, lane geometry and in-flight vehicles undisturbed.
function Infrastructure:_survey(id, alignment)
	local link, road = self.region.links[id], self.world[id]
	road:SetAttribute("Alignment", alignment)
	local points = self.fleet:path(link.from, {id})
	for i, point in points do points[i] = point - Vector3.yAxis * 0.2 end
	local direction = (points[3] - points[2]).Unit
	self.surfaces[id] = {
		sections = self.landscape.beginRoad(road, points, link.bridgeSegment),
		postPosition = points[2] + direction:Cross(Vector3.yAxis) * 15,
	}
end

local function open(road, quality)
	road:SetAttribute("Quality", quality)
	road:SetAttribute("TargetQuality", nil)
	road:SetAttribute("FinishAt", nil)
	road:SetAttribute("SavedSeconds", nil)
	road:SetAttribute("State", "Open")
end

function Infrastructure:_advance(project, now)
	local duration = self.tuning.roadQuality[project.target].seconds
	local progress = math.clamp(1 - (project.finish - now) / duration, 0, 1)
	local count = math.floor(progress * #project.sections)
	for i = project.paved + 1, count do
		self.landscape.finishSection(project.sections[i], project.target)
	end
	project.paved = count
end

function Infrastructure:_begin(company, id, target, now, remaining, savedSeconds)
	local tuning, road, surface = self.tuning, self.world[id], self.surfaces[id]
	local site, post = self.landscape.workPost(road, surface.postPosition)
	local project = {
		road = road, target = target, sections = surface.sections, paved = 0, site = site,
		finish = now + remaining, saved = savedSeconds, nextAssist = now,
	}
	self.projects[id] = project
	self:_advance(project, now)
	road:SetAttribute("FinishAt", project.finish)
	road:SetAttribute("SavedSeconds", savedSeconds)
	road:SetAttribute("TargetQuality", target)
	road:SetAttribute("State", "Building")

	local cap = tuning.roadQuality[target].seconds * tuning.maxAssistFraction
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Help build"
	prompt.ObjectText = "Road works"
	prompt.HoldDuration = 0.45
	prompt.MaxActivationDistance = tuning.assistRange
	prompt.RequiresLineOfSight = false
	prompt.Enabled = savedSeconds < cap
	prompt.Parent = post
	prompt.Triggered:Connect(function(worker)
		if self.currentCompany(worker) ~= company or self.projects[id] ~= project then return end
		local character = worker.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 then return end
		if (root.Position - post.Position).Magnitude > tuning.assistRange then return end

		local time = workspace:GetServerTimeNow()
		if time < project.nextAssist or time >= project.finish then return end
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

function Infrastructure:restore(company, roads, now)
	for id, saved in roads do
		if saved == true then saved = {open = true} end
		self:_survey(id, saved.alignment or "direct")
		local building = not saved.open and saved.remaining > 0
		local quality = saved.quality or saved.target or "graded"
		-- A gravel project already owns a finished graded road underneath.
		if not building or quality == "gravel" then
			local base = if building then "graded" else quality
			for _, section in self.surfaces[id].sections do
				self.landscape.finishSection(section, base)
			end
			open(self.world[id], base)
		end
		if building then self:_begin(company, id, quality, now, saved.remaining, saved.saved) end
	end
end

function Infrastructure:commission(company, id, alignment, now)
	local link = self.region.links[id]
	if not link then return "Select an available road corridor." end
	if self.world[id]:GetAttribute("State") ~= "Available" then return "This road has already been commissioned." end
	local option = self.tuning.roadAlignments[alignment]
	if not option or (alignment == "western" and not link.alternate) then return "Select a valid alignment." end
	local grade = self.tuning.roadQuality.graded
	if not grade.available or (grade.technology and not company[grade.technology]) then return "This upgrade is locked." end
	if not company.economy:canInvest(option.cost) then return "Not enough available credits to commission this road." end
	self:_survey(id, alignment)
	self:_begin(company, id, "graded", now, grade.seconds, 0)
	company.economy:invest(option.cost, "Roads")
	return option.name .. " road commissioned."
end

function Infrastructure:upgrade(company, id, now)
	if not self.region.links[id] then return "Select an available road corridor." end
	local gravel, road = self.tuning.roadQuality.gravel, self.world[id]
	if not gravel.available or not company[gravel.technology] then return "Unlock Gravel Road technology first." end
	if road:GetAttribute("State") ~= "Open" or road:GetAttribute("Quality") ~= gravel.requires then
		return "Select a completed graded road for this upgrade."
	end
	if not company.economy:canInvest(gravel.cost) then return "Not enough available credits for gravel." end
	self:_begin(company, id, "gravel", now, gravel.seconds, 0)
	company.economy:invest(gravel.cost, "Roads")
	return "Gravel upgrade commissioned."
end

function Infrastructure:step(company, now)
	for id, project in self.projects do
		self:_advance(project, now)
		if now < project.finish then continue end
		project.site:Destroy()
		open(project.road, project.target)
		self.projects[id] = nil
		for _, cart in company.fleet do self.fleet:updateETA(cart, now) end
		local suffix = if project.target == "gravel" then " upgraded to gravel" else " graded"
		company.notify(self.region.links[id].name .. suffix, "road", id)
		if company.journey then company.journey:refresh(false) end
	end
end

return Infrastructure
