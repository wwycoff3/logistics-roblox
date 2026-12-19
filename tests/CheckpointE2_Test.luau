-- ServerStorage.UnitTest.Cases.CheckpointE2_Test. Detached companies only.
local shared = game.ReplicatedStorage.LogisticsShared
local modules = game.ServerScriptService.LogisticsServer
shared:WaitForChild("Catalog",10)
local region, tuning = require(shared.Region),require(shared.Tuning)
local Roads = require(shared.RoadNetwork)
local Fleet = require(modules.Fleet)
local Data = require(modules.CompanyData)
local Economy = require(modules.FreightEconomy)
local Config = require(modules.FreightConfig)
local Progression = require(modules.Progression)
local landscape = require(modules.Landscape)

local function fresh()
	return Data.new(101,region)
end

local function valid(data)
	return Data.valid(data,101,region,tuning,Config)
end

local function fixture(data)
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
		landscape=landscape,fleet={},cartsById={},grownTowns=data.grownTowns,deliveredByTown=data.deliveredByTown,notify=noop}
	company.economy = Economy.new(company,player,0,noop,data.economy,tuning.vehicles.ox.tripCost,function(id,q)
		company.progression:record(id,q)
	end)
	company.progression = Progression.new(region,tuning,world,landscape,company,player,noop)
	fleet:initialize(company,player,data.vehicles)
	fleet:restore(company,data.vehicles,0)
	return company,fleet,world
end

local function simulate(grade)
	local c,f,w = fixture(fresh())
	local e = c.economy
	local result = {}
	f:assign(c,"cart_01","grain_shortcut",0)
	if grade then e:invest(tuning.roadAlignments.direct.cost,"Roads") end
	for tick = 1,36000 do
		local now = tick/20
		if grade and now >= tuning.roadQuality.graded.seconds and not result.road then
			result.road = now
			w.grain:SetAttribute("Quality","graded")
		end
		e:update(now)
		for _,cart in c.fleet do f:step(cart,now,0.05) end
		if e.freightRevenue > 0 and not result.first then result.first = now end
		if e.service and not result.service then
			result.service = now
			assert(e:canInvest(tuning.vehicles.ox.price))
			f:addCart(c,"ox")
			e:invest(tuning.vehicles.ox.price,"Vehicles")
		end
		if not c.horse and e.service and c.progression.total >= tuning.horseTechnology.deliveries
			and e:canInvest(tuning.horseTechnology.price) then
			c.progression:unlockHorse()
			result.horse = now
		end
		if c.grownTowns.rivercross and c.horse then
			result.growth = now
			break
		end
	end
	return result,c
end

