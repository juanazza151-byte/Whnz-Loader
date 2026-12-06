--[[
    WHANZ HUB V45 - FIX: 1) Buka pertama ga numpuk lagi (CanvasSize update manual). 2) Filter + Area BISA DI-SCROLL (drag cuman di Header + Logo, bukan di Content). 3) Button Mode DIPISAH dari Filter/Break Zone (ada section MODE). 4) Nama Hub = Whanz Hub | Break And Steal And Egg
    Tab cuman 1: Auto Farm. Pas execute: cuman 1 kotak Auto Farm KETUTUP.
    Flow Bank V39: TP Treadmill -> Diam 1 detik -> Loncat DI TREADMILL -> TP Hewan -> Grab -> TP Guard Cepet 1x -> LANGSUNG Anchor 1 detik -> TP Instant Kord2
]]
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local MY_ID = player.UserId

local CONFIG = {
    URL_LOGO = "https://i.postimg.cc/JnsqdbQb/Logo-W-Putih-dengan-Aksen-Swoosh.png",
    URL_BG = "https://i.postimg.cc/52j6znNV/1796560196380.jpg",
    HubName = "Whanz Hub | ",
    GameName = "Break And Steal And Egg", -- FIX: Nama hub jadi Whanz Hub | Break And Steal And Egg
    SizeNormal = UDim2.new(0, 500, 0, 320),
    SizeMinimize = UDim2.new(0, 64, 0, 64),
    StartPosition = UDim2.new(0.5, -250, 0.5, -160),
}

local guiDragMoved = false
local guiDragging = false
local lastToggleTime = 0
local function wasDragging() return guiDragMoved end
local function canToggleNow()
    if tick() - lastToggleTime < 0.35 then return false end
    lastToggleTime = tick()
    return true
end

-- ===== AUTO FARM DATA (V39) =====
local KORD_TREADMILL = Vector3.new(-14.99, 5.28, -13.54)
local KORD2 = Vector3.new(-14.99, 5.28, -13.54)
local DropRemote = ReplicatedStorage:WaitForChild("DropCarriedRemote", 5)
local BatHitRequest = ReplicatedStorage:WaitForChild("BatHitRequest", 5)
local EggHitRequest = ReplicatedStorage:WaitForChild("EggHitRequest", 5)
local MasterySwing = ReplicatedStorage:WaitForChild("MasteryPickaxeSwing", 5)
local function findRemote(names)
	for _, name in ipairs(names) do
		local r = ReplicatedStorage:FindFirstChild(name)
		if r and (r:IsA("RemoteEvent") or r:IsA("RemoteFunction")) then return r end
	end
	for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
		if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
			local n = obj.Name:lower()
			for _, name in ipairs(names) do if n == name:lower() then return obj end end
		end
	end
	return nil
end
local CarryRemote = findRemote({"CarryRemote","CarryEggRemote","CarryAnimalRemote","PickupRemote","PickupEggRemote","PickupAnimalRemote","GrabRemote","GrabEggRemote","StealRemote","StealEggRemote","TakeRemote","TakeEggRemote","AnimalPickupRemote","EggPickupRemote","CollectRemote","CollectEggRemote","Carry","Pickup","Grab","Steal"})
local StealPromptRemote = findRemote({"StealPromptRemote","PromptRemote","ProximityPromptRemote"})
local RARITY_18 = {"Common","Uncommon","Rare","Epic","Legendary","Mythic","Divine","Cosmic","Secret","Celestial","Inferno","Void","Omega","Spectral","Ethereal","Primordial","Abyssal","Godly"}
local RARITY_RANK = {}
for i, r in ipairs(RARITY_18) do RARITY_RANK[r] = i end
local function normalizeRarity(raw)
	if not raw then return nil end
	local s = tostring(raw):lower():gsub("%s+", "")
	for _, r in ipairs(RARITY_18) do if s == r:lower() then return r end end
	for _, r in ipairs(RARITY_18) do if s:find(r:lower()) then return r end end
	return nil
end
local ZONE_DATA = {
	["Zone1"] = {Area="Forest", Rarity="Common"},
	["Zone2"] = {Area="Desert", Rarity="Uncommon"},
	["Zone3"] = {Area="Snowy", Rarity="Rare"},
	["Zone4"] = {Area="Candy", Rarity="Epic"},
	["Zone5"] = {Area="Swamp", Rarity="Legendary"},
	["Zone6"] = {Area="Ocean", Rarity="Mythic"},
	["Zone7"] = {Area="Volcano", Rarity="Divine"},
	["Zone8"] = {Area="Blossom", Rarity="Cosmic"},
	["Zone9"] = {Area="Galaxy", Rarity="Secret"},
	["Zone10"] = {Area="Planet X", Rarity="Celestial"},
	["Zone11"] = {Area="Haunted Graveyard", Rarity="Inferno"},
	["Zone12"] = {Area="Fantasy Expansion", Rarity="Void/Omega/Spectral"},
	["Zone13"] = {Area="Mount Olympus", Rarity="-"},
	["Zone14"] = {Area="???", Rarity="-"},
	["Zone15"] = {Area="Pirate Cove", Rarity="-"},
}
local AREA_TO_ZONE = {}
for zid, d in pairs(ZONE_DATA) do AREA_TO_ZONE[d.Area] = zid end
local AREA_LIST = {"Forest","Desert","Snowy","Candy","Swamp","Ocean","Volcano","Blossom","Galaxy","Planet X","Haunted Graveyard","Fantasy Expansion","Mount Olympus","Pirate Cove"}
local function getModelPos(model)
	if model:IsA("BasePart") then return model.Position end
	if model.PrimaryPart then return model.PrimaryPart.Position end
	local p = model:FindFirstChildWhichIsA("BasePart")
	if p then return p.Position end
	return nil
end
local function isBlacklistedTreadmill(name)
	local n = name:lower()
	if n:find("board") then return true end
	if n:find("sign") then return true end
	if n:find("upgrade") then return true end
	if n:find("shop") then return true end
	if n:find("price") then return true end
	if n:find("gui") then return true end
	if n:find("button") then return true end
	if n:find("papan") then return true end
	return false
