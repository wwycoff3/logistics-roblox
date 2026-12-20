local function point(x, z, height)
	return Vector3.new(x, height or 10, z)
end

local ridgeHeight = 62
local foothillStart, ridgeStart = 520, 660
local function ridge(x, z)
	local climb = math.clamp((x - foothillStart) / (ridgeStart - foothillStart), 0, 1)
	return point(x, z, 10 + (ridgeHeight - 10) * climb)
end

return {
	start = {credits = 500, era = "Ox Cart", depot = "depot"},
	regions = {
		starting = {name = "Agricultural Valley", center = point(80, 0), playable = true,
			min = point(-360, -270), max = point(520, 270)},
		mountain = {name = "Mountain District", center = ridge(830, -75), playable = true,
			min = point(520, -400), max = ridge(1180, 280)},
		forest = {name = "Forest", center = point(200, -720), playable = false},
		coastal = {name = "Coast", center = point(200, 720), playable = false},
	},
	mountainGround = {foothillStart = foothillStart, ridgeStart = ridgeStart},
	adoptionTowns = {"rivercross","kingston"},
	adoptionOffsets = {rivercross = Vector3.new(-8,0.2,16), kingston = Vector3.new(-8,0.2,16)},
	-- Keep each row off the incoming lanes, including the Western alignment.
	parking = {
		depot = {x=20,stride=12,depth=25,aisle=9,columns=5,access=83},
		farm = {x=20,stride=12,depth=25,aisle=22},
		mill = {x=25,stride=12,depth=25},
		mine = {x=-20,stride=-12,depth=-25},
		rivercross = {x=-45,stride=-12,depth=-25},
		kingston = {x=38,stride=12,depth=25,columns=2,access=61},
		highridge = {x=-22,stride=-12,depth=22,aisle=16,columns=5,access=-82},
		northmine = {x=22,stride=12,depth=-18,aisle=-9,columns=5,access=82},
		quarry = {x=-22,stride=-12,depth=22,aisle=16,columns=5,access=-82},
		ridge_depot = {x=22,stride=12,depth=22,aisle=16,columns=5,access=82},
	},
	nodes = {
		depot = {name = "Company Depot", role = "Fleet headquarters", pos = point(0, 0)},
		farm = {name = "Westfield Farm", role = "Supplies grain", pos = point(-265, 95)},
		rivercross = {name = "Rivercross", role = "Needs grain", pos = point(-165, -115)},
		kingston = {name = "Kingston", role = "Needs timber & iron ore", pos = point(295, -115)},
		mill = {name = "Timber Mill", role = "Supplies timber", pos = point(-55, 165)},
		mine = {name = "Iron Mine", role = "Supplies iron ore", pos = point(255, 135)},
		highridge = {name = "Highridge", role = "Needs grain & cut stone", pos = ridge(800, -115), region = "mountain"},
		northmine = {name = "North Mine", role = "Supplies iron ore", pos = ridge(970, -225), region = "mountain"},
		quarry = {name = "Highridge Quarry", role = "Supplies cut stone", pos = ridge(1080, -105), region = "mountain"},
		ridge_depot = {name = "Ridge Depot", role = "Depot site", pos = ridge(895, 55), region = "mountain"},
	},
	links = {
		west = {name = "Farm road", from = "farm", to = "depot", via = {point(-140, 65)}},
		north = {name = "North road", from = "depot", to = "rivercross", via = {point(-95, -45)}},
		south = {name = "Mill road", from = "depot", to = "mill", via = {point(-15, 85)}},
		crossing = {name = "River crossing", from = "rivercross", to = "kingston", via = {
			point(-45, -155), point(88, -155), point(122, -155), point(210, -155),
		}, bridgeSegment = 3},
		east = {name = "Mine road", from = "kingston", to = "mine", via = {point(310, 10)}},
		grain = {name = "Grain shortcut", from = "farm", to = "rivercross", via = {point(-242, -20)},
			alternate = {point(-267, 61), point(-321, 27), point(-307, -48), point(-232, -80)}},
		pass = {name = "Mountain Pass", from = "kingston", to = "highridge", region = "mountain",
			terrain = "mountainous", requiresGrade = true,
			via = {ridge(420, -115), ridge(foothillStart, -103), ridge(592, -131),
				ridge(ridgeStart, -147), ridge(725, -130)}},
		ridge_mine = {name = "North Mine road", from = "highridge", to = "northmine", region = "mountain", terrain = "mountainous",
			via = {ridge(849, -152), ridge(918, -225)}},
		ridge_quarry = {name = "Quarry road", from = "highridge", to = "quarry", region = "mountain", terrain = "rolling",
			via = {ridge(885, -102), ridge(998, -124)}},
		ridge_depot_road = {name = "Ridge Depot road", from = "highridge", to = "ridge_depot", region = "mountain", terrain = "rolling",
			via = {ridge(825, 15)}},
	},
	freight = {
		{id = "grain_shortcut", cargo = "Grain", from = "farm", to = "rivercross", links = {"grain"}},
		{id = "grain_via_depot", cargo = "Grain", from = "farm", to = "rivercross", links = {"west", "north"}, viaDepot = true},
		{id = "timber_to_kingston", cargo = "Timber", from = "mill", to = "kingston", links = {"south", "north", "crossing"}},
		{id = "ore_to_kingston", cargo = "Iron ore", from = "mine", to = "kingston", links = {"east"}},
		{id = "grain_to_kingston", cargo = "Grain", from = "farm", to = "kingston",
			links = {"west", "north", "crossing"}, requiresGrowth = "kingston"},
		{id = "grain_to_highridge", cargo = "Grain", from = "farm", to = "highridge",
			links = {"west", "north", "crossing", "pass"}, requiresQuality = "pass", interregional = "mountain"},
		{id = "ore_to_valley", cargo = "Iron ore", from = "northmine", to = "kingston",
			links = {"ridge_mine", "pass"}, requiresQuality = "pass", interregional = "mountain"},
		{id = "stone_to_highridge", cargo = "Cut stone", from = "quarry", to = "highridge", links = {"ridge_quarry"}},
		{id = "stone_to_valley", cargo = "Cut stone", from = "quarry", to = "kingston",
			links = {"ridge_quarry", "pass"}, requiresGrowth = "highridge", requiresQuality = "pass", interregional = "mountain"},
	},
}
