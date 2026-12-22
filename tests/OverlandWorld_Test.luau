local shared = game.ReplicatedStorage.LogisticsShared
local region = require(shared.Region)
local tuning = require(shared.Tuning)
local config = require(shared.OverlandConfig)
local modules = game.ServerScriptService.LogisticsServer
local Data = require(modules.CompanyData)
local Journey = require(modules.Journey)
local Freight = require(modules.FreightConfig)
local Landmarks = require(modules.OverlandLandmarks)
local OverlandJourney = require(modules.OverlandJourney)
local makeFixture = require(script.Parent.Parent.FleetFixture)

local function fixture(data)
	data = data or Data.new(101,region)
	local company, fleet, world = makeFixture(data)
	company.regionalFreight = table.clone(data.regionalFreight)
	company.journey = Journey.new(company,region,world,data.journey)
	return company, fleet, world
end

return function(t)
	local expect = t.expect
	t.test("roadside development appears only after enough paid interregional freight and once on restore", function()
		local company, fleet, world = fixture()
		local scene = Instance.new("Model")
		local view = Landmarks.place(scene, config)
		local spec = config.corridorDevelopment
		company.regionalFreight.mountain = spec.requiredUnits - 1
		view:setDeveloped(OverlandJourney.developed(company))
		expect.equal(view.sites:FindFirstChild(spec.id),nil)
		company.regionalFreight.mountain += 1
		view:setDeveloped(OverlandJourney.developed(company))
		local station = view.sites:FindFirstChild(spec.id)
		expect.truthy(station)
		expect.equal(station:GetAttribute("DevelopmentId"),spec.id)
		view:setDeveloped(OverlandJourney.developed(company))
		expect.equal(view.sites[spec.id],station)
		expect.equal(company.credits,region.start.credits)
		local saved = Data.capture(company,{},world,region,0,fleet)
		expect.truthy(Data.valid(saved,101,region,tuning,Freight))
		local restored = fixture(saved)
		expect.truthy(OverlandJourney.developed(restored,true))
		scene:Destroy()
	end)

	t.test("overland landmarks and peaceful encounter advice are distinct persistent discoveries", function()
		local company, fleet, world = fixture()
		local scene = Instance.new("Model")
		local id = "pass_cartographer"
		local spec = config.encounters[id]
		scene:SetAttribute("Encounter_" .. id,true)
		expect.equal(OverlandJourney.meet(company,scene,id,spec.position), "Move closer to the traveler.")
		company.overlandOrigin = "starting"
		expect.equal(OverlandJourney.meet(company,scene,id,spec.position+Vector3.zAxis*20), "Move closer to the traveler.")
		expect.equal(OverlandJourney.meet(company,scene,id,spec.position), "Trail advice recorded in your company journal.")
		expect.equal(company.journey:level(id),2)
		expect.equal(company.journey:level(spec.landmark),1)
		OverlandJourney.observe(company,config.overlandLandmarks[spec.landmark].position)
		expect.equal(company.journey:level(spec.landmark),2)
		local saved = Data.capture(company,{},world,region,0,fleet)
		expect.truthy(Data.valid(saved,101,region,tuning,Freight))
		local restored = fixture(saved)
		restored.overlandOrigin = "mountain"
		expect.equal(OverlandJourney.meet(restored,scene,id,spec.position), "You already recorded this traveler’s advice.")
		expect.equal(restored.credits,region.start.credits)
		scene:Destroy()
	end)

	t.test("overland encounter rules support fixed and randomized travelers", function()
		local merchant = config.encounters.pass_merchant
		local low = {NextNumber=function() return 0 end}
		local high = {NextNumber=function() return 0.99 end}
		expect.truthy(OverlandJourney.encounterAvailable(config.encounters.pass_cartographer,high))
		expect.truthy(OverlandJourney.encounterAvailable(merchant,low))
		expect.falsy(OverlandJourney.encounterAvailable(merchant,high))
	end)
end
