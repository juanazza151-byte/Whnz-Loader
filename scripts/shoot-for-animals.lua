--[[
    =========================================
         WHANZ HUB | Snipe For Animals
         Auto Snipe + Auto Trainer + Auto Bounty
         (FULL FIX)
    =========================================
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local rs = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

for _, g in ipairs(playerGui:GetChildren()) do
    if g.Name == "WhanzHubUI" then g:Destroy() end
end

-- FIX: forward declaration supaya fungsi di atas bisa akses toggle
local snipeToggle, trainToggle, bountyToggle
local screenGui -- diisi di bawah
local destroyed = false

-- ==========================================
-- KONFIG
-- ==========================================
local CONFIG = {
    URL_LOGO = "https://i.postimg.cc/JnsqdbQb/Logo-W-Putih-dengan-Aksen-Swoosh.png",
    URL_BG   = "https://i.postimg.cc/52j6znNV/1796560196380.jpg",
    FILE_LOGO = "WhanzHub_logo_v3.png",
    FILE_BG   = "WhanzHub_bg_v3.jpg",
    HubName  = "Whanz Hub | ",
    GameName = "Snipe For Animals",
    SizeNormal   = UDim2.new(0, 580, 0, 380),
    SizeMinimize = UDim2.new(0, 64, 0, 64),
    StartPosition = UDim2.new(0.5, -290, 0.5, -190),
    Accent = Color3.fromRGB(120, 110, 255),
}

-- ==========================================
-- IMAGE LOADER
-- ==========================================
local function checkImage(data)
    if type(data) ~= "string" or #data < 100 then return false end
    local b1, b2, b3, b4 = data:byte(1, 4)
    if b1 == 0x89 and b2 == 0x50 and b3 == 0x4E and b4 == 0x47 then return true end
    if b1 == 0xFF and b2 == 0xD8 and b3 == 0xFF then return true end
    return false
end

local function loadImage(url, fileName)
    if not (writefile and isfile and getcustomasset) then return nil end
    local ok, result = pcall(function()
        if isfile(fileName) then
            local cached = readfile and readfile(fileName)
            if cached == nil or checkImage(cached) then return getcustomasset(fileName) end
            if delfile then delfile(fileName) end
        end
        local data = game:HttpGet(url)
        if not checkImage(data) then error("bukan gambar") end
        writefile(fileName, data)
        task.wait(0.3)
        return getcustomasset(fileName)
    end)
    if ok and result and result ~= "" then return result end
    return nil
end

local logoAsset = loadImage(CONFIG.URL_LOGO, CONFIG.FILE_LOGO)
local bgAsset   = loadImage(CONFIG.URL_BG, CONFIG.FILE_BG)

-- ==========================================
-- CREATURE DATA DARI MODULE
-- ==========================================
local CREATURE_DATA = nil
do
    local shared = rs:FindFirstChild("Shared")
    local creatures = shared and shared:FindFirstChild("Creatures")
    local dataFolder = creatures and creatures:FindFirstChild("Data")
    local indexModule = dataFolder and dataFolder:FindFirstChild("Index")
    if indexModule then
        local ok, data = pcall(function() return require(indexModule) end)
        if ok and data then
            local byName, tiers, stages = {}, {}, {}
            local allTiers, allStages = {}, {}
            for _, entry in pairs(data) do
                if type(entry) == "table" and entry.name then
                    local name = entry.name
                    local tier = entry.tier or "Unknown"
                    local stage = entry.stage or "Unknown"
                    byName[string.lower(name)] = {name = name, tier = tier, stage = stage}
                    if not tiers[tier] then tiers[tier] = {}; table.insert(allTiers, tier) end
                    table.insert(tiers[tier], name)
                    if not stages[stage] then stages[stage] = {}; table.insert(allStages, stage) end
                    table.insert(stages[stage], name)
                end
            end
            table.sort(allTiers)
            table.sort(allStages)
            CREATURE_DATA = {byName = byName, tiers = tiers, stages = stages, allTiers = allTiers, allStages = allStages}
            print("[Whanz Hub] Data loaded: " .. #allTiers .. " tiers, " .. #allStages .. " stages")
        end
    end
end

-- FIX: urutan array (bukan pairs) + batas atas eksklusif, supaya Z di perbatasan
-- nggak acak masuk 2 area
local STAGE_ORDER = {
    {name = "Farm",         maxZ = 149},
    {name = "Forest",       maxZ = 219},
    {name = "Savanna",      maxZ = 329},
    {name = "Jungle",       maxZ = 449},
    {name = "Desert",       maxZ = 549},
    {name = "Snow",         maxZ = 649},
    {name = "Swamp",        maxZ = 699},
    {name = "Ocean",        maxZ = 759},
    {name = "Deep Sea",     maxZ = 890},
    {name = "Dino",         maxZ = 995},
    {name = "Circus",       maxZ = 1080},
    {name = "Spooky",       maxZ = 1175},
    {name = "Volcano",      maxZ = 1280},
    {name = "Sakura",       maxZ = 1400},
    {name = "Robot City",   maxZ = 1500},
    {name = "Kingdom",      maxZ = 1600},
    {name = "Myth",         maxZ = 1800},
    {name = "Alien Planet", maxZ = math.huge},
}

local function getAnimalArea(zPos)
    for _, s in ipairs(STAGE_ORDER) do
        if zPos < s.maxZ then return s.name end
    end
    return "Unknown"
end

local function getAnimalRarity(animalName)
    if not CREATURE_DATA then return "Unknown" end
    local e = CREATURE_DATA.byName[string.lower(animalName)]
    return e and e.tier or "Unknown"
end

-- Build AREAS & RARITIES
local AREAS, RARITIES = {}, {}
if CREATURE_DATA then
    local stageSet = {}
    for _, s in ipairs(CREATURE_DATA.allStages) do stageSet[s] = true end
    for _, s in ipairs(STAGE_ORDER) do stageSet[s.name] = true end
    local stageList = {}
    for s in pairs(stageSet) do table.insert(stageList, s) end
    table.sort(stageList)
    for i, s in ipairs(stageList) do AREAS[i] = {name = s} end
    for i, t in ipairs(CREATURE_DATA.allTiers) do
        RARITIES[i] = {name = t, animals = CREATURE_DATA.tiers[t]}
    end
else
    for i, s in ipairs(STAGE_ORDER) do AREAS[i] = {name = s.name} end
    RARITIES = {
        {name="Common",animals={}},{name="Uncommon",animals={}},
        {name="Rare",animals={}},{name="Epic",animals={}},
        {name="Legendary",animals={}},{name="Mythic",animals={}},
        {name="Secret",animals={}},{name="Ancient",animals={}},
        {name="Divine",animals={}},{name="Ethereal",animals={}},
        {name="Cosmic",animals={}},{name="Eternal",animals={}},
    }
end

local RARITY_COLORS = {
    Common = Color3.fromRGB(150, 150, 160),
    Uncommon = Color3.fromRGB(80, 190, 90),
    Rare = Color3.fromRGB(60, 130, 255),
    Epic = Color3.fromRGB(160, 90, 255),
    Legendary = Color3.fromRGB(255, 165, 40),
    Mythic = Color3.fromRGB(255, 70, 90),
    Secret = Color3.fromRGB(255, 100, 200),
    Ancient = Color3.fromRGB(200, 150, 90),
    Divine = Color3.fromRGB(255, 220, 100),
    Ethereal = Color3.fromRGB(130, 215, 255),
    Cosmic = Color3.fromRGB(110, 90, 255),
    Eternal = Color3.fromRGB(235, 235, 245),
    Mystery = Color3.fromRGB(180, 100, 255),
}

local selectedAreas, selectedRarities = {}, {}
for _, a in ipairs(AREAS) do selectedAreas[a.name] = true end
for _, r in ipairs(RARITIES) do selectedRarities[r.name] = true end

-- ==========================================
-- UI HELPERS
-- ==========================================
local function corner(p, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 8)
    c.Parent = p
    return c
end

local function stroke(p, c, t, th)
    local s = Instance.new("UIStroke")
    s.Color = c or Color3.fromRGB(255, 255, 255)
    s.Transparency = t or 0.85
    s.Thickness = th or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = p
    return s
end

local function padding(p, l, t, r, b)
    local pd = Instance.new("UIPadding")
    pd.PaddingLeft = UDim.new(0, l or 0)
    pd.PaddingTop = UDim.new(0, t or 0)
    pd.PaddingRight = UDim.new(0, r or 0)
    pd.PaddingBottom = UDim.new(0, b or 0)
    pd.Parent = p
    return pd
end

local function tween(o, t, props)
    local tw = TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end

local dragConns = {}
local function makeDraggable(handle, target)
    local dragging, dragInput, dragStart, startPos = false, nil, nil, nil
    local moved = false
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            dragStart = input.Position
            startPos = target.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    table.insert(dragConns, UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            if delta.Magnitude > 5 then moved = true end
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
    return function() return moved end
end

-- ==========================================
-- MAIN FRAME
-- ==========================================
screenGui = Instance.new("ScreenGui")
screenGui.Name = "WhanzHubUI"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = CONFIG.SizeNormal
mainFrame.Position = CONFIG.StartPosition
mainFrame.BackgroundColor3 = Color3.fromRGB(18, 18, 26)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.ClipsDescendants = true
mainFrame.Parent = screenGui
corner(mainFrame, 12)
local mainStroke = stroke(mainFrame, CONFIG.Accent, 0.55, 1.5)

local body = Instance.new("Frame")
body.Name = "Body"
body.Size = UDim2.new(1, 0, 1, 0)
body.BackgroundTransparency = 1
body.Parent = mainFrame

local bgImage = Instance.new("ImageLabel")
bgImage.Size = UDim2.new(1, 0, 1, 0)
bgImage.BackgroundTransparency = 1
bgImage.BorderSizePixel = 0
bgImage.ScaleType = Enum.ScaleType.Crop
bgImage.ZIndex = 1
bgImage.Parent = body
corner(bgImage, 12)
if bgAsset then bgImage.Image = bgAsset else bgImage.Visible = false end

local overlay = Instance.new("Frame")
overlay.Size = UDim2.new(1, 0, 1, 0)
overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
overlay.BackgroundTransparency = 0.45
overlay.BorderSizePixel = 0
overlay.ZIndex = 2
overlay.Parent = body
corner(overlay, 12)

-- Header
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 46)
header.BackgroundColor3 = Color3.fromRGB(10, 10, 16)
header.BackgroundTransparency = 0.25
header.BorderSizePixel = 0
header.Active = true
header.ZIndex = 3
header.Parent = body

local headerLine = Instance.new("Frame")
headerLine.Size = UDim2.new(1, 0, 0, 2)
headerLine.Position = UDim2.new(0, 0, 1, -2)
headerLine.BorderSizePixel = 0
headerLine.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
headerLine.ZIndex = 4
headerLine.Parent = header
local lineGrad = Instance.new("UIGradient")
lineGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, CONFIG.Accent),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 200, 255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 90, 255)),
})
lineGrad.Parent = headerLine

