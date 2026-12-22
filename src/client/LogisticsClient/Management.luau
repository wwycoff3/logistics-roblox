local Panels = require(script.Parent.FleetPanel)
local Dispatch = require(script.Parent.DispatchPanel)
local JourneyUI = require(script.Parent.JourneyUI)
local shared = game:GetService("ReplicatedStorage"):WaitForChild("LogisticsShared")
local TechnologyRules = require(shared:WaitForChild("TechnologyRules"))
local Management = {}
Management.__index = Management

function Management.new(ctx, widget)
	local self = setmetatable({ctx = ctx, rows = {}, period = "Session"}, Management)
	local panel = Instance.new("Frame")
	panel.Name, panel.BackgroundColor3 = "CompanyMenu",ctx.ink
	panel.AnchorPoint, panel.ZIndex = Vector2.new(1,0.5),10
	panel.BackgroundTransparency, panel.Visible, panel.Active = 0.035,false,true
	panel.Parent = ctx.gui
	Instance.new("UICorner",panel)
	self.panel = panel
	local title = widget("Heading","",0,44,UDim2.fromOffset(14,5))
	title.Size = UDim2.new(1,-120,0,44)
	title.AnchorPoint, title.Parent = Vector2.zero,panel
	title.TextXAlignment, title.TextSize = Enum.TextXAlignment.Left,16
	title.BackgroundTransparency = 1
	self.title = title
	local close = widget("Close","×",42,42,UDim2.new(1,-28,0,27),true)
	close.Parent, close.TextSize = panel,24
	close.Activated:Connect(function() ctx.open(nil) end)
	local log = widget("History","Log",48,42,UDim2.new(1,-80,0,27),true)
	log.Parent = panel
	log.Activated:Connect(function()
		self.history = not self.history
		self:top()
	end)
	self.log = log
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Body"
	scroll.Position, scroll.Size = UDim2.fromOffset(10,54), UDim2.new(1,-20,1,-65)
	scroll.CanvasSize, scroll.AutomaticCanvasSize = UDim2.new(), Enum.AutomaticSize.Y
	scroll.BackgroundTransparency, scroll.BorderSizePixel = 1,0
	scroll.ScrollBarThickness, scroll.Parent = 4,panel
	self.scroll = scroll
	local list = Instance.new("UIListLayout",scroll)
	list.Padding, list.SortOrder = UDim.new(0,6),Enum.SortOrder.LayoutOrder
	self.input = Instance.new("TextBox")
	local field = self.input
	field.Name, field.ClearTextOnFocus = "NameInput",false
	field.Size, field.LayoutOrder = UDim2.new(1,-7,0,46),2
	field.TextSize, field.Font = 16,Enum.Font.Gotham
	field.Parent, field.Visible = scroll,false
	Instance.new("UICorner",field)
	self.board = Dispatch.new(ctx,scroll)
	return self
end

function Management:layout()
	local size, margin = self.ctx.gui.AbsoluteSize, self.ctx.hud.width
	local narrow = size.X < margin + 305
	local top = narrow and 106 or 8
	local right = narrow and 88 or margin
	local bottom = narrow and game:GetService("UserInputService").TouchEnabled and 118 or 10
	local height = math.clamp(size.Y - top - bottom,140,650)
	self.panel.Position = UDim2.new(1,-right,0,top+(size.Y-top-bottom)/2)
	self.panel.Size = UDim2.fromOffset(math.clamp(size.X-right-8,190,412),height)
end

