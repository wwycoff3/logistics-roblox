local shared = game.ReplicatedStorage.LogisticsShared
local modules = game.ServerScriptService.LogisticsServer
local region,tuning = require(shared.Region),require(shared.Tuning)
local Roads = require(shared.RoadNetwork)
local Data = require(modules.CompanyData)
local Journey = require(modules.Journey)
local Freight = require(modules.FreightConfig)
local Infrastructure = require(modules.Infrastructure)
local Depot = require(modules.RegionalDepot)
local Landscape = require(modules.Landscape)
local Storage = require(modules.CompanyStorage)
local JourneyConfig = require(shared.JourneyConfig)
local makeFixture = require(script.Parent.Parent.FleetFixture)

local function fixture(data)
	data = data or Data.new(101,region)
	local c,f,w = makeFixture(data)
	c.gravel,c.regionalFreight = data.gravel == true,table.clone(data.regionalFreight or {})
	c.journey = Journey.new(c,region,w,data.journey)
	c.economy.delivered = function(id,qty,route)
		c.progression:record(id,qty,route)
		c.journey:refresh(false)
	end
	return c,f,w
end

local function readyRoad(world,id)
	world[id]:SetAttribute("Quality","graded")
	world[id]:SetAttribute("State","Open")
end

return function(t)
	local expect = t.expect
	t.test("three terrain classes share road and vehicle factors",function()
		local _,_,w = fixture()
		for id,link in region.links do
			local _,segments = Roads.path(region,w,link.from,{id})
			local factor = tuning.terrain[link.terrain] or 1
			expect.near(Roads.multiplier(tuning,segments[1]),.2*factor,.00001)
			readyRoad(w,id)
			expect.near(Roads.multiplier(tuning,segments[1]),factor,.00001)
			w[id]:SetAttribute("Quality","gravel")
			expect.near(Roads.multiplier(tuning,segments[1]),1.25*factor,.00001)
			expect.equal(Roads.capacity(tuning,w[id]),8)
		end
	end)
	t.test("pass blocks routes and freight positioning until suitable",function()
		local c,f,w = fixture()
		expect.falsy(f:connector("depot","highridge"))
		f:assign(c,"cart_01","grain_to_highridge",0)
		expect.equal(c.fleet[1].route,nil)
		readyRoad(w,"pass")
		expect.truthy(f:connector("depot","highridge"))
		f:assign(c,"cart_01","grain_to_highridge",0)
		expect.equal(c.fleet[1].route.id,"grain_to_highridge")
	end)
	t.test("interregional deliveries, staged growth and account settlement",function()
		local c,f,w = fixture()
		for _,id in {"west","north","crossing","pass"} do readyRoad(w,id) end
		f:assign(c,"cart_01","grain_to_highridge",0)
		local first,develop
		for i=1,24000 do
			local now=i*.05
			c.economy:update(now)
			f:step(c.fleet[1],now,.05)
			local grain=c.regionalFreight.mountainGrain or 0
			if grain>0 and not first then first=now end
			if c.grownTowns.highridge then develop=now break end
		end
		expect.truthy(first and develop and develop>first)
		expect.equal(c.economy.freightRevenue,c.regionalFreight.mountainGrain*22)
		expect.equal(c.economy.bonuses,0)
		expect.truthy(c.journey.record.stages.mountain.serve and c.journey.record.stages.mountain.develop)
		expect.falsy(c.journey.record.stages.mountain.discover)
		expect.equal(c.economy.demand.highridge.Grain.spec.capacity,15)
		f:pause(c,"cart_01",true,develop)
		for i=1,5000 do
			f:step(c.fleet[1],develop+i*.05,.05)
			if c.economy.reserved==0 then break end
		end
		expect.equal(c.economy.reserved,0)
		local ledger=c.player.Freight.Session
		expect.truthy(ledger:GetAttribute("Operations")>0)
		expect.equal(c.credits,500+ledger:GetAttribute("Freight")-ledger:GetAttribute("Operations"))
		print("E5 timing from dispatch",first,develop)
	end)
	t.test("gravel research and upgrade retain capacity during work and charge once",function()
		local c,f,w = fixture()
		Instance.new("Folder",w.grain).Name = "SurveyLines"
		local infra=Infrastructure.new(region,tuning,w,Landscape,f,function() return c end)
		infra:restore(c,{grain={open=true,alignment="western"}},0)
		c.journey:refresh(true)
		c.progression:unlockGravel()
		expect.falsy(c.gravel)
		c.journey:discover("gravel_lead",1,"test")
		c.progression:unlockGravel()
		c.progression:unlockGravel()
		infra:upgrade(c,"grain",0)
		infra:upgrade(c,"grain",0)
		expect.equal(c.credits,270)
		expect.equal(Roads.capacity(tuning,w.grain),4)
		local saved=Data.capture(c,infra.projects,w,region,3,f)
		expect.truthy(Data.valid(saved,101,region,tuning,Freight))
		expect.equal(saved.roads.grain.target,"gravel")
		local restored,restoredFleet,restoredWorld=fixture(saved)
		Instance.new("Folder",restoredWorld.grain).Name = "SurveyLines"
		local restoredInfra=Infrastructure.new(region,tuning,restoredWorld,Landscape,restoredFleet,function() return restored end)
		restoredInfra:restore(restored,saved.roads,0)
		expect.equal(restoredWorld.grain:GetAttribute("Quality"),"graded")
		restoredInfra:step(restored,40)
		expect.equal(restoredWorld.grain:GetAttribute("Quality"),"gravel")
		expect.equal(restoredWorld.grain:GetAttribute("Alignment"),"western")
		expect.equal(Roads.capacity(tuning,restoredWorld.grain),8)
		expect.equal(restored.credits,270)
	end)
	t.test("mixed teams queue behind a disrupted interregional shipment",function()
		local data=Data.new(101,region)
		data.horse=true
		local c,f,w=fixture(data)
		for _,id in {"west","north","crossing","pass"} do readyRoad(w,id) end
		f:addCart(c,"horse")
		f:assign(c,"cart_01","grain_to_highridge",0)
		f:assign(c,"cart_02","grain_to_highridge",0)
		local ox,horse = c.fleet[1],c.fleet[2]
		local forced,queued = false,false
		local stopped
		for i=1,8000 do
			local now = i*.05
			c.economy:update(now)
			for _,cart in c.fleet do f:step(cart,now,.05) end
			if not forced and ox.status=="Outbound" and ox.lane then
				local section = ox.segments[ox.nextPoint-1]
				if section and section.road==w.pass and ox.lane[ox]>75 then
					ox.trip.disruption={delay=0}
					forced=true
				end
			end
			if forced and ox.status=="Disrupted" and horse.lane and horse.lane==ox.lane and horse.shown=="Queued" then
				if stopped then
					expect.equal(horse.travelPosition,stopped)
					queued=true
				end
				stopped=horse.travelPosition
			end
			if queued and c.economy.freightRevenue>=132 then break end
		end
		expect.truthy(queued)
		expect.truthy(c.economy.freightRevenue>=132)
		expect.equal(c.economy.freightRevenue,c.regionalFreight.mountainGrain*22)
	end)
	t.test("depot establishment, transit restore and deployment never pay freight",function()
		local c,f,w = fixture()
		local depot = Depot.place(w,region,tuning,function() return nil end,{})
		depot:build(c,0)
		expect.equal(c.credits,500)
		readyRoad(w,"pass")
		c.journey:visit(region.nodes.ridge_depot.pos)
		depot:build(c,0)
		depot:build(c,1)
		expect.equal(c.credits,380)
		expect.falsy(c.journey:travelAllowed("ridge_depot"))
		depot:step(c,30)
		expect.truthy(c.journey:travelAllowed("ridge_depot"))
		f:deploy(c,"cart_01","ridge_depot",30)
		expect.equal(c.fleet[1].redeployTo,"ridge_depot")
		local saved=Data.capture(c,{},w,region,30,f)
		expect.equal(saved.vehicles[1].redeployTo,"ridge_depot")
		expect.equal(saved.regionalDepot.remaining,0)
		expect.truthy(Data.valid(saved,101,region,tuning,Freight))
		local store = Storage.new(Storage.localAdapter(),{attempts=1,leaseSeconds=60,clock=function() return 30 end})
		local function valid(data) return Data.valid(data,101,region,tuning,Freight) end
		local _,session = store:load(101,function() return saved end,valid)
		expect.truthy(store:save(session,saved,true))
		saved = store:load(101,function() error("Missing leased profile") end,valid)
		c,f = fixture(saved)
		expect.equal(c.fleet[1].redeployTo,"ridge_depot")
		for i=1,10000 do
			f:step(c.fleet[1],30+i*.05,.05)
			if not c.fleet[1].redeployTo then break end
		end
		expect.equal(c.fleet[1].node,"ridge_depot")
		expect.equal(c.credits,380)
		expect.equal(c.economy.freightRevenue,0)
	end)
	t.test("E4 and fresh profiles do not grant mountain access or duplicate assets",function()
		local old=Data.new(101,region)
		old.journey.stages = nil
		old.roads.grain=true
		old.horse=true
		old.credits=321
		expect.truthy(Data.valid(old,101,region,tuning,Freight))
		Data.migrate(old,region)
		local c,_,w=fixture(old)
		expect.falsy(c.journey:travelAllowed("ridge_depot"))
		expect.equal(c.journey:level("mountain"),0)
		expect.equal(w.grain:GetAttribute("Quality"),"graded")
		expect.equal(c.credits,321)
		c.journey:visit(JourneyConfig.geography.ridge_overlook.position)
		expect.truthy(c.journey.record.milestones.ridge_history)
		expect.falsy(c.journey:discover("ridge_overlook",2,"visit"))
		expect.equal(c.credits,321)
		local fresh=Data.new(101,region)
		expect.falsy(fresh.gravel)
		expect.equal(fresh.regionalDepot,nil)
	end)
end