local titleOffset = 14
if logoAsset then
    local hl = Instance.new("ImageLabel")
    hl.Size = UDim2.new(0, 30, 0, 30)
    hl.Position = UDim2.new(0, 12, 0.5, -15)
    hl.BackgroundTransparency = 1
    hl.Image = logoAsset
    hl.ScaleType = Enum.ScaleType.Fit
    hl.ZIndex = 4
    hl.Parent = header
    titleOffset = 50
end

local titleText = Instance.new("TextLabel")
titleText.Size = UDim2.new(1, -140, 1, 0)
titleText.Position = UDim2.new(0, titleOffset, 0, 0)
titleText.BackgroundTransparency = 1
titleText.Text = CONFIG.HubName .. CONFIG.GameName
titleText.TextColor3 = Color3.new(1, 1, 1)
titleText.Font = Enum.Font.GothamBold
titleText.TextSize = 16
titleText.TextXAlignment = Enum.TextXAlignment.Left
titleText.ZIndex = 4
titleText.Parent = header

local function createHeaderButton(text, color, xPos)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 26, 0, 26)
    btn.Position = UDim2.new(1, xPos, 0.5, -13)
    btn.BackgroundColor3 = color
    btn.Text = text
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 14
    btn.AutoButtonColor = false
    btn.ZIndex = 5
    btn.Parent = header
    corner(btn, 13)
    btn.MouseEnter:Connect(function() tween(btn, 0.15, {BackgroundTransparency = 0.25}) end)
    btn.MouseLeave:Connect(function() tween(btn, 0.15, {BackgroundTransparency = 0}) end)
    return btn
end

local btnClose = createHeaderButton("X", Color3.fromRGB(230, 70, 80), -36)
local btnMin = createHeaderButton("-", Color3.fromRGB(240, 180, 60), -68)
makeDraggable(header, mainFrame)

-- Sidebar
local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 124, 1, -64)
sidebar.Position = UDim2.new(0, 10, 0, 54)
sidebar.BackgroundColor3 = Color3.fromRGB(10, 10, 16)
sidebar.BackgroundTransparency = 0.35
sidebar.BorderSizePixel = 0
sidebar.ZIndex = 3
sidebar.Parent = body
corner(sidebar, 8)
stroke(sidebar, Color3.new(1, 1, 1), 0.9)
padding(sidebar, 6, 6, 6, 6)

local sidebarLayout = Instance.new("UIListLayout")
sidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder
sidebarLayout.Padding = UDim.new(0, 5)
sidebarLayout.Parent = sidebar

local contentHolder = Instance.new("Frame")
contentHolder.Size = UDim2.new(1, -150, 1, -64)
contentHolder.Position = UDim2.new(0, 142, 0, 54)
contentHolder.BackgroundColor3 = Color3.fromRGB(10, 10, 16)
contentHolder.BackgroundTransparency = 0.35
contentHolder.BorderSizePixel = 0
contentHolder.ZIndex = 3
contentHolder.Parent = body
corner(contentHolder, 8)
stroke(contentHolder, Color3.new(1, 1, 1), 0.9)

-- Toast
local toast = Instance.new("TextLabel")
toast.Size = UDim2.new(0, 260, 0, 28)
toast.Position = UDim2.new(0.5, -130, 1, -42)
toast.BackgroundColor3 = Color3.fromRGB(15, 15, 22)
toast.BackgroundTransparency = 1
toast.TextTransparency = 1
toast.Text = ""
toast.TextColor3 = Color3.new(1, 1, 1)
toast.Font = Enum.Font.GothamMedium
toast.TextSize = 12
toast.ZIndex = 20
toast.Parent = body
corner(toast, 14)
local toastStroke = stroke(toast, CONFIG.Accent, 1, 1)