-- Keep controls stable across refreshes and dispatch to the current row action.
function Management:row(id, text, action, style)
	local ctx = self.ctx
	local row = self.rows[id]
	if not row then
		local item = Instance.new(action and "TextButton" or "TextLabel")
		item.Name, item.Parent = id,self.scroll
		item.TextSize, item.TextWrapped = 14,true
		item.AutomaticSize = Enum.AutomaticSize.Y
		item.Font = action and Enum.Font.GothamBold or Enum.Font.GothamMedium
		local pad = Instance.new("UIPadding",item)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0,8),UDim.new(0,8)
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0,6),UDim.new(0,6)
		Instance.new("UICorner",item)
		row = {item = item}
		self.rows[id] = row
		if action then item.Activated:Connect(function() row.action() end) end
	end
	self.index += 1
	local item = row.item
	row.action, row.seen = action,true
	item.LayoutOrder, item.Visible = self.index,true
	item.Size = UDim2.new(1,-7,0,action and 44 or 28)
	item.TextXAlignment = action and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
	item.BackgroundColor3 = style == "selected" and ctx.gold or (action and ctx.teal or Color3.fromHex("224657"))
	item.BackgroundTransparency = style == "heading" and 1 or 0
	item.TextColor3 = style == "selected" and ctx.ink or style == "heading" and ctx.gold
		or style == "future" and Color3.fromHex("B6C9D1") or Color3.new(1,1,1)
	if item.Text ~= text then item.Text = text end
	return item
end

function Management:heading(id,text)
	self:row(id,text,nil,"heading")
end

function Management:top()
	self:refresh()
	self.scroll.CanvasPosition = Vector2.zero
end

function Management:show(page,id)
	self.history = page == "MapLog"
	self.input:ReleaseFocus()
	self.panel.Visible = page ~= nil and page ~= "Map"
	if not self.panel.Visible then return end
	self:layout()
	if page == "Rename" then
		self.target = id
		self.input.Text = id == "company" and self.ctx.player:GetAttribute("CompanyName")
			or id == self.ctx.player:GetAttribute("PetId") and self.ctx.player:GetAttribute("PetName")
			or self.ctx.fleet[id]:GetAttribute("Callsign")
	elseif page == "Vehicles" then
		self.inspect = id
	elseif page == "Dispatch" then
		self.officeRegion = id == "mountain" and id or nil
	elseif page == "NPC" then
		self.npc = id
	elseif page == "Routes" then
		self.selected = id and self.ctx.fleet:FindFirstChild(id) or self.selected or self.ctx.fleet:FindFirstChild("cart_01")
		self.route = self.ctx.routes[id] and id or (self.selected and self.selected:GetAttribute("RouteId")) or "grain_shortcut"
	end
	self:top()
	if page == "Rename" then self.input:CaptureFocus() end
end

function Management:Finances()
	local ctx = self.ctx
	local player, freight = ctx.player,ctx.freight
	local data = freight[self.period]:GetAttributes()
	local partial = data.Partial
	self:heading("Cash",("Available   %d cr     •     Treasury   %d cr"):format(player:GetAttribute("AvailableCredits"),player:GetAttribute("Treasury")))
	self:row("Holds",("Trip reserves %d    •    Advance owed %d"):format(player:GetAttribute("ReservedCosts"),player:GetAttribute("AdvanceOwed")))
	if player:GetAttribute("CanRecover") then
		self:row("Recover","Request dispatch advance",function() ctx.send("Recover") end)
	end
	self:row("Period", self.period == "Session" and "Current session    →    View lifetime" or "Lifetime    →    View session",function()
		self.period = self.period == "Session" and "Lifetime" or "Session"
		self:top()
	end)
	if partial then
		self:row("Legacy",("All-time freight %d • bonuses %d\nCombined expenses %d • operating profit %d\nEarlier saves lack separate repairs, investments and cash flow. Detail below starts at E.2."):format(
			player:GetAttribute("FreightRevenue"),player:GetAttribute("ContractBonuses"),player:GetAttribute("OperatingExpenses"),player:GetAttribute("OperatingProfit")))
	end
	self:heading("Realized",partial and "REALIZED SINCE E.2" or "REALIZED  /  " .. self.period:upper())
	self:row("Performance",("Freight revenue     +%d\nTrip operating expenses     −%d\nRepair expenses     −%d\nOperating profit     %s"):format(
		data.Freight,data.Operations,data.Repairs,data.Profit))
	self:row("CashFlow",("Contract bonuses     +%d\nCapital investments     −%d\nVehicles %d   •   Roads %d   •   Research %d\nAdvances +%d   •   Repayments −%d\nNet change in treasury     %s"):format(
		data.Bonuses,data.Capital,data.Vehicles,data.Roads,data.Research,data.Advances,data.Repaid,data.Change))
	self:heading("Forecast",("PROJECTED   •   ~%.1f operating profit/min"):format(Panels.project(ctx)))
	self:row("Assumptions","Steady demand and free repairs, before traffic delays. Realized profit includes actual waits. Bonuses and purchases affect cash flow only.")
	self:row("CompanyName","Rename " .. player:GetAttribute("CompanyName"),function() ctx.open("Rename","company") end)
