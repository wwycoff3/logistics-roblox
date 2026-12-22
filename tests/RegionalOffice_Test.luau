local shared = game.ReplicatedStorage.LogisticsShared
local region = require(shared.Region)
local config = require(shared.JourneyConfig)
local modules = game.ServerScriptService.LogisticsServer
local Data = require(modules.CompanyData)
local Journey = require(modules.Journey)
local NPC = require(modules.JourneyNPC)
local Office = require(modules.CompanyOffice)
local makeFixture = require(script.Parent.Parent.FleetFixture)

return function(t)
	local expect = t.expect
	t.test("regional trade requires a nearby conversation and one authoritative paid service", function()
		local data = Data.new(101,region)
		data.roads = {pass=true,west=true,north=true,crossing=true}
		local company, fleet, world = makeFixture(data)
		local character = Instance.new("Model")
		local root = Instance.new("Part", character)
		root.Name = "HumanoidRootPart"
		Instance.new("Humanoid", character)
		local player = company.player
		company.journey = Journey.new(company,region,world,data.journey)
		company.player = {Character=character,SetAttribute=function(_, key, value) player:SetAttribute(key,value) end}
		company.economy.delivered = function(id, quantity, route) company.progression:record(id, quantity, route) end
		fleet:addCart(company,"ox")
		local intro = "grain_to_highridge"
		expect.truthy(fleet:assign(company,"cart_01",intro,0):find("representative",1,true))
		expect.equal(NPC.choose(company,region,"highridge_trade","meet"), "Move closer to the guide.")
		root.Position = NPC.position(region,config.npcs.highridge_trade) + Vector3.yAxis*3
		NPC.choose(company,region,"highridge_trade","accept")
		expect.equal(company.mountainRelationship,"unknown")
		NPC.choose(company,region,"highridge_trade","meet")
		NPC.choose(company,region,"highridge_trade","accept")
		expect.equal(company.mountainRelationship,"provisional")
		expect.truthy(company.journey:level(intro)>0)
		expect.equal(fleet:assign(company,"cart_01",intro,0),"Cart assigned.")
		expect.truthy(fleet:assign(company,"cart_02",intro,0):find("already has a vehicle",1,true))
		for step = 1,2400 do
			local now = step*0.1
			company.economy:update(now)
			fleet:step(company.fleet[1],now,0.1)
			if company.mountainRelationship == "established" then break end
		end
		expect.equal(company.mountainRelationship,"established")
		expect.equal(company.economy.freightRevenue,44)
		NPC.choose(company,region,"highridge_trade","accept")
		expect.equal(company.economy.freightRevenue,44)
		character:Destroy()
	end)

	t.test("both offices share the sign, map and validated building footprint", function()
		local world = Instance.new("Folder")
		local hq = Office.build(world,Vector3.zero,"depot","starting")
		local ridge = Office.build(world,Vector3.new(50,10,0),"ridge_depot","mountain")
		expect.equal(hq.Name,"Headquarters")
		expect.equal(ridge.Name,"RegionalDepot")
		expect.truthy(hq:GetAttribute("PrimaryHeadquarters"))
		expect.falsy(ridge:GetAttribute("PrimaryHeadquarters"))
		Office.setSign(ridge,"Valley Freight")
		expect.equal(ridge.CompanySign.Sign.TextLabel.Text,"Valley Freight")
		local character = Instance.new("Model")
		local root = Instance.new("Part", character)
		root.Name = "HumanoidRootPart"
		Instance.new("Humanoid",character)
		local company = {player={Character=character}}
		root.Position = Office.arrival(ridge)
		expect.truthy(Office.canUse(ridge,company))
		expect.falsy(Office.canUse(hq,company))
		company.overlandOrigin = "mountain"
		expect.falsy(Office.canTravel(ridge,company))
		company.overlandOrigin = nil
		root.Position = ridge.TravelPost.Position
		expect.truthy(Office.canTravel(ridge,company))
		character:Destroy()
		world:Destroy()
	end)
end
