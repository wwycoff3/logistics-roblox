local Office = require(script.Parent.CompanyOffice)
local Relations = require(script.Parent.RegionalRelations)
local Depot = {}

local function part(parent,name,position,size,color)
	local item = Instance.new("Part")
	item.Name, item.Position, item.Size = name,position,size
	item.Anchored, item.Color = true,Color3.fromHex(color)
	item.Parent = parent
	return item
end

local function label(part,text)
	local board = Instance.new("SurfaceGui")
	board.Name, board.Face, board.LightInfluence = "Sign",Enum.NormalId.Back,0.15
	board.SizingMode,board.PixelsPerStud,board.Parent = Enum.SurfaceGuiSizingMode.PixelsPerStud,36,part
	local title = Instance.new("TextLabel")
	title.Size, title.TextScaled, title.Text = UDim2.fromScale(1,1),true,text
	title.BackgroundColor3, title.TextColor3 = Color3.fromHex("193C45"),Color3.fromHex("FFE4A0")
	title.Font, title.Parent = Enum.Font.GothamBold,board
	return title
end

function Depot.place(world,region,tuning,getCompany,operations)
	local yard = world[tuning.regionalDepot.id]
	local center = region.nodes[tuning.regionalDepot.id].pos + Vector3.new(18,0,-22)
	local self = {region=region,tuning=tuning,center=center,yard=yard,getCompany=getCompany,operations=operations}
	local marker = part(yard,"DepotSite",center+Vector3.new(0,3,6),Vector3.new(12,2.8,0.4),"A88755")
	self.marker = marker
	self.markerText = label(marker,"Ridge Depot site")
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText, prompt.ObjectText, prompt.Parent = "Inspect depot","Ridge Depot",marker
	prompt.Triggered:Connect(function(player)
		local company = getCompany(player)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if company and root and (root.Position-marker.Position).Magnitude<=12 then company.notify("","dispatch","mountain") end
	end)
	return setmetatable(self,{__index=Depot})
end

function Depot:build(company,now)
	if company.regionalDepot then return "Ridge Depot is already commissioned." end
	local spec = self.tuning.regionalDepot
	if company.journey:level(spec.id)==0 then return "Discover the Ridge Depot site first." end
	if not Relations.established(company) then return "Establish a commercial partnership with Highridge first." end
	local quality = company.journey.world.pass:GetAttribute("Quality")
	if quality~="graded" and quality~="gravel" then return "Grade Mountain Pass first." end
	if not company.economy:canInvest(spec.price) then return "Set aside "..spec.price.." available credits." end
	company.regionalDepot = {finish=now+spec.seconds}
	company.economy:invest(spec.price,"Roads")
	self:show(company,now)
	return "Ridge Depot construction started."
end

function Depot:restore(company,data,now)
	company.regionalDepot = data and {finish=data.remaining>0 and now+data.remaining or nil}
	self:show(company,now)
end

function Depot:show(company,now)
	local state = company.regionalDepot
	local ready = state~=nil and state.finish==nil
	company.player:SetAttribute("RegionalDepotReady",ready)
	company.player:SetAttribute("RegionalDepotFinishAt",state and state.finish)
	if not ready then
		if state then
			if not self.foundation then
				self.foundation = part(self.yard,"Foundation",self.center,Vector3.new(20,0.6,13),"9C9588")
			end
			self.markerText.Text = ("Building depot • %ds"):format(math.max(0,math.ceil(state.finish-now)))
		end
		return
	end
	if self.foundation then self.foundation:Destroy() self.foundation=nil end
	if not self.building then
		self.building = Office.build(self.yard, self.center, self.tuning.regionalDepot.id, "mountain")
		Office.bind(self.building, self.getCompany, {
			open = function(owner, regionId) owner.notify("", "dispatch", regionId) end,
			rename = function(owner) owner.notify("", "journeyLink", "Rename", "company") end,
			travel = function(owner) self.operations:returnHome(owner) end,
		})
	end
	self.marker.Transparency, self.marker.CanCollide = 1, false
	self.marker.ProximityPrompt.Enabled, self.markerText.Visible = false, false
	self:rename(company)
end

function Depot:rename(company)
	if self.building then Office.setSign(self.building, company.name or self.tuning.defaultCompanyName) end
end

function Depot:step(company,now)
	local state = company.regionalDepot
	if not state or not state.finish then return end
	if now>=state.finish then
		state.finish=nil
		self:show(company,now)
		company.journey:publishTravel()
		company.journey:refresh(false)
	elseif now >= (self.nextUpdate or 0) then
		self.nextUpdate=now+0.5
		self:show(company,now)
	end
end

return Depot