local toastToken = 0
local function notify(msg)
    if destroyed then return end
    toastToken = toastToken + 1
    local my = toastToken
    toast.Text = msg
    tween(toast, 0.2, {BackgroundTransparency = 0.1, TextTransparency = 0})
    tween(toastStroke, 0.2, {Transparency = 0.4})
    task.delay(2.2, function()
        if destroyed then return end
        if my == toastToken then
            tween(toast, 0.3, {BackgroundTransparency = 1, TextTransparency = 1})
            tween(toastStroke, 0.3, {Transparency = 1})
        end
    end)
end

-- Tab system
local tabs = {}
local function selectTab(selected)
    for _, t in ipairs(tabs) do
        local active = (t == selected)
        t.page.Visible = active
        t.indicator.Visible = active
        tween(t.button, 0.15, {
            BackgroundTransparency = active and 0.7 or 1,
            TextColor3 = active and Color3.new(1, 1, 1) or Color3.fromRGB(170, 170, 185),
        })
    end
end

local function AddTab(tabName)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 36)
    btn.BackgroundColor3 = CONFIG.Accent
    btn.BackgroundTransparency = 1
    btn.Text = tabName
    btn.TextColor3 = Color3.fromRGB(170, 170, 185)
    btn.Font = Enum.Font.GothamMedium
    btn.TextSize = 13
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.AutoButtonColor = false
    btn.LayoutOrder = #tabs + 1
    btn.ZIndex = 4
    btn.Parent = sidebar
    corner(btn, 6)
    padding(btn, 14, 0, 0, 0)

    local ind = Instance.new("Frame")
    ind.Size = UDim2.new(0, 3, 0, 18)
    ind.Position = UDim2.new(0, -9, 0.5, -9)
    ind.BackgroundColor3 = CONFIG.Accent
    ind.BorderSizePixel = 0
    ind.Visible = false
    ind.ZIndex = 5
    ind.Parent = btn
    corner(ind, 2)

    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 3
    page.ScrollBarImageColor3 = CONFIG.Accent
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.ScrollingDirection = Enum.ScrollingDirection.Y
    page.Visible = false
    page.ZIndex = 4
    page.Parent = contentHolder
    padding(page, 8, 8, 10, 8)

    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 8)
    layout.Parent = page

    local tab = {button = btn, page = page, indicator = ind}
    table.insert(tabs, tab)
    btn.MouseButton1Click:Connect(function() selectTab(tab) end)
    return page
end

-- Toggle
local function AddToggle(parent, text, order, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 44)
    row.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
    row.BackgroundTransparency = 0.3
    row.BorderSizePixel = 0
    row.LayoutOrder = order
    row.ZIndex = 5
    row.Parent = parent
    corner(row, 8)
    stroke(row, Color3.new(1, 1, 1), 0.88)

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -80, 1, 0)
    label.Position = UDim2.new(0, 14, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.new(1, 1, 1)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 14
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextTruncate = Enum.TextTruncate.AtEnd
    label.ZIndex = 6
    label.Parent = row

    local switch = Instance.new("Frame")
    switch.Size = UDim2.new(0, 44, 0, 22)
    switch.Position = UDim2.new(1, -58, 0.5, -11)
    switch.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
    switch.BorderSizePixel = 0
    switch.ZIndex = 6
    switch.Parent = row
    corner(switch, 11)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.Position = UDim2.new(0, 3, 0.5, -8)
    knob.BackgroundColor3 = Color3.new(1, 1, 1)
    knob.BorderSizePixel = 0
    knob.ZIndex = 7
    knob.Parent = switch
    corner(knob, 8)

    local click = Instance.new("TextButton")
    click.Size = UDim2.new(1, 0, 1, 0)
    click.BackgroundTransparency = 1
    click.Text = ""
    click.ZIndex = 8
    click.Parent = row

    local state = false
    local obj = {}
    function obj.Get() return state end
    function obj.Set(ns, silent)
        if ns == state then return end
        state = ns
        tween(switch, 0.2, {BackgroundColor3 = state and CONFIG.Accent or Color3.fromRGB(60, 60, 75)})
        tween(knob, 0.2, {Position = state and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)})
        if not silent then task.spawn(callback, state) end
    end
    click.MouseButton1Click:Connect(function() obj.Set(not state) end)
    return obj
end

