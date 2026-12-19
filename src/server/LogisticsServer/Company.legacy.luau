local Players = game:GetService("Players")
local region = require(game.ReplicatedStorage.LogisticsShared:WaitForChild("Region"))
local companies = {}

local function initialize(player)
	if companies[player] then return end
	local start = region.start
	local company = {
		id = "company_" .. player.UserId,
		ownerId = player.UserId,
		credits = start.credits,
		era = start.era,
		depot = start.depot,
		fleet = {{id = "cart_01", kind = "Ox Cart"}},
	}
	companies[player] = company
	-- Replicate a display snapshot only. No client financial requests.
	player:SetAttribute("CompanyId", company.id)
	player:SetAttribute("Treasury", company.credits)
	player:SetAttribute("Era", company.era)
	player:SetAttribute("FleetCount", #company.fleet)
end

Players.PlayerAdded:Connect(initialize)
Players.PlayerRemoving:Connect(function(player)
	companies[player] = nil
end)
for _, player in Players:GetPlayers() do initialize(player) end

require(script.Parent:WaitForChild("Landscape"))(region)
