local transportSpeed = 0.90
return table.freeze({
	roadQuality = table.freeze({
		unimproved = table.freeze({speed = 0.20, capacity = 2, available = true}),
		graded = table.freeze({speed = 1, capacity = 4, available = true, seconds = 30}),
		gravel = table.freeze({speed = 1.25, capacity = 8, requires = "graded"}),
		paved = table.freeze({speed = 1.50, capacity = 16, requires = "gravel"}),
		highway = table.freeze({speed = 2, capacity = 32, requires = "paved"}),
	}),
	notifications = table.freeze({seconds = 6, fade = 0.8, cooldown = 30, visible = 3, history = 8, revenueMilestone = 500}),
	technology = {
		{title = "Vehicles", nodes = {
			{id = "ox", title = "Ox Cart", starting = true},
			{id = "horse", title = "Horse Wagon", requires = "ox"},
			{id = "motor", title = "Motor transport", requires = "horse", future = true},
		}},
		{title = "Infrastructure", nodes = {
			{id = "unimproved", title = "Rough Trail", starting = true},
			{id = "graded", title = "Graded Road", requires = "unimproved"},
			{id = "gravel", title = "Gravel Road", requires = "graded"},
			{id = "paved", title = "Paved Road", requires = "gravel"},
			{id = "highway", title = "Highway", requires = "paved"},
		}},
	},
	disruption = table.freeze({chance = 0.08, seconds = 20, paidFraction = 0.20, price = 6, range = 18}),
	avatar = table.freeze({walkSpeed = 16, runMultiplier = 1.55, interactionRange = 20}),
	daySeconds = 480,
	defaultCompanyName = "Regional Freight",
	maxNameLength = 24,
	nameCooldown = 60,
	companions = {
		dog = {defaultName = "Dog", adoptRange = 12, followDistance = 4.5, walk = 17,
			run = 30, recoverDistance = 42, stuckSeconds = 2, sitSeconds = 3},
	},
	traffic = table.freeze({
		laneOffset = 6.5, followingGap = 5, yardRadius = 36, mergeDistance = 18,
		approachSpeed = 12, brakingDistance = 10, releaseDelay = 0.3,
		bendGap = 8, bendWidening = 0.65,
	}),
	roadAlignments = table.freeze({
		direct = table.freeze({name = "Direct", cost = 100}),
		western = table.freeze({name = "Western", cost = 65}),
	}),
	assistSeconds = 5,
	assistCooldown = 2,
	assistRange = 12,
	maxAssistFraction = 0.5,
	vehicles = table.freeze({
		ox = table.freeze({name = "Ox cart", price = 150, speed = 38 * transportSpeed, length = 18, center = 4.75, capacity = 2, tripCost = 4}),
		horse = table.freeze({name = "Horse wagon", price = 300, speed = 61 * transportSpeed, length = 22, center = 3.2, capacity = 4, tripCost = 8}),
	}),
	horseTechnology = table.freeze({price = 400, services = 1, deliveries = 16, showcaseTown = "rivercross"}),
	townGrowthUnits = 20,
	loadingSeconds = 2,
	unloadingSeconds = 2,
})
