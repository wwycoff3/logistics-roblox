return table.freeze({
	roadAlignments = table.freeze({
		direct = table.freeze({name = "Direct", cost = 100}),
		western = table.freeze({name = "Western", cost = 65}),
	}),
	roadBuildSeconds = 30,
	assistSeconds = 5,
	assistCooldown = 2,
	assistRange = 12,
	maxAssistFraction = 0.5,
	vehicles = table.freeze({
		ox = table.freeze({name = "Ox cart", price = 150, speed = 38, capacity = 2, tripCost = 4}),
		horse = table.freeze({name = "Horse wagon", price = 300, speed = 61, capacity = 4, tripCost = 8}),
	}),
	horseTechnology = table.freeze({price = 400, services = 1, deliveries = 16, showcaseTown = "rivercross"}),
	townGrowthUnits = 20,
	loadingSeconds = 2,
	unloadingSeconds = 2,
})
