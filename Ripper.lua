-- Ripper Fixed (V5)
local G = getgenv()
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local ghHost = table.concat({"raw", "github" .. "usercontent", "com"}, ".")
local MODEL_URL = "https://" .. ghHost .. "/Francisco1692qzd/Doors-Hotel-Hardcore/main/ripperfix1.rbxm"
local CRASH_URL = "https://" .. ghHost .. "/DripCapybara/Doors-Modes/main/HardcoreMode/game%20crash%20sound.mp3"

G.RipperAssetCache = G.RipperAssetCache or {audio = {}, assetId = nil}

local function getAsset(url, ext)
	if G.RipperAssetCache.audio[url] then return G.RipperAssetCache.audio[url] end
	if not (writefile and getcustomasset and request) then return nil end
	local fn = "rip_mob_" .. tostring(#url) .. "." .. ext
	if not (isfile and isfile(fn)) then
		local ok, res = pcall(request, {Url = url, Method = "GET"})
		if not ok or not res or res.StatusCode ~= 200 or not res.Body or 100 >= #res.Body then return nil end
		pcall(writefile, fn, res.Body)
	end
	local okA, id = pcall(getcustomasset, fn)
	if okA and id then G.RipperAssetCache.audio[url] = id return id end
	return nil
end

local function createFallback()
	local m = Instance.new("Model")
	m.Name = "Death"
	local p = Instance.new("Part", m)
	p.Name = "Ripe"
	p.Size = Vector3.new(6, 6, 6)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	local pe = Instance.new("ParticleEmitter", Instance.new("Attachment", p))
	pe.Texture = "rbxassetid://11971789697"
	pe.Rate = 18
	pe.Lifetime = NumberRange.new(0.4, 0.8)
	pe.Size = NumberSequence.new(4.5)
	pe.LockedToPart = true
	return m
end

local function SPAWNHORROR()
	if G.RipperRunning then return end
	G.RipperRunning = true

	local latestRoom = ReplicatedStorage:WaitForChild("GameData"):WaitForChild("LatestRoom")
	local currentRooms = Workspace:WaitForChild("CurrentRooms")
	local player = Players.LocalPlayer

	local r = latestRoom.Value
	if r == 50 or r == 100 or Workspace:FindFirstChild("SeekMovingNewClone") or Workspace:FindFirstChild("SeekMoving") then
		G.RipperRunning = false
		return
	end

	local mId = getAsset(MODEL_URL, "rbxm")
	local okObj, obj = pcall(function() return mId and game:GetObjects(mId)[1] end)
	local entity = (okObj and obj) or createFallback()
	if not entity then G.RipperRunning = false return end

	for _, o in ipairs(entity:GetDescendants()) do
		if o:IsA("BasePart") then
			o.Anchored = true
			o.CanCollide = false
			o.CastShadow = false
		elseif o:IsA("ParticleEmitter") then
			if o.Rate > 16 then o.Rate = 16 end
		elseif o:IsA("Light") then
			o.Shadows = false
		end
	end
	entity.Parent = Workspace
	Debris:AddItem(entity, 45)

	local camShake = G.SharedCamShake
	if camShake then
		pcall(function() camShake:Start() end)
		camShake:ShakeOnce(12, 16, 0.2, 4)
	end

	for _, idx in ipairs({latestRoom.Value, latestRoom.Value - 1}) do
		local rm = currentRooms:FindFirstChild(tostring(idx))
		if rm then
			for _, v in ipairs(rm:GetDescendants()) do
				if v:IsA("Light") then TweenService:Create(v, TweenInfo.new(1), {Color = Color3.fromRGB(255, 0, 0)}):Play() end
			end
		end
	end

	local entityPart = entity:FindFirstChild("Ripe") or entity:FindFirstChildWhichIsA("BasePart")
	if not entityPart then entity:Destroy() G.RipperRunning = false return end

	local origSpawn = entityPart:FindFirstChild("Spawn")
	if origSpawn and origSpawn:IsA("Sound") then
		origSpawn.Parent = Workspace
		origSpawn.Looped = false
		origSpawn:Play()
		Debris:AddItem(origSpawn, 9)
	end

	local waypoints = {}
	for num = math.max(1, latestRoom.Value - 7), latestRoom.Value do
		local rm = currentRooms:FindFirstChild(tostring(num))
		if rm then
			local nodes = rm:FindFirstChild("Nodes")
			local cnt = nodes and #nodes:GetChildren() or 0
			if cnt > 0 then
				for v = 1, cnt do
					local n = nodes:FindFirstChild(tostring(v))
					if n then table.insert(waypoints, {cf = n.CFrame + Vector3.new(0, 8, 0), room = rm}) end
				end
			else
				local ent = rm:FindFirstChild("RoomEntrance")
				local ext = rm:FindFirstChild("RoomExit")
				if ent then table.insert(waypoints, {cf = ent.CFrame + Vector3.new(0, 8, 0), room = rm}) end
				if ext then table.insert(waypoints, {cf = ext.CFrame + Vector3.new(0, 8, 0), room = rm}) end
			end
		end
	end

	if #waypoints > 0 then
		if entity:IsA("Model") then entity:PivotTo(waypoints[1].cf) else entityPart.CFrame = waypoints[1].cf end
	end

	local breakMove, killed = false, false
	local rayParams = RaycastParams.new()
	rayParams.FilterDescendantsInstances = {entity}
	rayParams.FilterType = Enum.RaycastFilterType.Exclude

	task.spawn(function()
		while entityPart.Parent and entity.Parent and not breakMove do
			task.wait(0.18)
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if char and hrp and hum and hum.Health > 0 and not char:GetAttribute("Hiding") then
				local diff = hrp.Position - entityPart.Position
				if 50 >= diff.Magnitude then
					rayParams.FilterDescendantsInstances = {entity, char}
					local hit = Workspace:Raycast(entityPart.Position, diff, rayParams)
					if not hit and not killed then
						killed = true
						breakMove = true

						local pg = player:WaitForChild("PlayerGui")
						local gui = Instance.new("ScreenGui", pg)
						gui.Name = "Noise"
						gui.IgnoreGuiInset = true
						local img = Instance.new("ImageLabel", gui)
						img.Size = UDim2.new(1, 0, 1, 0)
						img.BackgroundTransparency = 1
						img.Image = "rbxassetid://236542974"

						local crash = Instance.new("Sound", Workspace)
						local cId = getAsset(CRASH_URL, "mp3")
						if cId then crash.SoundId = cId end
						crash.Volume = 4
						crash:Play()
						Debris:AddItem(crash, 5)

						task.wait(1.8)
						hum:TakeDamage(100)
						pcall(function()
							ReplicatedStorage.GameStats["Player_" .. char.Name].Total.DeathCause.Value = "Ripper"
							local rem = ReplicatedStorage:FindFirstChild("RemotesFolder") or ReplicatedStorage:FindFirstChild("Bricks")
							if rem and rem:FindFirstChild("DeathHint") then
								firesignal(rem.DeathHint.OnClientEvent, {"You died to who you call Ripper...", "He screams so making you know his presence is here...", "Hide when this happens!"}, "Blue")
							end
						end)
						Debris:AddItem(gui, 1)
						break
					end
				end
			end
		end
	end)

	local ambush = entityPart:FindFirstChild("Ambush")
	if ambush and ambush:IsA("Sound") then
		ambush.SoundId = "rbxassetid://6963538865"
		ambush.PlaybackSpeed = 0.37
		ambush.Volume = 8
	end

	task.wait(8)
	if ambush and ambush:IsA("Sound") and not breakMove then ambush:Play() end

	for idx = 2, #waypoints do
		if breakMove or not entity.Parent then break end
		local wp = waypoints[idx]
		local sPos = entity:GetPivot().Position
		local tPos = wp.cf.Position
		local dur = math.max((tPos - sPos).Magnitude / 120, 0.02)
		local el = 0
		while dur > el and not breakMove and entity.Parent do
			el += RunService.Heartbeat:Wait()
			local cur = sPos:Lerp(tPos, math.clamp(el / dur, 0, 1))
			local cf = CFrame.new(cur) * CFrame.lookAt(cur, tPos + Vector3.new(0, 0.001, 0)).Rotation
			if entity:IsA("Model") then entity:PivotTo(cf) else entityPart.CFrame = cf end
		end
		if wp.room and wp.room:FindFirstChild("Door") then
			pcall(function() wp.room.Door.ClientOpen:FireServer() end)
		end
	end

	if not breakMove and entity.Parent then
		if camShake then camShake:ShakeOnce(16, 20, 0.05, 1.5) end
		local slam = Instance.new("Sound", entityPart)
		slam.SoundId = "rbxassetid://1837829565"
		slam.Volume = 8
		slam:Play()
		task.wait(0.8)
		entityPart.Anchored = false
		if G.GrantHardcoreAchievement then pcall(G.GrantHardcoreAchievement, "Ripper") end
		Debris:AddItem(entity, 3)
	elseif entity and entity.Parent then
		entity:Destroy()
	end

	G.RipperRunning = false
end

task.spawn(function() pcall(SPAWNHORROR) end)
