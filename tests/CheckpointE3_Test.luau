local shared = game.ReplicatedStorage.LogisticsShared
local modules = game.ServerScriptService.LogisticsServer
local region, tuning = require(shared.Region), require(shared.Tuning)
local Data = require(modules.CompanyData)
local Weather = require(modules.Weather)
local Climate = require(shared.Climate)
local Config = require(modules.FreightConfig)
local Traffic = require(modules.Traffic)
local fixture = require(script.Parent.Parent.FleetFixture)

local function run(c, f, tick)
	local now = tick/20
	c.economy:update(now)
	for _,cart in c.fleet do
		if cart.isolated then f.traffic = cart.isolated end
		f:step(cart, now, 0.05)
	end
end

-- Oriented footprints include the draft animal and the outboard wheel hubs.
local function separated(a,b)
	local pa, pb = a.model:GetPivot(), b.model:GetPivot()
	local delta = pa.Position + pa.LookVector*a.spec.center - pb.Position - pb.LookVector*b.spec.center
	if delta.Magnitude > 25 then return true end
	local function radius(axis, cf, cart)
		return math.abs(axis:Dot(cf.LookVector))*cart.spec.length/2
			+ math.abs(axis:Dot(cf.RightVector))*(cart.kind=="horse" and 4.55 or 3.9)
	end
	for _,axis in {pa.LookVector,pa.RightVector,pb.LookVector,pb.RightVector} do
		if math.abs(delta:Dot(axis)) >= radius(axis,pa,a) + radius(axis,pb,b) then return true end
	end
	return false
end

local function checkSpace(c,tick)
	for i,a in c.fleet do
		for j=i+1,#c.fleet do
			local b = c.fleet[j]
			if not separated(a,b) then
				error(("Overlap at %.2f %s %s %s / %s %s %s"):format(tick/20,a.id,a.status,
					tostring(a.model:GetPivot().Position),b.id,b.status,tostring(b.model:GetPivot().Position)))
			end
		end
	end
end

local function pair(grade,control)
	local data = Data.new(101,region)
	data.horse = true
	if grade then data.roads.grain = true end
	local c,f,w = fixture(data)
	f:addCart(c,"horse")
	for _,cart in c.fleet do
		if control then
			cart.isolated = Traffic.new(region,tuning)
			f.traffic = cart.isolated
		end
		f:assign(c,cart.id,"grain_shortcut",0)
	end
	return c,f,w
end