end
local function findTreadmillInPlot(plotModel)
	if not plotModel then return nil end
	local bestObj, bestScore = nil, -1
	for _, obj in ipairs(plotModel:GetDescendants()) do
		if isBlacklistedTreadmill(obj.Name) then continue end
		local n = obj.Name:lower()
		local score = 0
		if n:find("treadmill") then score = 100
		elseif n:find("treadmil") then score = 90
		elseif n:find("conveyor") then score = 80
		elseif n == "belt" then score = 60
		elseif n:find("walkway") then score = 60 end
		if score > 0 then
			local hasBelt = false
			for _, part in ipairs(obj:GetDescendants()) do
				if part:IsA("BasePart") and part.CFrame.UpVector.Y >= 0.9 then
					if part.Size.X * part.Size.Z > 20 then hasBelt = true break end
				end
			end
			if hasBelt then score += 1000 end
			if obj:IsA("BasePart") and obj.CFrame.UpVector.Y >= 0.9 and obj.Size.X * obj.Size.Z > 20 then score += 500 end
			if score > bestScore then bestObj = obj; bestScore = score end
		end
	end
	if not bestObj then return nil end
	local bestBelt = nil
	if bestObj:IsA("BasePart") then bestBelt = bestObj
	else
		local bestBeltScore = -1
		for _, obj in ipairs(bestObj:GetDescendants()) do
			if obj:IsA("BasePart") and not isBlacklistedTreadmill(obj.Name) then
				if obj.CFrame.UpVector.Y >= 0.9 then
					local area = obj.Size.X * obj.Size.Z
					local score = area / (obj.Size.Y + 0.1)
					if obj.Name:lower():find("belt") then score += 10000 end
					if score > bestBeltScore then bestBelt = obj; bestBeltScore = score end
				end
			end
		end
	end
	if not bestBelt then return nil end
	return bestBelt.Position + bestBelt.CFrame.UpVector * (bestBelt.Size.Y / 2 + 3), bestBelt, bestObj
end
local function isMyPlot(model)
	for _, key in ipairs({"OwnerId","Owner","UserId","PlayerId","PlotOwner","OwnerUserId","CreatorId","PlayerUserId","OwnerName","PlotOwnerId"}) do
		local ok, val = pcall(function() return model:GetAttribute(key) end)
		if ok and val ~= nil then
			if tonumber(val) == MY_ID then return true end
			if tostring(val) == tostring(MY_ID) then return true end
			if tostring(val):lower() == player.Name:lower() then return true end
		end
	end
	for _, child in ipairs(model:GetChildren()) do
		if child:IsA("IntValue") or child:IsA("NumberValue") then
			local n = child.Name:lower()
			if n:find("owner") or n:find("userid") or n:find("player") then if child.Value == MY_ID then return true end end
		elseif child:IsA("StringValue") then
			local n = child.Name:lower()
			if n:find("owner") or n:find("userid") or n:find("player") then if child.Value == player.Name or child.Value == tostring(MY_ID) then return true end end
		elseif child:IsA("ObjectValue") then if child.Value == player then return true end end
	end
	if model.Name:lower():find(player.Name:lower()) then return true end
	return false
end
local function autoDetectSilent()
	local myPlot = nil
	local pf = Workspace:FindFirstChild("Plots") or Workspace:FindFirstChild("Plot") or Workspace:FindFirstChild("Bases") or Workspace:FindFirstChild("PlayerPlots") or Workspace:FindFirstChild("PlayerBases") or Workspace:FindFirstChild("BasePlots")
	local roots = {}
	if pf then table.insert(roots, pf) end
	if Workspace:FindFirstChild("Build") then table.insert(roots, Workspace.Build) end
	table.insert(roots, Workspace)
	for _, root in ipairs(roots) do
		if root then
			for _, child in ipairs(root:GetChildren()) do
				if (child:IsA("Model") or child:IsA("Folder")) and isMyPlot(child) then myPlot = child break end
				if not myPlot then for _, sub in ipairs(child:GetChildren()) do if (sub:IsA("Model") or sub:IsA("Folder")) and isMyPlot(sub) then myPlot = sub break end end end
			end
		end
		if myPlot then break end
	end
	if myPlot then
		local tp, belt, tread = findTreadmillInPlot(myPlot)
		if tp then KORD_TREADMILL = tp; KORD2 = tp print("[WHANZ V45] Treadmill = Kord2: "..tostring(tp)) return true end
	end
	return false
end
autoDetectSilent()

local function downloadImage(url, fileName)
    if not isfile or not writefile then return url end
    if not isfile(fileName) then
        local success, err = pcall(function() writefile(fileName, game:HttpGet(url)) end)
        if not success then warn("[Whanz Hub] Gagal download: "..tostring(err)) return "" end
        task.wait(0.5)
    end
    if getcustomasset then return getcustomasset(fileName) else return url end
end
local finalLogoID = downloadImage(CONFIG.URL_LOGO, "whanz_logo.png")
local finalBgID = downloadImage(CONFIG.URL_BG, "whanz_bg.jpg")
pcall(function() local old = playerGui:FindFirstChild("WhanzHubUI") if old then old:Destroy() end end)

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "WhanzHubUI"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = CONFIG.SizeNormal
mainFrame.Position = CONFIG.StartPosition
mainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.ClipsDescendants = true
mainFrame.Parent = screenGui
local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 10); corner.Parent = mainFrame

local bgImage = Instance.new("ImageLabel")
bgImage.Name = "Background"
bgImage.Size = UDim2.new(1, 0, 1, 0)
bgImage.BackgroundTransparency = 1
bgImage.Image = finalBgID
bgImage.ScaleType = Enum.ScaleType.Crop
bgImage.ZIndex = 0
bgImage.Parent = mainFrame

local overlay = Instance.new("Frame")
overlay.Name = "Overlay"
overlay.Size = UDim2.new(1, 0, 1, 0)
overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
overlay.BackgroundTransparency = 0.6
overlay.BorderSizePixel = 0
overlay.ZIndex = 1
overlay.Parent = mainFrame

local headerFrame = Instance.new("Frame")
headerFrame.Name = "HeaderFrame"
headerFrame.Size = UDim2.new(1, 0, 0, 50)
headerFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
headerFrame.BackgroundTransparency = 0.3
headerFrame.BorderSizePixel = 0
headerFrame.ZIndex = 2
headerFrame.Active = true
headerFrame.Parent = mainFrame

local divider = Instance.new("Frame")
divider.Size = UDim2.new(1, 0, 0, 2)
divider.Position = UDim2.new(0, 0, 1, -2)
divider.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
divider.BorderSizePixel = 0
divider.ZIndex = 3
divider.Parent = headerFrame

local titleText = Instance.new("TextLabel")
titleText.Size = UDim2.new(1, -80, 1, 0)
titleText.Position = UDim2.new(0, 15, 0, 0)
titleText.BackgroundTransparency = 1
titleText.Text = CONFIG.HubName .. CONFIG.GameName -- Jadi: Whanz Hub | Break And Steal And Egg
titleText.TextColor3 = Color3.fromRGB(255, 255, 255)
titleText.Font = Enum.Font.GothamBold
titleText.TextSize = 15 -- Dikecilin dikit biar muat (tadi 18, sekarang teks lebih panjang)
titleText.TextXAlignment = Enum.TextXAlignment.Left
titleText.TextScaled = true -- Biar kalo kepanjangan, dia ngecilin sendiri, ga kepotong
titleText.ZIndex = 3
titleText.Parent = headerFrame

local statusLabel = Instance.new("TextLabel")
statusLabel.Name = "AutoFarmStatus"
statusLabel.Size = UDim2.new(1, -20, 0, 14)
statusLabel.Position = UDim2.new(0, 10, 1, -16)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Auto Farm: OFF"
statusLabel.TextColor3 = Color3.fromRGB(170, 170, 170)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 11
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.ZIndex = 3
statusLabel.Parent = headerFrame

