local Overland = require(script.Parent.OverlandConfig)
local Config = {}
Config.geography = {
	world = {kind="Planet", name="Aster"},
	mainland = {kind="Continent", name="Mainland", parent="world"},
	starting = {kind="Region", name="Agricultural Valley", parent="mainland"},
	mountain = {kind="Region", name="Mountain District", parent="mainland"},
	forest = {kind="Region", name="Forest", parent="mainland"},
	coastal = {kind="Region", name="Coast", parent="mainland"},
	Valley = {kind="Local area", parent="starting"},
	Farmland = {kind="Local area", parent="starting"},
	Highlands = {kind="Local area", parent="starting"},
	depot = {kind="Location", parent="Valley"},
	farm = {kind="Producer", parent="Farmland"},
	mill = {kind="Producer", parent="Farmland"},
	mine = {kind="Producer", parent="Highlands"},
	rivercross = {kind="Settlement", parent="Valley"},
	kingston = {kind="Settlement", parent="Highlands"},
	headquarters = {kind="Building", parent="depot"},
	west = {kind="Corridor", parent="starting"},
	north = {kind="Corridor", parent="starting"},
	south = {kind="Corridor", parent="starting"},
	grain = {kind="Corridor", parent="starting"},
	crossing = {kind="Corridor", parent="starting"},
	east = {kind="Corridor", parent="Highlands"},
	survey = {kind="Landmark", parent="Valley", name="Old Survey Stone"},
	highridge = {kind="Settlement", parent="mountain"},
	northmine = {kind="Producer", parent="mountain"},
	quarry = {kind="Producer", parent="mountain"},
	ridge_depot = {kind="Location", parent="mountain"},
	pass = {kind="Corridor", parent="mountain"},
	ridge_mine = {kind="Corridor", parent="mountain"},
	ridge_quarry = {kind="Corridor", parent="mountain"},
	ridge_depot_road = {kind="Corridor", parent="mountain"},
	ridge_overlook = {kind="Landmark", parent="mountain", name="Ridge Overlook", position=Vector3.new(703,62,-60),
		description="Early surveyors marked the safest rise from this ledge. Their route became Mountain Pass."},
}

