-- Reservations are local to a running fleet. No financial state or physics here.
local Roads = require(game:GetService("ReplicatedStorage").LogisticsShared.RoadNetwork)
local Traffic = {}
Traffic.__index = Traffic
local up = Vector3.yAxis

function Traffic.new(region, tuning)
	return setmetatable({region = region, tuning = tuning, config = tuning.traffic, yards = {}, lanes = {}, lots = {}}, Traffic)
end

-- Position the centre of the whole team on the lane, not the bed pivot.
local function place(cart, center, direction)
	local pivot = center - direction * cart.spec.center
	cart.model:PivotTo(CFrame.lookAt(pivot, pivot + direction))
end

local function leaveLane(cart)
	if cart.lane then
		cart.lane[cart] = nil
		cart.lane = nil
	end
end

local function release(cart)
	local yard = cart.yard
	if not yard then return end
	if yard.owner == cart then yard.owner = nil end
	local index = table.find(yard.line, cart)
	if index then table.remove(yard.line, index) end
	cart.yard = nil
end

-- One shared turning/loading apron per node. First arrival wins, ties follow
-- stable fleet order. A vehicle never holds two aprons at once.
function Traffic:claim(cart, node)
	local yard = self.yards[node]
	if not yard then
		yard = {line = {}}
		self.yards[node] = yard
	end
	if yard.owner == cart then return true end
	if cart.yard ~= yard then
		release(cart)
		cart.yard = yard
		table.insert(yard.line, cart)
	end
	if yard.owner or yard.line[1] ~= cart then return false end
	table.remove(yard.line, 1)
	yard.owner = cart
	return true
end

local function vacate(cart)
	if cart.lot then
		cart.lot[cart.slot] = nil
		cart.lot, cart.slot = nil, nil
	end
end

-- Idle, paused and market-limited vehicles use independent off-road spaces.
-- A saved return is staged at its delivery town before entering the road.
function Traffic:park(cart, node)
	leaveLane(cart)
	release(cart)
	cart.resumeAt = nil
	cart.formationTrail, cart.formationDistance = nil, nil
	for _, support in cart.supports or {} do
		support.node = cart.node
		support.display:SetAttribute("Node", support.node)
		self:park(support, node)
	end
	local origin = self.region.nodes[node].pos + up * 0.2
	local layout = self.region.parking[node]
	-- Reuse vacancies locally. A high fleet number need not park far from the yard.
	if cart.parking and cart.lot == self.lots[node] then return end
	vacate(cart)
	self.lots[node] = self.lots[node] or {}
	local lot, slot = self.lots[node], 1
	while lot[slot] do slot += 1 end
	cart.lot, cart.slot, lot[slot] = lot, slot, cart
	local columns = layout.columns or slot
	local row = math.floor((slot-1)/columns)
	local x = layout.x + ((slot-1)%columns)*layout.stride
	local z = (layout.aisle or 0) + 2*layout.depth*row
	local aisle = origin + Vector3.new(x, 0, z)
	local space = aisle + Vector3.zAxis * layout.depth
	cart.parking = {space, aisle}
	if row > 0 then
		-- Keep the access lane clear of the rows in front, even at the riverbank.
		table.insert(cart.parking,origin + Vector3.new(layout.access,0,z))
		table.insert(cart.parking,origin + Vector3.new(layout.access,0,layout.aisle or 0))
	end
	cart.travelPosition = space
	place(cart, space, -math.sign(layout.depth) * Vector3.zAxis)
end

