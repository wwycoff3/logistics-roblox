local Tween = game:GetService("TweenService")
local input = game:GetService("UserInputService")
local Hud = {}
Hud.__index = Hud

-- Draw small monochrome symbols locally so they work without an asset dependency.
local function icon(parent, name)
	local canvas = Instance.new("Frame")
	canvas.Size = UDim2.fromOffset(28, 28)
	canvas.Position = UDim2.new(1, -36, 0.5, -14)
	canvas.BackgroundTransparency = 1
	canvas.Parent = parent
	local function piece(x,y,w,h,angle,round)
		local part = Instance.new("Frame")
		part.AnchorPoint = Vector2.new(0.5,0.5)
		part.Size = UDim2.fromOffset(w,h)
		part.Position = UDim2.fromOffset(x,y)
		part.Rotation = angle or 0
		part.BorderSizePixel = 0
		part.BackgroundColor3 = Color3.fromHex("FFF2CA")
		part.Parent = canvas
		if round then Instance.new("UICorner",part).CornerRadius = UDim.new(1,0) end
		return part
	end
	if name == "Vehicles" or name == "Finances" then
		local ring = piece(14,14,21,21,0,true)
		local rim = Instance.new("UIStroke", ring)
		rim.Thickness, rim.Color = 2.5, ring.BackgroundColor3
		ring.BackgroundTransparency = 1
		if name == "Vehicles" then
			for angle = 0,135,45 do piece(14,14,2,21,angle) end
			piece(14,14,7,7,0,true)
		else
			local symbol = Instance.new("TextLabel")
			symbol.Size = UDim2.fromScale(1,1)
			symbol.BackgroundTransparency = 1
			symbol.Font, symbol.TextSize = Enum.Font.GothamBold, 16
			symbol.Text, symbol.TextColor3 = "$", rim.Color
			symbol.Parent = canvas
		end
	elseif name == "Map" then
		for i = 0,3 do piece(2+i*8, i%2==0 and 16 or 12, 2,18) end
		for i = 0,2 do
			for _,y in {5,23} do piece(6+i*8,y,10,2,i%2==0 and -26 or 26) end
		end
	elseif name == "Routes" then
		piece(5,22,8,8,0,true)
		piece(23,6,8,8,0,true)
		for _,v in {{12,22,0},{20,21,-20},{21,15,50},{13,14,0},{7,11,60},{11,6,-20}} do
			piece(v[1],v[2],5,2.5,v[3])
		end
	else
		piece(14,3,12,2)
		for _,side in {-1,1} do
			piece(14+side*4,7,2,9)
			piece(14+side*7,17,2,16,side*-24)
		end
		piece(14,24,21,2)
		piece(14,20,14,5)
	end
end

local order = {"Finances","Map","Routes","Vehicles","Technology"}
local function badge(parent)
	local dot = Instance.new("TextLabel")
	dot.Name, dot.Text = "Unread", "!"
	dot.Size, dot.Position = UDim2.fromOffset(18,18), UDim2.new(1,-13,0,-5)
	dot.Font, dot.TextSize = Enum.Font.GothamBold, 14
	dot.TextColor3 = Color3.fromHex("162837")
	dot.BackgroundColor3 = Color3.fromHex("FFBB42")
	dot.ZIndex, dot.Visible, dot.Parent = 15, false, parent
	Instance.new("UICorner",dot).CornerRadius = UDim.new(1,0)
	return dot
end

function Hud.new(ctx, widget)
	local self = setmetatable({ctx = ctx, controls = {}, recent = {}, last = {}, feed = {}}, Hud)
	local rail = Instance.new("Frame")
	rail.Name, rail.BackgroundTransparency = "Management", 1
	rail.AnchorPoint, rail.Position = Vector2.new(1,0), UDim2.new(1,-11,0,9)
	rail.Size, rail.ZIndex, rail.Parent = UDim2.fromOffset(44,304), 12, ctx.gui
	self.scale = Instance.new("UIScale",rail)
	self.clock = widget("Clock","08:00",76,34,UDim2.fromOffset(44,0))
	self.clock.AnchorPoint, self.clock.Parent = Vector2.new(1,0), rail
	self.clock.BackgroundTransparency = 0.12
	self.clock.TextSize = 17
	local tip = widget("Tooltip","",105,32,UDim2.new())
	tip.Visible, tip.Parent, tip.AnchorPoint = false,rail,Vector2.new(1,0.5)
	self.tip = tip
	local keys = {}
	for index, name in order do
		local key = name:sub(1,1)
		keys[Enum.KeyCode[key]] = name
		local y = 43 + (index-1)*53
		local item = widget(name,"",44,44,UDim2.fromOffset(44,y),true)
		item.AnchorPoint, item.Parent = Vector2.new(1,0), rail
		item.BackgroundTransparency = 0.1
		item.TextSize = 16
		icon(item,name)
		local hint = widget(key,key,21,23,UDim2.new(0,-15,0.5,0))
		hint.BackgroundTransparency, hint.Parent = 0.18,item
		item.MouseEnter:Connect(function()
			if input.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse then return end
			tip.Text, tip.Position = name, UDim2.fromOffset(12-item.Size.X.Offset,y+22)
			tip.Visible = true
		end)
		item.MouseLeave:Connect(function() tip.Visible = false end)
		item.Activated:Connect(function()
			self.tip.Visible = false
			ctx.toggle(name)
		end)
		self.controls[name] = {item = item, dot = badge(item)}
		self.recent[name] = {}
	end
	input.InputBegan:Connect(function(event, processed)
		local name = keys[event.KeyCode]
		if name and not processed and not input:GetFocusedTextBox() and not game:GetService("GuiService").MenuIsOpen
			and not input:IsKeyDown(Enum.KeyCode.LeftControl) and not input:IsKeyDown(Enum.KeyCode.RightControl) then
			ctx.toggle(name)
		end
	end)
	local feed = Instance.new("Frame")
	feed.Name, feed.BackgroundTransparency = "CompanyEvents", 1
	feed.ZIndex, feed.Parent = 11, ctx.gui
	self.container = feed
	local list = Instance.new("UIListLayout", feed)
	list.Padding, list.SortOrder = UDim.new(0,4), Enum.SortOrder.LayoutOrder
	self.widget = widget
	self:layout()
	self:refresh()
	return self
