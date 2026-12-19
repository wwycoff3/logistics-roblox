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

function Progression:record(id, quantity)
	local company = self.company
	local count = (company.deliveredByTown[id] or 0) + quantity
	company.deliveredByTown[id] = count
	self.world[id]:SetAttribute("DeliveredUnits", count)
	if count >= self.tuning.townGrowthUnits and not company.grownTowns[id] then
		company.grownTowns[id] = true
		company.economy:expandDemand(id)
		self:grow(id)
		self.notify(self.region.nodes[id].name .. (id == "kingston" and " opened a grain market!" or " expanded its grain market."), "town", id)
	end
	self:publish()
end

function Progression:unlockHorse()
	local company, spec = self.company, self.tuning.horseTechnology
	if company.horse then return "Horse Wagon is already unlocked." end
	local services = company.economy.service and 1 or 0
	if services < spec.services or self.total < spec.deliveries then
		return ("Horse Wagon requires %d established service and %d delivered units."):format(spec.services, spec.deliveries)
	end
	if not company.economy:canInvest(spec.price) then
		return "Not enough available credits to unlock Horse Wagon."
	end
	company.horse = true
	company.economy:invest(spec.price, "Research")
	self:publish()
	self:showWagons()
	self.notify("Horse Wagon unlocked! " .. self.region.nodes[spec.showcaseTown].name .. " opened a wagon freight stand.",
		"unlock", spec.showcaseTown)
	return "Horse Wagon technology acquired. Purchase wagons in Vehicles."
end

return Progression