local sidebarFrame = Instance.new("ScrollingFrame")
sidebarFrame.Name = "Sidebar"
sidebarFrame.Size = UDim2.new(0.2, 0, 1, -60)
sidebarFrame.Position = UDim2.new(0, 10, 0, 55)
sidebarFrame.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
sidebarFrame.BackgroundTransparency = 0.4
sidebarFrame.BorderSizePixel = 0
sidebarFrame.ScrollBarThickness = 3
sidebarFrame.ZIndex = 2
sidebarFrame.CanvasSize = UDim2.new(0, 0, 0, 40)
sidebarFrame.Parent = mainFrame
local sidebarCorner = Instance.new("UICorner"); sidebarCorner.CornerRadius = UDim.new(0, 6); sidebarCorner.Parent = sidebarFrame
local sidebarLayout = Instance.new("UIListLayout"); sidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder; sidebarLayout.Padding = UDim.new(0, 5); sidebarLayout.Parent = sidebarFrame
local sidebarPadding = Instance.new("UIPadding"); sidebarPadding.PaddingTop = UDim.new(0, 5); sidebarPadding.PaddingLeft = UDim.new(0, 5); sidebarPadding.PaddingRight = UDim.new(0, 5); sidebarPadding.PaddingBottom = UDim.new(0, 5); sidebarPadding.Parent = sidebarFrame

-- FIX V45: Content GA PAKE AutomaticCanvasSize lagi. CanvasSize di-update manual tiap buka/tutup, jadi buka pertama ga numpuk.
local contentFrame = Instance.new("ScrollingFrame")
contentFrame.Name = "Content"
contentFrame.Size = UDim2.new(1, -110, 1, -60)
contentFrame.Position = UDim2.new(0, 100, 0, 55)
contentFrame.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
contentFrame.BackgroundTransparency = 0.4
contentFrame.BorderSizePixel = 0
contentFrame.ScrollBarThickness = 4
contentFrame.ZIndex = 2
contentFrame.AutomaticCanvasSize = Enum.AutomaticSize.None -- MATIIN auto, biar ga numpuk pas pertama buka
contentFrame.CanvasSize = UDim2.new(0, 0, 0, 50)
contentFrame.ScrollingDirection = Enum.ScrollingDirection.Y
contentFrame.Parent = mainFrame
local contentCorner = Instance.new("UICorner"); contentCorner.CornerRadius = UDim.new(0, 6); contentCorner.Parent = contentFrame
local contentPadding = Instance.new("UIPadding")
contentPadding.PaddingTop = UDim.new(0, 5)
contentPadding.PaddingLeft = UDim.new(0, 5)
contentPadding.PaddingRight = UDim.new(0, 5)
contentPadding.PaddingBottom = UDim.new(0, 5)
contentPadding.Parent = contentFrame

local function createHeaderButton(text, color, xPos, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 28, 0, 28)
    btn.Position = UDim2.new(1, xPos, 0, 11)
    btn.BackgroundColor3 = color
    btn.Text = text
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 16
    btn.ZIndex = 4
    btn.AutoButtonColor = false
    btn.Parent = headerFrame
    local btnCorner = Instance.new("UICorner"); btnCorner.CornerRadius = UDim.new(1, 0); btnCorner.Parent = btn
    btn.MouseButton1Click:Connect(function()
        if wasDragging() then return end
        if not canToggleNow() then return end
        callback()
    end)
    return btn
end
local btnClose = createHeaderButton("X", Color3.fromRGB(230, 60, 60), -34, function() screenGui:Destroy() end)
local btnMin = createHeaderButton("-", Color3.fromRGB(240, 180, 50), -68, function() end)

local logoMin = Instance.new("ImageButton")
logoMin.Name = "LogoMinimize"
logoMin.Size = UDim2.new(1, 0, 1, 0)
logoMin.BackgroundTransparency = 1
logoMin.Image = finalLogoID
logoMin.ScaleType = Enum.ScaleType.Fit
logoMin.ZIndex = 5
logoMin.Visible = false
logoMin.Parent = mainFrame

-- FIX V45: Drag CUMAN di Header + Logo. JANGAN di bgImage / Content / Filter / Break, biar scroll-nya jalan.
local function makeDraggable(dragHandle)
	local dragging = false
	local dragInput = nil
	local dragStart = nil
	local startPos = nil
	dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			guiDragging = true
			guiDragMoved = false
			dragStart = input.Position
			startPos = mainFrame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					guiDragging = false
					task.delay(0.15, function() guiDragMoved = false end)
				end
			end)
		end
	end)
	dragHandle.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input == dragInput and dragging then
			local delta = input.Position - dragStart
			if delta.Magnitude > 20 then
				guiDragMoved = true
				mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			end
		end
	end)
end
makeDraggable(headerFrame)
makeDraggable(logoMin)
-- JANGAN makeDraggable(bgImage) lagi! Itu yang bikin scroll Filter / Area gabisa di-scroll, karena ke-tangkep jadi drag GUI.

local isMinimized = false
local function setMinimized(state)
    isMinimized = state
    if isMinimized then
        bgImage.Visible = false
        overlay.Visible = false
        headerFrame.Visible = false
        sidebarFrame.Visible = false
        contentFrame.Visible = false
        logoMin.Visible = true
        TweenService:Create(mainFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {Size = CONFIG.SizeMinimize}):Play()
    else
        TweenService:Create(mainFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {Size = CONFIG.SizeNormal}):Play()
        task.delay(0.12, function()
            bgImage.Visible = true
            overlay.Visible = true
            headerFrame.Visible = true
            sidebarFrame.Visible = true
            contentFrame.Visible = true
            logoMin.Visible = false
        end)
    end
end
btnMin.MouseButton1Click:Connect(function() if wasDragging() then return end setMinimized(true) end)
logoMin.MouseButton1Click:Connect(function()
	if wasDragging() then return end
	if not canToggleNow() then return end
	setMinimized(false)
end)

-- ===== TAB CUMAN 1: AUTO FARM =====
-- FIX: Page pake Frame biasa + posisi manual (Y), bukan AutomaticSize + UIListLayout yang bikin numpuk pas pertama buka.
-- Semua anak Page diatur Y-nya manual lewat fungsi layoutPage(), jadi urutannya selalu bener dari pertama buka.
local autoFarmPage = Instance.new("Frame")
autoFarmPage.Name = "Page_AutoFarm"
autoFarmPage.Size = UDim2.new(1, 0, 1, 0)
autoFarmPage.BackgroundTransparency = 1
autoFarmPage.Visible = true
autoFarmPage.Parent = contentFrame
-- Page ga pake UIListLayout lagi, biar ga numpuk. Posisi Y diatur manual di layoutPage() di bawah.

local autoFarmTabBtn = Instance.new("TextButton")
autoFarmTabBtn.Size = UDim2.new(1, 0, 0, 30)
autoFarmTabBtn.BackgroundColor3 = Color3.fromRGB(0, 120, 255)
autoFarmTabBtn.Text = "Auto Farm"
autoFarmTabBtn.TextColor3 = Color3.new(1, 1, 1)
autoFarmTabBtn.Font = Enum.Font.Gotham
autoFarmTabBtn.TextSize = 14
autoFarmTabBtn.AutoButtonColor = false
autoFarmTabBtn.Parent = sidebarFrame
autoFarmTabBtn.MouseButton1Click:Connect(function()
	if wasDragging() then return end
	if not canToggleNow() then return end
	autoFarmPage.Visible = true
	contentFrame.CanvasPosition = Vector2.new(0, 0)
end)

