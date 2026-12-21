local Rules = {}

function Rules.evaluate(requirements, read)
	local rows, eligible = {}, true
	for _,requirement in requirements do
		local actual = read(requirement.kind, requirement.key)
		local met
		if requirement.minimum then
			met = (tonumber(actual) or 0) >= requirement.minimum
		else
			met = actual == true
		end
		table.insert(rows,{met=met,text=requirement.label,kind=requirement.kind})
		eligible = eligible and met
	end
	return rows, eligible
end

function Rules.horse(tuning, read)
	local spec = tuning.horseTechnology
	return Rules.evaluate({
		{kind="Services",minimum=spec.services,label=("Establish grain service (%d/%d)."):format(read("Services"),spec.services)},
		{kind="DeliveredUnits",minimum=spec.deliveries,label=("Deliver freight (%d/%d)."):format(read("DeliveredUnits"),spec.deliveries)},
		{kind="AvailableCredits",minimum=spec.price,label=("Set aside available credits (%d/%d)."):format(read("AvailableCredits"),spec.price)},
	},read)
end

function Rules.gravel(tuning, read)
	local price = tuning.gravelTechnology.price
	return Rules.evaluate({
		{kind="Milestone",key="road",label="Finish grading a road."},
		{kind="Discovery",key="gravel_lead",label="Discover the gravel road lead."},
		{kind="AvailableCredits",minimum=price,label=("Set aside available credits (%d/%d)."):format(read("AvailableCredits"),price)},
	},read)
end

function Rules.caravan(tuning, read)
	local price = tuning.caravanTechnology.price
	return Rules.evaluate({
		{kind="Milestone",key="service",label="Establish recurring grain service."},
		{kind="Discovery",key="highridge",label="Discover Highridge."},
		{kind="Stage",key="connect",label="Complete grading on Mountain Pass."},
		{kind="AvailableCredits",minimum=price,label=("Set aside available credits (%d/%d)."):format(read("AvailableCredits"),price)},
	},read)
end

return Rules
