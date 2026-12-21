local RunService = game:GetService("RunService")
local builders = {dog = require(script.Parent.Dog)}
local View = {}
local up = Vector3.yAxis
local function flat(v) return Vector3.new(v.X,0,v.Z) end

-- Project a nearby action into the same safe area as the map markers. The
-- server still validates identity, proximity and the one-time adoption.
local function actionButton(ctx, model, id)
	local button = Instance.new("TextButton")
	button.Name = "Edit_"..id
	button.Size = UDim2.fromOffset(144,36)
	button.AnchorPoint = Vector2.new(0.5,1)
	button.BackgroundColor3, button.TextColor3, button.Font = ctx.ink,ctx.gold,Enum.Font.GothamBold
	button.TextScaled, button.Visible, button.Parent = true,false,ctx.gui
	Instance.new("UICorner",button)
	Instance.new("UITextSizeConstraint",button).MaxTextSize = 14
	local function activate()
		if not button.Visible or ctx.page then return end
		if ctx.player:GetAttribute("PetAdopted") then
			ctx.open("Rename",id)
		else
			ctx.send("Adopt",id)
		end
	end
	button.Activated:Connect(activate)
	local click = Instance.new("ClickDetector",model)
	click.MaxActivationDistance = 18
	click.MouseClick:Connect(activate)
	return button
end

function View.start(ctx)
	local player = ctx.player
	local id, kind = player:GetAttribute("PetId"), player:GetAttribute("PetType")
	local town = player:GetAttribute("AdoptionTown")
	local spec = ctx.tuning.companions[kind]
	local model,chest,pose = builders[kind].new()
	model:SetAttribute("OwnerId",player.UserId)
	local button = actionButton(ctx,model,id)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText, prompt.ObjectText = "Adopt for free","Dog"
	prompt.RequiresLineOfSight, prompt.MaxActivationDistance = false,spec.adoptRange-1
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.Parent = chest
	prompt.Triggered:Connect(function() ctx.send("Adopt",id) end)
	local function sync()
		local owned = player:GetAttribute("PetAdopted")
		prompt.Enabled = not owned
		button.Text = owned and player:GetAttribute("PetName") or "Adopt dog • Free"
	end
	local adoption = player:GetAttributeChangedSignal("PetAdopted"):Connect(sync)
	local naming = player:GetAttributeChangedSignal("PetName"):Connect(sync)
	sync()

	local ray = RaycastParams.new()
	ray.RespectCanCollide = true
	local function floor(p)
		local hit = workspace:Raycast(p+up*2.2,-up*8,ray)
		if hit and hit.Normal.Y > 0.5 then return hit.Position end
	end
	local function clear(a,b)
		local delta = b-a
		return delta.Magnitude < 0.05 or not workspace:Spherecast(a+up*1.24,0.62,delta,ray)
	end
	local function inTraffic(p)
		for cart,asset in ctx.assets do
			local cf = asset:GetPivot()
			local localPos = cf:PointToObjectSpace(p)
			local vehicle = ctx.tuning.vehicles[cart:GetAttribute("VehicleType")]
			if math.abs(localPos.X)<6 and math.abs(localPos.Z+vehicle.center)<vehicle.length/2+2 then return true end
		end
		return false
	end
	local function nearby(root)
		local from = root.Position-up*2.75
		for i=0,7 do
			local offset = CFrame.Angles(0,(i+1)*math.pi/4,0):VectorToWorldSpace(-root.CFrame.LookVector*spec.followDistance)
			local target = floor(from + flat(offset))
			if target and math.abs(target.Y-from.Y)<2 and clear(from,target) and not inTraffic(target) then return target end
		end
	end

	local trail = {}
	local pos, character, overlandOrigin
	local face = Vector3.zAxis
	local elapsed,idle,blocked = 0,0,0
	local function hide()
		model.Parent, button.Visible, pos = nil,false,nil
		table.clear(trail)
		idle,blocked = 0,0
	end
	local function display(speed,dt)
		pose(CFrame.lookAt(pos,pos+face),speed,idle>spec.sitSeconds,dt)
		if not model.Parent then model.Parent = ctx.world end
		local screen,visible = workspace.CurrentCamera:WorldToScreenPoint(pos + up*3.1)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local range = player:GetAttribute("PetAdopted") and 18 or spec.adoptRange
		button.Visible = visible and not ctx.page and root ~= nil and (pos-root.Position).Magnitude <= range
		if button.Visible then
			local size = ctx.gui.AbsoluteSize
			button.Position = UDim2.fromOffset(math.clamp(screen.X,76,math.max(76,size.X-76)),
				math.clamp(screen.Y,42,math.max(42,size.Y-4)))
		end
	end
	local connection = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		local owned = player:GetAttribute("PetAdopted")
		if elapsed < (owned and 1/30 or 1/12) then return end
		dt,elapsed = math.min(elapsed,0.12),0
		if not owned then
			pos = ctx.region.nodes[town].pos + ctx.region.adoptionOffsets[town]
			face = Vector3.xAxis
			idle = idle + dt
			display(0,dt)
			return
		end
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local humanoid = char and char:FindFirstChildOfClass("Humanoid")
		if player:GetAttribute("RidingVehicle") or not root or not humanoid or humanoid.Health <= 0 then
			if pos then hide() end
			return
		end
		local origin = player:GetAttribute("OverlandOrigin")
		if character ~= char or origin ~= overlandOrigin then
			character = char
			overlandOrigin = origin
			ray.FilterDescendantsInstances = {char,model,ctx.world.Fleet,ctx.world.depot.cart_01}
			hide()
		end
		if not pos or (root.Position-pos).Magnitude > spec.recoverDistance or blocked > spec.stuckSeconds or inTraffic(pos) then
			hide()
			pos = nearby(root)
			if not pos then return end
		end

		-- Use the owner's recent, walkable path around doors and corners. Skip
		-- breadcrumbs on a clear shortcut. No navigation mesh jobs per frame.
		local goal = root.Position - up*2.75
		local distance = flat(goal-pos).Magnitude
		if #trail==0 or (flat(goal-trail[#trail])).Magnitude>1.5 then
			if #trail==32 then table.remove(trail,1) end
			table.insert(trail,goal)
		end
		local speed = 0
		if distance > spec.followDistance+0.35 or math.abs(goal.Y-pos.Y)>3 then
			local direct = clear(pos,goal)
			if direct then table.clear(trail) end
			while #trail>1 and flat(trail[1]-pos).Magnitude<1 do table.remove(trail,1) end
			local delta = flat((trail[1] or goal)-pos)
			local gap = direct and spec.followDistance or 0
			local step = math.min(delta.Magnitude-gap,dt*(distance>7 and spec.run or spec.walk))
			local target = step>0 and floor(pos + delta.Unit*step)
			if target and math.abs(target.Y-pos.Y)<1.6 and clear(pos,target) and not inTraffic(target) then
				face,pos,speed = delta.Unit,target,step/dt
				blocked,idle = 0,0
			else
				blocked += dt
			end
		else
			table.clear(trail)
			blocked,idle = 0,idle+dt
			if distance>0.5 then face = flat(goal-pos).Unit end
		end
		display(speed,dt)
	end)
	ctx.world.Destroying:Connect(function()
		connection:Disconnect()
		adoption:Disconnect()
		naming:Disconnect()
		model:Destroy()
		button:Destroy()
	end)
end

return View
