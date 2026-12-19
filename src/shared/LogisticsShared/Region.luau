local function point(x, z)
	return Vector3.new(x, 10, z)
end

return {
	start = {credits = 500, era = "Ox Cart", depot = "depot"},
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
	},
	nodes = {
		depot = {name = "Company Depot", role = "Fleet headquarters", pos = point(0, 0)},
		farm = {name = "Westfield Farm", role = "Supplies grain", pos = point(-265, 95)},
		rivercross = {name = "Rivercross", role = "Needs grain", pos = point(-165, -115)},
		kingston = {name = "Kingston", role = "Needs timber & iron ore", pos = point(295, -115)},
		mill = {name = "Timber Mill", role = "Supplies timber", pos = point(-55, 165)},
		mine = {name = "Iron Mine", role = "Supplies iron ore", pos = point(255, 135)},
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
	},
	freight = {
		{id = "grain_shortcut", cargo = "Grain", from = "farm", to = "rivercross", links = {"grain"}},
		{id = "grain_via_depot", cargo = "Grain", from = "farm", to = "rivercross", links = {"west", "north"}, viaDepot = true},
		{id = "timber_to_kingston", cargo = "Timber", from = "mill", to = "kingston", links = {"south", "north", "crossing"}},
		{id = "ore_to_kingston", cargo = "Iron ore", from = "mine", to = "kingston", links = {"east"}},
		{id = "grain_to_kingston", cargo = "Grain", from = "farm", to = "kingston",
			links = {"west", "north", "crossing"}, requiresGrowth = "kingston"},
	},
}
