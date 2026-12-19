local shared = game.ReplicatedStorage.LogisticsShared
local modules = game.ServerScriptService.LogisticsServer
local region,tuning = require(shared.Region),require(shared.Tuning)
local Data = require(modules.CompanyData)
local Journey = require(modules.Journey)
local NPC = require(modules.JourneyNPC)
local Storage = require(modules.CompanyStorage)
local Config = require(shared.JourneyConfig)
local Freight = require(modules.FreightConfig)
local Rules = require(shared.TechnologyRules)
local fixture = require(script.Parent.Parent.FleetFixture)

return function(t)
	local expect = t.expect
	t.test("geography links every site and road to the region without coordinates",function()
		for _,collection in {region.nodes,region.links} do
			for id in collection do expect.truthy(Config.geography[id]) end
		end
		for id,spec in Config.geography do
			local visited = {[id]=true}
			while spec.parent do
				expect.falsy(visited[spec.parent])
				visited[spec.parent] = true
				spec = assert(Config.geography[spec.parent])
			end
			expect.equal(spec.kind,"Planet")
		end
	end)
	t.test("fresh discovery and legacy access are distinct",function()
		local save = Data.new(101,region)
		local c,_,w = fixture(save)
		local journey = Journey.new(c,region,w,save.journey)
		expect.equal(journey:level("depot"),2)
		expect.equal(journey:level("rivercross"),1)
		expect.equal(journey:level("kingston"),0)
		expect.falsy(journey:travelAllowed("rivercross"))
		save.journey = nil
		Data.migrate(save,region)
		journey = Journey.new(c,region,w,save.journey)
		expect.equal(journey:level("kingston"),1)
		expect.truthy(journey:travelAllowed("kingston"))
		expect.falsy(save.journey.milestones.settlement)
	end)
	t.test("knowledge unlocks routes and visiting unlocks travel once",function()
		local save = Data.new(101,region)
		local c,f,w = fixture(save)
		c.journey = Journey.new(c,region,w,save.journey)
		local journey = c.journey
		expect.truthy(journey:discover("kingston",1,"npc:test"))
		expect.truthy(journey:discover("mill",1,"npc:test"))
		journey:updateKnowledge()
		expect.equal(journey:level("timber_to_kingston"),1)
		expect.falsy(journey:travelAllowed("kingston"))
		journey:visit(region.nodes.kingston.pos)
		expect.truthy(journey:travelAllowed("kingston"))
		expect.truthy(journey.record.milestones.settlement)
		expect.falsy(journey:discover("kingston",1,"npc:test"))
		local captured = Data.capture(c,{},w,region,0,f)
		expect.truthy(Data.valid(captured,101,region,tuning,Freight))
		expect.equal(captured.journey.discoveries.kingston.source,"visit")
		expect.equal(captured.journey.discoveries.kingston.level,2)
		local store = Storage.new(Storage.localAdapter(),{attempts=1,leaseSeconds=60,clock=function() return 100 end})
		local _,session = store:load(101,function() return captured end,function(data)
			return Data.valid(data,101,region,tuning,Freight)
		end)
		expect.truthy(store:save(session,captured,true))
		local restored = store:load(101,function() error("Saved company missing") end,function(data)
			return Data.valid(data,101,region,tuning,Freight)
		end)
		expect.deepEqual(restored.journey,captured.journey)
		captured.journey.discoveries.kingston.level = 5
		expect.falsy(Data.valid(captured,101,region,tuning,Freight))
		expect.equal(journey:level("kingston"),2)
		expect.equal(c.credits,save.credits)
		journey:visit(Config.surveyPosition)
		expect.truthy(journey.record.milestones.survey)
		expect.falsy(journey:discover("survey",2,"visit"))
		expect.equal(c.credits,save.credits)
	end)
	t.test("saved milestones backfill without issuing payments",function()
		local save = Data.new(101,region)
		save.economy.revenue = 48
		save.horse = true
		save.roads.grain = true
		local c,f,w = fixture(save)
		c.journey = Journey.new(c,region,w,save.journey)
		expect.truthy(c.journey.record.milestones.horse)
		expect.truthy(c.journey.record.milestones.road)
		expect.truthy(c.journey.record.milestones.delivery)
		expect.falsy(c.journey.record.milestones.settlement)
		local before = Data.capture(c,{},w,region,0,f)
		c.journey:refresh(false)
		expect.deepEqual(Data.capture(c,{},w,region,0,f),before)
	end)
	t.test("horse requirements preserve achievements and test future predicate types",function()
		local rows,eligible = Rules.horse(tuning,function(kind)
			return ({Services=1,DeliveredUnits=16,AvailableCredits=399})[kind]
		end)
		expect.truthy(rows[1].met and rows[2].met)
		expect.falsy(eligible)
		local _,discovered = Rules.evaluate({{kind="Discovery",key="wagon_lead",minimum=1,label="Learn the lead"}},function()
			return 1
		end)
		expect.truthy(discovered)
	end)
	t.test("NPC leads require proximity and repeat without cash or rewards",function()
		local save = Data.new(101,region)
		local c,_,w = fixture(save)
		c.journey = Journey.new(c,region,w,save.journey)
		c.player = {Character=nil}
		expect.equal(NPC.choose(c,region,"merchant","markets"),"Move closer to the guide.")
		local char = Instance.new("Model")
		Instance.new("Humanoid",char)
		local root = Instance.new("Part")
		root.Name,root.Parent = "HumanoidRootPart",char
		root.Position = NPC.position(region,Config.npcs.merchant)
		c.player.Character = char
		NPC.choose(c,region,"merchant","markets")
		expect.equal(c.journey:level("kingston"),1)
		expect.falsy(c.journey:travelAllowed("kingston"))
		NPC.choose(c,region,"merchant","markets")
		expect.equal(c.credits,save.credits)
		char:Destroy()
	end)
end
