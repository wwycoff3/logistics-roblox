return {
	growth = {capacity = 3, unitsPerMinute = 0.5, openingDemand = 2},
	supply = {
		farm = {Grain = {initial = 8, capacity = 8, unitsPerMinute = 3}},
		mill = {Timber = {initial = 3, capacity = 5, unitsPerMinute = 2}},
		mine = {["Iron ore"] = {initial = 4, capacity = 6, unitsPerMinute = 2}},
	},
	demand = {
		rivercross = {Grain = {initial = 8, capacity = 8, unitsPerMinute = 1.5, payment = 12}},
		kingston = {
			Grain = {initial = 0, capacity = 0, unitsPerMinute = 0, payment = 12},
			Timber = {initial = 4, capacity = 6, unitsPerMinute = 1.5, payment = 12},
			["Iron ore"] = {initial = 4, capacity = 6, unitsPerMinute = 1.5, payment = 12},
		},
	},
	firstContract = {from = "farm", to = "rivercross", cargo = "Grain", quantity = 8, reward = 100},
}
