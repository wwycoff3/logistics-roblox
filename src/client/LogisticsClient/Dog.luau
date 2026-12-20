-- Original block-built sheepdog. Offsets use ground level and local -Z forward.
local Dog = {}
local V, CF, turn = Vector3.new, CFrame.new, CFrame.Angles
local tan, cream, brown, ink = "CF803C","FFEBCD","753F2B","231F2B"

function Dog.new()
	local model = Instance.new("Model")
	model.Name = "Dog"
	local parts = {}
	local function piece(name, pos, size, color, angle)
		local p = Instance.new("Part")
		p.Name, p.Size, p.Color = name,size,Color3.fromHex(color)
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored, p.CanCollide, p.CanTouch = true,false,false
		p.CanQuery = name == "Chest" or name == "Head" or name == "Coat"
		p.Parent = model
		parts[p] = CF(pos) * (angle or CFrame.identity)
		return p
	end
	local chest = piece("Chest",V(0,1.12,-0.54),V(1.1,1.04,0.63),cream)
	piece("Coat",V(0,1.1,0.27),V(1.08,0.99,1.27),tan)
	piece("Saddle",V(0,1.5,0.21),V(1.1,0.24,0.99),brown)
	piece("Collar",V(0,1.59,-0.75),V(1.03,0.19,0.79),"147878")
	piece("Tag",V(0,1.45,-1.18),V(0.22,0.25,0.08),"FFBE42")
	piece("Head",V(0,2.08,-0.91),V(1.23,1.04,1.05),tan)
	piece("Blaze",V(0,2.3,-1.45),V(0.22,0.6,0.05),cream)
	piece("Snout",V(0,1.92,-1.58),V(0.81,0.43,0.54),cream)
	piece("Nose",V(0,2.05,-1.89),V(0.32,0.22,0.15),ink)
	piece("Tongue",V(0,1.70,-1.77),V(0.24,0.18,0.08),"E97976")
	local legs = {}
	for _,side in {-1,1} do
		piece("Ear",V(0.68*side,2.14,-0.91),V(0.28,0.86,0.7),brown,turn(0,0,0.19*side))
		piece("Eye",V(0.35*side,2.25,-1.46),V(0.14,0.2,0.1),ink)
		for _,endAt in {-1,1} do
			local hip = V(0.36*side,0.85,0.57*endAt)
			local leg = piece("Leg",hip,V(0.34,0.72,0.36),tan)
			local paw = piece("Paw",hip,V(0.37,0.23,0.48),cream)
			table.insert(legs,{hip=hip,leg=leg,paw=paw,phase=side*endAt,rear=endAt==1})
		end
	end
	local tail = piece("Tail",V(0,1.39,0.78),V(0.25,0.28,1.04),tan)
	local tip = piece("Tip",V(0,1.39,0.78),V(0.26,0.29,0.34),cream)
	local phase, wagPhase, stride, sit = 0,0,0,0
	local function pose(frame, speed, resting, dt)
		sit += math.clamp((resting and 1 or 0)-sit,-dt*3,dt*3)
		local targetStride = math.clamp(speed/26,0,1)
		stride += (targetStride-stride)*(1-math.exp(-dt*10))
		phase += dt * (5+stride*7)
		wagPhase += dt * (4+stride*3)
		local body = frame * CF(0,-0.2*sit + stride*math.abs(math.sin(phase))*0.07,0) * turn(0.32*sit,0,0)
		for p,offset in parts do
			if p.Name ~= "Leg" and p.Name ~= "Paw" then p.CFrame = body * offset end
		end
		for _,leg in legs do
			local angle = 0.71*stride*leg.phase*math.sin(phase) + (leg.rear and sit*1.18 or 0)
			local hip = frame * CF(leg.hip) * CF(0,leg.rear and -0.44*sit or 0,0) * turn(angle,0,0)
			leg.leg.CFrame = hip * CF(0,-0.33,0)
			leg.paw.CFrame = hip * CF(0,-0.73,-0.06)
		end
		local wag = body * parts[tail] * turn(-0.58,math.sin(wagPhase)*0.46,0)
		tail.CFrame, tip.CFrame = wag*CF(0,0,0.47), wag*CF(0,0,1.1)
	end
	return model,chest,pose
end

return Dog
