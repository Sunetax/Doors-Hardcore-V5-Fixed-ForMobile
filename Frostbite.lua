-- Frostbite Gixed (V5)
local G = getgenv()
local Workspace = game:GetService("Workspace")
local rep = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local hints = {"You seem to have freeze'd out...", "Maybe something that can keep you warm?"}
local ghHost = table.concat({"raw", "github" .. "usercontent", "com"}, ".")
local frostURL = "https://" .. ghHost .. "/Francisco1692qzd/Doors-Hotel-Hardcore/main/newFrostbite.rbxm"

G.FrostbiteAssetCache = G.FrostbiteAssetCache or {assetId = nil}

local function loadFrostModel()
	if not (writefile and getcustomasset and request) then return nil end
	local assetId = G.FrostbiteAssetCache.assetId
	if not assetId then
		local fn = "frost_mob_v5.rbxm"
		if not (isfile and isfile(fn)) then
			local ok, res = pcall(request, {Url = frostURL, Method = "GET"})
			if not ok or not res or res.StatusCode ~= 200 or not res.Body then return nil end
			pcall(writefile, fn, res.Body)
		end
		local okA, id = pcall(getcustomasset, fn)
		if okA and id then assetId = id G.FrostbiteAssetCache.assetId = id end
	end
	if not assetId then return nil end
	local okObj, obj = pcall(function() return game:GetObjects(assetId)[1] end)
	return okObj and obj or nil
end

task.spawn(function()
	if G.FrostbiteRunning then return end
	G.FrostbiteRunning = true

	local latestRoom = rep:WaitForChild("GameData"):WaitForChild("LatestRoom")
	if latestRoom.Value == 50 or latestRoom.Value == 100 then G.FrostbiteRunning = false return end

	local room = Workspace.CurrentRooms:FindFirstChild(tostring(latestRoom.Value))
	if not room then G.FrostbiteRunning = false return end

	local oldCC = Lighting:FindFirstChild("FrostbiteColorCorrection")
	if oldCC then oldCC:Destroy() end

	local entity = loadFrostModel()
	if not entity then G.FrostbiteRunning = false return end

	local staticSound = nil
	for _, obj in ipairs(entity:GetDescendants()) do
		if obj:IsA("BasePart") then
			obj.Transparency = 1
			obj.Anchored = true
			obj.CanCollide = false
			obj.CastShadow = false
		elseif obj:IsA("ParticleEmitter") then
			if obj.Rate > 16 then obj.Rate = 16 end
		elseif obj:IsA("Sound") then
			if obj.Name == "Static Effect" then staticSound = obj else obj:Stop() obj.Volume = 0 end
		end
	end

	entity.Parent = Workspace
	Debris:AddItem(entity, 90)

	local part = entity:FindFirstChild("Part") or entity:FindFirstChildWhichIsA("BasePart")
	if not part then entity:Destroy() G.FrostbiteRunning = false return end

	local nodes = room:FindFirstChild("Nodes")
	local ch = nodes and nodes:GetChildren() or {}
	local cf = #ch > 0 and (ch[math.random(1, #ch)].CFrame * CFrame.new(math.random(-4, 4), 11.5, math.random(-4, 4))) or (room:GetBoundingBox() + Vector3.new(0, 6, 0))
	if entity:IsA("Model") then entity:PivotTo(cf) else part.CFrame = cf end

	if staticSound then
		staticSound.Looped = true
		staticSound.Volume = 1.5
		staticSound:Play()
	end

	local camShake = G.SharedCamShake
	if camShake then pcall(function() camShake:Start() end) camShake:ShakeOnce(10, 12, 0.2, 4.5) end

	task.wait(5.3)
	if staticSound and staticSound.Parent then
		TweenService:Create(staticSound, TweenInfo.new(1), {Volume = 0}):Play()
		Debris:AddItem(staticSound, 1.1)
	end

	task.wait(2.7)
	if not entity.Parent then G.FrostbiteRunning = false return end

	local frostCC = Instance.new("ColorCorrectionEffect", Lighting)
	frostCC.Name = "FrostbiteColorCorrection"
	TweenService:Create(frostCC, TweenInfo.new(4), {TintColor = Color3.fromRGB(0, 65, 255), Saturation = 0.15, Contrast = 0.4, Brightness = -0.08}):Play()

	local glow = Instance.new("PointLight", part)
	glow.Color = Color3.fromRGB(0, 85, 255)
	glow.Range = 50
	glow.Shadows = false
	TweenService:Create(glow, TweenInfo.new(4), {Brightness = 4}):Play()

	local att = entity:FindFirstChild("Attachment", true)
	if att then
		if att:FindFirstChild("Heylois") then att.Heylois.Enabled = true end
		if att:FindFirstChild("face") then att.face.Enabled = true end
	end

	local active, killed = true, false
	local player = Players.LocalPlayer

	task.spawn(function()
		task.wait(1.2)
		while active and entity.Parent and not killed do
			if camShake then camShake:ShakeOnce(9, 12, 0.1, 1.4) end
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if char and hum and hum.Health > 0 then
				local warm = false
				local tool = char:FindFirstChild("Lighter") or char:FindFirstChild("Candle")
				if tool then
					for _, o in ipairs(tool:GetDescendants()) do
						if o:IsA("PointLight") and o.Enabled then warm = true break end
					end
				end
				if not warm then
					hum:TakeDamage(5)
					if 0 >= hum.Health then
						killed = true
						pcall(function()
							rep.GameStats["Player_" .. char.Name].Total.DeathCause.Value = "Frostbite"
							local rem = rep:FindFirstChild("RemotesFolder") or rep:FindFirstChild("Bricks")
							if rem and rem:FindFirstChild("DeathHint") then firesignal(rem.DeathHint.OnClientEvent, hints, "Blue") end
						end)
						break
					end
				end
			end
			task.wait(1.1)
		end
	end)

	latestRoom.Changed:Wait()
	active = false

	if att then
		if att:FindFirstChild("Heylois") then att.Heylois.Enabled = false end
		if att:FindFirstChild("face") then att.face.Enabled = false end
	end
	TweenService:Create(glow, TweenInfo.new(1.5), {Brightness = 0}):Play()
	TweenService:Create(frostCC, TweenInfo.new(2), {TintColor = Color3.fromRGB(255, 255, 255), Saturation = 0, Contrast = 0, Brightness = 0}):Play()
	Debris:AddItem(frostCC, 2.2)

	task.wait(2.2)
	if entity and entity.Parent then entity:Destroy() end
	G.FrostbiteRunning = false
end)