-- ===== AUTO FARM LOGIC (V39) =====
local selectedBreakAreas = {}
local selectedBankRarity = {Celestial=true, Secret=true, Cosmic=true, Divine=true, Inferno=true, Void=true}
local farmMode = "OFF"
local stopFlag = false
local batSpamming = false
local lastTP = 0
local function getHRP() return player.Character and player.Character:FindFirstChild("HumanoidRootPart") end
local function getHum() return player.Character and player.Character:FindFirstChildOfClass("Humanoid") end
local function setStatus(t) statusLabel.Text = "Auto Farm: "..t print("[WHANZ] "..t) end
local function waitCheck(t) local e = 0; while e < t do if stopFlag then return false end task.wait(0.05) e += 0.05 end; return true end
local function tpInstant(pos)
	local char = player.Character; if not char then return end
	local hrp = getHRP(); if not hrp then return end
	hrp.Anchored = false
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	local _, yaw, _ = hrp.CFrame:ToOrientation()
	pcall(function() char:PivotTo(CFrame.new(pos) * CFrame.Angles(0, yaw, 0)) end)
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	lastTP = tick()
end
local function safeTP(pos)
	local now = tick()
	local wt = 0.25 - (now - lastTP)
	if wt > 0 then task.wait(wt) end
	tpInstant(pos)
	task.wait(0.08)
end
local function doJumpOnTreadmill()
	local hum = getHum(); if not hum then return false end
	setStatus("Loncat PAS DI TREADMILL...")
	pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false) end)
	pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false) end)
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
	task.wait(0.05); pcall(function() hum.Jump = true end)
	local st = tick()
	local jumped = false
	while tick() - st < 1 do
		if hum:GetState() == Enum.HumanoidStateType.Jumping or hum:GetState() == Enum.HumanoidStateType.Freefall then jumped = true break end
		task.wait(0.03)
	end
	if jumped then task.wait(0.6) else task.wait(0.3) end
	return true
end
local function travelTo(targetPos, label)
	if (targetPos - KORD_TREADMILL).Magnitude < 5 then safeTP(targetPos) return true end
	safeTP(KORD_TREADMILL); if stopFlag then return false end
	if not waitCheck(1) then return false end
	doJumpOnTreadmill(); if stopFlag then return false end
	safeTP(targetPos)
	return not stopFlag
end
local function findGuardForAnimal(animalInfo)
	local targetZoneId = nil
	local targetArea = animalInfo.Area
	if animalInfo.Zone and ZONE_DATA[animalInfo.Zone] then targetZoneId = animalInfo.Zone; targetArea = ZONE_DATA[animalInfo.Zone].Area end
	if not targetZoneId and animalInfo.Zone and AREA_TO_ZONE[animalInfo.Zone] then targetZoneId = AREA_TO_ZONE[animalInfo.Zone]; targetArea = animalInfo.Zone end
	if not targetZoneId and animalInfo.Area and AREA_TO_ZONE[animalInfo.Area] then targetZoneId = AREA_TO_ZONE[animalInfo.Area] end
	local zb = Workspace:FindFirstChild("Build") and Workspace.Build:FindFirstChild("ZoneBuilds")
	local candidates = {}
	local function isGuardName(n)
		if n:find("guard") then return true end
		if n:find("guardian") then return true end
		if n:find("warden") then return true end
		if n:find("protector") then return true end
		if n:find("security") then return true end
		if n:find("sentry") then return true end
		if n:find("police") then return true end
		if n:find("knight") then return true end
		if n:find("sentinel") then return true end
		return false
	end
	if zb and targetZoneId then
		local zoneFolder = zb:FindFirstChild(targetZoneId)
		if zoneFolder then
			for _, obj in ipairs(zoneFolder:GetDescendants()) do
				if obj:IsA("Model") and isGuardName(obj.Name:lower()) then
					local pp = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
					if pp then table.insert(candidates, {Part=pp, Pos=pp.Position, Dist=(pp.Position - animalInfo.Pos).Magnitude, Name=obj.Name}) end
				end
				if obj:IsA("Humanoid") and obj.Parent and obj.Parent:IsA("Model") then
					local isPlayerChar = false
					for _, p in ipairs(Players:GetPlayers()) do if p.Character == obj.Parent then isPlayerChar = true break end end
					if not isPlayerChar and isGuardName(obj.Parent.Name:lower()) then
						local pp = obj.Parent:FindFirstChild("HumanoidRootPart")
						if pp then table.insert(candidates, {Part=pp, Pos=pp.Position, Dist=(pp.Position - animalInfo.Pos).Magnitude, Name=obj.Parent.Name}) end
					end
				end
			end
		end
	end
	if #candidates == 0 then
		for _, obj in ipairs(Workspace:GetDescendants()) do
			if obj:IsA("Model") and isGuardName(obj.Name:lower()) then
				local pp = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
				if pp then local d = (pp.Position - animalInfo.Pos).Magnitude if d < 150 then table.insert(candidates, {Part=pp, Pos=pp.Position, Dist=d, Name=obj.Name}) end end
			end
		end
	end
	if #candidates == 0 then return nil, nil, targetArea end
	table.sort(candidates, function(a,b) return a.Dist < b.Dist end)
	return candidates[1].Part, candidates[1], targetArea
end
local function getTool(name)
	if player.Character then local t = player.Character:FindFirstChild(name) if t then return t end end
	local bp = player:FindFirstChild("Backpack"); if bp then local t = bp:FindFirstChild(name) if t then return t end end
	return nil
end
local function equipTool(name)
	local hum = getHum(); if not hum then return nil end
	local tool = getTool(name)
	if tool and tool.Parent ~= player.Character then pcall(function() hum:EquipTool(tool) end) end
	if player.Character then return player.Character:FindFirstChild(name) end
	return tool
end
local function getBatTool() return equipTool("Bat") end
local function getPickaxeTool() return equipTool("Pickaxe") end
local function getNearbyPlayers(radius)
	local hrp = getHRP(); if not hrp then return {} end
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and p.Character then
			local thrp = p.Character:FindFirstChild("HumanoidRootPart")
			local hum = p.Character:FindFirstChildOfClass("Humanoid")
			if thrp and hum and hum.Health > 0 then local d = (thrp.Position - hrp.Position).Magnitude if d <= (radius or 20) then table.insert(list, {Player=p, Char=p.Character, HRP=thrp, Hum=hum, Dist=d}) end end
		end
	end
	table.sort(list, function(a,b) return a.Dist < b.Dist end)
	return list
end
local function fireBatHit(info)
	if not BatHitRequest then return end
	pcall(function() BatHitRequest:FireServer(info.Player) end)
	pcall(function() BatHitRequest:FireServer(info.Char) end)
	pcall(function() BatHitRequest:FireServer(info.Hum) end)
	pcall(function() BatHitRequest:FireServer(info.HRP) end)