-- Filter Section
local function AddFilterSection(parent, title, order, entries, selected)
    local section = Instance.new("Frame")
    section.Size = UDim2.new(1, 0, 0, 0)
    section.AutomaticSize = Enum.AutomaticSize.Y
    section.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
    section.BackgroundTransparency = 0.3
    section.BorderSizePixel = 0
    section.LayoutOrder = order
    section.ZIndex = 5
    section.Parent = parent
    corner(section, 8)
    stroke(section, Color3.new(1, 1, 1), 0.88)
    padding(section, 6, 6, 6, 6)

    local list = Instance.new("UIListLayout")
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Padding = UDim.new(0, 6)
    list.Parent = section

    local head = Instance.new("TextButton")
    head.Size = UDim2.new(1, 0, 0, 30)
    head.BackgroundTransparency = 1
    head.Text = ""
    head.LayoutOrder = 1
    head.ZIndex = 6
    head.Parent = section

    local headLabel = Instance.new("TextLabel")
    headLabel.Size = UDim2.new(1, -90, 1, 0)
    headLabel.Position = UDim2.new(0, 8, 0, 0)
    headLabel.BackgroundTransparency = 1
    headLabel.Text = title
    headLabel.TextColor3 = Color3.new(1, 1, 1)
    headLabel.Font = Enum.Font.GothamBold
    headLabel.TextSize = 14
    headLabel.TextXAlignment = Enum.TextXAlignment.Left
    headLabel.ZIndex = 7
    headLabel.Parent = head

    local countLabel = Instance.new("TextLabel")
    countLabel.Size = UDim2.new(0, 60, 1, 0)
    countLabel.Position = UDim2.new(1, -90, 0, 0)
    countLabel.BackgroundTransparency = 1
    countLabel.TextColor3 = Color3.fromRGB(170, 170, 185)
    countLabel.Font = Enum.Font.Gotham
    countLabel.TextSize = 12
    countLabel.TextXAlignment = Enum.TextXAlignment.Right
    countLabel.ZIndex = 7
    countLabel.Parent = head

    local arrow = Instance.new("TextLabel")
    arrow.Size = UDim2.new(0, 22, 1, 0)
    arrow.Position = UDim2.new(1, -24, 0, 0)
    arrow.BackgroundTransparency = 1
    arrow.Text = "+"
    arrow.TextColor3 = CONFIG.Accent
    arrow.Font = Enum.Font.GothamBold
    arrow.TextSize = 18
    arrow.ZIndex = 7
    arrow.Parent = head

    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, 0, 0, 0)
    content.AutomaticSize = Enum.AutomaticSize.Y
    content.BackgroundTransparency = 1
    content.Visible = false
    content.LayoutOrder = 2
    content.ZIndex = 6
    content.Parent = section

    local contentList = Instance.new("UIListLayout")
    contentList.SortOrder = Enum.SortOrder.LayoutOrder
    contentList.Padding = UDim.new(0, 6)
    contentList.Parent = content

    local actions = Instance.new("Frame")
    actions.Size = UDim2.new(1, 0, 0, 24)
    actions.BackgroundTransparency = 1
    actions.LayoutOrder = 1
    actions.ZIndex = 6
    actions.Parent = content

    local function makeAction(text, xS, xO)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0.5, -3, 1, 0)
        b.Position = UDim2.new(xS, xO, 0, 0)
        b.BackgroundColor3 = Color3.fromRGB(45, 45, 62)
        b.BackgroundTransparency = 0.2
        b.Text = text
        b.TextColor3 = Color3.new(1, 1, 1)
        b.Font = Enum.Font.GothamMedium
        b.TextSize = 11
        b.AutoButtonColor = false
        b.ZIndex = 7
        b.Parent = actions
        corner(b, 6)
        return b
    end
    local btnAll = makeAction("Pilih Semua", 0, 0)
    local btnNone = makeAction("Hapus Semua", 0.5, 3)

    local grid = Instance.new("Frame")
    grid.Size = UDim2.new(1, 0, 0, 0)
    grid.AutomaticSize = Enum.AutomaticSize.Y
    grid.BackgroundTransparency = 1
    grid.LayoutOrder = 2
    grid.ZIndex = 6
    grid.Parent = content

    local gridLayout = Instance.new("UIGridLayout")
    gridLayout.CellSize = UDim2.new(0.5, -3, 0, 26)
    gridLayout.CellPadding = UDim2.new(0, 6, 0, 6)
    gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
    gridLayout.Parent = grid

    local chips = {}
    local function refresh()
        local on = 0
        for _, e in ipairs(entries) do
            local chip = chips[e.name]
            local active = selected[e.name] == true
            if active then on = on + 1 end
            tween(chip, 0.15, {
                BackgroundColor3 = active and (e.color or CONFIG.Accent) or Color3.fromRGB(45, 45, 58),
                BackgroundTransparency = active and 0.35 or 0.3,
                TextColor3 = active and Color3.new(1, 1, 1) or Color3.fromRGB(140, 140, 155),
            })
        end
        countLabel.Text = on .. "/" .. #entries
    end

    for i, e in ipairs(entries) do
        local chip = Instance.new("TextButton")
        chip.Text = e.name
        chip.Font = Enum.Font.GothamMedium
        chip.TextSize = 11
        chip.AutoButtonColor = false
        chip.BorderSizePixel = 0
        chip.LayoutOrder = i
        chip.ZIndex = 7
        chip.Parent = grid
        corner(chip, 6)
        stroke(chip, e.color or CONFIG.Accent, 0.5, 1)
        chips[e.name] = chip
        chip.MouseButton1Click:Connect(function()
            selected[e.name] = not selected[e.name]
            refresh()
        end)
    end

    btnAll.MouseButton1Click:Connect(function()
        for _, e in ipairs(entries) do selected[e.name] = true end
        refresh()
    end)
    btnNone.MouseButton1Click:Connect(function()
        for _, e in ipairs(entries) do selected[e.name] = false end
        refresh()
    end)

    local open = false
    head.MouseButton1Click:Connect(function()
        open = not open
        content.Visible = open
        arrow.Text = open and "-" or "+"
    end)
    refresh()
end

-- ==========================================
-- KAMERA & SNIPE LOGIC
-- ==========================================
local TP_POS = Vector3.new(-0.08, 4.85, 12.70)
local CAM_POS = Vector3.new(-0.70, 15.97, -11.96)
local CAM_LOOK = Vector3.new(0.023, -0.364, 0.931)
local TWEEN_SPEED = 100

local LOCKED_CAM_CFRAME = CFrame.new(CAM_POS, CAM_POS + CAM_LOOK)

local snipeRunning = false
local snipeSession = 0
local camLocked = false
local camConn = nil
local activeTween = nil
local hiddenGuis = {}

local anchoredHRP = nil
local savedAnchored = nil

local function getRemote(name)
    local remotes = rs:FindFirstChild("Remotes")
    return remotes and remotes:FindFirstChild(name)
end

local function hideGameGuis()
    hiddenGuis = {}
    local toHide = {"ScopeGui", "ShotCutscene", "Hunt", "Hotbar", "ScopePower", "EventBoost", "Stats"}
    for _, gui in ipairs(playerGui:GetChildren()) do
        for _, name in ipairs(toHide) do
            if gui.Name == name and gui:IsA("ScreenGui") and gui.Enabled then
                gui.Enabled = false
                table.insert(hiddenGuis, gui)
                break
            end
        end
    end
end

local function restoreGameGuis()
    for _, gui in ipairs(hiddenGuis) do pcall(function() gui.Enabled = true end) end
    hiddenGuis = {}
end

local function anchorCharacter()
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    anchoredHRP = hrp
    savedAnchored = hrp.Anchored
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    hrp.Anchored = true
end

local function unanchorCharacter()
    if anchoredHRP then
        pcall(function() anchoredHRP.Anchored = savedAnchored or false end)
        anchoredHRP = nil
        savedAnchored = nil
    end
end

local function findAnimals()
    local herdView = workspace:FindFirstChild("HerdView")
    if not herdView then return {} end
    local animals = {}
    for _, model in ipairs(herdView:GetChildren()) do
        if model:IsA("Model") then
            local herdId = model:GetAttribute("HerdId")
            local hitbox = model:FindFirstChild("Hitbox")
            if herdId and hitbox then
                table.insert(animals, {model = model, herdId = herdId, name = model.Name, pos = hitbox.Position})
            end
        end
    end
    return animals
end

local function tweenTo(pos)
    local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    local dist = (pos - hrp.Position).Magnitude
    local info = TweenInfo.new(math.max(0.1, dist / TWEEN_SPEED), Enum.EasingStyle.Linear)
    activeTween = TweenService:Create(hrp, info, {CFrame = CFrame.new(pos)})
    activeTween:Play()
    activeTween.Completed:Wait()
    activeTween = nil
    return true
end

local function startCameraLoop()
    if camLocked then return end
    camLocked = true
    local cam = workspace.CurrentCamera
    cam.CameraType = Enum.CameraType.Scriptable
    cam.CFrame = LOCKED_CAM_CFRAME
    camConn = RunService.RenderStepped:Connect(function()
        if not camLocked then return end
        local c = workspace.CurrentCamera
        if c.CameraType ~= Enum.CameraType.Scriptable then
            c.CameraType = Enum.CameraType.Scriptable
        end
        if c.CFrame ~= LOCKED_CAM_CFRAME then
            c.CFrame = LOCKED_CAM_CFRAME
        end
    end)
end

local function unlockCamera()
    camLocked = false
    if camConn then camConn:Disconnect(); camConn = nil end
    workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
end

local function isCutsceneActive()
    return (playerGui:FindFirstChild("ShotCutscene") ~= nil) or (player:GetAttribute("CutsceneQuiet") ~= nil)
end

