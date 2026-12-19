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

return Rules
