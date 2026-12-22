local shared = game.ReplicatedStorage.LogisticsShared
local modules = game.ServerScriptService.LogisticsServer
shared:WaitForChild("Catalog",10)
local region, tuning = require(shared.Region),require(shared.Tuning)
local Fleet = require(modules.Fleet)
local Economy = require(modules.FreightEconomy)
local Progression = require(modules.Progression)
local landscape = require(modules.Landscape)

return function(data)
	local world, player = Instance.new("Folder"),Instance.new("Folder")
	for id in region.nodes do Instance.new("Model",world).Name = id end
	for id in region.links do
		local road = Instance.new("Model",world)
		road.Name = id
		road:SetAttribute("Quality",data.roads[id] and "graded" or "unimproved")
		road:SetAttribute("State",data.roads[id] and "Open" or "Available")
	end
	local ox = shared.Catalog.ox:Clone()
	ox.Name, ox.Parent = "cart_01",world.depot
	local fleet = Fleet.new(region,tuning,world,landscape)
	fleet.random = Random.new(416)
	local function noop() end
	local company = {id="test",ownerId=101,player=player,credits=data.credits,horse=data.horse,depot=region.start.depot,
		caravanUnlocked=data.caravanUnlocked,mountainRelationship=data.mountainRelationship,
		landscape=landscape,companion=data.companion,fleet={},cartsById={},
		grownTowns=data.grownTowns,deliveredByTown=data.deliveredByTown,notify=noop}
	local depot = data.regionalDepot
	company.regionalDepot = depot and {finish=depot.remaining>0 and depot.remaining or nil}
	company.economy = Economy.new(company,player,0,noop,data.economy,tuning.vehicles.ox.tripCost,function(id,q)
		company.progression:record(id,q)
	end)
	company.progression = Progression.new(region,tuning,world,landscape,company,player,noop)
	fleet:initialize(company,player,data.vehicles)
	fleet:restore(company,data.vehicles,0)
	return company,fleet,world
end