local function autoEquip()
    local gunShopEquip = getRemote("GunShopEquip")
    local scopeUse = getRemote("ScopeUse")
    if gunShopEquip then pcall(function() gunShopEquip:FireServer(1) end) end
    task.wait(0.5)
    if scopeUse then pcall(function() scopeUse:FireServer(true) end) end
    task.wait(1)
end

-- FIX: kalau karakter mati/respawn, balik ke posisi snipe, anchor ulang, equip ulang
local function ensureAtSnipePos()
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    if hrp ~= anchoredHRP then
        unanchorCharacter()
        hrp.CFrame = CFrame.new(TP_POS)
        task.wait(0.2)
        anchorCharacter()
        autoEquip()
        hideGameGuis()
    end
    return true
end

local function waitCutscene(isActive)
    local waited = 0
    while isCutsceneActive() and isActive() and waited < 10 do
        task.wait(0.2)
        waited = waited + 0.2
    end
end

local function sortByCam(list)
    table.sort(list, function(a, b)
        return (a.pos - CAM_POS).Magnitude < (b.pos - CAM_POS).Magnitude
    end)
end

-- ==========================================
-- AUTO SNIPE
-- ==========================================
local function startSnipe(onFail)
    if snipeRunning then return end
    snipeRunning = true
    snipeSession = snipeSession + 1
    local mySession = snipeSession
    local function active() return snipeRunning and snipeSession == mySession end

    task.spawn(function()
        local herdShoot = getRemote("HerdShoot")
        if not herdShoot then
            snipeRunning = false
            notify("Remote HerdShoot tidak ditemukan")
            onFail()
            return
        end
        if not tweenTo(TP_POS) then
            snipeRunning = false
            notify("Karakter tidak ditemukan")
            onFail()
            return
        end
        task.wait(0.2)
        if not active() then return end

        anchorCharacter()
        autoEquip()
        if not active() then unanchorCharacter() return end
        startCameraLoop()
        hideGameGuis()

        while active() do
            if not ensureAtSnipePos() then
                task.wait(1)
                continue
            end
            waitCutscene(active)
            if not active() then break end

            local validTargets = {}
            for _, animal in ipairs(findAnimals()) do
                local area = getAnimalArea(animal.pos.Z)
                local rarity = getAnimalRarity(animal.name)
                local areaOk = (area ~= "Unknown") and selectedAreas[area] == true
                local rarityOk = (rarity ~= "Unknown") and selectedRarities[rarity] == true
                if areaOk and rarityOk then
                    table.insert(validTargets, animal)
                end
            end
            sortByCam(validTargets)

            if #validTargets > 0 then
                local target = validTargets[1]
                pcall(function() herdShoot:FireServer(target.herdId, true) end)
                task.wait(0.3)
            end
            task.wait(1)
        end
    end)
end

local function stopSnipe()
    if not snipeRunning and not camLocked then return end
    snipeRunning = false
    snipeSession = snipeSession + 1
    if activeTween then activeTween:Cancel(); activeTween = nil end
    unlockCamera()
    restoreGameGuis()
    unanchorCharacter()
end

-- ==========================================
-- BOUNTY LOGIC
-- ==========================================
local bountyState = {
    running = false,
    session = 0,
    lastDay = nil,
    trackedClaimed = {},
    claimTries = {},
    allowFallback = false,
    status = "",
}

local function parseDailyQuests()
    local raw = player:GetAttribute("DailyQuests")
    if not raw then return nil end
    local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
    if not ok or type(decoded) ~= "table" then return nil end
    return decoded
end

-- Claimed bisa angka atau tabel; handle dua-duanya
local function getClaimedCount(dq)
    local c = dq and dq.Claimed
    if type(c) == "number" then return c end
    if type(c) == "table" then
        local n = 0
        for _, v in pairs(c) do if v then n = n + 1 end end
        return n
    end
    return 0
end

local function slotProgressText(slot)
    local got = slot.Got or 0
    local goal = slot.Goal or 0
    local id = slot.Id or "?"
    if id == "Snipe" then return "Snipe " .. got .. "/" .. goal
    elseif id == "Target" then return "Target " .. (slot.Animal or "?") .. " @ " .. (slot.Stage or "?") .. " " .. got .. "/" .. goal
    elseif id == "Kinds" then return "Kinds @ " .. (slot.Stage or "?") .. " " .. got .. "/" .. goal
    elseif id == "Tier" then return "Tier " .. (slot.Tier or "?") .. " " .. got .. "/" .. goal
    elseif id == "Large" then return "Large (size " .. (slot.Size or "?") .. ") " .. got .. "/" .. goal
    elseif id == "Huge" then return "Huge (size " .. (slot.Size or "?") .. ") " .. got .. "/" .. goal
    end
    return id .. " " .. got .. "/" .. goal
end

-- Normalisasi nama supaya "Golden Cow" == "goldencow" == "Golden_Cow1"
local function normName(s)
    local r = string.lower(tostring(s or ""))
    r = r:gsub("[%s_%-%.']", "")
    r = r:gsub("%d+$", "")
    return r
end

local function sameName(a, b)
    local x, y = normName(a), normName(b)
    return x ~= "" and x == y
end

-- Misi generik = hewan apa saja boleh. Misi spesifik = harus hewan tertentu.
local GENERIC_SLOT = {Snipe = true, Large = true, Huge = true}

local function filterAnimalsForSlot(slot, animals)
    local id = slot.Id
    if GENERIC_SLOT[id] then return animals end

    local result = {}
    if id == "Target" then
        for _, a in ipairs(animals) do
            local area = getAnimalArea(a.pos.Z)
            if sameName(a.name, slot.Animal) and (not slot.Stage or sameName(area, slot.Stage)) then
                table.insert(result, a)
            end
        end
    elseif id == "Kinds" then
        local seen = {}
        if type(slot.Seen) == "table" then
            for k, v in pairs(slot.Seen) do
                if type(v) == "string" then seen[normName(v)] = true end
                if type(k) == "string" then seen[normName(k)] = true end
            end
        end
        for _, a in ipairs(animals) do
            local area = getAnimalArea(a.pos.Z)
            if (not slot.Stage or sameName(area, slot.Stage)) and not seen[normName(a.name)] then
                table.insert(result, a)
            end
        end
    elseif id == "Tier" then
        for _, a in ipairs(animals) do
            if sameName(getAnimalRarity(a.name), slot.Tier) then
                table.insert(result, a)
            end
        end
    else
        return animals
    end
    return result
end

