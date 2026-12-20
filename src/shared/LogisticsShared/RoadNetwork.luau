local Roads = {}

function Roads.path(region, world, from, ids)
	local points = {region.nodes[from].pos + Vector3.yAxis * 0.2}
	local segments = {}
	local node = from
	for _, id in ids do
		local link = region.links[id]
		local alignment = world[id]:GetAttribute("Alignment") or "direct"
		local via = alignment == "western" and link.alternate or link.via
		local segment = {road = world[id], alignment = alignment, from = node, terrain = link.terrain or "flat"}
		if link.from == node then
			for _, point in via do
				table.insert(points, point + Vector3.yAxis * 0.2)
				table.insert(segments, segment)
			end
			node = link.to
		else
			for i = #via, 1, -1 do
				table.insert(points, via[i] + Vector3.yAxis * 0.2)
				table.insert(segments, segment)
			end
			node = link.from
		end
		segment.to = node
		table.insert(points, region.nodes[node].pos + Vector3.yAxis * 0.2)
		table.insert(segments, segment)
	end
	return points, segments
end

local function qualitySpec(tuning, quality)
	local spec = tuning.roadQuality[quality]
	return spec and spec.available and spec or tuning.roadQuality.unimproved
end

function Roads.routeAccess(tuning, world, route)
	if route.requiresQuality then
		local road = world[route.requiresQuality]
		if qualitySpec(tuning, road:GetAttribute("Quality")).rank < tuning.roadQuality.graded.rank then
			return false, "Grade the Mountain Pass before assigning this route."
		end
	end
	return true
end

function Roads.multiplier(tuning, segment, improved)
	if not segment then return 1 end
	local quality = segment.road:GetAttribute("Quality")
	if segment.alignment ~= (segment.road:GetAttribute("Alignment") or "direct") then quality = "unimproved" end
	if segment.road.Name == improved then
		quality = if quality == "graded" or quality == "gravel" then "gravel" else "graded"
	end
	return qualitySpec(tuning, quality).speed * (tuning.terrain[segment.terrain] or tuning.terrain.flat)
end

function Roads.seconds(tuning, speed, points, segments, improved, nextPoint, position)
	local duration = 0
	local from = position or points[1]
	for i = nextPoint or 2, #points do
		duration += (points[i] - from).Magnitude / (speed * Roads.multiplier(tuning, segments[i - 1], improved))
		from = points[i]
	end
	return duration
end

function Roads.estimate(tuning, vehicle, seconds, supply, demand)
	local capacity = math.min(vehicle.capacity, supply:GetAttribute("Available"), demand:GetAttribute("Available"))
	local payment = demand:GetAttribute("Payment")
	local fullTrip = seconds * 2 + tuning.loadingSeconds + tuning.unloadingSeconds
		+ tuning.disruption.chance * tuning.disruption.seconds
	local rate = math.min(vehicle.capacity * 60 / fullTrip,
		supply:GetAttribute("UnitsPerMinute"), demand:GetAttribute("UnitsPerMinute"))
	-- Once the opening stock is gone, dispatch can fall to single-unit loads.
	local typicalLoad = math.clamp(rate * fullTrip / 60, 1, vehicle.capacity)
	local netPerMinute = rate * (payment - vehicle.tripCost / typicalLoad)
	return capacity, fullTrip, capacity * payment, math.max(0, netPerMinute)
end

function Roads.capacity(tuning, road)
	return qualitySpec(tuning, road:GetAttribute("Quality")).capacity
end

return Roads