end

function Management:Technology()
	local ctx = self.ctx
	local tuning, player = ctx.tuning,ctx.player
	local spec, titles = tuning.horseTechnology,{}
	local requirements, eligible = TechnologyRules.horse(tuning, function(kind)
		if kind == "Services" then return ctx.freight:FindFirstChild("StarterService") and 1 or 0 end
		return player:GetAttribute(kind) or 0
	end)
	local function readRequirement(kind, key)
		if kind == "Milestone" then return JourneyUI.progress(ctx, "M_" .. key) == true end
		if kind == "Discovery" then return ctx.discovery(key) > 0 end
		if kind == "Stage" then return ctx.journey:GetAttribute("Stage_mountain_" .. key) == true end
		return player:GetAttribute(kind) or 0
	end
	local gravelRequirements, gravelEligible = TechnologyRules.gravel(tuning, readRequirement)
	local caravanRequirements, caravanEligible = TechnologyRules.caravan(tuning, readRequirement)
	for _,branch in tuning.technology do
		self:heading(branch.title,branch.title:upper())
		for _,node in branch.nodes do
			local id = node.id
			titles[id] = node.title
			local road, vehicle = tuning.roadQuality[id],tuning.vehicles[id]
			local future = node.future or (road and not road.available)
			local unlocked = node.starting or (id == "horse" and player:GetAttribute("HorseUnlocked"))
				or (id == "gravel" and player:GetAttribute("GravelUnlocked"))
				or (id == "caravan" and player:GetAttribute("CaravanUnlocked"))
			local locked = (id == "horse" and not eligible) or (id == "gravel" and not gravelEligible)
				or (id == "caravan" and not caravanEligible)
			local state = future and "Future" or unlocked and "Unlocked" or locked and "Locked" or "Available"
			local text = (node.requires and ("↓  From " .. titles[node.requires] .. "\n") or "") .. node.title .. "   •   " .. state
			if road then
				text ..= ("\n%g× travel speed   •   %d vehicles"):format(road.speed,road.capacity)
			elseif id == "caravan" then
				text ..= ("\nCombine a leader and support vehicles for interregional freight. Leader %d cr."):format(vehicle.price)
			elseif vehicle then
				text ..= ("\nHaul %d units at %d studs/s   •   Buy for %d"):format(vehicle.capacity,vehicle.speed,vehicle.price)
			end
			self:row("Node_" .. id,text,nil,future and "future" or state == "Available" and "selected" or nil)
			if id == "horse" and not unlocked then
				for i, requirement in requirements do
					local status = requirement.met and "Met: " or "Required: "
					self:row("HorseRequirement_" .. i, status .. requirement.text)
				end
				if (JourneyUI.progress(ctx, "D_wagon_lead") or 0) > 0 then
					self:row("WagonLead", "Workshop notes discovered at Kingston.")
				end
			elseif id == "gravel" and not unlocked then
				for i, requirement in gravelRequirements do
					local status = requirement.met and "Met: " or "Required: "
					self:row("GravelRequirement_" .. i, status .. requirement.text)
				end
				if gravelEligible then
					self:row("UnlockGravel", ("Research Gravel Road • %d cr"):format(tuning.gravelTechnology.price),
						function() ctx.send("UnlockGravel") end)
				end
			elseif id == "caravan" and not unlocked then
				for i, requirement in caravanRequirements do
					local status = requirement.met and "Met: " or "Required: "
					self:row("CaravanRequirement_" .. i, status .. requirement.text)
				end
				if caravanEligible then
					self:row("UnlockCaravan", ("Research Caravan Transportation • %d cr"):format(tuning.caravanTechnology.price),
						function() ctx.send("UnlockCaravan") end)
				end
			end
			if id == "horse" and eligible and not unlocked then
				self:row("UnlockHorse","Research Horse Wagon • " .. spec.price .. " cr",function() ctx.send("UnlockHorse") end)
			elseif id == "horse" and unlocked then
				self:row("Shop","View wagons",function() ctx.open("Vehicles") end)
			elseif id == "caravan" and unlocked then
				self:row("CaravanShop","Manage caravans in Vehicles",function() ctx.open("Vehicles") end)
			elseif id == "graded" and not future then
				self:row("Grade",("No research • Build on Map\nDirect %d cr   /   Western %d cr on grain shortcut"):format(
					tuning.roadAlignments.direct.cost,tuning.roadAlignments.western.cost),function() ctx.open("Map") end)
			end
		end
	end
