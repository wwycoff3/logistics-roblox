local Climate = {
	-- Each regional weight uses the matching condition index.
	conditions = {"Sunny","Cloudy","Rainy","Thunderstorm"},
	regions = {
		{name="Highlands", weights={52,30,14,4}, duration={110,260}},
		{name="Valley", weights={42,33,20,5}, duration={95,240}},
		{name="Farmland", weights={40,30,23,7}, duration={90,210}},
		{name="Mountain District", weights={26,44,22,8}, duration={90,220}},
	},
	visuals = {
		Sunny = {cover=0.08, rain=0, shade=0},
		Cloudy = {cover=0.74, rain=0, shade=0.35},
		Rainy = {cover=0.89, rain=0.68, shade=0.69},
		Thunderstorm = {cover=0.98, rain=1, shade=1},
	},
	blendSeconds = 8,
	lightningInterval = {22,50},
	rainAudio = "rbxassetid://5911952995",
	thunderAudio = "rbxassetid://9120018172",
}

function Climate.at(region, position)
	local mountain = region.regions and region.regions.mountain
	if mountain and position.X >= mountain.min.X and position.X <= mountain.max.X
		and position.Z >= mountain.min.Z and position.Z <= mountain.max.Z then
		return mountain.name
	end
	local crossing = region.links.crossing
	local bridge = crossing.bridgeSegment
	local riverX = (crossing.via[bridge-1].X + crossing.via[bridge].X)/2
	if position.X > riverX then return "Highlands" end
	if position.Z > (region.nodes.farm.pos.Z + region.nodes.depot.pos.Z)/2 then return "Farmland" end
	return "Valley"
end

return Climate
