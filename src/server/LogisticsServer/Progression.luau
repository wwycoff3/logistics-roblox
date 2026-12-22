local Rules = require(game.ReplicatedStorage.LogisticsShared.TechnologyRules)
local FreightConfig = require(script.Parent.FreightConfig)
local Relations = require(script.Parent.RegionalRelations)
local Progression = {}
Progression.__index = Progression

function Progression.new(region, tuning, world, landscape, company, player, notify)
	local self = setmetatable({
		region = region, tuning = tuning, world = world, landscape = landscape,
		company = company, player = player, notify = notify,
	}, Progression)
	for id in company.grownTowns do self:grow(id) end
	for id, count in company.deliveredByTown do world[id]:SetAttribute("DeliveredUnits", count) end
	if company.horse then self:showWagons() end
	self:publish()
	return self
end

function Progression:publish()
	local total = 0
	for _, count in self.company.deliveredByTown do total += count end
	self.total = total
	local player = self.player
	player:SetAttribute("DeliveredUnits", total)
	player:SetAttribute("HorseUnlocked", self.company.horse)
	player:SetAttribute("GravelUnlocked", self.company.gravel == true)
	player:SetAttribute("CaravanUnlocked", self.company.caravanUnlocked == true)
	player:SetAttribute("Era", self.company.horse and "Horse Wagon" or self.region.start.era)
end

function Progression:grow(id)
	local town = self.world[id]
	self.landscape.growTown(town, self.region.nodes[id].pos, id)
	town:SetAttribute("Expanded", true)
end

function Progression:showWagons()
	local id = self.tuning.horseTechnology.showcaseTown
	self.landscape.wagonFacilities(self.world[id], self.region.nodes[id].pos)
	self.world[id]:SetAttribute("WagonFreightStand", true)
end

function Progression:record(id, quantity, route)
	local company = self.company
	local count = (company.deliveredByTown[id] or 0) + quantity
	company.deliveredByTown[id] = count
	self.world[id]:SetAttribute("DeliveredUnits", count)
	local qualifyingUnits, threshold = count, self.tuning.townGrowthUnits
	if route and route.interregional then
		local stats = company.regionalFreight or {}
		company.regionalFreight = stats
		local key = route.interregional
		stats[key] = (stats[key] or 0) + quantity
		if id=="highridge" and route.cargo=="Grain" then
			stats.mountainGrain = (stats.mountainGrain or 0) + quantity
		end
	end
	if id=="highridge" then
		qualifyingUnits = company.regionalFreight and company.regionalFreight.mountainGrain or 0
		threshold = FreightConfig.mountainGrowthGrain
	end
	if qualifyingUnits >= threshold and not company.grownTowns[id] then
		company.grownTowns[id] = true
		company.economy:expandDemand(id)
		self:grow(id)
		self.notify(self.region.nodes[id].name .. (id == "kingston" and " opened a grain market!" or id == "highridge" and " opened the Valley stone trade!" or " expanded its grain market."), "town", id)
	end
	Relations.record(company, route, quantity)
	self:publish()
end

function Progression:horseRequirements()
	local company = self.company
	return Rules.horse(self.tuning,function(kind)
		if kind=="Services" then return company.economy.service and 1 or 0 end
		if kind=="DeliveredUnits" then return self.total end
		return math.max(0,company.credits-company.economy.reserved-company.economy.advance)
	end)
end

function Progression:unlockHorse()
	local company, spec = self.company, self.tuning.horseTechnology
	if company.horse then return "Horse Wagon is already unlocked." end
	local rows, eligible = self:horseRequirements()
	if not eligible then
		for _,row in rows do if not row.met then return row.text end end
	end
	company.horse = true
	company.economy:invest(spec.price, "Research")
	self:publish()
	self:showWagons()
	self.notify("Horse Wagon unlocked! " .. self.region.nodes[spec.showcaseTown].name .. " opened a wagon freight stand.",
		"unlock", spec.showcaseTown)
	return "Horse Wagon technology acquired. Purchase wagons in Vehicles."
end

function Progression:unlockGravel()
	local company = self.company
	if company.gravel then return "Gravel roads are already unlocked." end
	local rows, eligible = Rules.gravel(self.tuning,function(kind,key)
		if kind=="Milestone" then return company.journey.record.milestones[key] == true end
		if kind=="Discovery" then return company.journey:level(key)>0 end
		return math.max(0,company.credits-company.economy.reserved-company.economy.advance)
	end)
	if not eligible then
		for _,row in rows do if not row.met then return row.text end end
	end
	company.gravel = true
	company.economy:invest(self.tuning.gravelTechnology.price,"Research")
	self:publish()
	company.notify("Gravel Road technology unlocked","technology")
	return "Choose a graded corridor on the map to build gravel."
end

function Progression:unlockCaravan()
	local company = self.company
	if company.caravanUnlocked then return "Caravan Transportation is already unlocked." end
	local journey = company.journey
	local rows, eligible = Rules.caravan(self.tuning, function(kind, key)
		if kind == "Milestone" then return journey.record.milestones[key] == true end
		if kind == "Discovery" then return journey:level(key) > 0 end
		if kind == "Stage" then return journey.folder:GetAttribute("Stage_mountain_" .. key) == true end
		return math.max(0, company.credits - company.economy.reserved - company.economy.advance)
	end)
	if not eligible then
		for _, row in rows do if not row.met then return row.text end end
	end
	company.economy:invest(self.tuning.caravanTechnology.price, "Research")
	company.caravanUnlocked = true
	self:publish()
	company.notify("Caravan Transportation unlocked", "technology")
	return "Purchase a caravan leader in Vehicles and add a supporting vehicle."
end

return Progression