end
local function swingBatOnce()
	local tool = getBatTool(); if tool then pcall(function() tool:Activate() end) end
	for _, info in ipairs(getNearbyPlayers(25)) do fireBatHit(info) end
end
local function startBatSpam()
	if batSpamming then return end; batSpamming = true
	task.spawn(function() while batSpamming and not stopFlag do swingBatOnce() task.wait(0.15) end end)
end
local function stopBatSpam() batSpamming = false end
local function autoDrop() if DropRemote then pcall(function() DropRemote:FireServer() end) end end
local function isBreakAreaSelected(areaName)
	local c = 0; for _ in pairs(selectedBreakAreas) do c += 1 end
	if c == 0 then return true end
	return selectedBreakAreas[areaName] == true
end
local function isBankRaritySelected(rarityName)
	local norm = normalizeRarity(rarityName)
	if not norm then return false end
	local c = 0; for _ in pairs(selectedBankRarity) do c += 1 end
	if c == 0 then return true end
	return selectedBankRarity[norm] == true
end
local function getBreakAreasText()
	local list = {}; for a,_ in pairs(selectedBreakAreas) do table.insert(list, a) end
	if #list == 0 then return "All" end
	table.sort(list); return table.concat(list, ", ")
end
local function getBankRarityText()
	local list = {}; for r,_ in pairs(selectedBankRarity) do table.insert(list, r) end
	if #list == 0 then return "All" end
	table.sort(list); return table.concat(list, ", ")
end
local function isEggBroken(eggInfo)
	if not eggInfo.Model then return true end
	if not eggInfo.Model.Parent then return true end
	local ok, b1 = pcall(function() return eggInfo.Model:GetAttribute("Broken") end)
	if ok and b1 == true then return true end
	if eggInfo.Part then
		local ok2, b2 = pcall(function() return eggInfo.Part:GetAttribute("Broken") end)
		if ok2 and b2 == true then return true end
		local ok3, h = pcall(function() return eggInfo.Part:GetAttribute("Health") end)
		if ok3 and h and h <= 0 then return true end
		if not eggInfo.Part.Parent then return true end
	end
	return false
end
local function getEggNumber(n) return tonumber(n:match("^(%d+)%s*:")) or 0 end
local function scanEggsRaw(areaName)
	local raw = {}
	local zb = Workspace:FindFirstChild("Build") and Workspace.Build:FindFirstChild("ZoneBuilds")
	if not zb then return raw end
	for _, zone in ipairs(zb:GetChildren()) do
		local zoneArea = ZONE_DATA[zone.Name] and ZONE_DATA[zone.Name].Area or nil
		if zoneArea ~= nil and zoneArea == areaName then
			local eggsFolder = zone:FindFirstChild("Eggs") or zone
			for _, eggModel in ipairs(eggsFolder:GetChildren()) do
				if not eggModel.Name:lower():find("nest") then
					local eggPart = nil
					local eggName = eggModel:GetAttribute("EggInfoName") or eggModel:GetAttribute("Name") or eggModel.Name
					local broken = eggModel:GetAttribute("Broken")
					local health = eggModel:GetAttribute("Health")
					for _, d in ipairs(eggModel:GetDescendants()) do
						if d:IsA("BasePart") then
							local r = d:GetAttribute("EggInfoRarity") or d:GetAttribute("Rarity")
							if r then eggPart = d; eggName = d:GetAttribute("EggInfoName") or eggName; broken = d:GetAttribute("Broken"); health = d:GetAttribute("Health"); break end
						end
					end
					if not eggPart then eggPart = eggModel.PrimaryPart or eggModel:FindFirstChildWhichIsA("BasePart") end
					if eggPart and broken ~= true and not (health and health <= 0) then
						local luck = 0; pcall(function() luck = eggModel:GetAttribute("Luck") or eggPart:GetAttribute("Luck") or 0 end)
						table.insert(raw, {Model=eggModel, Part=eggPart, Pos=eggPart.Position, Name=eggName, Zone=zone.Name, Area=zoneArea, EggNum=getEggNumber(eggName), Luck=tonumber(luck) or 0})
					end
				end
			end
		end
	end
	return raw
end
local function getEggsInArea(areaName)
	local raw = scanEggsRaw(areaName)
	if #raw == 0 then return {} end
	local hrp = getHRP()
	table.sort(raw, function(a,b)
		if a.EggNum ~= b.EggNum then return a.EggNum > b.EggNum end
		if a.Luck ~= b.Luck then return a.Luck > b.Luck end
		if hrp then return (a.Pos-hrp.Position).Magnitude < (b.Pos-hrp.Position).Magnitude end
		return false
	end)
	return raw
end
local function getAllAreasWithEggs()
	local areas = {}
	for _, area in ipairs(AREA_LIST) do
		if isBreakAreaSelected(area) then local eggs = getEggsInArea(area) if #eggs > 0 then table.insert(areas, {Area=area, Eggs=eggs}) end end
	end
	table.sort(areas, function(a,b) return (a.Eggs[1].EggNum or 0) > (b.Eggs[1].EggNum or 0) end)
	return areas
end
local function breakEggSafe(eggInfo)
	if isEggBroken(eggInfo) then return true end
	setStatus("Break ["..eggInfo.Area.." | Luck "..eggInfo.EggNum.."]: "..eggInfo.Name)
	safeTP(eggInfo.Pos + Vector3.new(0, 3, 0))
	local pick = getPickaxeTool()
	local brokenFlag = false
	local c1, c2
	pcall(function() c1 = eggInfo.Model:GetAttributeChangedSignal("Broken"):Connect(function() if eggInfo.Model:GetAttribute("Broken") == true then brokenFlag = true end end) end)
	pcall(function() if eggInfo.Part then c2 = eggInfo.Part:GetAttributeChangedSignal("Broken"):Connect(function() if eggInfo.Part:GetAttribute("Broken") == true then brokenFlag = true end end) end end)
	local start = tick()
	local result = false
	while not stopFlag and tick() - start < 5 do
		if brokenFlag or isEggBroken(eggInfo) then result = true break end
		if pick then pcall(function() pick:Activate() end) end
		if EggHitRequest then pcall(function() EggHitRequest:FireServer(eggInfo.Model) end) pcall(function() EggHitRequest:FireServer(eggInfo.Part) end) end
		if MasterySwing then pcall(function() MasterySwing:FireServer() end) end
		task.wait(0.1)
		if brokenFlag or isEggBroken(eggInfo) then result = true break end
	end
	pcall(function() if c1 then c1:Disconnect() end end); pcall(function() if c2 then c2:Disconnect() end end)
	if not result then result = isEggBroken(eggInfo) end
	return result