function Traffic:journey(cart, origin, points, segments)
	if cart.parking then
		for i = #cart.parking, 1, -1 do
			table.insert(points, 1, cart.parking[i])
			table.insert(segments, 1, false)
		end
		cart.parking = nil
	end
	if cart.formationTail and cart.formationTail > 0 then
		for _, support in cart.supports do
			vacate(support)
			support.parking = nil
		end
		if #points > 1 then
			local direction = (points[2] - points[1]).Unit
			local trail = cart.formationTrail
			if not trail or trail[#trail].direction:Dot(direction) < -0.65 then
				local initial = (cart.supports[#cart.supports].formationOffset + 2)
				cart.formationTrail = {
					{center = points[1] - direction * initial, direction = direction, distance = -initial},
					{center = points[1], direction = direction, distance = 0},
				}
				cart.formationDistance = 0
			end
		end
	end
	cart.points, cart.segments = points, segments
	cart.nextPoint, cart.travelPosition = 2, points[1]
	cart.sections = {}
	local node, first = origin, 1
	while first < #points do
		local road = segments[first]
		local last = first
		while last < #segments and segments[last+1] == road do last += 1 end
		local destination = road and (road.from == node and road.to or road.from) or node
		local section = {first = first, last = last, from = node, to = destination, length = 0, gap = self.config.followingGap}
		if road then
			local key = road.road.Name .. "/" .. road.alignment .. "/" .. node
			self.lanes[key] = self.lanes[key] or {}
			section.lane = self.lanes[key]
		end
		for i = first, last do
			local delta = points[i+1] - points[i]
			cart.sections[i] = {section = section, start = section.length, length = delta.Magnitude, dir = delta.Unit}
			-- A hairpin shortens the inner lane compared with the centreline.
			if road and i>first and cart.sections[i-1].dir:Dot(delta.Unit)<0.8 then
				section.gap = self.config.followingGap + self.config.bendGap
			end
			section.length += delta.Magnitude
		end
		node, first = destination, last + 1
	end
end

-- The shared corner offset joins the two parallel lane segments exactly.
local function corner(a, b, widening)
	local cosine = a:Dot(b)
	return (a + b):Cross(up) * (1 + widening*(1-cosine)) / (1 + cosine)
end

local function moveFormation(cart, center, direction)
	local trail = cart.formationTrail
	if not trail then return end
	local previous = trail[#trail]
	local moved = (center - previous.center).Magnitude
	if moved > 0.001 then
		cart.formationDistance += moved
		table.insert(trail, {center = center, direction = direction, distance = cart.formationDistance})
	end
	local index = #trail
	for _, support in cart.supports do
		local target = cart.formationDistance - support.formationOffset
		while index > 2 and trail[index - 1].distance > target do index -= 1 end
		local a, b = trail[index - 1], trail[index]
		local alpha = math.clamp((target - a.distance) / (b.distance - a.distance), 0, 1)
		local facing = a.direction:Lerp(b.direction, alpha)
		place(support, a.center:Lerp(b.center, alpha), if facing.Magnitude > 0.05 then facing.Unit else b.direction)
	end
	for _ = 1, index - 2 do table.remove(trail, 1) end
end

local function render(cart, i, along, spec)
	local step = cart.sections[i]
	local section, dir = step.section, step.dir
	local center = cart.travelPosition
	if section.lane then
		local normal = dir:Cross(up)
		local a = i == section.first and normal or corner(cart.sections[i-1].dir, dir, spec.bendWidening)
		local b = i == section.last and normal or corner(dir, cart.sections[i+1].dir, spec.bendWidening)
		local taper = math.min(1, along/spec.mergeDistance, (section.length-along)/spec.mergeDistance)
		center += a:Lerp(b, (along-step.start)/step.length) * (spec.laneOffset * taper)
		-- Steer progressively through bends so the long bed doesn't swing
		-- into opposing traffic at the instant the team crosses a vertex.
		local into = along - step.start
		local radius = cart.spec.length / 2
		if i > section.first and into < radius then
			dir = dir:Lerp(cart.sections[i-1].dir, (1-into/radius)/2).Unit
		elseif i < section.last and step.length-into < radius then
			dir = dir:Lerp(cart.sections[i+1].dir, (1-(step.length-into)/radius)/2).Unit
		end
	end
	place(cart, center, dir)
	moveFormation(cart, center, dir)
end

function Traffic:advance(cart, dt, now)
	local spec = self.config
	if cart.resumeAt and now < cart.resumeAt then return false, true end
	while cart.nextPoint <= #cart.points and dt > 0 do
		local i = cart.nextPoint - 1
		local step = cart.sections[i]
		local section = step.section
		local along = step.start + (cart.travelPosition - cart.points[i]).Magnitude
		local remaining = section.length - along
		local speed = cart.spec.speed * Roads.multiplier(self.tuning, cart.segments[i])
		local limit = math.huge
		local following = false
		if not section.lane then
			if not self:claim(cart, section.from) then limit = 0 end
		else
			if not cart.lane then
				if not self:claim(cart, section.from) then
					cart.resumeAt = now + spec.releaseDelay
					return false, true
				end
				cart.lane = section.lane
				cart.lane[cart] = along
			end
			-- Use arc distance across bends, including when a leader is disabled.
			for leader, distance in cart.lane do
				if leader ~= cart and distance > along then
					local gap = distance - along - (leader.spec.length + cart.spec.length)/2
						- (leader.formationTail or 0) - section.gap
					if gap < limit then
						limit = gap
						following = true
					end
				end
			end
			local releaseAt = math.min(spec.yardRadius + (cart.formationTail or 0), math.max(spec.yardRadius, section.length - spec.yardRadius))
			if cart.yard == self.yards[section.from] and along >= releaseAt - 0.001 then release(cart) end
			local gate = remaining - spec.yardRadius
			local destination = self.yards[section.to]
			if gate > 0 and gate < spec.brakingDistance and destination and destination.owner and destination.owner ~= cart then
				speed = math.min(speed, spec.approachSpeed)
			end
			if gate <= math.min(speed * dt, limit) + 0.001 then
				if along < releaseAt - 0.001 and gate > 0 then
					-- Split a large simulation step at the exit before requesting another yard.
					limit = math.min(limit, releaseAt - along)
				elseif not self:claim(cart, section.to) then
					limit = math.min(limit, gate)
				end
			end
		end
		if limit <= 0.001 then
			cart.resumeAt = now + spec.releaseDelay
			return false, true
		end
		cart.resumeAt = nil
		if limit < spec.brakingDistance and not following then speed = math.min(speed, spec.approachSpeed) end
		local left = step.start + step.length - along
		local distance = math.min(left, speed * dt, limit)
		dt -= distance / speed
		local finished = left - distance < 0.001
		cart.travelPosition = if finished then cart.points[i+1] else cart.travelPosition + step.dir * distance
		along += distance
		if cart.lane then cart.lane[cart] = along end
		render(cart, i, along, spec)
		if finished then
			cart.nextPoint += 1
			if i == section.last then
				if not section.lane then vacate(cart) end
				leaveLane(cart)
			end
		end
		-- Match a moving leader without repeatedly braking to a full stop.
		if following and distance == limit and dt > 0 and not finished then
			return false, false, dt
		end
	end
	return cart.nextPoint > #cart.points, false
end

return Traffic
