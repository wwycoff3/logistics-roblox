local shared = game:GetService("ReplicatedStorage"):WaitForChild("LogisticsShared")
local Config = require(shared:WaitForChild("JourneyConfig"))
local Overland = require(shared:WaitForChild("OverlandConfig"))

local JourneyUI = {}
local categories = {"Primary", "Commercial", "Discovery", "Optional", "Personal"}
local destinations = {
	Dispatch = "Open dispatch",
	Routes = "View routes",
	Map = "Open map",
	Vehicles = "View vehicles",
	Technology = "View technology",
}

function JourneyUI.progress(ctx, id)
	local journey = ctx.player:FindFirstChild("Journey")
	return journey and journey:GetAttribute(id)
end

local function complete(ctx, milestone)
	return JourneyUI.progress(ctx, "M_" .. milestone.id) == true
end

local function nextPrimary(ctx)
	for _, milestone in Config.milestones do
		if milestone.category == "Primary" and not complete(ctx, milestone) then
			return milestone
		end
	end
end

local function contractProgress(ctx)
	local contract = ctx.freight:FindFirstChild("Contract")
	if contract then
		return ("Grain to Rivercross: %d/%d units"):format(
			contract:GetAttribute("Delivered") or 0, contract:GetAttribute("Required") or 0)
	end
end

function JourneyUI.bind(ctx, objective)
	objective.Activated:Connect(function() ctx.open("Objectives") end)
	return function()
		local milestone = nextPrimary(ctx)
		local status = ctx.player:GetAttribute("CompanyStatus")
		local action = ctx.player:GetAttribute("CanRecover") and "Request an operating advance"
			or milestone and (milestone.id == "service" and contractProgress(ctx) or milestone.name)
		local label = status or (action and "Objectives\n" .. action) or "Objectives"
		if objective.Text ~= label then objective.Text = label end
		objective.Visible = ctx.page == nil
	end
end

function JourneyUI.objectives(menu, ctx)
	local primary = nextPrimary(ctx)
	if ctx.player:GetAttribute("CanRecover") then
		menu:row("ObjectiveAdvance", "Request an operating advance", function() ctx.open("Finances") end)
	end
	for _, category in categories do
		menu:heading("ObjectiveCategory_" .. category, category)
		for _, milestone in Config.milestones do
			if milestone.category ~= category then continue end
			local done = complete(ctx, milestone)
			local prefix = done and "Complete: " or milestone == primary and "Next: " or ""
			local text = prefix .. milestone.name
			if not done then
				local requirement = milestone.id == "contract" and contractProgress(ctx) or milestone.requirement
				text ..= "\n" .. requirement
			end
			menu:row("Objective_" .. milestone.id, text, nil, milestone == primary and "selected" or nil)
			if not done then
				menu:row("ObjectiveLink_" .. milestone.id, destinations[milestone.page], function()
					ctx.open(milestone.page, milestone.target)
				end)
			end
		end
	end
	menu:heading("RegionalObjectives", "Mountain expansion")
	local relation = ctx.player:GetAttribute("MountainRelationship") or "unknown"
	menu:row("MountainRelationship", "Highridge trade • " .. Config.relationshipNames[relation])
	local hasNext = false
	for _, stage in Config.regionalStages do
		local done = JourneyUI.progress(ctx, "Stage_mountain_" .. stage.id) == true
		local nextStage = not hasNext and not done
		hasNext = hasNext or nextStage
		menu:row("Stage_" .. stage.id, (done and "Complete: " or nextStage and "Next: " or "") .. stage.name
			.. (done and "" or "\n" .. stage.requirement), nil, nextStage and "selected" or nil)
		if not done and stage.page then
			menu:row("StageLink_" .. stage.id, destinations[stage.page], function()
				ctx.open(stage.page, stage.target)
			end)
		end
	end
	for _, id in {"pine_shelf", "split_rock"} do
		local level = ctx.discovery(id)
		if level > 0 then
			local spec = Overland.overlandLandmarks[id]
			local description = level == 2 and spec.description or "Explore this landmark along the overland pass."
			menu:row("Landmark_" .. id, spec.name .. "\n" .. description)
		end
	end
end

function JourneyUI.npc(menu, ctx, id)
	local npc = Config.npcs[id] or Overland.encounters[id]
	if not npc then return end
	menu.title.Text = npc.name
	local site = ctx.region.nodes[npc.site]
	menu:heading("NPCRole", site and (npc.role .. " · " .. site.name) or npc.role)
	menu:row("NPCDialogue", npc.dialogue)
	if npc.position then
		if ctx.discovery(id) == 2 then
			menu:row("NPCEncounterRecorded", "Trail advice recorded")
		else
			menu:row("NPCEncounter_" .. id, npc.label, function() ctx.send("NPCChoice", id, "hear") end)
		end
		return
	end
	local relation = ctx.player:GetAttribute("MountainRelationship") or "unknown"
	if npc.relationship then menu:row("NPCRelationship", Config.relationshipNames[relation]) end
	for _, choice in npc.choices do
		if choice.tier and choice.tier ~= relation then continue end
		menu:row("NPCChoice_" .. id .. "_" .. choice.id, choice.label, function()
			ctx.send("NPCChoice", id, choice.id)
		end)
	end
end

return JourneyUI