return function(t)
	local expect = t.expect
	t.test("regional transitions and storm cadence",function()
		local weather = Weather.new(Instance.new("Folder"),0,Random.new(87))
		local seen,changed,distinct = {},false,false
		local last = {}
		for second=1,1200 do
			weather:step(second)
			for id,state in weather.states do
				local value = state.node:GetAttribute("Condition")
				seen[value] = true
				if last[id] and last[id]~=value then changed=true end
				if value~=weather.states.Valley.condition then distinct=true end
				last[id] = value
			end
		end
		for _,value in Climate.conditions do expect.truthy(seen[value]) end
		expect.truthy(changed and distinct)
		expect.equal(Climate.at(region,region.nodes.farm.pos),"Farmland")
		expect.equal(Climate.at(region,region.nodes.kingston.pos),"Highlands")
		expect.equal(Climate.at(region,region.nodes.depot.pos),"Valley")
		weather.studio = true
		local zone = weather.folder.Valley
		zone:SetAttribute("Force","Thunderstorm")
		weather:step(1201)
		expect.equal(zone:GetAttribute("Condition"),"Thunderstorm")
		local before = zone:GetAttribute("LightningAt")
		weather:step(1220)
		expect.equal(zone:GetAttribute("LightningAt"),before)
		weather:step(1252)
		expect.equal(zone:GetAttribute("LightningAt"),1252)
	end)
	t.test("legacy adoption migration, capture and fresh reset",function()
		local data = Data.new(101,region)
		local function valid() return Data.valid(data,101,region,tuning,Config) end
		data.companion = nil
		data.credits = 616
		expect.truthy(valid())
		Data.migrate(data,region)
		local pet = data.companion
		expect.truthy(table.find(region.adoptionTowns,pet.town))
		Data.migrate(data,region)
		expect.equal(pet,data.companion)
		expect.falsy(pet.adopted)
		pet.name = "Pip"
		expect.falsy(valid())
		pet.adopted = true
		expect.truthy(valid())
		local c,f,w = fixture(data)
		local saved = Data.capture(c,{},w,region,0,f)
		expect.deepEqual(saved.companion,pet)
		expect.equal(saved.credits,616)
		pet.town = "depot"
		expect.falsy(valid())
		local fresh = Data.new(101,region)
		expect.falsy(fresh.companion.adopted)
		expect.equal(fresh.companion.name,nil)
		expect.equal(fresh.credits,500)
	end)
	t.test("transport tuning",function()
		expect.near(tuning.vehicles.ox.speed,34.2,0.0001)
		expect.near(tuning.vehicles.horse.speed,54.9,0.0001)
		expect.near(tuning.vehicles.horse.speed*tuning.roadQuality.unimproved.speed,10.98,0.0001)
	end)
	for _,paid in {false,true} do
		t.test(paid and "paid queue release" or "automatic queue release",function()
			local c,f = pair(false)
			local a,b = c.fleet[1],c.fleet[2]
			local stopped, resumed, forced, waiting
			for tick = 1,4200 do
				run(c,f,tick)
				checkSpace(c,tick)
				if a.status=="Loading" and not forced then
					a.trip.disruption = {delay=14}
					forced = true
				end
				if a.status=="Disrupted" and b.shown=="Queued" and b.status=="Outbound" then
					if stopped then
						expect.equal(stopped,b.travelPosition)
						waiting = true
						if paid then
							f:repair(a,tick/20)
							f:repair(a,tick/20)
						end
					else
						stopped = b.travelPosition
					end
				end
				if waiting and stopped ~= b.travelPosition then resumed = true end
			end
			expect.truthy(waiting and resumed)
			expect.equal(c.player.Freight.Session:GetAttribute("Repairs"),paid and 6 or 0)
			expect.equal(c.economy.bonuses,100)
			expect.equal(c.economy.freightRevenue,c.progression.total*12)
			expect.equal(c.player.Freight.Session:GetAttribute("Profit_grain_shortcut"),c.economy.freightRevenue-c.economy.expenses)
			expect.equal(c.credits,500+c.economy.freightRevenue+100-c.economy.expenses)
		end)
	end
	t.test("two paid returns restore and settle once while queued for removal",function()
		local data = Data.new(101,region)
		data.economy.revenue = 48
		data.credits = 548
		for i=1,2 do
			data.vehicles[i] = {kind="ox",node="farm",route="grain_shortcut",paused=false,
				removing=true,returning={cost=4,service=false}}
		end
		local c,f,w = fixture(data)
		for tick=1,80 do run(c,f,tick) end
		expect.equal(c.fleet[2].shown,"Queued")
		local saved = Data.capture(c,{},w,region,4,f)
		expect.truthy(Data.valid(saved,101,region,tuning,Config))
		c,f,w = fixture(saved)
		for tick=1,1200 do
			run(c,f,tick)
			checkSpace(c,tick)
		end
		expect.equal(c.economy.reserved,0)
		expect.equal(c.credits,540)
		expect.equal(c.economy.freightRevenue,48)
		expect.equal(c.player.Freight.Session:GetAttribute("Profit_grain_shortcut"),-8)
		expect.equal(w.grain:GetAttribute("Assigned"),0)
	end)
	t.test("full Western road with four vehicles and a stopped leader",function()
		local data = Data.new(101,region)
		data.horse = true
		data.roads.grain = {open=true,alignment="western"}
		local c,f,w = fixture(data)
		w.grain:SetAttribute("Alignment","western")
		for i=1,4 do
			local cart = c.fleet[i] or f:addCart(c,"horse")
			f:assign(c,cart.id,"grain_shortcut",0)
			cart.savedDisruption = i==1 and {delay=3} or {done=true}
		end
		local queued = false
		for tick=1,4000 do
			run(c,f,tick)
			checkSpace(c,tick)
			if c.fleet[1].status=="Disrupted" and c.fleet[2].shown=="Queued" then queued=true end
		end
		expect.truthy(queued)
		expect.equal(c.economy.bonuses,100)
		expect.truthy(c.progression.total>=10)
	end)
	t.test("staggered dispatch clears parking aisles and farm departures",function()
		for _,seed in {6,11,17,18} do
			local data = Data.new(101,region)
			data.horse = true
			for id in region.links do data.roads[id]=true end
			local c,f,w = fixture(data)
			local rand = Random.new(seed)
			if seed%2==0 then w.grain:SetAttribute("Alignment","western") end
			local ids = {"grain_shortcut","timber_to_kingston","ore_to_kingston","grain_via_depot",
				"grain_shortcut","timber_to_kingston","grain_shortcut","ore_to_kingston","grain_via_depot","grain_shortcut"}
			local now,nextStart = 0,0
			for _=1,2600 do
				local dt = rand:NextNumber(0.05,0.073)
				now += dt
				if #ids>0 and now>=nextStart then
					local cart = if nextStart==0 then c.fleet[1] else f:addCart(c,rand:NextNumber()<0.6 and "horse" or "ox")
					f:assign(c,cart.id,table.remove(ids,rand:NextInteger(1,#ids)),now)
					expect.truthy(cart.route)
					nextStart = now+rand:NextNumber(0.1,6)
				end
				c.economy:update(now)
				for _,cart in c.fleet do f:step(cart,now,dt) end
				checkSpace(c,now*20)
			end
			expect.truthy(c.progression.total>12)
		end
	end)
	t.test("multi-link grade, opposite lanes and mixed terminal use",function()
		local data = Data.new(101,region)
		data.horse = true
		for id in region.links do data.roads[id]=true end
		local c,f = fixture(data)
		for i,id in {"grain_via_depot","timber_to_kingston","grain_via_depot","timber_to_kingston","ore_to_kingston","ore_to_kingston"} do
			local cart = c.fleet[i] or f:addCart(c,i%2==0 and "horse" or "ox")
			f:assign(c,cart.id,id,0)
		end
		for tick=1,4800 do
			run(c,f,tick)
			checkSpace(c,tick)
		end
		expect.truthy(c.deliveredByTown.kingston>=8 and c.deliveredByTown.rivercross>=8)
		for _,cart in c.fleet do expect.falsy(cart.status=="Heading to pickup" and cart.node=="depot") end
	end)
	for _,grade in {true,false} do
		t.test(grade and "graded queue comparison" or "trail queue comparison",function()
			for _,control in {false,true} do
				-- Control shares markets, but not lanes or yards.
				local c,f = pair(grade,control)
				local first,service
				for tick=1,12000 do
					run(c,f,tick)
					if not control then checkSpace(c,tick) end
					if not first and c.progression.total>0 then first=tick/20 end
					if not service and c.economy.service then service=tick/20 end
				end
				expect.equal(c.economy.bonuses,100)
				expect.truthy(first<300 and service<600)
				print("E3 mixed grade/control",grade,control,first,service,c.progression.total,
					c.player.Freight.Session:GetAttribute("Profit"),(c.fleet[1].waitSeconds or 0)+(c.fleet[2].waitSeconds or 0))
			end
		end)
	end
end