-- Prioritas: misi SPESIFIK (Target/Kinds/Tier) dulu, hanya tembak hewan yang cocok.
-- Kalau hewan misi spesifik belum ada -> TUNGGU (filtered = nil), jangan tembak random.
-- Misi generik (Snipe/Large/Huge) cuma dikerjakan kalau tidak ada misi spesifik tersisa
-- (atau fallback diaktifkan).
local function choosePriorityTarget(dq, animals, allowFallback)
    if not dq or not dq.Slots then return nil, nil end
    local specific, generic = {}, {}
    for i, slot in ipairs(dq.Slots) do
        local got = slot.Got or 0
        local goal = slot.Goal or 1
        if got < goal then
            local entry = {idx = i, slot = slot, ratio = got / math.max(goal, 1)}
            if GENERIC_SLOT[slot.Id] then
                table.insert(generic, entry)
            else
                table.insert(specific, entry)
            end
        end
    end
    local function byRatio(a, b) return a.ratio > b.ratio end
    table.sort(specific, byRatio)
    table.sort(generic, byRatio)

    -- 1. misi spesifik yang hewannya tersedia
    for _, c in ipairs(specific) do
        local filtered = filterAnimalsForSlot(c.slot, animals)
        if #filtered > 0 then return c.slot, filtered end
    end

    -- 2. masih ada misi spesifik tapi hewannya belum muncul
    if #specific > 0 then
        if allowFallback then
            for _, c in ipairs(generic) do
                local filtered = filterAnimalsForSlot(c.slot, animals)
                if #filtered > 0 then return c.slot, filtered end
            end
        end
        return specific[1].slot, nil -- menunggu
    end

    -- 3. tinggal misi generik
    for _, c in ipairs(generic) do
        local filtered = filterAnimalsForSlot(c.slot, animals)
        if #filtered > 0 then return c.slot, filtered end
    end
    return (#generic > 0) and generic[1].slot or nil, nil
end

local function tryClaimRewards()
    local dq = parseDailyQuests()
    if not dq then return end
    local claimed = getClaimedCount(dq)
    if claimed >= 3 then return end
    local bountyRemote = getRemote("Bounty")
    if not bountyRemote then return end

    for i, slot in ipairs(dq.Slots or {}) do
        local got = slot.Got or 0
        local goal = slot.Goal or 1
        if got >= goal and not bountyState.trackedClaimed[i] and slot.Claimed ~= true then
            pcall(function() bountyRemote:FireServer("Reward", i) end)
            notify("Claim reward slot " .. i)

            -- tunggu DailyQuests update (max 2.5 detik)
            local startTime = os.clock()
            local success = false
            while os.clock() - startTime < 2.5 do
                task.wait(0.15)
                local newDq = parseDailyQuests()
                if newDq and getClaimedCount(newDq) > claimed then
                    success = true
                    break
                end
            end

            if success then
                bountyState.trackedClaimed[i] = true
                notify("Slot " .. i .. " claimed OK")
            else
                -- coba 2x dulu sebelum dianggap sudah pernah di-claim
                bountyState.claimTries[i] = (bountyState.claimTries[i] or 0) + 1
                if bountyState.claimTries[i] >= 2 then
                    bountyState.trackedClaimed[i] = true
                    notify("Slot " .. i .. " sudah pernah di-claim")
                end
            end
            return -- satu per satu per loop
        end
    end
end

local function stopBounty()
    bountyState.running = false
    bountyState.session = bountyState.session + 1
    if activeTween then activeTween:Cancel(); activeTween = nil end
    unlockCamera()
    restoreGameGuis()
    unanchorCharacter()
end

local function startBounty(onFail)
    if bountyState.running then return end
    bountyState.running = true
    bountyState.session = bountyState.session + 1
    local mySession = bountyState.session
    bountyState.trackedClaimed = {}
    bountyState.claimTries = {}
    local function active() return bountyState.running and bountyState.session == mySession end

    task.spawn(function()
        if not tweenTo(TP_POS) then
            bountyState.running = false
            notify("Karakter tidak ditemukan")
            onFail()
            return
        end
        task.wait(0.2)
        if not active() then return end

        anchorCharacter()
        autoEquip()
        if not active() then unanchorCharacter() return end
        startCameraLoop()
        hideGameGuis()
        notify("Auto Bounty: ON")

        while active() do
            if not ensureAtSnipePos() then
                task.wait(1)
                continue
            end
            waitCutscene(active)
            if not active() then break end

            local dq = parseDailyQuests()
            if not dq then
                task.wait(2)
                continue
            end

            -- Reset harian
            if dq.Day and dq.Day ~= bountyState.lastDay then
                bountyState.lastDay = dq.Day
                bountyState.trackedClaimed = {}
                bountyState.claimTries = {}
                notify("Hari baru: " .. tostring(dq.Day))
            end

            -- Cek semua misi selesai
            local slots = dq.Slots or {}
            local claimed = getClaimedCount(dq)
            local allGoalsMet, allHandled = true, true
            for i, slot in ipairs(slots) do
                if (slot.Got or 0) < (slot.Goal or 1) then
                    allGoalsMet = false
                    allHandled = false
                    break
                end
                if not (bountyState.trackedClaimed[i] or slot.Claimed == true) then
                    allHandled = false
                end
            end
            local total = (#slots > 0) and math.min(#slots, 3) or 3
            local allDone = claimed >= total or (allGoalsMet and allHandled)

            if allDone then
                notify("Semua misi selesai! Auto Bounty OFF")
                stopBounty()
                if bountyToggle then bountyToggle.Set(false, true) end
                break
            end

            tryClaimRewards()
            if not active() then break end

            local slot, filtered = choosePriorityTarget(dq, findAnimals(), bountyState.allowFallback)
            if not slot then
                bountyState.status = "Tidak ada misi aktif"
                task.wait(2)
            elseif not filtered or #filtered == 0 then
                bountyState.status = "Menunggu hewan: " .. slotProgressText(slot)
                task.wait(1)
            else
                sortByCam(filtered)
                local target = filtered[1]
                bountyState.status = "Menembak " .. target.name .. " (" .. getAnimalArea(target.pos.Z) .. ") untuk " .. slotProgressText(slot)
                local herdShoot = getRemote("HerdShoot")
                if herdShoot then
                    pcall(function() herdShoot:FireServer(target.herdId, true) end)
                end
                task.wait(1.5)
            end
            task.wait(0.5)
        end
    end)
end

-- ==========================================
-- AUTO TRAINER
-- ==========================================
local trainRunning = false
local trainSession = 0

local function findMyPlot()
    local afk = workspace:FindFirstChild("AfkStations")
    if not afk then return nil end
    for _, plot in ipairs(afk:GetChildren()) do
        local owner = plot:GetAttribute("Owner")
        if owner and tostring(owner) == tostring(player.UserId) then return plot end
    end
    return nil
end

local function teleportToMyPlot()
    local plot = findMyPlot()
    if not plot then return false, "Plot tidak ditemukan" end
    local zone = plot:FindFirstChild("Zone")
    local targetPos = nil
    if zone then
        local zp = zone:IsA("BasePart") and zone or zone:FindFirstChildWhichIsA("BasePart")
        if zp then targetPos = zp.Position
        elseif zone:IsA("Model") and zone.PrimaryPart then targetPos = zone.PrimaryPart.Position end
    end
    if not targetPos then
        local m = plot:FindFirstChild("Mannequin")
        local d = m and m:FindFirstChild("Dummy")
        local p = d and d:FindFirstChildWhichIsA("BasePart")
        if p then targetPos = p.Position end
    end
    if not targetPos then
        local origin = plot:GetAttribute("Origin")
        if origin and typeof(origin) == "CFrame" then targetPos = origin.Position end
    end
    if not targetPos then return false, "Posisi plot tidak valid" end
    local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return false, "Karakter tidak ditemukan" end
    hrp.CFrame = CFrame.new(targetPos + Vector3.new(0, 3, 0))
    return true, "TP ke plot"
end

local trainConns = {}

local function disconnectTrain()
    for _, c in ipairs(trainConns) do pcall(function() c:Disconnect() end) end
    trainConns = {}
end

local function startTrain(onFail)
    if trainRunning then return end
    trainRunning = true
    trainSession = trainSession + 1
    local mySession = trainSession
    local function active() return trainRunning and trainSession == mySession end

    task.spawn(function()
        local afkBoost = getRemote("AfkBoost")
        if not afkBoost then
            trainRunning = false; notify("AfkBoost tidak ditemukan"); onFail(); return
        end
        local ok, msg = teleportToMyPlot()
        if not ok then trainRunning = false; notify(msg); onFail(); return end
        notify(msg)
        if not active() then return end

        disconnectTrain()

        local lastFire = 0
        local function fire()
            lastFire = os.clock()
            afkBoost:FireServer()
        end

        local function getTap()
            local afk = playerGui:FindFirstChild("AfkStation")
            return afk and afk:FindFirstChild("Tap")
        end

        -- 1) EVENT: begitu Tap.Visible jadi true -> langsung fire (tanpa nunggu polling)
        local watchedTap, watchConn = nil, nil
        local function watch(tap)
            if tap == watchedTap then return end
            if watchConn then watchConn:Disconnect(); watchConn = nil end
            watchedTap = tap
            watchConn = tap:GetPropertyChangedSignal("Visible"):Connect(function()
                if active() and tap.Visible then pcall(fire) end
            end)
            table.insert(trainConns, watchConn)
            if tap.Visible then pcall(fire) end
        end

        -- 2) Kalau AfkStation / Tap dibuat ulang oleh game, pasang watcher lagi
        table.insert(trainConns, playerGui.DescendantAdded:Connect(function(d)
            if active() and d.Name == "Tap" then
                local afk = playerGui:FindFirstChild("AfkStation")
                if afk and d:IsDescendantOf(afk) then watch(d) end
            end
        end))

        -- 3) Heartbeat tiap frame sebagai cadangan (tanpa task.wait), re-fire tiap 0.12 dtk selama Tap masih tampil
        table.insert(trainConns, RunService.Heartbeat:Connect(function()
            if not active() then return end
            local tap = getTap()
            if not tap then return end
            watch(tap)
            if tap.Visible and os.clock() - lastFire >= 0.12 then
                pcall(fire)
            end
        end))
    end)
