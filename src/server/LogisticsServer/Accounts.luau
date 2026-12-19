-- Only settled cash movements enter these counters. Trip reservations stay in FreightEconomy.
local Accounts = {}
Accounts.__index = Accounts

local signs = {
	Freight = 1, Bonuses = 1, Operations = -1, Repairs = -1,
	Roads = -1, Vehicles = -1, Research = -1, Advances = 1, Repaid = -1,
}

function Accounts.empty()
	local totals = {partial = false}
	for key in signs do totals[key] = 0 end
	return totals
end

function Accounts.valid(totals)
	if type(totals) ~= "table" or type(totals.partial) ~= "boolean" then return false end
	for key in signs do
		local value = totals[key]
		if type(value) ~= "number" or not (value >= 0 and value < math.huge) then return false end
	end
	return true
end

local function publish(folder, totals)
	local change = 0
	for key, sign in signs do
		folder:SetAttribute(key, totals[key])
		change += totals[key] * sign
	end
	folder:SetAttribute("Partial", totals.partial)
	folder:SetAttribute("Capital", totals.Roads + totals.Vehicles + totals.Research)
	folder:SetAttribute("Profit", totals.Freight - totals.Operations - totals.Repairs)
	folder:SetAttribute("Change", change)
end

function Accounts.new(company, parent, saved)
	local lifetime = saved and table.clone(saved) or Accounts.empty()
	lifetime.partial = saved == nil or lifetime.partial
	local self = setmetatable({company = company, periods = {Session = Accounts.empty(), Lifetime = lifetime}}, Accounts)
	self.folders = {}
	for name, totals in self.periods do
		local folder = Instance.new("Folder")
		folder.Name = name
		publish(folder, totals)
		folder.Parent = parent
		self.folders[name] = folder
	end
	return self
end

function Accounts:post(category, amount, route)
	if amount == 0 then return end
	self.company.credits += amount * signs[category]
	-- Attribute the same settled movement to the active route. Session-only
	-- detail never enters the saved ledger or changes the treasury a second time.
	if route then
		local session = self.folders.Session
		local key = "Profit_" .. route.id
		session:SetAttribute(key, (session:GetAttribute(key) or 0) + amount * signs[category])
	end
	for name, totals in self.periods do
		totals[category] += amount
		publish(self.folders[name], totals)
	end
end

return Accounts
