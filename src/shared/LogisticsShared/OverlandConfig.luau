return {
	overlandLandmarks = {
		pine_shelf = {
			name = "Pine Shelf", position = Vector3.new(6078, 10, -19), radius = 13,
			description = "This shelf catches the valley light before the road climbs to Highridge.",
		},
		split_rock = {
			name = "Split Rock", position = Vector3.new(6184, 10, 39), radius = 13,
			description = "Years of frost opened the cleft in this stone. Travelers use it to find the road in poor weather.",
		},
	},
	encounters = {
		pass_cartographer = {
			name = "Sera", role = "Traveling cartographer", position = Vector3.new(6088, 10, 1),
			dialogue = "I sketch the pass from the old trail. The pines to the south have a clear view back into the Valley.",
			label = "Ask about the trail", landmark = "pine_shelf", chance = 1,
		},
		pass_merchant = {
			name = "Bryn", role = "Traveling merchant", position = Vector3.new(6203, 10, 21),
			dialogue = "Look north of the road for a boulder split down the middle. Carriers use it to keep their bearings.",
			label = "Hear the merchant’s route advice", landmark = "split_rock", chance = 0.65,
		},
	},
	corridorDevelopment = {
		id = "pass_waystation", name = "Mountain Pass Waystation", position = Vector3.new(6134, 10, -16),
		requiredUnits = 8,
	},
}