end
local function breakAreaFully(areaName)
	local firstEggs = getEggsInArea(areaName)
	if #firstEggs == 0 then setStatus("0 Egg di "..areaName) task.wait(1) return end
	setStatus("Masuk "..areaName.." - "..#firstEggs.." Egg")
	if not travelTo(firstEggs[1].Pos + Vector3.new(0, 3, 0), "TP "..areaName) then return end
	while not stopFlag and (farmMode == "BREAK" or farmMode == "AUTO") do
		local eggs = getEggsInArea(areaName)
		if #eggs == 0 then setStatus("Egg di "..areaName.." abis!") break end
		if eggs[1].Area ~= areaName then break end
		local ok = breakEggSafe(eggs[1])
		task.wait(0.2)
		if not ok then task.wait(0.2) end
		if not isBreakAreaSelected(areaName) then break end
	end
end
local function getAnimalRarity(animal)
	for k, v in pairs(animal:GetAttributes()) do
		if k:lower():find("rarity") then local n = normalizeRarity(v) if n then return n end end
	end
	for _, d in ipairs(animal:GetDescendants()) do
		if d:IsA("StringValue") and d.Name:lower():find("rarity") then local n = normalizeRarity(d.Value) if n then return n end end
	end
	for _, key in ipairs({"AnimalName","Name","EggInfoName","DisplayName"}) do
		local ok, v = pcall(function() return animal:GetAttribute(key) end)
		if ok and v then local n = normalizeRarity(v) if n then return n end end
	end
	local n2 = normalizeRarity(animal.Name)
	if n2 then return n2 end
	return nil
end
local function getAnimalArea(animal)
	for _, key in ipairs({"ZoneId","Zone","ZoneName","Area","AreaName"}) do
		local ok, v = pcall(function() return animal:GetAttribute(key) end)
		if ok and v then
			local s = tostring(v)
			if ZONE_DATA[s] then return ZONE_DATA[s].Area, s end
			if AREA_TO_ZONE[s] then return s, s end
			for zid, d in pairs(ZONE_DATA) do if s:lower() == zid:lower() then return d.Area, s end end
		end
	end
	return nil, nil
end
local function getAnimalsToBank()
	local list = {}
	local ap = Workspace:FindFirstChild("AnimalPickups")
	if ap then for _, a in ipairs(ap:GetChildren()) do table.insert(list, a) end end
	local out = {}
	for _, animal in ipairs(list) do
		local rarity = getAnimalRarity(animal)
		local area, zoneRaw = getAnimalArea(animal)
		if rarity and isBankRaritySelected(rarity) then
			local pp = animal.PrimaryPart or animal:FindFirstChildWhichIsA("BasePart")
			if pp then
				local zoneId = zoneRaw or animal:GetAttribute("ZoneId") or animal:GetAttribute("Zone") or "?"
				table.insert(out, {Model=animal, Pos=pp.Position, Rarity=rarity, Name=animal:GetAttribute("AnimalName") or animal:GetAttribute("Name") or animal.Name, Zone=zoneId, ZoneId=zoneId, Area=area, RarityRank=RARITY_RANK[rarity] or 0, Weight=animal:GetAttribute("WeightKg") or animal:GetAttribute("Weight") or 0})
			end
		end
	end
	table.sort(out, function(a,b) if a.RarityRank ~= b.RarityRank then return a.RarityRank > b.RarityRank end return a.Weight > b.Weight end)
	return out
end
local function isActuallyCarrying(animalInfo)
	local model = animalInfo.Model
	if not model then return true end
	if model.Parent ~= Workspace:FindFirstChild("AnimalPickups") then
		local hrp = getHRP()
		if hrp then
			local pp = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
			if pp and (pp.Position - hrp.Position).Magnitude < 6 then return true end
		end
		if model.Parent == player.Character then return true end
		if not model.Parent then return true end
	end
	if player.Character then
		for _, t in ipairs(player.Character:GetChildren()) do if t:IsA("Tool") then return true end end
		for _, d in ipairs(player.Character:GetDescendants()) do
			if d:IsA("Weld") or d:IsA("Motor6D") or d:IsA("WeldConstraint") then
				if d.Part0 == model.PrimaryPart or d.Part1 == model.PrimaryPart then return true end
			end
		end
	end
	local ok, v = pcall(function() return player:GetAttribute("Carrying") or (player.Character and player.Character:GetAttribute("Carrying")) end)
	if ok and v then return true end
	return false
end
local function doGrabOnce(animalInfo)
	local model = animalInfo.Model
	if not model then return end
	local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	local currentPos = part and part.Position or animalInfo.Pos
	if CarryRemote then
		if CarryRemote:IsA("RemoteEvent") then
			pcall(function() CarryRemote:FireServer(model) end)
			pcall(function() CarryRemote:FireServer(part) end)
			pcall(function() CarryRemote:FireServer(model, part) end)
			pcall(function() CarryRemote:FireServer(part, model) end)
			pcall(function() CarryRemote:FireServer(currentPos) end)
			pcall(function() CarryRemote:FireServer(model, "Pickup") end)
		else
			pcall(function() CarryRemote:InvokeServer(model) end)
			pcall(function() CarryRemote:InvokeServer(part) end)
		end
	end
	if StealPromptRemote and StealPromptRemote:IsA("RemoteEvent") then
		pcall(function() StealPromptRemote:FireServer(model) end)
		pcall(function() StealPromptRemote:FireServer(part) end)
	end
	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("ProximityPrompt") and obj.Enabled then
			local parent = obj.Parent
			local pos = nil
			if parent and parent:IsA("BasePart") then pos = parent.Position
			elseif parent and parent:IsA("Attachment") then pos = parent.WorldPosition end
			if pos and (pos - currentPos).Magnitude < 15 then
				if fireproximityprompt then pcall(function() fireproximityprompt(obj) end) end
			end
		end
	end
	if model then
		for _, obj in ipairs(model:GetDescendants()) do
			if obj:IsA("ProximityPrompt") and obj.Enabled then
				if fireproximityprompt then pcall(function() fireproximityprompt(obj) end) end
			end
		end
	end
end
local function bankOneAnimal(animalInfo)
	setStatus("Bank: "..animalInfo.Name.." ["..animalInfo.Rarity.." | "..tostring(animalInfo.Area or animalInfo.Zone).."]")
	setStatus("TP Treadmill...")
	safeTP(KORD_TREADMILL)
	if stopFlag then return false end
	if not waitCheck(1) then return false end
	doJumpOnTreadmill()
	if stopFlag then return false end
	setStatus("TP Hewan...")
	safeTP(animalInfo.Pos + Vector3.new(0, 2, 0))
	task.wait(0.3)
	if stopFlag then return false end
	setStatus("Grab Hewan...")
	for i = 1, 3 do
		if stopFlag then return false end
		doGrabOnce(animalInfo)
		task.wait(0.25)
		if isActuallyCarrying(animalInfo) then setStatus("Grab BERHASIL") break end
	end
	setStatus("TP Guard Cepet...")
	local guardPart, guardInfo, guardArea = findGuardForAnimal(animalInfo)
	if guardPart then
		local guardPos = guardPart.Position
		local toAnimal = animalInfo.Pos - guardPos
		local dir = toAnimal.Magnitude > 0.1 and toAnimal.Unit or Vector3.new(0, 0, 1)
		local targetGuardPos = guardPos + dir * 4
		setStatus("TP Guard -> "..guardInfo.Name.."...")
		tpInstant(targetGuardPos)
	else
		setStatus("Guard GA KETEMU, Anchor di tempat (BUKAN Plot)...")
	end
	if stopFlag then return false end
	setStatus("Anchor Badan 1 Detik...")
	local hrp = getHRP()
	if hrp then
		hrp.Anchored = true
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		local anchorStart = tick()
		while tick() - anchorStart < 1 do
			if stopFlag then break end
			hrp.Anchored = true
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			task.wait(0.05)
		end
		hrp.Anchored = false
		setStatus("Anchor Selesai 1 Detik...")
	else
		if not waitCheck(1) then return false end
	end
	if stopFlag then return false end
	setStatus("TP Instant Kord2...")
	tpInstant(KORD2)
	task.wait(0.15)
	autoDrop()
	setStatus("Bank DONE: "..animalInfo.Name.." ["..animalInfo.Rarity.."]")
	return true
end
local function runBreakOnly()
	setStatus("BREAK ONLY - Area: "..getBreakAreasText())
	while not stopFlag and farmMode == "BREAK" do
		local areas = getAllAreasWithEggs()
		if #areas == 0 then setStatus("Ga ada Egg: "..getBreakAreasText()) task.wait(2)
		else breakAreaFully(areas[1].Area) end
	end
end
local function runBankOnly()
	setStatus("BANK ONLY - Rarity: "..getBankRarityText())
	while not stopFlag and farmMode == "BANK" do
		local animals = getAnimalsToBank()
		if #animals == 0 then setStatus("Ga ada Hewan: "..getBankRarityText()) task.wait(2)
		else bankOneAnimal(animals[1]) end
	end
end
local function runAutoFarm()
	while not stopFlag and farmMode == "AUTO" do
		local animals = getAnimalsToBank()
		if #animals > 0 then bankOneAnimal(animals[1])
		else local areas = getAllAreasWithEggs() if #areas > 0 then breakAreaFully(areas[1].Area) else setStatus("Ga ada Egg/Hewan") task.wait(2) end end
	end
end
local modeToggles = {}
local function stopAllModes()
	farmMode = "OFF"; stopFlag = true; stopBatSpam()
	for _, t in pairs(modeToggles) do t.set(false) end
	setStatus("OFF")
	task.wait(0.3); stopFlag = false
end
local function setMode(mode)
	if farmMode == mode then stopAllModes() return end
	stopAllModes()
	farmMode = mode; stopFlag = false
	if modeToggles[mode] then modeToggles[mode].set(true) end
	setStatus(mode.." RUNNING...")
	if mode == "BREAK" then task.spawn(runBreakOnly)
	elseif mode == "BANK" then task.spawn(runBankOnly)
	elseif mode == "AUTO" then task.spawn(runAutoFarm) end
end
player.CharacterAdded:Connect(function() task.wait(0.5); stopBatSpam(); farmMode = "OFF"; for _, t in pairs(modeToggles) do t.set(false) end; setStatus("Respawned - Pilih mode lagi") end)

-- ===== UI BUILDER V45 - LAYOUT MANUAL, GA NUMPUK, BISA SCROLL, MODE DIPISAH =====
local function createSmallToggle(parent, initial, onChange)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 24, 0, 24)
	btn.BackgroundColor3 = initial and Color3.fromRGB(0, 170, 0) or Color3.fromRGB(60, 60, 60)
	btn.Text = initial and "✓" or ""
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 14
	btn.ZIndex = 3
	btn.AutoButtonColor = false
	btn.Parent = parent
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 4); c.Parent = btn
	local state = initial
	local function set(v)
		state = v
		btn.BackgroundColor3 = v and Color3.fromRGB(0, 170, 0) or Color3.fromRGB(60, 60, 60)
		btn.Text = v and "✓" or ""
	end
	btn.MouseButton1Click:Connect(function()
		if wasDragging() then return end
		if not canToggleNow() then return end
		set(not state)
		if onChange then onChange(state) end
	end)
	return {button = btn, set = set, get = function() return state end}
