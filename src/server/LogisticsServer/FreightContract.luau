local FreightContract = {}
FreightContract.__index = FreightContract

function FreightContract.new(spec, parent, delivered, complete)
	local display = Instance.new("Folder")
	display.Name = "Contract"
	display:SetAttribute("Origin", spec.from)
	display:SetAttribute("Destination", spec.to)
	display:SetAttribute("Commodity", spec.cargo)
	display:SetAttribute("Required", spec.quantity)
	display:SetAttribute("Reward", spec.reward)
	display:SetAttribute("Delivered", delivered)
	display:SetAttribute("Complete", complete)
	display.Parent = parent
	return setmetatable({spec = spec, display = display, delivered = delivered, complete = complete}, FreightContract)
end

function FreightContract:matches(route)
	local spec = self.spec
	return route.from == spec.from and route.to == spec.to and route.cargo == spec.cargo
end

function FreightContract:record(route, quantity)
	if self.complete or not self:matches(route) then return nil end
	self.delivered = math.min(self.spec.quantity, self.delivered + quantity)
	self.display:SetAttribute("Delivered", self.delivered)
	if self.delivered < self.spec.quantity then return nil end

	self.complete = true
	self.display:SetAttribute("Complete", true)
	return self.spec.reward
end

return FreightContract
