local Config = require(game.ReplicatedStorage.LogisticsShared.OverlandConfig)
local OverlandJourney = {}

function OverlandJourney.encounterAvailable(spec, random)
	return spec.chance >= 1 or random:NextNumber() < spec.chance
end

function OverlandJourney.observe(company, position)
	if not company.overlandOrigin or company.rider then return end
	for id, spec in Config.overlandLandmarks do
		if (position - spec.position).Magnitude <= spec.radius then
			company.journey:discover(id, 2, "visit")
		end
	end
end

function OverlandJourney.meet(company, scene, id, position)
	local spec = Config.encounters[id]
	if not company.overlandOrigin or company.rider or not spec or not scene
		or scene:GetAttribute("Encounter_" .. id) ~= true or (position - spec.position).Magnitude > 13 then
		return "Move closer to the traveler."
	end
	if not company.journey:discover(id, 2, "encounter") then return "You already recorded this traveler’s advice." end
	company.journey:discover(spec.landmark, 1, "npc:" .. id)
	return "Trail advice recorded in your company journal."
end

function OverlandJourney.developed(company, quiet)
	local spec = Config.corridorDevelopment
	if company.journey.record.milestones[spec.id] then return true end
	local delivered = company.regionalFreight and company.regionalFreight.mountain or 0
	if delivered < spec.requiredUnits then return false end
	company.journey:complete(spec.id, quiet)
	if not quiet then
		company.notify("Freight traffic funded a new waystation on Mountain Pass.", "discovery")
	end
	return true
end

return OverlandJourney