end
local function createWideHeader(parent, titleText, defaultOpen)
	local header = Instance.new("TextButton")
	header.Size = UDim2.new(1, 0, 0, 34)
	header.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	header.TextColor3 = Color3.new(1, 1, 1)
	header.Text = ""
	header.Font = Enum.Font.GothamBold
	header.TextSize = 14
	header.ZIndex = 2
	header.AutoButtonColor = false
	header.Parent = parent
	local hCorner = Instance.new("UICorner"); hCorner.CornerRadius = UDim.new(0, 6); hCorner.Parent = header
	local arrow = Instance.new("TextLabel")
	arrow.Size = UDim2.new(0, 24, 1, 0)
	arrow.Position = UDim2.new(0, 6, 0, 0)
	arrow.BackgroundTransparency = 1
	arrow.Text = defaultOpen and "v" or ">"
	arrow.TextColor3 = Color3.new(1, 1, 1)
	arrow.Font = Enum.Font.GothamBold
	arrow.TextSize = 14
	arrow.ZIndex = 3
	arrow.Parent = header
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -40, 1, 0)
	label.Position = UDim2.new(0, 32, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = titleText
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 14
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = 3
	label.Parent = header
	return header, arrow
end
-- FIX: Filter / Break body jadi ScrollingFrame yang BISA DI-SCROLL. Active = true, ga ke-tangkep drag GUI lagi.
local function createSmallScrollBody(parent)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, 0, 0, 110)
	scroll.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 5
	scroll.ScrollBarImageColor3 = Color3.fromRGB(100, 100, 100)
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y -- Canvas di dalem scroll yang auto, frame-nya tetep 110px
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ClipsDescendants = true
	scroll.Active = true -- PENTING: Biar scroll-nya ke-tangkep, bukan drag GUI
	scroll.Parent = parent
	local sCorner = Instance.new("UICorner"); sCorner.CornerRadius = UDim.new(0, 6); sCorner.Parent = scroll
	local sLayout = Instance.new("UIListLayout")
	sLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sLayout.Padding = UDim.new(0, 4)
	sLayout.FillDirection = Enum.FillDirection.Vertical
	sLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	sLayout.Parent = scroll
	local sPad = Instance.new("UIPadding")
	sPad.PaddingTop = UDim.new(0, 4)
	sPad.PaddingLeft = UDim.new(0, 4)
	sPad.PaddingRight = UDim.new(0, 4)
	sPad.PaddingBottom = UDim.new(0, 4)
	sPad.Parent = scroll
	return scroll