end

local function stopTrain()
    trainRunning = false
    trainSession = trainSession + 1
    disconnectTrain()
end

-- ==========================================
-- BUILD TABS
-- ==========================================
local pageSnipe = AddTab("Auto Snipe")
local pageTrain = AddTab("Auto Trainer")
local pageEvents = AddTab("Events")

-- SNIPE TAB
do
    local rarityEntries = {}
    for _, r in ipairs(RARITIES) do
        table.insert(rarityEntries, {name = r.name, color = RARITY_COLORS[r.name] or CONFIG.Accent})
    end
    local zoneEntries = {}
    for _, a in ipairs(AREAS) do
        table.insert(zoneEntries, {name = a.name, color = CONFIG.Accent})
    end
    AddFilterSection(pageSnipe, "Filter by Rarity", 1, rarityEntries, selectedRarities)
    AddFilterSection(pageSnipe, "Filter Snipe Zone", 2, zoneEntries, selectedAreas)

    snipeToggle = AddToggle(pageSnipe, "Auto Snipe", 3, function(state)
        if state then
            if trainToggle and trainToggle.Get() then trainToggle.Set(false) end
            if bountyToggle and bountyToggle.Get() then bountyToggle.Set(false) end
            startSnipe(function() snipeToggle.Set(false, true) end)
            notify("Auto Snipe: ON")
        else
            stopSnipe()
            notify("Auto Snipe: OFF")
        end
    end)
end

-- TRAIN TAB
do
    trainToggle = AddToggle(pageTrain, "Auto Trainer", 1, function(state)
        if state then
            if snipeToggle and snipeToggle.Get() then snipeToggle.Set(false) end
            if bountyToggle and bountyToggle.Get() then bountyToggle.Set(false) end
            startTrain(function() trainToggle.Set(false, true) end)
        else
            stopTrain()
            notify("Auto Trainer: OFF")
        end
    end)
end

-- EVENTS TAB
do
    local statusFrame = Instance.new("Frame")
    statusFrame.Size = UDim2.new(1, 0, 0, 175)
    statusFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
    statusFrame.BackgroundTransparency = 0.3
    statusFrame.BorderSizePixel = 0
    statusFrame.LayoutOrder = 1
    statusFrame.ZIndex = 5
    statusFrame.Parent = pageEvents
    corner(statusFrame, 8)
    stroke(statusFrame, Color3.new(1, 1, 1), 0.88)
    padding(statusFrame, 10, 8, 10, 8)

    local statusLabel = Instance.new("TextLabel")
    statusLabel.Size = UDim2.new(1, 0, 1, 0)
    statusLabel.BackgroundTransparency = 1
    statusLabel.Text = "Memuat status misi..."
    statusLabel.TextColor3 = Color3.new(1, 1, 1)
    statusLabel.Font = Enum.Font.Gotham
    statusLabel.TextSize = 12
    statusLabel.TextXAlignment = Enum.TextXAlignment.Left
    statusLabel.TextYAlignment = Enum.TextYAlignment.Top
    statusLabel.TextWrapped = true
    statusLabel.ZIndex = 6
    statusLabel.Parent = statusFrame

    local function updateStatus()
        local dq = parseDailyQuests()
        if not dq then
            statusLabel.Text = "DailyQuests tidak tersedia"
            return
        end
        local l = {}
        table.insert(l, "Hari: " .. tostring(dq.Day) .. "  |  Claimed: " .. tostring(getClaimedCount(dq)) .. "/3")
        table.insert(l, "")
        for i, slot in ipairs(dq.Slots or {}) do
            local got = slot.Got or 0
            local goal = slot.Goal or 1
            local st = (got >= goal) and "OK" or ".."
            local cl = (bountyState.trackedClaimed[i] or slot.Claimed == true) and " [claimed]" or ""
            table.insert(l, string.format("%d. [%s] %s%s", i, st, slotProgressText(slot), cl))
        end
        if bountyState.running and bountyState.status ~= "" then
            table.insert(l, "")
            table.insert(l, ">> " .. bountyState.status)
        end
        statusLabel.Text = table.concat(l, "\n")
    end

    -- FIX: loop berhenti kalau GUI sudah ditutup
    task.spawn(function()
        while not destroyed and screenGui.Parent do
            pcall(updateStatus)
            task.wait(2)
        end
    end)

    bountyToggle = AddToggle(pageEvents, "Auto Bounty Hunter & Claim Reward", 2, function(state)
        if state then
            if snipeToggle and snipeToggle.Get() then snipeToggle.Set(false) end
            if trainToggle and trainToggle.Get() then trainToggle.Set(false) end
            startBounty(function() bountyToggle.Set(false, true) end)
        else
            stopBounty()
            notify("Auto Bounty: OFF")
        end
    end)
    _G.__whanz_bountyToggle = bountyToggle -- opsional, kompatibilitas

end

selectTab(tabs[1])

-- ==========================================
-- FPS & PING WIDGET (tengah atas layar, tidak bisa di-drag)
-- ==========================================
local StatsService = game:GetService("Stats")
local statsConn = nil

