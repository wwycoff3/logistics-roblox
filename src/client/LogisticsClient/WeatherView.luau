local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Climate = require(game:GetService("ReplicatedStorage").LogisticsShared.Climate)
local Geography = require(game.ReplicatedStorage.LogisticsShared.Geography)
local WeatherView = {}

local function audio(output, name, asset, loop)
	local player = Instance.new("AudioPlayer")
	player.Name, player.Asset, player.Looping, player.Volume = name, asset, loop, 0
	player.Parent = output
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance, wire.Parent = player, output, player
	return player
end

local function effect(parent, name)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = name, true, false, false, false
	p.CastShadow, p.Transparency, p.Parent = false, 1, parent
	return p
end

local function shower(parent)
	local p = effect(parent, "Rain")
	p.Size = Vector3.new(15,0.1,15)
	local rain = Instance.new("ParticleEmitter")
	rain.Enabled = false
	rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	rain.EmissionDirection = Enum.NormalId.Bottom
	rain.Speed, rain.Lifetime = NumberRange.new(63), NumberRange.new(0.47)
	rain.Orientation = Enum.ParticleOrientation.VelocityParallel
	rain.Size, rain.Squash = NumberSequence.new(0.53), NumberSequence.new(-3.4)
	rain.Color = ColorSequence.new(Color3.fromRGB(184,218,255))
	rain.Transparency = NumberSequence.new(0.27)
	rain.LightInfluence = 0.18
	rain.Parent = p
	return rain
end

-- A short, fading world-space bolt. No camera flash or exposure change.
local function lightning(folder, position, camera, thunder, volume)
	local forward = camera.CFrame.LookVector * Vector3.new(1,0,1)
	if forward.Magnitude < 0.1 then return end
	local point = position + forward.Unit * 185 + Vector3.yAxis * 18
	local bolt = Instance.new("Folder")
	bolt.Name, bolt.Parent = "Lightning", folder
	for _,x in {9,-5,12,-4,6} do
		local other = point + Vector3.new(x,17,0)
		local edge = effect(bolt,"Arc")
		edge.Material, edge.Color = Enum.Material.Neon, Color3.fromRGB(204,223,255)
		edge.Size = Vector3.new(0.7,0.7,(other-point).Magnitude)
		edge.CFrame = CFrame.lookAt((point+other)/2,other)
		edge.Transparency = 0.25
		game:GetService("TweenService"):Create(edge,TweenInfo.new(0.55),{Transparency=1}):Play()
		point = other
	end
	game:GetService("Debris"):AddItem(bolt,0.6)
	task.delay(1.4,function()
		if thunder.Parent then
			thunder.Volume = volume
			thunder:Play()
		end
	end)
end

function WeatherView.start(ctx)
	local weather = ctx.world:WaitForChild("Weather")
	local roof = ctx.world.depot.Headquarters:WaitForChild("Roof")
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover, clouds.Parent = 0.08, workspace.Terrain
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name, grade.Parent = "Weather", Lighting
	local effects = Instance.new("Folder")
	effects.Name, effects.Parent = "LocalWeather", workspace
	local output = Instance.new("AudioDeviceOutput",effects)
	local rain = audio(output,"Rain",Climate.rainAudio,true)
	local thunder = audio(output,"Thunder",Climate.thunderAudio,false)
	local showers = {}
	for _,x in {-7.5,7.5} do
		for _,z in {-7.5,7.5} do showers[shower(effects)] = Vector3.new(x,22,z) end
	end
	local cover, shade, wet, elapsed, lastStrike = 0.08,0,0,0,0
	local connection
	connection = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.1 then return end
		local alpha = math.min(1, elapsed/Climate.blendSeconds)
		elapsed = 0
		local char = ctx.player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then return end
		local pos = root.Position
		local sample = pos
		local overland = ctx.player:GetAttribute("OverlandOrigin")
		if overland then
			local gate = Geography.gates[Geography.regionAt(pos)]
			sample = ctx.region.nodes[gate.place].pos
		end
		local zone = weather:FindFirstChild(Climate.at(ctx.region,sample))
		if not zone then return end
		local condition = zone:GetAttribute("Condition")
		local target = Climate.visuals[condition]
		if not target then return end
		local function approach(value, goal) return value + math.clamp(goal-value,-alpha,alpha) end
		cover,shade,wet = approach(cover,target.cover),approach(shade,target.shade),approach(wet,target.rain)
		clouds.Cover, clouds.Density = cover, 0.34 + shade*0.56
		clouds.Color = Color3.new(1,1,1):Lerp(Color3.fromRGB(117,134,158),shade)
		grade.TintColor = Color3.new(1,1,1):Lerp(Color3.fromRGB(215,230,250),shade)
		grade.Saturation = -shade * 0.20
		local regional = ctx.world.ridge_depot:FindFirstChild("RegionalDepot")
		local regionalRoof = regional and regional:FindFirstChild("Roof")
		local localRoof = if not overland and regionalRoof and (pos - regionalRoof.Position).Magnitude < 50
			then regionalRoof else roof
		local function covered(point,pad)
			local d = localRoof.CFrame:PointToObjectSpace(point)
			return math.abs(d.X)<localRoof.Size.X/2+pad and math.abs(d.Z)<localRoof.Size.Z/2+pad
		end
		local indoors = pos.Y < localRoof.Position.Y and covered(pos,0)
		local map = ctx.page == "Map"
		for emitter,offset in showers do
			local center = pos + offset
			local enabled = wet > 0 and not map and not indoors and not covered(center,7.5)
			if enabled then
				emitter.Parent.Position = center
				emitter.Rate = math.round(wet * 78)
			elseif emitter.Enabled then
				emitter:Clear()
			end
			emitter.Enabled = enabled
		end
		rain.Volume = wet * (indoors and 0.07 or 0.24)
		if wet > 0 and not rain.IsPlaying then rain:Play()
		elseif wet == 0 and rain.IsPlaying then rain:Stop() end
		local strike = zone:GetAttribute("LightningAt") or 0
		if strike > lastStrike and workspace:GetServerTimeNow()-strike < 1 and condition == "Thunderstorm" then
			lastStrike = strike
			if not map and wet > 0.5 then
				lightning(effects,pos,workspace.CurrentCamera,thunder,indoors and 0.13 or 0.31)
			end
		end
	end)
	ctx.world.Destroying:Connect(function()
		connection:Disconnect()
		grade:Destroy()
		clouds:Destroy()
		effects:Destroy()
	end)
end

return WeatherView
