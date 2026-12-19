local Config = require(script.Parent.FreightConfig)
local Contract = require(script.Parent.FreightContract)

local Economy = {}
Economy.__index = Economy

local function registerLocations(config, parent, kind, now)
	local locations = {}
	for id, commodities in config do
		local location = Instance.new("Folder")
		location.Name = id
		location.Parent = parent
		locations[id] = {}
		for name, spec in commodities do
			local display = Instance.new("Folder")
			display.Name = name
			display:SetAttribute("Kind", kind)
			display:SetAttribute("Available", spec.initial)
			display:SetAttribute("Capacity", spec.capacity)
			display:SetAttribute("UnitsPerMinute", spec.unitsPerMinute)
			display:SetAttribute("Payment", spec.payment)
			display.Parent = location
			locations[id][name] = {
				amount = spec.initial, reserved = 0, updated = now, spec = spec, display = display,
			}
		end
	end
	return locations
end

function Economy.new(company, player, now, notify)
	local display = Instance.new("Folder")
	display.Name = "Freight"
	local self = setmetatable({
		company = company, player = player, display = display, notify = notify,
		reserved = 0, pendingRevenue = 0, advance = 0, freightRevenue = 0, bonuses = 0, expenses = 0,
		supply = registerLocations(Config.supply, display, "Supply", now),
		demand = registerLocations(Config.demand, display, "Demand", now),
		contract = Contract.new(Config.firstContract, display),
	}, Economy)
	self:publish()
	display.Parent = player
	return self
end

function Economy:publish()
	local player = self.player
	player:SetAttribute("Treasury", self.company.credits)
	player:SetAttribute("GrossRevenue", self.freightRevenue + self.bonuses)
	player:SetAttribute("OperatingExpenses", self.expenses)
	player:SetAttribute("OperatingProfit", self.freightRevenue - self.expenses)
	player:SetAttribute("EstimatedOperatingProfit", self.freightRevenue + self.pendingRevenue - self.expenses - self.reserved)
	player:SetAttribute("NetProfit", self.freightRevenue + self.bonuses - self.expenses)
	player:SetAttribute("CanRecover", Config.roundTripCost > self.company.credits and self.reserved == 0)
end

function Economy:canInvest(cost)
	return self.company.credits - self.reserved - self.advance >= cost
end

function Economy:invest(cost)
	self.company.credits -= cost
	self:publish()
end

function Economy:recover()
	if self.reserved > 0 or self.company.credits >= Config.roundTripCost then
		return "A dispatch advance is available when you cannot cover a trip."
	end
	local shortfall = Config.roundTripCost - self.company.credits
	self.advance += shortfall
	self.company.credits += shortfall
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

function Economy:book(route, now)
	local supply, demand = self:market(route)
	local cost = Config.roundTripCost
	local minimum = math.floor(cost / demand.spec.payment) + 1
	if minimum > Config.cartCapacity then return nil, "Unprofitable route" end
	if self.company.credits - self.reserved < cost then return nil, "Waiting for funds" end

	local quantity = math.min(Config.cartCapacity, available(supply), available(demand))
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
	self.company.credits += trip.payment - repaid
	if trip.service then
		trip.service:SetAttribute("Revenue", trip.service:GetAttribute("Revenue") + trip.payment)
	end

	local reward = self.contract:record(trip.route, trip.quantity)
	if reward then
		self.bonuses += reward
		self.company.credits += reward
		local service = Instance.new("Folder")
		service.Name = "StarterService"
		service:SetAttribute("Revenue", 0)
		service:SetAttribute("Expenses", 0)
		self.service = service
		service.Parent = self.display
	end
	self:publish()
	self.notify(trip.quantity, trip.route.cargo, trip.payment, reward, repaid)
end

function Economy:complete(trip)
	if trip.state ~= "Delivered" then return end
	trip.state = "Completed"
	self.reserved -= trip.cost
	self.company.credits -= trip.cost
	self.expenses += trip.cost
	if trip.service then
		trip.service:SetAttribute("Expenses", trip.service:GetAttribute("Expenses") + trip.cost)
	end
	self:publish()
end

return Economy