return function(t)
	local expect = t.expect
	-- Starting snapshot also drives the developer reset.
	t.test("fresh treasury and empty infrastructure",function()
		local data = fresh()
		expect.truthy(valid(data))
		expect.equal(data.credits,500)
		expect.equal(#data.vehicles,1)
		expect.equal(data.vehicles[1].kind,"ox")
		expect.equal(next(data.roads),nil)
		expect.equal(data.economy.accounts.partial,false)
		expect.equal(data.economy.accounts.Freight,0)
		expect.truthy(data.credits >= tuning.roadAlignments.direct.cost + tuning.vehicles.ox.tripCost)
	end)
	-- Exact travel factors on every physical corridor.
	t.test("trail and grade seconds",function()
		local _,_,w = fixture(fresh())
		for id,link in region.links do
			local points,segments = Roads.path(region,w,link.from,{id})
			local distance = 0
			for i=2,#points do distance += (points[i]-points[i-1]).Magnitude end
			expect.near(Roads.seconds(tuning,38,points,segments),distance/7.6,0.001)
			w[id]:SetAttribute("Quality","graded")
			expect.near(Roads.seconds(tuning,38,points,segments),distance/38,0.001)
		end
	end)
	-- Pooled limit across two services and queued redirects.
	t.test("shared north road rejects excess and releases on change",function()
		local c,f,w = fixture(fresh())
		f:addCart(c,"ox")
		f:addCart(c,"ox")
		f:assign(c,"cart_01","grain_via_depot",0)
		f:assign(c,"cart_02","timber_to_kingston",0)
		expect.equal(w.north:GetAttribute("Assigned"),2)
		expect.truthy(string.find(f:assign(c,"cart_03","grain_via_depot",0),"North road full",1,true))
		expect.equal(c.fleet[3].route,nil)
		w.north:SetAttribute("Quality","graded")
		f:assign(c,"cart_03","grain_via_depot",0)
		expect.equal(w.north:GetAttribute("Assigned"),3)
		f:assign(c,"cart_01","ore_to_kingston",0)
		f:assign(c,"cart_01","ore_to_kingston",0)
		expect.equal(w.east:GetAttribute("Assigned"),1)
		f:unassign(c,"cart_01")
		expect.equal(w.east:GetAttribute("Assigned"),0)
		expect.equal(w.north:GetAttribute("Assigned"),3)
		f:step(c.fleet[1],100,100)
		expect.equal(w.north:GetAttribute("Assigned"),2)
		expect.equal(c.fleet[1].status,"Idle")
	end)
	-- Legacy assignments survive migration even over the new limit.
	t.test("legacy profile preserves ownership, grades and overage",function()
		local data = fresh()
		data.roads.grain = true
		data.economy.accounts = nil
		data.economy.revenue,data.economy.expenses = 120,30
		for i=1,3 do data.vehicles[i]={kind="ox",route="grain_via_depot",node="farm",paused=true,name="Cart "..i} end
		expect.truthy(valid(data))
		local c,f,w = fixture(data)
		expect.equal(w.north:GetAttribute("Assigned"),3)
		expect.equal(c.player:GetAttribute("OperatingProfit"),90)
		expect.truthy(c.player.Freight.Lifetime:GetAttribute("Partial"))
		expect.equal(c.player.Freight.Lifetime:GetAttribute("Change"),0)
		f:addCart(c,"ox")
		f:assign(c,"cart_04","grain_via_depot",0)
		expect.equal(c.fleet[4].route,nil)
		f:unassign(c,"cart_02")
		local saved = Data.capture(c,{},w,region,0,f)
		expect.truthy(valid(saved))
		expect.equal(saved.vehicles[3].name,"Cart 3")
		expect.truthy(saved.roads.grain.open)
		expect.equal(w.north:GetAttribute("Assigned"),2)
	end)
	-- A saved delivery has one outstanding return cost and no repeat revenue.
	t.test("single settlement across rejoin",function()
		local c,f,w = fixture(fresh())
		local e = c.economy
		local trip = e:book(region.freight[1],tuning.vehicles.ox,0)
		c.fleet[1].route,c.fleet[1].trip = trip.route,trip
		e:deliver(trip)
		e:deliver(trip)
		local saved = Data.capture(c,{},w,region,0,f)
		expect.truthy(valid(saved))
		local restored = fixture(saved)
		local returning = restored.fleet[1].trip
		restored.economy:complete(returning)
		restored.economy:complete(returning)
		expect.equal(restored.credits,520)
		expect.equal(restored.player.Freight.Session:GetAttribute("Profit"),-4)
		expect.equal(restored.player.Freight.Lifetime:GetAttribute("Profit"),20)
	end)
	-- Repairs reduce operating profit while construction and equipment reduce cash.
	t.test("repair and capital classification",function()
		local c,f = fixture(fresh())
		local e = c.economy
		local cart = c.fleet[1]
		cart.status = "Disrupted"
		cart.trip = {disruption={remaining=20}}
		f:repair(cart,0)
		f:repair(cart,0)
		e:invest(100,"Roads")
		e:invest(150,"Vehicles")
		local ledger = c.player.Freight.Session:GetAttributes()
		expect.equal(ledger.Repairs,6)
		expect.equal(ledger.Profit,-6)
		expect.equal(ledger.Capital,250)
		expect.equal(ledger.Change,-256)
	end)
	-- Zero funds cannot strand the starting cart or turn advances into investments.
	t.test("dispatch advance remains recoverable and outside revenue",function()
		local data = fresh()
		data.credits = 0
		local c = fixture(data)
		local e = c.economy
		e:recover()
		e:recover()
		expect.equal(c.credits,4)
		expect.falsy(e:canInvest(1))
		local trip = e:book(region.freight[1],tuning.vehicles.ox,0)
		e:deliver(trip)
		e:complete(trip)
		expect.equal(c.credits,20)
		expect.equal(c.player.Freight.Session:GetAttribute("Repaid"),4)
		expect.equal(c.player.Freight.Session:GetAttribute("Profit"),20)
	end)
	-- Invalid new fields fail validation instead of overwriting a save.
	t.test("malformed accounts are rejected",function()
		local data = fresh()
		data.economy.accounts.Repairs = -1
		expect.falsy(valid(data))
	end)
	-- Grading a road while travelling updates the remaining duration only.
	t.test("mid-approach grade shortens ETA without teleporting",function()
		local c,f,w = fixture(fresh())
		f:assign(c,"cart_01","grain_shortcut",0)
		local cart = c.fleet[1]
		f:step(cart,4,4)
		local before = cart.display:GetAttribute("NextDepartureAt")
		local position = cart.travelPosition
		w.west:SetAttribute("Quality","graded")
		f:updateETA(cart,4)
		expect.truthy(cart.display:GetAttribute("NextDepartureAt") < before)
		expect.equal(cart.travelPosition,position)
	end)
	-- Queued redirection occupies shared links just once across a saved return.
	t.test("shared queued redirect survives a returning save",function()
		local data = fresh()
		data.vehicles[1] = {kind="ox",node="farm",paused=false,route="grain_via_depot",
			pending="timber_to_kingston",returning={cost=4,service=false}}
		expect.truthy(valid(data))
		local c,f,w = fixture(data)
		expect.equal(w.north:GetAttribute("Assigned"),1)
		expect.equal(w.west:GetAttribute("Assigned"),1)
		expect.equal(w.crossing:GetAttribute("Assigned"),1)
		f:step(c.fleet[1],100,100)
		expect.equal(w.west:GetAttribute("Assigned"),0)
		expect.equal(w.north:GetAttribute("Assigned"),1)
		expect.equal(c.fleet[1].route.id,"timber_to_kingston")
		expect.equal(c.credits,496)
	end)
	-- A saved removal settles expense before freeing the corridor.
	t.test("pending removal survives an unpaid return",function()
		local data = fresh()
		data.vehicles[1] = {kind="ox",node="farm",paused=false,route="grain_shortcut",
			removing=true,returning={cost=4,service=false}}
		local c,f,w = fixture(data)
		expect.equal(w.grain:GetAttribute("Assigned"),1)
		f:step(c.fleet[1],100,100)
		expect.equal(w.grain:GetAttribute("Assigned"),0)
		expect.equal(c.fleet[1].status,"Idle")
		expect.equal(c.credits,496)
	end)
	-- Supply and demand independently gate bookings despite spare road slots.
	t.test("empty stocks do not earn money or reserve costs",function()
		local data = fresh()
		data.economy.supply.farm = {Grain=0}
		local c = fixture(data)
		local e = c.economy
		local _,reason = e:book(region.freight[1],tuning.vehicles.ox,0)
		expect.equal(reason,"Waiting for supply")
		e.supply.farm.Grain.amount = 2
		e.demand.rivercross.Grain.amount = 0
		local _,empty = e:book(region.freight[1],tuning.vehicles.ox,0)
		expect.equal(empty,"Waiting for demand")
		expect.equal(e.reserved,0)
		expect.equal(c.credits,500)
	end)
	-- Simulate real freight dispatch and growth with production rates.
	for _,graded in {true,false} do
		t.test(graded and "graded progression" or "trail progression",function()
			local times,c = simulate(graded)
			print("E2 timing",graded,times.first,times.service,times.horse,times.growth)
			expect.truthy(times.first < 300)
			expect.truthy(times.service < 600)
			expect.truthy(times.growth)
			expect.equal(c.economy.bonuses,100)
			c.progression:unlockHorse()
			expect.equal(c.player.Freight.Lifetime:GetAttribute("Research"),400)
			expect.equal(c.player.Freight.Lifetime:GetAttribute("Change"),c.credits-500)
		end)
	end
end
