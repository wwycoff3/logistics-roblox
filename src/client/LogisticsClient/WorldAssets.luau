local Assets = {}

-- Interactive billboards must live in PlayerGui. The server's filtered label remains
-- the fallback for observers and the source of truth for name and status changes.
function Assets.bind(ctx, model, label, id, page)
	local board = label:Clone()
	label.Enabled = false
	board.Name = "Edit_" .. id
	board.Adornee = label.Parent
	board.Size = UDim2.fromOffset(186,id == "company" and 40 or 50)
	board.Active, board.ResetOnSpawn, board.LightInfluence = true,false,0
	board:ClearAllChildren()
	local button = Instance.new("TextButton")
	button.Name, button.Size = "Name",UDim2.fromScale(1,1)
	button.Font, button.TextSize = Enum.Font.GothamBold,13
	button.TextWrapped, button.BackgroundTransparency = true,0.1
	button.TextScaled = true
	Instance.new("UITextSizeConstraint",button).MaxTextSize = 13
	button.BackgroundColor3, button.Parent = ctx.ink,board
	Instance.new("UICorner",button)
	local pad = Instance.new("UIPadding",button)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0,25),UDim.new(0,5)
	local pencil = Instance.new("Frame")
	pencil.BorderSizePixel, pencil.Rotation = 0,-45
	pencil.Size, pencil.Position = UDim2.fromOffset(14,4),UDim2.new(0,-18,0.5,-2)
	pencil.BackgroundColor3, pencil.Parent = ctx.gold,button
	local tip = Instance.new("Frame")
	tip.Size, tip.Position = UDim2.fromOffset(3,2),UDim2.fromOffset(-4,1)
	tip.BackgroundColor3, tip.BorderSizePixel, tip.Parent = ctx.gold,0,pencil
	local source = label:FindFirstChildOfClass("TextLabel")
	local function sync()
		button.Text, button.TextColor3 = source.Text,source.TextColor3
	end
	source.Changed:Connect(sync)
	sync()
	button.Activated:Connect(function() ctx.open("Rename",id) end)
	board.Parent = ctx.gui.Parent
	label.Destroying:Connect(function() board:Destroy() end)
	local inspect = Instance.new("ClickDetector")
	inspect.MaxActivationDistance = ctx.tuning.avatar.interactionRange
	inspect.Parent = model
	inspect.MouseClick:Connect(function()
		if not ctx.page then ctx.open(page,id) end
	end)
end

function Assets.new(ctx)
	local depot = ctx.world[ctx.region.start.depot]
	local hq = depot:WaitForChild("Headquarters")
	local sign = hq:WaitForChild("CompanySign")
	Assets.bind(ctx,hq,sign:WaitForChild("Sign"),"company","Dispatch")
	local models = ctx.world:WaitForChild("Fleet"):WaitForChild(ctx.player:GetAttribute("CompanyId"))
	local function connect(cart)
		local model = cart.Name == "cart_01" and depot:WaitForChild(cart.Name) or models:WaitForChild(cart.Name)
		if ctx.assets[cart] or model:GetAttribute("OwnerId") ~= ctx.player.UserId then return end
		ctx.assets[cart] = model
		local label = model:FindFirstChild("VehicleStatus",true)
		while not label and model.Parent do
			local child = model.DescendantAdded:Wait()
			if child.Name == "VehicleStatus" then label = child end
		end
		if label then Assets.bind(ctx,model,label,cart.Name,"Vehicles") end
		cart:GetAttributeChangedSignal("Callsign"):Connect(function()
			for line,event in ctx.hud.feed do line.Text = ctx.hud:describe(event) end
		end)
	end
	ctx.fleet.ChildAdded:Connect(connect)
	for _,cart in ctx.fleet:GetChildren() do task.spawn(connect,cart) end
end

return Assets