end

function Hud:layout()
	local size = self.ctx.gui.AbsoluteSize
	local touch = input.TouchEnabled
	local scale = math.clamp((size.Y - (touch and 88 or 16)) / 304, 0.68, 1)
	self.scale.Scale = scale
	self.width = math.ceil((self.controls.Finances.item.Size.X.Offset + 28)*scale)+16
	local narrow = size.X < self.width + 305
	local menu = self.ctx.page and self.ctx.page ~= "Map"
	local available = size.X - self.width - 20
	self.single = size.Y < 440 or narrow
	if menu and narrow then
		self.container.Position = UDim2.fromOffset(8,22)
	elseif menu and available < 730 then
		self.container.Position = UDim2.new(0,8,0.52,-24)
		available -= 412
	else
		self.container.Position = UDim2.new(0,10,0.47,-22)
	end
	self.container.Size = UDim2.fromOffset(math.clamp(available,126,310),140)
end

function Hud:refresh()
	local ctx = self.ctx
	local item = self.controls.Finances.item
	local money = tostring(math.floor(ctx.player:GetAttribute("AvailableCredits") or 0))
	local width = 61 + #money*11
	if item.Size.X.Offset ~= width then
		item.Size = UDim2.fromOffset(width,44)
		self:layout()
		if ctx.resize then ctx.resize() end
	end
	item.Text = money .. "        "
	for name, control in self.controls do
		control.item.BackgroundColor3 = ctx.page == name and ctx.teal or ctx.ink
		if ctx.page == name then control.dot.Visible = false end
	end
end

function Hud:describe(event)
	local cart = event.id and self.ctx.fleet:FindFirstChild(event.id)
	return cart and (cart:GetAttribute("Callsign") .. " • " .. event.message) or event.message
end

function Hud:push(message, page, id, dedupe)
	local ctx, config = self.ctx, self.ctx.tuning.notifications
	if dedupe then
		local key = dedupe .. (id or "")
		if time() < (self.last[key] or 0) then return end
		self.last[key] = time() + config.cooldown
	end
	local event = {message = message, id = id, page = page, clock = self.clock.Text}
	if page then
		local log = self.recent[page]
		table.insert(log,1,event)
		if #log > config.history then table.remove(log) end
		self.controls[page].dot.Visible = ctx.page ~= page
	end
	local line = self.widget("Event","",1,42,UDim2.new(),page ~= nil)
	line.Size = UDim2.new(1,0,0,46)
	line.TextScaled = true
	Instance.new("UITextSizeConstraint",line).MaxTextSize = 13
	line.BackgroundColor3, line.BackgroundTransparency = ctx.ink,0.23
	line.TextColor3 = page and ctx.gold or Color3.new(1,1,1)
	line.TextWrapped = true
	line.Text = self:describe(event)
	line.Parent = self.container
	if page then line.Activated:Connect(function() ctx.open(page,id) end) end
	self.feed[line] = event
	local children = self.container:GetChildren()
	if #children > 1 + (self.single and 1 or config.visible) then
		for _, child in children do
			if child:IsA("GuiObject") then
				self.feed[child] = nil
				child:Destroy()
				break
			end
		end
	end
	task.delay(config.seconds,function()
		if not line.Parent then return end
		Tween:Create(line,TweenInfo.new(config.fade),{TextTransparency=1, BackgroundTransparency=1}):Play()
		task.wait(config.fade)
		self.feed[line] = nil
		line:Destroy()
	end)
end

return Hud