Config.entries = {
	wagon_lead = {category="Technological", name="Horse Wagon workshop notes"},
	gravel_lead = {category="Technological", name="Gravel Road engineering notes"},
	ridge_overlook = {category="Cultural", name="Ridge Overlook", reward={milestone="ridge_history"}},
	pet_lead = {category="Companions", name="Dog adoption opportunity"},
	survey = {category="Cultural", name="Old Survey Stone", reward={milestone="survey"}},
}
Config.starter = {"depot","headquarters","farm","rivercross","west","north","grain","grain_shortcut","grain_via_depot"}
Config.towns = {"rivercross","kingston","highridge"}
Config.relationshipNames = {
	unknown = "Unknown", acquainted = "Acquainted", provisional = "Provisional Partner",
	established = "Established Partner", trusted = "Trusted Partner",
}
Config.regionalStages = {
	{id="discover",name="Discover Highridge",requirement="Reach Highridge on foot or by riding a vehicle.",page="Map",target="highridge"},
	{id="connect",name="Connect the mountain district",requirement="Complete grading on Mountain Pass.",page="Map",target="pass"},
	{id="serve",name="Start interregional service",requirement="Visit Elin in Highridge and complete a first grain delivery.",page="Routes",target="grain_to_highridge"},
	{id="establish",name="Establish Ridge Depot",requirement="Build the depot at the Ridge Depot site.",page="Map",target="ridge_depot"},
	{id="develop",name="Develop Highridge",requirement="Deliver 10 units of Valley grain to Highridge.",page="Routes",target="grain_to_highridge"},
}
Config.milestones = {
	{id="company",name="Establish your company",requirement="Open your company profile.",category="Primary",page="Dispatch"},
	{id="assignment",name="Dispatch your first vehicle",requirement="Assign a vehicle to a freight route.",category="Primary",page="Routes",target="grain_shortcut"},
	{id="delivery",name="First paid delivery",requirement="Deliver an assigned shipment.",category="Primary",page="Routes"},
	{id="contract",name="Complete the grain contract",requirement="Deliver eight units of grain to Rivercross.",category="Commercial",page="Routes",target="grain_shortcut"},
	{id="service",name="Establish recurring service",requirement="Complete the introductory grain contract.",category="Primary",page="Routes"},
	{id="road",name="Improve a road",requirement="Commission grading and let construction finish.",category="Optional",page="Map",target="grain"},
	{id="fleet",name="Expand your fleet",requirement="Purchase an additional vehicle.",category="Optional",page="Vehicles"},
	{id="settlement",name="Visit a settlement",requirement="Walk into Rivercross or Kingston and discover its travel post.",category="Discovery",page="Map"},
	{id="survey",name="Find the Old Survey Stone",requirement="Look between headquarters and the North road for the old survey marker.",category="Optional",page="Map"},
	{id="ridge_history",name="Find the original pass survey",requirement="Visit Ridge Overlook above the pass.",category="Optional",page="Map",target="ridge_overlook"},
	{id="horse",name="Unlock Horse Wagon technology",requirement="Establish recurring service, deliver 16 units and invest 400 available credits.",category="Primary",page="Technology"},
	{id="pet",name="Adopt a companion",requirement="Find the dog near a town arrival point and adopt it.",category="Personal",page="Map"},
	{id="town",name="Help a town grow",requirement="Deliver 20 freight units to one town.",category="Optional",page="Routes"},
	{id=Overland.corridorDevelopment.id,name="Mountain Pass Waystation opened",
		requirement=("Deliver %d freight units between the Valley and Mountain."):format(Overland.corridorDevelopment.requiredUnits),
		category="Optional",page="Map",target="regions"},
}
Config.npcs = {
	farmer = {name="Mara",role="Farmer",site="farm",offset=Vector3.new(-11,0,-5),
		dialogue="Rivercross needs grain. The shortcut saves distance, and our depot road is a good fallback.",
		choices={{id="grain",label="Learn about the grain contract",leads={"grain_shortcut","grain_via_depot"},page="Routes",target="grain_shortcut"}}},
	merchant = {name="Ellis",role="Merchant",site="rivercross",offset=Vector3.new(18,0,14),
		dialogue="Kingston buys timber and ore. The river crossing connects us when you're ready to expand.",
		choices={{id="markets",label="Mark the eastern markets",leads={"kingston","mill","mine"},page="Map",target="kingston"},
			{id="dog",label="Ask about the dog",leads={"pet_lead"},page="Map"}}},
	inventor = {name="Tess",role="Inventor",site="kingston",offset=Vector3.new(14,0,14),
		dialogue="A wagon can take more freight on each trip. Build steady grain service and set aside the research credits.",
		choices={{id="wagon",label="Review the wagon workshop notes",leads={"wagon_lead"},page="Technology"}}},
	mountain_guide = {name="Rowan",role="Mountain guide",site="kingston",offset=Vector3.new(26,0,-13),
		dialogue="Follow the trail east to Highridge. The quarry and North Mine are beyond town. Grade the pass before hauling freight between regions.",
		choices={{id="pass",label="Mark the mountain district",leads={"mountain","pass","highridge","quarry","northmine"},page="Map",target="pass"}}},
	ridge_engineer = {name="Iona",role="Road engineer",site="highridge",offset=Vector3.new(17,0,17),
		dialogue="A graded pass gets freight moving. Gravel gives the road a firmer surface and leaves room for more traffic.",
		choices={{id="gravel",label="Review the gravel road notes",leads={"gravel_lead"},page="Technology"},
			{id="depot",label="Mark the depot site",leads={"ridge_depot","ridge_depot_road"},page="Map",target="ridge_depot"}}},
	highridge_trade = {name="Elin",role="Trade representative",site="highridge",offset=Vector3.new(-27,0,16),
		dialogue="Welcome to Highridge. Our bakers need Westfield grain. A first shipment lets us see how your company works.",
		relationship=true, choices={
			{id="meet",label="Ask about Highridge trade",tier="unknown",leads={"kingston","crossing","pass","highridge"}},
			{id="accept",label="Accept the first grain delivery",tier="acquainted",page="Routes",target="grain_to_highridge"},
			{id="status",label="Discuss our partnership"},
		}},
}
Config.surveyPosition = Vector3.new(-55,10,-18)

function Config.entry(region, id)
	if Config.entries[id] then return Config.entries[id] end
	local landmark = Overland.overlandLandmarks[id]
	if landmark then return {category="Geographical",name=landmark.name} end
	local encounter = Overland.encounters[id]
	if encounter then return {category="Cultural",name=encounter.name .. "’s trail advice"} end
	if Config.geography[id] then
		local site = region.nodes[id] or region.links[id] or Config.geography[id]
		return {category="Geographical", name=site.name or id}
	end
	for _,route in region.freight do
		if route.id == id then
			return {category="Commercial", name=route.cargo.." to "..region.nodes[route.to].name}
		end
	end
end

return Config
