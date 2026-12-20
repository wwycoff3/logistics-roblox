return {
	mountainGrowthGrain = 10,
	growth = {capacity = 3, unitsPerMinute = 0.5, openingDemand = 2},
	supply = {
		farm = {Grain = {initial = 8, capacity = 8, unitsPerMinute = 3}},
		mill = {Timber = {initial = 3, capacity = 5, unitsPerMinute = 2}},
		northmine = {["Iron ore"] = {initial=6,capacity=8,unitsPerMinute=2}},
		quarry = {["Cut stone"] = {initial=8,capacity=10,unitsPerMinute=2.5}},
		mine = {["Iron ore"] = {initial = 4, capacity = 6, unitsPerMinute = 2}},
	},
	demand = {
		highridge = {
			Grain = {initial=10,capacity=12,unitsPerMinute=2,payment=22},
			["Cut stone"] = {initial=6,capacity=8,unitsPerMinute=1.5,payment=12},
		},
		rivercross = {Grain = {initial = 8, capacity = 8, unitsPerMinute = 1.5, payment = 12}},
		kingston = {
			Grain = {initial = 0, capacity = 0, unitsPerMinute = 0, payment = 12},
			["Cut stone"] = {initial=5,capacity=7,unitsPerMinute=1.2,payment=18},
			Timber = {initial = 4, capacity = 6, unitsPerMinute = 1.5, payment = 12},
			["Iron ore"] = {initial = 4, capacity = 6, unitsPerMinute = 1.5, payment = 12},
		},
	},
	firstContract = {from = "farm", to = "rivercross", cargo = "Grain", quantity = 8, reward = 100},
}
