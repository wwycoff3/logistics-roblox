local Clock = {}

function Clock.hour(epoch, now, daySeconds)
	return (8 + math.max(0, now - epoch) * 24 / daySeconds) % 24
end

function Clock.daylight(hour)
	local blend = math.clamp((math.sin((hour - 6) * math.pi / 12) + 0.18) / 0.36, 0, 1)
	return blend * blend * (3 - 2 * blend)
end

return Clock
