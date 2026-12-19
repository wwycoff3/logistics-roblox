local Config = require(game.ReplicatedStorage.LogisticsShared.JourneyConfig)
local Journey = {}
Journey.__index = Journey

function Journey.initial(region, legacy)
	local record = {discoveries={}, milestones={}, legacyTravel=legacy == true}
	for _,id in Config.starter do
		record.discoveries[id] = {level=(id=="depot" or id=="headquarters") and 2 or 1,source="briefing"}
	end
	if legacy then
		for id in region.nodes do
			record.discoveries[id] = record.discoveries[id] or {level=1,source="legacy"}
		end
		for id in region.links do
			record.discoveries[id] = record.discoveries[id] or {level=1,source="legacy"}
		end
		for _,route in region.freight do
			record.discoveries[route.id] = record.discoveries[route.id] or {level=1,source="legacy"}
		end
	end
	return record
end

function Journey.valid(record, region)
	if type(record)~="table" or type(record.legacyTravel)~="boolean"
		or type(record.discoveries)~="table" or type(record.milestones)~="table" then return false end
	for id,entry in record.discoveries do
		if type(id)~="string" or not Config.entry(region,id) or type(entry)~="table"
			or (entry.level~=1 and entry.level~=2) or type(entry.source)~="string" or #entry.source>32 then return false end
	end
	for id,done in record.milestones do
		local found = false
		for _,spec in Config.milestones do if spec.id==id then found=true break end end
		if not found or done~=true then return false end
	end
	return true
end

function Journey.new(company, region, world, record)
	local folder = Instance.new("Folder")
	folder.Name = "Journey"
	local self = setmetatable({company=company,region=region,world=world,record=record,folder=folder},Journey)
	for id,entry in record.discoveries do folder:SetAttribute("D_"..id,entry.level) end
	self:publishTravel()
	self:refresh(true)
	folder.Parent = company.player
	return self
end

function Journey:level(id)
	local entry = self.record.discoveries[id]
	return entry and entry.level or 0
end

function Journey:travelAllowed(id)
	return table.find(Config.towns,id) ~= nil and (self.record.legacyTravel or self:level(id)==2)
end

function Journey:publishTravel()
	for _,id in Config.towns do self.folder:SetAttribute("T_"..id,self:travelAllowed(id)) end
end

function Journey:discover(id, level, source, quiet)
	local spec = Config.entry(self.region,id)
	if not spec or self:level(id)>=level then return false end
	for _,required in spec.requires or {} do if self:level(required)==0 then return false end end
	self.record.discoveries[id] = {level=level,source=source}
	self.folder:SetAttribute("D_"..id,level)
	if not quiet then self.company.notify((level==2 and "Explored " or "Learned about ")..spec.name,"discovery",id) end
	if level==2 and spec.reward and spec.reward.milestone then
		self:complete(spec.reward.milestone,quiet)
	end
	return true
end

function Journey:complete(id, quiet)
	if self.record.milestones[id] then return end
	for _,spec in Config.milestones do
		if spec.id ~= id then continue end
		self.record.milestones[id] = true
		self.folder:SetAttribute("M_"..id,true)
		if not quiet then self.company.notify(spec.name,"achievement",id) end
		return
	end
end

function Journey:refresh(quiet)
	local company = self.company
	local firstService = company.economy.service ~= nil
	local assigned = false
	for _,cart in company.fleet do if cart.route then assigned=true break end end
	local improved = false
	for id in self.region.links do
		if self.world[id]:GetAttribute("State")=="Open" then improved=true break end
	end
	local delivery = company.progression.total>0 or company.economy.freightRevenue>0
	local flags = {
		company=true, assignment=assigned or delivery, delivery=delivery,
		contract=company.economy.contract.complete, service=firstService,
		road=improved, fleet=#company.fleet>1, horse=company.horse,
		settlement=self:level("rivercross")==2 or self:level("kingston")==2,
		pet=company.companion.adopted, town=next(company.grownTowns)~=nil,
	}
	for _,spec in Config.milestones do
		if self.record.milestones[spec.id] then self.folder:SetAttribute("M_"..spec.id,true)
		elseif flags[spec.id] then self:complete(spec.id,quiet) end
	end
end

function Journey:updateKnowledge()
	for id,link in self.region.links do
		if self:level(link.from)>0 and self:level(link.to)>0 then self:discover(id,1,"connections",true) end
	end
	for _,route in self.region.freight do
		if self:level(route.from)==0 or self:level(route.to)==0 then continue end
		local known = true
		for _,id in route.links do if self:level(id)==0 then known=false break end end
		if known then self:discover(route.id,1,"markets") end
	end
end

function Journey:visit(position)
	local changed = false
	for id,node in self.region.nodes do
		if (node.pos-position).Magnitude<=29 then
			changed = self:discover(id,2,"visit") or changed
			local area = Config.geography[id].parent
			self:discover(area,2,"visit",true)
		end
	end
	for id,link in self.region.links do
		if self:level(id)==2 then continue end
		local start = self.region.nodes[link.from].pos
		local alignment = self.world[id]:GetAttribute("Alignment")
		local bends = alignment=="western" and link.alternate or link.via
		for segment=1,#bends+1 do
			local finish = bends[segment] or self.region.nodes[link.to].pos
			local delta = finish-start
			local fraction = (position-start):Dot(delta)/delta:Dot(delta)
			local closest = start+delta*math.clamp(fraction,0,1)
			if (position-closest).Magnitude<=11
				and (closest-self.region.nodes[link.from].pos).Magnitude>36
				and (closest-self.region.nodes[link.to].pos).Magnitude>36 then
				changed = self:discover(id,2,"visit") or changed
				break
			end
			start = finish
		end
	end
	if (position-Config.surveyPosition).Magnitude<=11 then self:discover("survey",2,"visit") end
	local town = self.company.companion.town
	if (position-self.region.nodes[town].pos-self.region.adoptionOffsets[town]).Magnitude<=16 then
		self:discover("pet_lead",2,"visit")
	end
	if changed then
		self:publishTravel()
		self:updateKnowledge()
		self:refresh(false)
	end
end

return Journey
