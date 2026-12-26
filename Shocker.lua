-- Shocker Fixed (V5)
local G = getgenv()
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local ghHost = table.concat({"raw", "github" .. "usercontent", "com"}, ".")
local MODEL_URL = "https://" .. ghHost .. "/Francisco1692qzd/RevivedOldHardcore/main/oldShocker.rbxm"

G.ShockerAssetCache = G.ShockerAssetCache or {assetId = nil}

local function loadShockerModel()
	if not (writefile and getcustomasset and request) then return nil end
	local assetId = G.ShockerAssetCache.assetId
	if not assetId then
		local fn = "shocker_mob_v5.rbxm"
		if not (isfile and isfile(fn)) then
			local ok, res = pcall(request, {Url = MODEL_URL, Method = "GET"})
			if not ok or not res or res.StatusCode ~= 200 or not res.Body then return nil end
			pcall(writefile, fn, res.Body)
		end
		local okA, id = pcall(getcustomasset, fn)
		if okA and id then assetId = id G.ShockerAssetCache.assetId = id end
	end
	if not assetId then return nil end
	local okLoad, obj = pcall(function() return game:GetObjects(assetId)[1] end)
	return okLoad and obj or nil
end

local function createFallback()
	local m = Instance.new("Model")
	m.Name = "Shocker"
	local p = Instance.new("Part", m)
	p.Name = "OOGA BOOGAAAA"
	p.Size = Vector3.new(3, 3, 3)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	local pe = Instance.new("ParticleEmitter", Instance.new("Attachment", p))
	pe.Texture = "rbxassetid://94319277869668"
	pe.Rate = 14
	pe.Lifetime = NumberRange.new(0.2, 0.35)
	pe.Size = NumberSequence.new(3.5)
	pe.LockedToPart = true
	return m
end

local function SpawnShocker()
	if G.ShockerRunning then return end
	G.ShockerRunning = true

	local lp = Players.LocalPlayer
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (char and hum and root and hum.Health > 0) then G.ShockerRunning = false return end

	local gd = ReplicatedStorage:FindFirstChild("GameData")
	local lr = gd and gd:FindFirstChild("LatestRoom")
	if lr and (lr.Value == 50 or lr.Value == 100) then G.ShockerRunning = false return end
	if Workspace:FindFirstChild("SeekMovingNewClone") or Workspace:FindFirstChild("SeekMoving") then G.ShockerRunning = false return end

	local entity = loadShockerModel() or createFallback()
	if not entity then G.ShockerRunning = false return end

	for _, obj in ipairs(entity:GetDescendants()) do
		if obj:IsA("BasePart") then
			obj.Anchored = true
			obj.CanCollide = false
			obj.CastShadow = false
		elseif obj:IsA("Sound") and obj.Name == "PlaySound" then
			obj.PlayOnRemove = false
		elseif obj:IsA("ParticleEmitter") then
			if obj.Rate > 15 then obj.Rate = 15 end
		end
	end

	local mainPart = entity:FindFirstChild("OOGA BOOGAAAA") or entity:FindFirstChildWhichIsA("BasePart")
	if not mainPart then entity:Destroy() G.ShockerRunning = false return end

	entity.PrimaryPart = mainPart
	entity:PivotTo(root.CFrame * CFrame.new(0, 0.5, -11))
	entity.Parent = Workspace
	Debris:AddItem(entity, 10)

	local sp = entity:FindFirstChild("PlaySound", true)
	local atk = entity:FindFirstChild("HORROR SCREAM 15", true)
	if sp and sp:IsA("Sound") then sp:Play() end

	local function looking()
		local cam = Workspace.CurrentCamera
		if not mainPart.Parent or not cam then return false end
		local _, onScr = cam:WorldToViewportPoint(mainPart.Position)
		if not onScr then return false end
		return (mainPart.Position - cam.CFrame.Position).Unit:Dot(cam.CFrame.LookVector) > 0.68
	end

	local function finish(ach)
		if ach and G.GrantHardcoreAchievement then pcall(G.GrantHardcoreAchievement, "Shocker") end
		if entity.Parent then
			mainPart.Anchored = false
			Debris:AddItem(entity, 1.5)
		end
		G.ShockerRunning = false
	end

	task.wait(0.15)
	if not looking() then finish(true) return end

	local lookT, awayT, total = 0, 0, 0
	while entity.Parent do
		task.wait(0.08)
		total += 0.08
		if total >= 5 or not char.Parent or 0 >= hum.Health then finish(true) return end

		if looking() then
			lookT += 0.08
			awayT = 0
		else
			awayT += 0.08
			if lookT > 0.1 and awayT >= 0.15 then finish(true) return end
			if awayT >= 0.5 then lookT = 0 end
		end

		if lookT >= 1.85 then
			if atk and atk:IsA("Sound") then atk:Play() end
			local tw = TweenService:Create(mainPart, TweenInfo.new(0.32, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {CFrame = root.CFrame})
			tw:Play()
			task.delay(0.25, function()
				if hum.Parent and hum.Health > 0 then
					hum:TakeDamage(25)
					if G.SharedCamShake then G.SharedCamShake:ShakeOnce(12, 18, 0.05, 0.6) end
					if 0 >= hum.Health then
						pcall(function() ReplicatedStorage.GameStats["Player_" .. char.Name].Total.DeathCause.Value = "Shocker" end)
					end
				end
			end)
			tw.Completed:Wait()
			task.wait(0.4)
			if entity.Parent then entity:Destroy() end
			G.ShockerRunning = false
			return
		end
	end
	G.ShockerRunning = false
end

task.spawn(function() pcall(SpawnShocker) end)
