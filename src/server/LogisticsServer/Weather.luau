local Climate = require(game:GetService("ReplicatedStorage").LogisticsShared.Climate)
local Weather = {}
Weather.__index = Weather

local function choose(random, spec, previous)
	local total = 0
	for i,name in Climate.conditions do
		if name ~= previous then total += spec.weights[i] end
	end
	if total == 0 then return previous or "Sunny" end
	local roll = random:NextNumber() * total
	for i,name in Climate.conditions do
		if name ~= previous then
			roll -= spec.weights[i]
			if roll < 0 then return name end
		end
	end
	return "Sunny"
end

function Weather.new(world, now, random)
	local folder = Instance.new("Folder")
	folder.Name = "Weather"
	local self = setmetatable({folder=folder, random=random or Random.new(), states={},
		studio=game:GetService("RunService"):IsStudio()}, Weather)
	for _,spec in Climate.regions do
		local node = Instance.new("Folder")
		node.Name, node.Parent = spec.name, folder
		self.states[spec.name] = {node=node, expires=0}
	end
	self:step(now)
	folder.Parent = world
	return self
end

function Weather:step(now)
	if self.nextCheck and now < self.nextCheck then return end
	self.nextCheck = now + 0.5
	for _,spec in Climate.regions do
		local state = self.states[spec.name]
		local forced = self.studio and state.node:GetAttribute("Force")
		if not Climate.visuals[forced] then forced = nil end
		if state.force ~= forced or (not forced and now >= state.expires) then
			state.force = forced
			state.condition = forced or choose(self.random, spec, state.condition)
			state.expires = now + self.random:NextNumber(table.unpack(spec.duration))
			state.node:SetAttribute("Condition",state.condition)
			state.strike = now + self.random:NextNumber(table.unpack(Climate.lightningInterval))
		end
		if state.condition == "Thunderstorm" and now >= state.strike then
			state.node:SetAttribute("LightningAt", now)
			state.strike = now + self.random:NextNumber(table.unpack(Climate.lightningInterval))
		end
	end
end

return Weather