end
local function createToggleRow(parent, labelText, initial, onChange, layoutOrder)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 26)
	row.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
	row.BorderSizePixel = 0
	row.LayoutOrder = layoutOrder or 0
	row.Parent = parent
	local rCorner = Instance.new("UICorner"); rCorner.CornerRadius = UDim.new(0, 4); rCorner.Parent = row
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -40, 1, 0)
	label.Position = UDim2.new(0, 8, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = labelText
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.Gotham
	label.TextSize = 13
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = 2
	label.Parent = row
	local toggle = createSmallToggle(row, initial, onChange)
	toggle.button.Position = UDim2.new(1, -30, 0.5, -12)
	return {row = row, toggle = toggle}
end

-- ===== BANGUN UI - LAYOUT MANUAL, URUTAN KAKU =====
-- List semua elemen di Page, urutannya udah dikunci di array ini. layoutPage() yang atur Y-nya satu-satu, jadi ga bisa numpuk / ketuker.
local autoFarmOpen = false
local filterOpen = false
local breakOpen = false

local autoFarmHeader, autoFarmArrow = createWideHeader(autoFarmPage, "Auto Farm", false)
local filterHeader, filterArrow = createWideHeader(autoFarmPage, "Filter by Rarity", false)
local filterBody = createSmallScrollBody(autoFarmPage)
local breakHeader, breakArrow = createWideHeader(autoFarmPage, "Break Zone", false)
local breakBody = createSmallScrollBody(autoFarmPage)

-- FIX: MODE DIPISAH - Ada pemisah + judul MODE sendiri, jadi Break/Bank/Auto ga nyampur sama Filter/Break Zone
local modeSeparator = Instance.new("Frame")
modeSeparator.Size = UDim2.new(1, 0, 0, 2)
modeSeparator.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
modeSeparator.BorderSizePixel = 0
modeSeparator.Parent = autoFarmPage
local modeTitle = Instance.new("TextLabel")
modeTitle.Size = UDim2.new(1, 0, 0, 20)
modeTitle.BackgroundTransparency = 1
modeTitle.Text = "— MODE —"
modeTitle.TextColor3 = Color3.fromRGB(200, 200, 200)
modeTitle.Font = Enum.Font.GothamBold
modeTitle.TextSize = 12
modeTitle.TextXAlignment = Enum.TextXAlignment.Center
modeTitle.Parent = autoFarmPage

local modeRows = {}
local function createModeRow(labelText, modeName)
	local rowData = createToggleRow(autoFarmPage, labelText, false, function(on)
		if on then setMode(modeName) else if farmMode == modeName then stopAllModes() end end
	end, 0)
	rowData.row.Size = UDim2.new(1, 0, 0, 30) -- Mode row lebih gede dikit biar misah jelas dari Filter/Break
	rowData.row.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
	rowData.row.Visible = false
	table.insert(modeRows, rowData)
	modeToggles[modeName] = rowData.toggle
	return rowData
end
createModeRow("Break Only", "BREAK")
createModeRow("Bank Only", "BANK")
createModeRow("Auto Farm (Break+Bank)", "AUTO")

-- FIX: layoutPage() - Atur Y manual satu-satu dari atas ke bawah, ga pake UIListLayout yang bikin numpuk pas pertama buka.
local function layoutPage()
	local y = 5
	local function place(obj, h)
		if not obj.Visible then return end
		obj.Position = UDim2.new(0, 5, 0, y)
		-- Lebar: Page lebar = Content lebar - padding. Content lebar ~ 380, jadi Page lebar 370.
		-- Kita pake Size yang udah diset, cuman Y-nya yang diatur ulang.
		y = y + h + 5
	end
	place(autoFarmHeader, 34)
	if autoFarmOpen then
		place(filterHeader, 34)
		if filterOpen then place(filterBody, 110) end
		place(breakHeader, 34)
		if breakOpen then place(breakBody, 110) end
		place(modeSeparator, 2)
		place(modeTitle, 20)
		for _, r in ipairs(modeRows) do
			r.row.Visible = true
			place(r.row, 30)
		end
	else
		filterHeader.Visible = false
		filterBody.Visible = false
		breakHeader.Visible = false
		breakBody.Visible = false
		modeSeparator.Visible = false
		modeTitle.Visible = false
		for _, r in ipairs(modeRows) do r.row.Visible = false end
	end
	-- Update CanvasSize Content manual, biar scroll Content-nya pas, ga numpuk / kepotong
	contentFrame.CanvasSize = UDim2.new(0, 0, 0, y + 10)
end
local function refreshAutoFarmVisible()
	filterHeader.Visible = autoFarmOpen
	filterBody.Visible = autoFarmOpen and filterOpen
	breakHeader.Visible = autoFarmOpen
	breakBody.Visible = autoFarmOpen and breakOpen
	modeSeparator.Visible = autoFarmOpen
	modeTitle.Visible = autoFarmOpen
	for _, r in ipairs(modeRows) do r.row.Visible = autoFarmOpen end
	layoutPage()
end
refreshAutoFarmVisible()

autoFarmHeader.MouseButton1Click:Connect(function()
	if wasDragging() then return end
	if not canToggleNow() then return end
	autoFarmOpen = not autoFarmOpen
	autoFarmArrow.Text = autoFarmOpen and "v" or ">"
	refreshAutoFarmVisible()
end)
filterHeader.MouseButton1Click:Connect(function()
	if wasDragging() then return end
	if not autoFarmOpen then return end
	if not canToggleNow() then return end
	filterOpen = not filterOpen
	filterArrow.Text = filterOpen and "v" or ">"
	refreshAutoFarmVisible()
end)
breakHeader.MouseButton1Click:Connect(function()
	if wasDragging() then return end
	if not autoFarmOpen then return end
	if not canToggleNow() then return end
	breakOpen = not breakOpen
	breakArrow.Text = breakOpen and "v" or ">"
	refreshAutoFarmVisible()
end)

for i, rarity in ipairs(RARITY_18) do
	local note = ""
	if rarity == "Primordial" or rarity == "Abyssal" or rarity == "Godly" then note = " (Belom Spawn)" end
	if rarity == "Ethereal" then note = " (Cuman Dreki)" end
	createToggleRow(filterBody, rarity..note, selectedBankRarity[rarity] == true, function(on)
		local norm = normalizeRarity(rarity)
		if on then selectedBankRarity[norm] = true else selectedBankRarity[norm] = nil end
		setStatus("Filter Rarity: "..getBankRarityText())
	end, i)
end
local breakInfo = Instance.new("TextLabel")
breakInfo.Size = UDim2.new(1, 0, 0, 18)
breakInfo.BackgroundTransparency = 1
breakInfo.Text = "Kosong = All Area"
breakInfo.TextColor3 = Color3.fromRGB(170, 170, 170)
breakInfo.Font = Enum.Font.Gotham
breakInfo.TextSize = 11
breakInfo.TextXAlignment = Enum.TextXAlignment.Left
breakInfo.LayoutOrder = 0
breakInfo.Parent = breakBody
for i, area in ipairs(AREA_LIST) do
	createToggleRow(breakBody, area, selectedBreakAreas[area] == true, function(on)
		if on then selectedBreakAreas[area] = true else selectedBreakAreas[area] = nil end
		setStatus("Break Area: "..getBreakAreasText())
	end, i)
end
-- Layout ulang abis semua isi dibuat, biar CanvasSize Filter / Break ke-hitung bener
task.delay(0.1, function() layoutPage() end)
contentFrame.CanvasPosition = Vector2.new(0, 0)
