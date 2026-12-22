local region = require(game.ReplicatedStorage.LogisticsShared.Region)
local Relations = {}

local introductoryRoute = "grain_to_highridge"
local mountainRoutes = {}
for _, route in region.freight do
	if region.nodes[route.from].region == "mountain" or region.nodes[route.to].region == "mountain" then
		mountainRoutes[route.id] = true
	end
end

local dialogue = {
	unknown = "Meet the Highridge trade representative to learn what the village needs.",
	acquainted = "Acquainted • Our bakers need Valley grain. Accept the first delivery to begin trading.",
	provisional = "Provisional Partner • Grade Mountain Pass and deliver one shipment of Westfield grain to Highridge.",
	established = "Established Partner • Highridge welcomes your company. You can run services and build Ridge Depot.",
	trusted = "Trusted Partner • Your deliveries helped Highridge grow. Our quarry can now export stone to Kingston.",
}

function Relations.valid(tier)
	return dialogue[tier] ~= nil
end

-- Called only after CompanyData has validated the save. A queued trial on an
-- E.6 profile must never become proof of past service on the next lease.
function Relations.migrate(data)
	if data.mountainRelationship ~= nil then return end
	local stages = data.journey and data.journey.stages and data.journey.stages.mountain or {}
	if data.grownTowns.highridge or stages.develop then
		data.mountainRelationship = "trusted"
		return
	end
	local freight = data.regionalFreight or {}
	if data.regionalDepot or stages.serve or stages.establish or (freight.mountain or 0) > 0
		or (data.deliveredByTown.highridge or 0) > 0 then
		data.mountainRelationship = "established"
		return
	end
	for _, vehicle in data.vehicles do
		if mountainRoutes[vehicle.route] or mountainRoutes[vehicle.pending] or region.nodes[vehicle.node].region == "mountain" then
			data.mountainRelationship = "established"
			return
		end
	end
	data.mountainRelationship = "unknown"
end

function Relations.publish(company)
	company.player:SetAttribute("MountainRelationship", company.mountainRelationship)
end

function Relations.established(company)
	return company.mountainRelationship == "established" or company.mountainRelationship == "trusted"
end

-- Called after JourneyNPC has checked the representative, choice and distance.
function Relations.choose(company, choiceId)
	local tier = company.mountainRelationship
	if choiceId == "meet" and tier == "unknown" then
		company.mountainRelationship = "acquainted"
	elseif choiceId == "accept" and tier == "acquainted" then
		company.mountainRelationship = "provisional"
	elseif choiceId ~= "status" and choiceId ~= "meet" and choiceId ~= "accept" then
		return "That conversation choice is unavailable."
	end
	if company.mountainRelationship ~= tier then Relations.publish(company) end
	return dialogue[company.mountainRelationship]
end

-- Fleet owns the reservation. Reuse its current and queued routes so rejection,
-- cancellation and removal never leave a separate trial slot behind.
function Relations.request(company, cart, route)
	if not mountainRoutes[route.id] or Relations.established(company) then return nil end
	if company.mountainRelationship ~= "provisional" or route.id ~= introductoryRoute then
		return dialogue[company.mountainRelationship] or dialogue.unknown
	end
	for _, other in company.fleet do
		if other ~= cart and ((other.route and other.route.id == introductoryRoute)
			or (other.pending and other.pending.route.id == introductoryRoute)) then
			return "The introductory grain delivery already has a vehicle. Complete it to unlock more services."
		end
	end
	return nil
end

-- Progression calls this after applying a paid delivery and any town growth.
function Relations.record(company, route, quantity)
	if not route or route.id ~= introductoryRoute or quantity <= 0 then return end
	local tier = company.mountainRelationship
	if tier ~= "provisional" and tier ~= "established" then return end
	local nextTier = company.grownTowns.highridge and "trusted" or "established"
	if tier == nextTier then return end
	company.mountainRelationship = nextTier
	Relations.publish(company)
	company.notify(dialogue[company.mountainRelationship], "achievement")
end

return Relations
