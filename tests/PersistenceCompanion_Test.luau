local shared = game.ReplicatedStorage.LogisticsShared
local modules = game.ServerScriptService.LogisticsServer
local region, tuning = require(shared.Region), require(shared.Tuning)
local Data = require(modules.CompanyData)
local Storage = require(modules.CompanyStorage)
local Companions = require(modules.Companions)
local Config = require(modules.FreightConfig)

local ownerId = 101
local function fresh()
	return Data.new(ownerId, region)
end

local function valid(data)
	return Data.valid(data, ownerId, region, tuning, Config)
end

local function storageFixture()
	local now = 100
	local update = Storage.localAdapter()
	local store = Storage.new(update, {attempts = 1, leaseSeconds = 60, clock = function() return now end})
	return store, update, function(seconds) now += seconds end
end

return function(t)
	local expect = t.expect
	t.test("lease excludes concurrent sessions and expired writers", function()
		local store, _, advance = storageFixture()
		local data, session = store:load(ownerId, fresh, valid)
		expect.equal(data.credits, region.start.credits)
		local other, _, reason = store:load(ownerId, fresh, valid)
		expect.equal(other, nil)
		expect.equal(reason, "busy")
		advance(61)
		local restored, replacement = store:load(ownerId, fresh, valid)
		data.credits = 1
		expect.falsy(store:save(session, data, false))
		expect.equal(restored.credits, region.start.credits)
		expect.truthy(store:save(replacement, restored, true))
	end)

	t.test("invalid profiles remain intact", function()
		local store, update = storageFixture()
		local invalid = fresh()
		invalid.version = 999
		update("User_" .. ownerId, function() return {data = invalid} end)
		local result, _, reason = store:load(ownerId, fresh, valid)
		expect.equal(result, nil)
		expect.equal(reason, "invalid")
		update("User_" .. ownerId, function(record)
			expect.deepEqual(record.data, invalid)
			expect.equal(record.token, nil)
		end)
	end)

	t.test("legacy adoption location, name and purchased infrastructure survive rejoin", function()
		local store, update = storageFixture()
		local legacy = fresh()
		legacy.companion = nil
		legacy.credits = 435
		legacy.roads.grain = {open = true, alignment = "western"}
		update("User_" .. ownerId, function() return {data = legacy} end)
		local function migrate(data) Data.migrate(data, region) end
		local migrated, session = store:load(ownerId, fresh, valid, migrate)
		local town = migrated.companion.town
		expect.truthy(table.find(region.adoptionTowns, town))
		-- Release using the leased payload, then verify a second load sees the same town.
		expect.truthy(store:save(session, migrated, true))
		local data, adoptSession = store:load(ownerId, fresh, valid, migrate)
		expect.equal(data.companion.town, town)
		data.companion.adopted, data.companion.name = true, "Pip"
		expect.truthy(store:save(adoptSession, data, true))
		local restored = store:load(ownerId, fresh, valid, migrate)
		expect.deepEqual(restored.companion, data.companion)
		expect.equal(restored.credits, legacy.credits)
		expect.deepEqual(restored.roads, legacy.roads)
	end)

	t.test("adoption validates owner, identifier and distance and publishes once", function()
		local character = Instance.new("Model")
		local root = Instance.new("Part")
		root.Name, root.Parent = "HumanoidRootPart", character
		Instance.new("Humanoid", character)
		local attributes = {}
		local player = {UserId = ownerId, Character = character, SetAttribute = function(_, key, value)
			attributes[key] = value
		end}
		local pet = fresh().companion
		pet.town = region.adoptionTowns[1]
		local company = {player = player, ownerId = ownerId, companion = pet}
		Companions.adopt(company, {UserId = ownerId}, pet.id, region, tuning)
		expect.falsy(pet.adopted)
		local location = region.nodes[pet.town].pos + region.adoptionOffsets[pet.town]
		root.Position = location + Vector3.yAxis * (tuning.companions.dog.adoptRange + 1)
		Companions.adopt(company, player, pet.id, region, tuning)
		expect.falsy(pet.adopted)
		root.Position = location
		Companions.adopt(company, player, "other", region, tuning)
		expect.falsy(pet.adopted)
		Companions.adopt(company, player, pet.id, region, tuning)
		expect.truthy(Companions.owns(company, player, pet.id))
		expect.falsy(Companions.owns(company, {UserId = ownerId}, pet.id))
		expect.equal(attributes.PetAdopted, true)
		expect.equal(attributes.PetId, pet.id)
		pet.name = "Pip"
		Companions.publish(company, tuning, pet.name)
		expect.equal(attributes.PetName, "Pip")
		expect.equal(Companions.adopt(company, player, pet.id, region, tuning), "This adoption is unavailable.")
		expect.equal(attributes.PetName, "Pip")
		character:Destroy()
	end)
end
