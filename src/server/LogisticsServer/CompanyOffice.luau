local Office = {}
local v = Vector3.new

local styles = {
	starting = {wall = "FFE6AC", roof = "217D7B", wood = "995735", material = Enum.Material.SmoothPlastic},
	mountain = {wall = "A6ABB5", roof = "405C74", wood = "684D4A", material = Enum.Material.Slate},
}

local function part(parent, name, position, size, color, material)
	local item = Instance.new("Part")
	item.Name, item.Position, item.Size = name, position, size
	item.Anchored, item.Color = true, Color3.fromHex(color)
	item.Material = material or Enum.Material.SmoothPlastic
	item.Parent = parent
	return item
end

local function sign(partWithSign, text)
	local board = Instance.new("SurfaceGui")
	board.Name, board.Face = "Sign", Enum.NormalId.Back
	board.SizingMode, board.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 42
	board.LightInfluence, board.MaxDistance = 0.15, 145
	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(0.93, 0.80)
	title.Position = UDim2.fromScale(0.035, 0.1)
	title.BackgroundColor3, title.TextColor3 = Color3.fromHex("163344"), Color3.fromHex("FFE6AC")
	title.BorderSizePixel, title.TextScaled = 0, true
	title.Font, title.Text, title.Parent = Enum.Font.GothamBold, text, board
	board.Parent = partWithSign
end

function Office.build(parent, center, officeId, regionId)
	local primary = officeId == "depot"
	local style = styles[regionId] or styles.starting
	local building = Instance.new("Model")
	building.Name = if primary then "Headquarters" else "RegionalDepot"
	building:SetAttribute("OfficeId", officeId)
	building:SetAttribute("RegionId", regionId)
	building:SetAttribute("PrimaryHeadquarters", primary)
	local function piece(name, offset, size, color, material)
		return part(building, name, center + offset, size, color, material)
	end
	piece("Floor", Vector3.zero, v(24, 0.6, 22), style.wood)
	piece("Back wall", v(0, 5, -11), v(24, 10, 1), style.wall, style.material)
	for _, side in {-1, 1} do
		piece("Side wall", v(side * 12, 5, 0), v(1, 10, 22), style.wall, style.material)
		piece("Front wall", v(side * 8, 5, 11), v(8, 10, 1), style.wall, style.material)
	end
	piece("Lintel", v(0, 9, 11), v(8, 2, 1), style.wood)
	piece("Roof", v(0, 10.5, 0), v(27, 1.4, 25), style.roof)
	local companySign = piece("CompanySign", v(0, 8.6, 11.62), v(14, 2.3, 0.24), "E5A94D")
	sign(companySign, "Regional Freight")
	local desk = piece("DispatchMap", v(0, 1.8, -4), v(9, 3, 5), style.wood)
	sign(desk, "Dispatch map")
	piece("MapSheet", v(0, 3.36, -4), v(7.5, 0.1, 4.1), "EBD196")
	for _, x in {-2.4, 0, 2.4} do
		piece("MapMarker", v(x, 3.5, -4 + x / 3), v(0.8, 0.2, 0.8), style.roof)
	end
	if not primary then
		local regionSign = piece("RegionSign", v(0, 11.4, 12), v(13, 1.8, 0.25), style.wood)
		sign(regionSign, "Ridge Depot")
		for _, side in {-1, 1} do
			piece("Window", v(side * 8, 5.2, 11.65), v(3.6, 2.7, 0.3), "6E91A5", Enum.Material.Glass)
		end
		local travel = piece("TravelPost", v(-9, 2.5, 14), v(1, 5, 1), style.wood)
		local marker = piece("TravelSign", v(-9, 4.4, 14.6), v(6, 1.5, 0.25), style.roof)
		sign(marker, "Fast travel")
		travel.CanTouch = false
	end
	building.WorldPivot = CFrame.new(center)
	building.Parent = parent
	return building
end

function Office.contains(desk, position)
	local d = position - desk.Position
	return math.abs(d.X) < 11.6 and d.Z > -6.5 and d.Z < 14.4 and math.abs(d.Y) < 7
end

local function usableRoot(company)
	if company.overlandOrigin or company.rider or company.crossing then return nil end
	local character = company.player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or humanoid.SeatPart then return nil end
	return character:FindFirstChild("HumanoidRootPart")
end

function Office.canUse(building, company)
	local root = usableRoot(company)
	return building.Parent ~= nil and root ~= nil and Office.contains(building.DispatchMap, root.Position)
end

function Office.canTravel(building, company)
	if Office.canUse(building, company) then return true end
	local root = usableRoot(company)
	local post = building:FindFirstChild("TravelPost")
	return building.Parent ~= nil and root ~= nil and post ~= nil and (root.Position - post.Position).Magnitude <= 13
end

function Office.arrival(building)
	return building.DispatchMap.Position + v(1, 1.8, 6)
end

function Office.setSign(building, filteredName)
	building.CompanySign.Sign:FindFirstChildOfClass("TextLabel").Text = filteredName
end

local function bindPrompt(partWithPrompt, name, action, key, use)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name, prompt.ActionText = name, action
	prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 13, false
	prompt.KeyboardKeyCode = key
	if name == "OfficeRename" then prompt.UIOffset = Vector2.new(0, -55) end
	prompt.Parent = partWithPrompt
	prompt.Triggered:Connect(use)
end

function Office.bind(building, getCompany, actions)
	local desk = building.DispatchMap
	local function handle(allowed, action)
		return function(player)
			local company = getCompany(player)
			if company and allowed(building, company) then action(company, building:GetAttribute("RegionId")) end
		end
	end
	bindPrompt(desk, "OfficeDispatch", "Open dispatch map", Enum.KeyCode.E, handle(Office.canUse, actions.open))
	if actions.rename then
		bindPrompt(desk, "OfficeRename", "Rename company", Enum.KeyCode.G, handle(Office.canUse, actions.rename))
	end
	local post = building:FindFirstChild("TravelPost")
	if post and actions.travel then
		bindPrompt(post, "OfficeTravel", "Return to headquarters", Enum.KeyCode.E, handle(Office.canTravel, actions.travel))
	end
end

return Office