local statsFrame = Instance.new("Frame")
statsFrame.Name = "StatsWidget"
statsFrame.AnchorPoint = Vector2.new(0.5, 0)
statsFrame.Position = UDim2.new(0.5, 0, 0, 12)
statsFrame.Size = UDim2.new(0, 205, 0, 50)
statsFrame.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
statsFrame.BackgroundTransparency = 0.08
statsFrame.BorderSizePixel = 0
statsFrame.Active = false -- tidak ada drag
statsFrame.ZIndex = 50
statsFrame.Parent = screenGui
corner(statsFrame, 16)
stroke(statsFrame, Color3.new(1, 1, 1), 0.9, 1)

local statsIcon = Instance.new("Frame")
statsIcon.Size = UDim2.new(0, 36, 0, 36)
statsIcon.Position = UDim2.new(0, 8, 0.5, -18)
statsIcon.BackgroundColor3 = Color3.fromRGB(34, 34, 44)
statsIcon.BorderSizePixel = 0
statsIcon.ZIndex = 51
statsIcon.Parent = statsFrame
corner(statsIcon, 18)

-- Logo W (pengganti ikon detak jantung)
if logoAsset then
    local w = Instance.new("ImageLabel")
    w.Size = UDim2.new(0.74, 0, 0.74, 0)
    w.Position = UDim2.new(0.13, 0, 0.13, 0)
    w.BackgroundTransparency = 1
    w.Image = logoAsset
    w.ScaleType = Enum.ScaleType.Fit
    w.ZIndex = 52
    w.Parent = statsIcon
else
    local w = Instance.new("TextLabel")
    w.Size = UDim2.new(1, 0, 1, 0)
    w.BackgroundTransparency = 1
    w.Text = "W"
    w.TextColor3 = Color3.new(1, 1, 1)
    w.Font = Enum.Font.GothamBlack
    w.TextSize = 20
    w.ZIndex = 52
    w.Parent = statsIcon
end

local statsLine = Instance.new("TextLabel")
statsLine.Size = UDim2.new(1, -60, 0, 20)
statsLine.Position = UDim2.new(0, 54, 0, 8)
statsLine.BackgroundTransparency = 1
statsLine.RichText = true
statsLine.Text = "-- FPS  <font color=\"#8c8c9b\">.</font>  -- ms"
statsLine.TextColor3 = Color3.new(1, 1, 1)
statsLine.Font = Enum.Font.GothamBold
statsLine.TextSize = 14
statsLine.TextXAlignment = Enum.TextXAlignment.Left
statsLine.ZIndex = 51
statsLine.Parent = statsFrame

local statsSub = Instance.new("TextLabel")
statsSub.Size = UDim2.new(1, -60, 0, 14)
statsSub.Position = UDim2.new(0, 54, 0, 28)
statsSub.BackgroundTransparency = 1
statsSub.Text = "Whanz Community"
statsSub.TextColor3 = Color3.fromRGB(170, 170, 185)
statsSub.Font = Enum.Font.Gotham
statsSub.TextSize = 11
statsSub.TextXAlignment = Enum.TextXAlignment.Left
statsSub.ZIndex = 51
statsSub.Parent = statsFrame

local function statColor(value, good, warn, higherIsBetter)
    local ok, mid
    if higherIsBetter then
        ok, mid = value >= good, value >= warn
    else
        ok, mid = value <= good, value <= warn
    end
    if ok then return "#" .. Color3.fromRGB(80, 220, 110):ToHex() end
    if mid then return "#" .. Color3.fromRGB(255, 200, 60):ToHex() end
    return "#" .. Color3.fromRGB(255, 80, 90):ToHex()
end

do
    local frames, lastT = 0, os.clock()
    statsConn = RunService.RenderStepped:Connect(function()
        frames = frames + 1
        local now = os.clock()
        if now - lastT >= 0.5 then
            local fps = math.floor(frames / (now - lastT) + 0.5)
            frames, lastT = 0, now
            local ping = 0
            pcall(function()
                ping = math.floor(StatsService.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
            end)
            statsLine.Text = string.format(
                '<font color="%s">%d FPS</font>  <font color="#8c8c9b">&#183;</font>  <font color="%s">%d ms</font>',
                statColor(fps, 50, 30, true), fps,
                statColor(ping, 100, 200, false), ping
            )
        end
    end)
end

-- ==========================================
-- MINIMIZE
-- ==========================================
local logoMin = Instance.new("TextButton")
logoMin.Size = UDim2.new(1, 0, 1, 0)
logoMin.BackgroundColor3 = Color3.fromRGB(22, 22, 30)
logoMin.BackgroundTransparency = 0
logoMin.BorderSizePixel = 0
logoMin.Text = ""
logoMin.AutoButtonColor = false
logoMin.ZIndex = 30
logoMin.Visible = false
logoMin.Parent = mainFrame
-- Squircle: sudut membulat besar (~28% sisi) seperti logo S
do
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0.28, 0)
    c.Parent = logoMin
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new(Color3.fromRGB(52, 52, 66), Color3.fromRGB(12, 12, 18))
    g.Rotation = 90
    g.Parent = logoMin
    stroke(logoMin, Color3.new(1, 1, 1), 0.8, 1.5)

    if logoAsset then
        local img = Instance.new("ImageLabel")
        img.Size = UDim2.new(0.7, 0, 0.7, 0)
        img.Position = UDim2.new(0.15, 0, 0.15, 0)
        img.BackgroundTransparency = 1
        img.Image = logoAsset
        img.ScaleType = Enum.ScaleType.Fit
        img.ZIndex = 31
        img.Parent = logoMin
    else
        local t = Instance.new("TextLabel")
        t.Size = UDim2.new(1, 0, 1, 0)
        t.BackgroundTransparency = 1
        t.Text = "W"
        t.TextColor3 = Color3.new(1, 1, 1)
        t.Font = Enum.Font.GothamBlack
        t.TextSize = 32
        t.ZIndex = 31
        t.Parent = logoMin
    end
end

local logoWasDragged = makeDraggable(logoMin, mainFrame)
local isMinimized = false

local function setMinimized(state)
    isMinimized = state
    if state then
        body.Visible = false
        toast.Visible = false
        mainStroke.Enabled = false
        mainFrame.BackgroundTransparency = 1
        logoMin.Visible = true
        tween(mainFrame, 0.25, {Size = CONFIG.SizeMinimize})
    else
        tween(mainFrame, 0.25, {Size = CONFIG.SizeNormal})
        mainFrame.BackgroundTransparency = 0
        mainStroke.Enabled = true
        logoMin.Visible = false
        task.delay(0.12, function()
            if not isMinimized and not destroyed then
                body.Visible = true
                toast.Visible = true
            end
        end)
    end
end

btnMin.MouseButton1Click:Connect(function() setMinimized(true) end)
logoMin.MouseButton1Click:Connect(function()
    if logoWasDragged() then return end
    setMinimized(false)
end)

btnClose.MouseButton1Click:Connect(function()
    destroyed = true
    if statsConn then statsConn:Disconnect(); statsConn = nil end
    stopSnipe()
    stopTrain()
    stopBounty()
    for _, c in ipairs(dragConns) do pcall(function() c:Disconnect() end) end
    screenGui:Destroy()
end)

notify("Whanz Hub loaded")
