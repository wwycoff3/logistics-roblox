local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Geography = require(game.ReplicatedStorage.LogisticsShared.Geography)

local View = {}

function View.start(ctx)
	local player = ctx.player
	local transition = Instance.new("Frame")
	transition.Name = "GeographyTransition"
	transition.Size = UDim2.fromScale(1, 1)
	transition.BackgroundColor3 = Color3.fromHex("202B31")
	transition.BackgroundTransparency = 1
	transition.BorderSizePixel = 0
	transition.ZIndex = 20
	transition.Parent = ctx.gui

	local indicator = Instance.new("TextLabel")
	indicator.Name = "JourneyStatus"
	indicator.AnchorPoint = Vector2.new(0.5, 1)
	indicator.Position = UDim2.new(0.5, 0, 1, -78)
	indicator.Size = UDim2.fromOffset(225, 44)
	indicator.BackgroundColor3 = ctx.ink
	indicator.BackgroundTransparency = 0.15
	indicator.TextColor3 = Color3.fromHex("FFF4CE")
	indicator.Font, indicator.TextSize = Enum.Font.GothamMedium, 13
	indicator.Visible, indicator.ZIndex = false, 5
	indicator.Parent = ctx.gui
	Instance.new("UICorner", indicator).CornerRadius = UDim.new(0, 8)

	local originalMin, originalMax = player.CameraMinZoomDistance, player.CameraMaxZoomDistance
	local originalFov = workspace.CurrentCamera.FieldOfView
	local localZoom, transitionNumber = nil, 0
	local tween
	local function apply(animate)
		transitionNumber += 1
		local current = transitionNumber
		local origin = player:GetAttribute("OverlandOrigin")
		if ctx.page == "Map" then ctx.open(nil) end
		local camera = workspace.CurrentCamera
		camera.FieldOfView = origin and 78 or originalFov
		if origin then
			player.CameraMaxZoomDistance = 65
			player.CameraMinZoomDistance = 26
			localZoom = math.clamp((camera.CFrame.Position-camera.Focus.Position).Magnitude, originalMin, originalMax)
			task.delay(0.28, function()
				if ctx.world.Parent and transitionNumber == current then player.CameraMinZoomDistance = 5 end
			end)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and camera.CameraType == Enum.CameraType.Custom then
				local focus = root.Position + Vector3.new(0, 3, 0)
				local direction = if origin == "starting" then -1 else 1
				camera.CFrame = CFrame.lookAt(focus + Vector3.new(direction * 20, 20, 14), focus)
			end
		else
			player.CameraMinZoomDistance = originalMin
			player.CameraMaxZoomDistance = localZoom or originalMax
			task.delay(0.28, function()
				if ctx.world.Parent and transitionNumber == current then player.CameraMaxZoomDistance = originalMax end
			end)
		end
		if animate then
			if tween then tween:Cancel() end
			transition.BackgroundTransparency = 0.04
			tween = TweenService:Create(transition, TweenInfo.new(0.45), {BackgroundTransparency = 1})
			tween:Play()
		end
	end
	local changed = player:GetAttributeChangedSignal("OverlandOrigin"):Connect(function() apply(true) end)
	apply(false)

	local elapsed = 0
	local update = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.2 then return end
		elapsed = 0
		local origin = player:GetAttribute("OverlandOrigin")
		local gate = Geography.gates[origin]
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		indicator.Visible = gate ~= nil and root ~= nil and ctx.page == nil
		if not indicator.Visible then return end
		local riding = player:GetAttribute("CaravanDestination")
		if riding and ctx.region.regions[riding] then
			indicator.Position = UDim2.new(0.5, 0, 0, 105)
			local progress = player:GetAttribute("CaravanProgress") or 0
			local status = player:GetAttribute("CaravanStatus") or "Riding"
			local eta = player:GetAttribute("CaravanETA")
			local detail = if eta then ("  •  ~%ds to pass exit"):format(eta) else ""
			indicator.Text = ("%s  •  %d%%\nCaravan  •  %s%s"):format(ctx.region.regions[riding].name,
				progress, status, detail)
			return
		end
		indicator.Position = UDim2.new(0.5, 0, 1, -78)
		local progress = Geography.progress(root.Position)
		if origin == "mountain" then progress = 1 - progress end
		local target = Geography.gates[gate.other].miniature
		local distance = (Vector3.new(root.Position.X, target.Y, root.Position.Z) - target).Magnitude
		local eta = math.ceil(distance / ctx.tuning.avatar.walkSpeed)
		indicator.Text = ("%s  •  %d%%\nOn foot  •  ~%ds at walking pace"):format(
			ctx.region.regions[gate.other].name, math.round(progress * 100), eta)
	end)
	ctx.world.Destroying:Connect(function()
		changed:Disconnect()
		update:Disconnect()
		transition:Destroy()
		indicator:Destroy()
	end)
end

return View
