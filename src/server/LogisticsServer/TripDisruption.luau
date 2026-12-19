local Disruption = {}

function Disruption.start(settings, random, saved)
	if saved then return table.clone(saved) end
	if random:NextNumber() >= settings.chance then return {done = true} end
	return {delay = random:NextNumber(0.6, 3)}
end

function Disruption.advance(state, settings, dt)
	if state.done then return false end
	if state.remaining then
		state.remaining = math.max(0, state.remaining - dt)
		if state.remaining == 0 then state.done = true end
		return not state.done
	end
	state.delay -= dt
	if state.delay > 0 then return false end
	state.delay = nil
	state.remaining = settings.seconds
	return true
end

function Disruption.accelerate(state, settings)
	if not state or state.done or state.paid or not state.remaining then return false end
	local duration = settings.seconds * settings.paidFraction
	if state.remaining <= duration then return false end
	state.paid = true
	state.remaining = duration
	return true
end

return Disruption