end

function Management:Roads()
	local ctx = self.ctx
	local known = {}
	for id in ctx.region.links do
		if ctx.discovery(id)>0 then table.insert(known,id) end
	end
	table.sort(known,function(a,b) return ctx.region.links[a].name<ctx.region.links[b].name end)
	self:row("RoadHelp","Select a discovered road to inspect grading or gravel options.")
	for _,id in known do
		local road = ctx.world[id]
		local quality = road:GetAttribute("Quality") or "unimproved"
		local state = road:GetAttribute("State")=="Building" and "under construction" or quality
		self:row("RoadChoice_"..id,ctx.region.links[id].name.." • "..state,function() ctx.open("Map",id) end)
	end
	self:row("RoadBack","Back to map",function() ctx.open("Map") end)
end

function Management:refresh()
	if not self.panel.Visible then return end
	local ctx = self.ctx
	local page = ctx.page
	self.index = 0
	self.title.Text = page == "MapLog" and "Map events" or page
	self.title.TextSize = self.panel.Size.X.Offset < 240 and 13 or 16
	self.input.Visible = page == "Rename"
	self.board.map.Visible = page == "Dispatch"
	local events = ctx.hud.recent[page == "MapLog" and "Map" or page]
	self.log.Visible = events ~= nil and page ~= "MapLog"
	self.log.Text = self.history and "Back" or "Log"
	for _,row in self.rows do row.seen = false end
	if self.history then
		self:heading("Recent",#events > 0 and "RECENT EVENTS" or "No recent events this session")
		for i,event in events do
			self:row("Event"..i,event.clock .. "   " .. ctx.hud:describe(event),function() ctx.open(event.page,event.id) end)
		end
	elseif page == "Rename" then
		self:heading("NameLimit",("Up to %d characters • one edit per minute"):format(ctx.tuning.maxNameLength))
		self.index += 1
		self:row("SubmitName","Save filtered name",function()
			ctx.send("Rename",self.target,self.input.Text)
			ctx.open(nil)
		end)
	elseif page == "Dispatch" then
		self.board:refresh(self,self.officeRegion)
		self:row("DispatchObjectives", "View objectives", function() ctx.open("Objectives") end)
	elseif page == "Objectives" then
		JourneyUI.objectives(self, ctx)
	elseif page == "NPC" then
		JourneyUI.npc(self, ctx, self.npc)
	elseif Panels[page] then
		Panels[page](self,ctx)
	else
		self[page](self)
	end
	for _,row in self.rows do
		if not row.seen then row.item.Visible = false end
	end
end

return Management
