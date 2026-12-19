local Companions = {}

function Companions.publish(company, tuning, displayName)
	local pet, player = company.companion, company.player
	player:SetAttribute("PetType",pet.kind)
	player:SetAttribute("PetId",pet.id)
	player:SetAttribute("AdoptionTown",pet.town)
	player:SetAttribute("PetName",displayName or tuning.companions[pet.kind].defaultName)
	player:SetAttribute("PetAdopted",pet.adopted)
end

function Companions.owns(company, player, id)
	local pet = company.companion
	return company.player == player and company.ownerId == player.UserId and pet.adopted and pet.id == id
end

function Companions.adopt(company, player, id, region, tuning)
	local pet = company.companion
	if company.player ~= player or company.ownerId ~= player.UserId or pet.id ~= id or pet.adopted then
		return "This adoption is unavailable."
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local position = region.nodes[pet.town].pos + region.adoptionOffsets[pet.town]
	if company.rider or not root or not humanoid or humanoid.Health <= 0
		or (root.Position-position).Magnitude > tuning.companions[pet.kind].adoptRange then
		return "Walk closer to adopt."
	end
	pet.adopted = true
	Companions.publish(company,tuning)
	return "You have a new companion! Tap your dog to choose a name."
end

return Companions
