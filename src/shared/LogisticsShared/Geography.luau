local Geography = {}

Geography.scale = {localWorld = "local", overland = "overland"}
Geography.corridor = "pass"
Geography.gateRange = 14
Geography.gates = {
	starting = {
		place = "kingston", other = "mountain",
		approach = Vector3.new(420, 10, -102),
		localArrival = Vector3.new(404, 14, -107),
		miniature = Vector3.new(6000, 10, 0),
		overlandArrival = Vector3.new(6019, 14, 0),
	},
	mountain = {
		place = "highridge", other = "starting",
		approach = Vector3.new(747, 62, -111),
		localArrival = Vector3.new(776, 66, -106),
		miniature = Vector3.new(6240, 10, 0),
		overlandArrival = Vector3.new(6221, 14, 0),
	},
}
Geography.road = {
	Geography.gates.starting.miniature, Vector3.new(6051, 10, 8), Vector3.new(6107, 10, 24),
	Vector3.new(6155, 10, 14), Vector3.new(6196, 10, -8), Geography.gates.mountain.miniature,
}

function Geography.regionAt(position)
	return if Geography.progress(position) < 0.5 then "starting" else "mountain"
end

function Geography.destination(scale, origin, gateId, position)
	local gate = Geography.gates[gateId]
	if not gate then return nil end
	if scale == Geography.scale.overland then
		if not Geography.gates[origin] or (position - gate.miniature).Magnitude > Geography.gateRange then return nil end
		return gate.localArrival, Geography.scale.localWorld
	end
	if scale == Geography.scale.localWorld and (position - gate.approach).Magnitude <= Geography.gateRange then
		return gate.overlandArrival, Geography.scale.overland
	end
	return nil
end

function Geography.progress(position)
	local start = Geography.gates.starting.miniature.X
	local finish = Geography.gates.mountain.miniature.X
	return math.clamp((position.X - start) / (finish - start), 0, 1)
end

return Geography
