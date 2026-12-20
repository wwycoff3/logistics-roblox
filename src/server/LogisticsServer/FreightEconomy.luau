local Accounts = require(script.Parent.Accounts)
local Config = require(script.Parent.FreightConfig)
local Contract = require(script.Parent.FreightContract)

local Economy = {}
Economy.__index = Economy

local function registerLocations(config, parent, kind, now, saved, grown)
	local locations = {}
	for id, commodities in config do
		local location = Instance.new("Folder")
		location.Name = id
		location.Parent = parent
		locations[id] = {}
		for name, spec in commodities do
			spec = table.clone(spec)
			if grown and grown[id] then
				spec.capacity += Config.growth.capacity
				spec.unitsPerMinute += Config.growth.unitsPerMinute
			end
			local restored = saved[id] and saved[id][name]
			local amount = restored and math.min(restored, spec.capacity) or spec.initial
			local display = Instance.new("Folder")
			display.Name = name
			display:SetAttribute("Kind", kind)
			display:SetAttribute("Available", math.floor(amount))
			display:SetAttribute("Capacity", spec.capacity)
			display:SetAttribute("UnitsPerMinute", spec.unitsPerMinute)
			display:SetAttribute("Payment", spec.payment)
			display.Parent = location
			locations[id][name] = {
				amount = amount, reserved = 0, updated = now, spec = spec, display = display,
			}
		end
	end
	return locations
end

function Economy:establishService(revenue, expenses)
	local service = Instance.new("Folder")
	service.Name = "StarterService"
	service:SetAttribute("Revenue", revenue)
	service:SetAttribute("Expenses", expenses)
	self.service = service
	service.Parent = self.display
end

function Economy.new(company, player, now, notify, data, defaultTripCost, delivered)
	local display = Instance.new("Folder")
	display.Name = "Freight"
	local self = setmetatable({
		accounts = Accounts.new(company, display, data.accounts),
		company = company, player = player, display = display, notify = notify,
		reserved = 0, pendingRevenue = 0, advance = data.advance, freightRevenue = data.revenue,
		bonuses = data.bonuses, expenses = data.expenses, defaultTripCost = defaultTripCost,
		delivered = delivered,
		supply = registerLocations(Config.supply, display, "Supply", now, data.supply),
		demand = registerLocations(Config.demand, display, "Demand", now, data.demand, company.grownTowns),
		contract = Contract.new(Config.firstContract, display, data.contractUnits, data.contractComplete),
	}, Economy)
	self.accounts.folders.Session:SetAttribute("StartedAt",now)
	if data.service then self:establishService(data.service.revenue, data.service.expenses) end
	self:publish()
	display.Parent = player
	return self
end

function Economy:recoveryTarget()
	local cost = self.defaultTripCost
	for _, cart in self.company.fleet do cost = math.max(cost, cart.spec.tripCost) end
	return cost
end

function Economy:publish()
	local player = self.player
	player:SetAttribute("FreightRevenue", self.freightRevenue)
	player:SetAttribute("ContractBonuses", self.bonuses)
	player:SetAttribute("ReservedCosts", self.reserved)
	player:SetAttribute("AdvanceOwed", self.advance)
	player:SetAttribute("Treasury", self.company.credits)
	player:SetAttribute("GrossRevenue", self.freightRevenue + self.bonuses)
	player:SetAttribute("OperatingExpenses", self.expenses)
	player:SetAttribute("OperatingProfit", self.freightRevenue - self.expenses)
	player:SetAttribute("EstimatedOperatingProfit", self.freightRevenue + self.pendingRevenue - self.expenses - self.reserved)
	player:SetAttribute("NetProfit", self.freightRevenue + self.bonuses - self.expenses)
	player:SetAttribute("AvailableCredits", math.max(0, self.company.credits - self.reserved - self.advance))
	player:SetAttribute("CanRecover", self:recoveryTarget() > self.company.credits and self.reserved == 0)
end

function Economy:canInvest(cost)
	return self.company.credits - self.reserved - self.advance >= cost
end

function Economy:invest(cost, category)
	self.accounts:post(category, cost)
	self:publish()
end

function Economy:recover()
	local target = self:recoveryTarget()
	if self.reserved > 0 or self.company.credits >= target then
		return "A dispatch advance is available when you cannot cover a trip."
	end
	local shortfall = target - self.company.credits
	self.advance += shortfall
	self.accounts:post("Advances", shortfall)
	self:publish()
	return string.format("%d-credit dispatch advance. Repaid from your next freight payment.", shortfall)
end

local function available(stock)
	return math.max(0, math.floor(stock.amount - stock.reserved))
end

local function publishStock(stock)
	local units = available(stock)
	if stock.display:GetAttribute("Available") ~= units then
		stock.display:SetAttribute("Available", units)
	end
end

function Economy:expandDemand(id)
	for _, stock in self.demand[id] do
		stock.spec.capacity += Config.growth.capacity
		stock.spec.unitsPerMinute += Config.growth.unitsPerMinute
		stock.amount = math.min(stock.spec.capacity, stock.amount + Config.growth.openingDemand)
		stock.display:SetAttribute("Capacity", stock.spec.capacity)
		stock.display:SetAttribute("UnitsPerMinute", stock.spec.unitsPerMinute)
		publishStock(stock)
	end
end

function Economy:payRepair(cost, service, route)
	self.accounts:post("Repairs", cost, route)
	self.expenses += cost
	if service then service:SetAttribute("Expenses", service:GetAttribute("Expenses") + cost) end
	self:publish()
end

function Economy:update(now)
	for _, locations in {self.supply, self.demand} do
		for _, commodities in locations do
			for _, stock in commodities do
				local spec = stock.spec
				stock.amount = math.min(spec.capacity, stock.amount + (now - stock.updated) * spec.unitsPerMinute / 60)
				stock.updated = now
				publishStock(stock)
			end
		end
	end
end

function Economy:market(route)
	local origin, destination = self.supply[route.from], self.demand[route.to]
	return origin and origin[route.cargo], destination and destination[route.cargo]
end

function Economy:offer(route, spec, now)
	local supply, demand = self:market(route)
	local cost = spec.tripCost
	local minimum = math.floor(cost / demand.spec.payment) + 1
	if minimum > spec.capacity then return nil, "Unprofitable route" end
	if self.company.credits - self.reserved < cost then return nil, "Waiting for funds" end

	local quantity = math.min(spec.capacity, available(supply), available(demand))
	if quantity < minimum then
		local function readyAt(stock)
			local missing = minimum + stock.reserved - stock.amount
			if missing <= 0 then return now end
			if stock.spec.unitsPerMinute <= 0 or minimum + stock.reserved > stock.spec.capacity then return math.huge end
			return now + 60 * missing / stock.spec.unitsPerMinute
		end
		local supplyAt, demandAt = readyAt(supply), readyAt(demand)
		local nextAt = math.max(supplyAt, demandAt)
		return nil, available(supply) < minimum and "Waiting for supply" or "Waiting for demand",
			nextAt < math.huge and nextAt or nil
	end

	return quantity
end

function Economy:book(route, spec, now)
	local quantity, reason, nextAt = self:offer(route, spec, now)
	if not quantity then return nil, reason, nextAt end
	local supply, demand = self:market(route)
	local cost = spec.tripCost
	supply.amount -= quantity
	demand.reserved += quantity
	self.reserved += cost
	local payment = demand.spec.payment * quantity
	self.pendingRevenue += payment
	publishStock(supply)
	publishStock(demand)
	self:publish()
	return {
		route = route, quantity = quantity, demand = demand, cost = cost,
		payment = payment, state = "Booked",
		service = self.contract:matches(route) and self.service or nil,
	}
end

function Economy:deliver(trip)
	if trip.state ~= "Booked" then return end
	trip.state = "Delivered"
	trip.demand.reserved -= trip.quantity
	trip.demand.amount -= trip.quantity
	publishStock(trip.demand)
	self.pendingRevenue -= trip.payment
	self.freightRevenue += trip.payment
	local repaid = math.min(self.advance, trip.payment)
	self.advance -= repaid
	self.accounts:post("Freight", trip.payment, trip.route)
	self.accounts:post("Repaid", repaid)
	if trip.service then
		trip.service:SetAttribute("Revenue", trip.service:GetAttribute("Revenue") + trip.payment)
	end

	local reward = self.contract:record(trip.route, trip.quantity)
	if reward then
		self.bonuses += reward
		self.accounts:post("Bonuses", reward)
		self:establishService(0, 0)
	end
	self:publish()
	self.delivered(trip.route.to, trip.quantity, trip.route)
	self.notify(trip.quantity, trip.route.cargo, trip.payment, reward, repaid)
end

function Economy:restoreReturn(saved, route)
	self.reserved += saved.cost
	return {state = "Delivered", cost = saved.cost, service = saved.service and self.service or nil, route = route}
end

function Economy:snapshot(carts)
	local function stockAmounts(locations)
		local result = {}
		for id, commodities in locations do
			result[id] = {}
			for name, stock in commodities do result[id][name] = stock.amount end
		end
		return result
	end
	local supply = stockAmounts(self.supply)
	-- Undelivered freight restarts at pickup. Release its stock and uncommitted demand.
	for _, cart in carts do
		local trip = cart.trip
		if trip and trip.state == "Booked" then
			local route = trip.route
			local origin = supply[route.from]
			origin[route.cargo] = math.min(self.supply[route.from][route.cargo].spec.capacity,
				origin[route.cargo] + trip.quantity)
		end
	end
	return {
		accounts = table.clone(self.accounts.periods.Lifetime),
		revenue = self.freightRevenue, bonuses = self.bonuses, expenses = self.expenses, advance = self.advance,
		contractUnits = self.contract.delivered, contractComplete = self.contract.complete,
		supply = supply, demand = stockAmounts(self.demand),
		service = self.service and {revenue = self.service:GetAttribute("Revenue"), expenses = self.service:GetAttribute("Expenses")},
	}
end

function Economy:complete(trip)
	if trip.state ~= "Delivered" then return end
	trip.state = "Completed"
	self.reserved -= trip.cost
	self.accounts:post("Operations", trip.cost, trip.route)
	self.expenses += trip.cost
	if trip.service then
		trip.service:SetAttribute("Expenses", trip.service:GetAttribute("Expenses") + trip.cost)
	end
	self:publish()
end

return Economy
