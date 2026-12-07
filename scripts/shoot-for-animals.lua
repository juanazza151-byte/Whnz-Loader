--[[
    =========================================
         WHANZ HUB | Snipe For Animals
         Auto Snipe + Auto Trainer (1 file)
         (Fixed: kamera stabil + anchor badan)
    =========================================
]]

-- ==========================================
-- SERVICES
-- ==========================================
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local rs = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Hapus UI lama kalau script di-execute dua kali
for _, g in ipairs(playerGui:GetChildren()) do
    if g.Name == "WhanzHubUI" then g:Destroy() end
end

-- ==========================================
-- KONFIGURASI
-- ==========================================
local CONFIG = {
    URL_LOGO = "https://i.postimg.cc/JnsqdbQb/Logo-W-Putih-dengan-Aksen-Swoosh.png",
    URL_BG   = "https://i.postimg.cc/52j6znNV/1796560196380.jpg",

    FILE_LOGO = "WhanzHub_logo_v2.png",
    FILE_BG   = "WhanzHub_bg_v2.jpg",

    HubName  = "Whanz Hub | ",
    GameName = "Snipe For Animals",

    SizeNormal   = UDim2.new(0, 580, 0, 380),
    SizeMinimize = UDim2.new(0, 64, 0, 64),
    StartPosition = UDim2.new(0.5, -290, 0.5, -190),

    Accent = Color3.fromRGB(120, 110, 255),
}

-- ==========================================
-- DOWNLOAD GAMBAR
-- ==========================================
local function checkImage(data)
    if type(data) ~= "string" or #data < 100 then return false, "kosong / terlalu kecil" end
    local b1, b2, b3, b4 = data:byte(1, 4)
    if b1 == 0x89 and b2 == 0x50 and b3 == 0x4E and b4 == 0x47 then return true, "png" end
    if b1 == 0xFF and b2 == 0xD8 and b3 == 0xFF then return true, "jpg" end
    if data:sub(1, 4) == "RIFF" and data:sub(9, 12) == "WEBP" then
        return false, "format WEBP (Roblox tidak support, konversi ke PNG/JPG)"
    end
    return false, "bukan gambar valid (kemungkinan halaman HTML, bukan link langsung)"
end

local function loadImage(url, fileName)
    if not (writefile and isfile and getcustomasset) then
        warn("[Whanz Hub] Executor tidak support writefile/getcustomasset, gambar dilewati")
        return nil
    end

    local ok, result = pcall(function()
        if isfile(fileName) then
            local cached = readfile and readfile(fileName)
            if cached == nil or checkImage(cached) then
                return getcustomasset(fileName)
            end
            if delfile then delfile(fileName) end
        end

        local data = game:HttpGet(url)
        local valid, info = checkImage(data)
        if not valid then error(info) end

        writefile(fileName, data)
        task.wait(0.3)
        return getcustomasset(fileName)
    end)

    if ok and result and result ~= "" then
        return result
    end
    warn("[Whanz Hub] Gagal load gambar (" .. fileName .. "): " .. tostring(result))
    return nil
end

local logoAsset = loadImage(CONFIG.URL_LOGO, CONFIG.FILE_LOGO)
local bgAsset   = loadImage(CONFIG.URL_BG, CONFIG.FILE_BG)

-- ==========================================
-- HELPER UI
-- ==========================================
local function corner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 8)
    c.Parent = parent
    return c
end

local function stroke(parent, color, transparency, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color or Color3.fromRGB(255, 255, 255)
    s.Transparency = transparency or 0.85
    s.Thickness = thickness or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = parent
    return s
end

local function padding(parent, l, t, r, b)
    local p = Instance.new("UIPadding")
    p.PaddingLeft = UDim.new(0, l or 0)
    p.PaddingTop = UDim.new(0, t or 0)
    p.PaddingRight = UDim.new(0, r or 0)
    p.PaddingBottom = UDim.new(0, b or 0)
    p.Parent = parent
    return p
end

local function tween(obj, time, props)
    local t = TweenService:Create(obj, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
    t:Play()
    return t
end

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

    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            if delta.Magnitude > 5 then moved = true end
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)

    return function() return moved end
end

-- ==========================================
-- SCREEN GUI & MAIN FRAME
-- ==========================================
local screenGui = Instance.new("ScreenGui")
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

-- ==========================================
-- BACKGROUND & OVERLAY
-- ==========================================
local bgImage = Instance.new("ImageLabel")
bgImage.Name = "Background"
bgImage.Size = UDim2.new(1, 0, 1, 0)
bgImage.BackgroundTransparency = 1
bgImage.BorderSizePixel = 0
bgImage.ScaleType = Enum.ScaleType.Crop
bgImage.ZIndex = 1
bgImage.Parent = body
corner(bgImage, 12)

if bgAsset then
    bgImage.Image = bgAsset
else
    bgImage.Visible = false
    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new(Color3.fromRGB(30, 24, 60), Color3.fromRGB(12, 12, 20))
    grad.Rotation = 45
    grad.Parent = mainFrame
end

local overlay = Instance.new("Frame")
overlay.Name = "Overlay"
overlay.Size = UDim2.new(1, 0, 1, 0)
overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
overlay.BackgroundTransparency = 0.45
overlay.BorderSizePixel = 0
overlay.ZIndex = 2
overlay.Parent = body
corner(overlay, 12)

-- ==========================================
-- HEADER
-- ==========================================
local header = Instance.new("Frame")
header.Name = "Header"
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
    local headerLogo = Instance.new("ImageLabel")
    headerLogo.Size = UDim2.new(0, 30, 0, 30)
    headerLogo.Position = UDim2.new(0, 12, 0.5, -15)
    headerLogo.BackgroundTransparency = 1
    headerLogo.Image = logoAsset
    headerLogo.ScaleType = Enum.ScaleType.Fit
    headerLogo.ZIndex = 4
    headerLogo.Parent = header
    titleOffset = 50
end

local titleText = Instance.new("TextLabel")
titleText.Size = UDim2.new(1, -140, 1, 0)
titleText.Position = UDim2.new(0, titleOffset, 0, 0)
titleText.BackgroundTransparency = 1
titleText.Text = CONFIG.HubName .. CONFIG.GameName
titleText.TextColor3 = Color3.fromRGB(255, 255, 255)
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

-- ==========================================
-- SIDEBAR & CONTENT
-- ==========================================
local sidebar = Instance.new("Frame")
sidebar.Name = "Sidebar"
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
contentHolder.Name = "Content"
contentHolder.Size = UDim2.new(1, -150, 1, -64)
contentHolder.Position = UDim2.new(0, 142, 0, 54)
contentHolder.BackgroundColor3 = Color3.fromRGB(10, 10, 16)
contentHolder.BackgroundTransparency = 0.35
contentHolder.BorderSizePixel = 0
contentHolder.ZIndex = 3
contentHolder.Parent = body
corner(contentHolder, 8)
stroke(contentHolder, Color3.new(1, 1, 1), 0.9)

-- Toast notifikasi
local toast = Instance.new("TextLabel")
toast.Size = UDim2.new(0, 240, 0, 28)
toast.Position = UDim2.new(0.5, -120, 1, -42)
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
    toastToken = toastToken + 1
    local my = toastToken
    toast.Text = msg
    tween(toast, 0.2, {BackgroundTransparency = 0.1, TextTransparency = 0})
    tween(toastStroke, 0.2, {Transparency = 0.4})
    task.delay(2.2, function()
        if my == toastToken then
            tween(toast, 0.3, {BackgroundTransparency = 1, TextTransparency = 1})
            tween(toastStroke, 0.3, {Transparency = 1})
        end
    end)
end

-- ==========================================
-- SISTEM TAB
-- ==========================================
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

    local indicator = Instance.new("Frame")
    indicator.Size = UDim2.new(0, 3, 0, 18)
    indicator.Position = UDim2.new(0, -9, 0.5, -9)
    indicator.BackgroundColor3 = CONFIG.Accent
    indicator.BorderSizePixel = 0
    indicator.Visible = false
    indicator.ZIndex = 5
    indicator.Parent = btn
    corner(indicator, 2)

    local page = Instance.new("ScrollingFrame")
    page.Name = tabName .. "Page"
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

    local tab = {button = btn, page = page, indicator = indicator}
    table.insert(tabs, tab)
    btn.MouseButton1Click:Connect(function() selectTab(tab) end)
    return page
end

-- ==========================================
-- KOMPONEN: TOGGLE
-- ==========================================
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
    function obj.Set(newState, silent)
        if newState == state then return end
        state = newState
        tween(switch, 0.2, {BackgroundColor3 = state and CONFIG.Accent or Color3.fromRGB(60, 60, 75)})
        tween(knob, 0.2, {Position = state and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)})
        if not silent then task.spawn(callback, state) end
    end

    click.MouseButton1Click:Connect(function() obj.Set(not state) end)
    return obj
end

-- ==========================================
-- KOMPONEN: FILTER SECTION
-- ==========================================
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

    local function makeAction(text, xScale, xOffset)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0.5, -3, 1, 0)
        b.Position = UDim2.new(xScale, xOffset, 0, 0)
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
                BackgroundColor3 = active and e.color or Color3.fromRGB(45, 45, 58),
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
        stroke(chip, e.color, 0.5, 1)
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
-- DATA: ZONA & RARITY
-- ==========================================
local AREAS = {
    {name = "Farm", minZ = 0, maxZ = 149}, {name = "Forest", minZ = 150, maxZ = 219},
    {name = "Savanna", minZ = 220, maxZ = 329}, {name = "Jungle", minZ = 330, maxZ = 449},
    {name = "Desert", minZ = 450, maxZ = 549}, {name = "Snow", minZ = 550, maxZ = 649},
    {name = "Swamp", minZ = 650, maxZ = 699}, {name = "Ocean", minZ = 700, maxZ = 759},
    {name = "Deep Sea", minZ = 760, maxZ = 890}, {name = "Dino", minZ = 900, maxZ = 995},
    {name = "Circus", minZ = 1000, maxZ = 1080}, {name = "Spooky", minZ = 1081, maxZ = 1175},
    {name = "Volcano", minZ = 1180, maxZ = 1280}, {name = "Sakura", minZ = 1300, maxZ = 1400},
    {name = "Robot City", minZ = 1400, maxZ = 1500}, {name = "Kingdom", minZ = 1500, maxZ = 1600},
    {name = "Myth", minZ = 1600, maxZ = 1800}, {name = "Alien Planet", minZ = 1800, maxZ = 9999},
}

local RARITIES = {
    {name = "Common", animals = {"Chick", "Pig", "Bunny", "Cow", "Sheep", "MushroomMan", "Meerkat", "Monkey", "Owl"}},
    {name = "Uncommon", animals = {"Fox", "Zebra", "Hyena", "Sloth", "Tapir", "TikiMan", "OstrichRider", "Walrus", "Dolphin", "GhostPirate"}},
    {name = "Rare", animals = {"Moose", "RhinoGuard", "Mummy", "Cobra", "Snowman", "PolarBear", "MummyCroc", "Jaguar", "Shark", "Narwhal"}},
    {name = "Epic", animals = {"PeacockEmperor", "Gorilla", "Triceratops", "Mammoth", "Sandworm", "SkeletonHorse", "Pufferfish", "Anglerfish", "Raptor"}},
    {name = "Legendary", animals = {"Lion", "Rhino", "Stegosaurus", "Wendigo", "GlacierBear", "Anubis", "ScorpionKing", "SeaSerpent", "CoralWhale", "Whale"}},
    {name = "Mythic", animals = {"StegoFortress", "BoneChief", "SeaKing", "Kraken", "Vampire", "Nightmare", "LavaBull", "VolcanoTurtle", "CircusSeal", "JackInTheBox", "StrongmanGorilla"}},
    {name = "Secret", animals = {"TRex", "Pterodactyl", "Leviathan", "WorldSerpent", "HeadlessHorseman", "SpiderQueen", "LavaTitan", "FireDemon", "SkeletonKing", "Werewolf"}},
    {name = "Ancient", animals = {"BalloonHydra", "PuppetMaster", "BoneDragon", "DemonBull", "Hellhound", "LuckyCat", "HoardDragon", "SawMantis", "RocketRhino"}},
    {name = "Divine", animals = {"MagmaDragon", "DemonKing", "Kirin", "Kitsune", "MechaGorilla", "MechaRex"}},
    {name = "Ethereal", animals = {"CloudDragon", "ClockworkOwl"}},
    {name = "Cosmic", animals = {"Abductor", "CelestialEclipse"}},
    {name = "Eternal", animals = {}},
}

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
}

local selectedAreas = {}
local selectedRarities = {}
for _, a in ipairs(AREAS) do selectedAreas[a.name] = true end
for _, r in ipairs(RARITIES) do selectedRarities[r.name] = true end

local function getAnimalArea(zPos)
    for _, a in ipairs(AREAS) do
        if zPos >= a.minZ and zPos <= a.maxZ then return a.name end
    end
    return "Unknown"
end

local function getAnimalRarity(animalName)
    for _, r in ipairs(RARITIES) do
        for _, name in ipairs(r.animals) do
            if name == animalName then return r.name end
        end
    end
    return "Unknown"
end

-- ==========================================
-- LOGIKA AUTO SNIPE (FIXED)
-- ==========================================
local TP_POS = Vector3.new(-0.08, 4.85, 12.70)
local CAM_POS = Vector3.new(-0.70, 15.97, -11.96)
local CAM_LOOK = Vector3.new(0.023, -0.364, 0.931)
local TWEEN_SPEED = 100

local snipeRunning = false
local snipeSession = 0
local camLocked = false
local camConn = nil
local activeTween = nil
local hiddenGuis = {}
local targetCamPos = CAM_POS
local targetCamLook = CAM_POS + CAM_LOOK

-- Anchor state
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
            if gui.Name == name and gui.Enabled then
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

-- ===== ANCHOR =====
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
    return true
end

local function startCameraLoop()
    if camLocked then return end
    camLocked = true
    local cam = workspace.CurrentCamera
    cam.CameraType = Enum.CameraType.Scriptable
    cam.CFrame = CFrame.new(targetCamPos, targetCamLook)
    camConn = RunService.RenderStepped:Connect(function()
        if not camLocked then return end
        local goal = CFrame.new(targetCamPos, targetCamLook)
        cam.CFrame = cam.CFrame:Lerp(goal, 0.25)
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

local function startSnipe(onFail)
    if snipeRunning then return end
    snipeRunning = true
    snipeSession = snipeSession + 1
    local mySession = snipeSession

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
        if not (snipeRunning and snipeSession == mySession) then return end

        -- Anchor badan setelah sampai posisi TP
        anchorCharacter()

        autoEquip()
        -- Reset kamera ke posisi diam sebelum mulai loop
        targetCamPos = CAM_POS
        targetCamLook = CAM_POS + CAM_LOOK
        startCameraLoop()
        hideGameGuis()

        while snipeRunning and snipeSession == mySession do
            local waitTime = 0
            while isCutsceneActive() and snipeRunning and snipeSession == mySession and waitTime < 10 do
                task.wait(0.2)
                waitTime = waitTime + 0.2
            end
            if not (snipeRunning and snipeSession == mySession) then break end

            local validTargets = {}
            for _, animal in ipairs(findAnimals()) do
                local area = getAnimalArea(animal.pos.Z)
                local rarity = getAnimalRarity(animal.name)
                local areaOk = (area == "Unknown") or selectedAreas[area] == true
                local rarityOk = (rarity == "Unknown") or selectedRarities[rarity] == true
                if areaOk and rarityOk then
                    table.insert(validTargets, animal)
                end
            end

            table.sort(validTargets, function(a, b)
                return (a.pos - CAM_POS).Magnitude < (b.pos - CAM_POS).Magnitude
            end)

            if #validTargets > 0 then
                local target = validTargets[1]
                targetCamPos = CAM_POS
                targetCamLook = target.pos
                task.wait(0.18)
                pcall(function() herdShoot:FireServer(target.herdId, true) end)
                targetCamPos = CAM_POS
                targetCamLook = CAM_POS + CAM_LOOK
                task.wait(0.15)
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
    targetCamPos = CAM_POS
    targetCamLook = CAM_POS + CAM_LOOK
    unlockCamera()
    restoreGameGuis()
    unanchorCharacter()
end

-- ==========================================
-- LOGIKA AUTO TRAINER
-- ==========================================
local trainRunning = false
local trainSession = 0

local function findMyPlot()
    local afkStations = workspace:FindFirstChild("AfkStations")
    if not afkStations then return nil end
    for _, plot in ipairs(afkStations:GetChildren()) do
        local owner = plot:GetAttribute("Owner")
        if owner and tostring(owner) == tostring(player.UserId) then
            return plot
        end
    end
    return nil
end

local function teleportToMyPlot()
    local plot = findMyPlot()
    if not plot then return false, "Plot tidak ditemukan" end

    local zone = plot:FindFirstChild("Zone")
    local targetPos = nil

    if zone then
        local zonePart = zone:FindFirstChildWhichIsA("BasePart")
        if zonePart then
            targetPos = zonePart.Position
        elseif zone.PrimaryPart then
            targetPos = zone.PrimaryPart.Position
        end
    end

    if not targetPos then
        local mannequin = plot:FindFirstChild("Mannequin")
        local dummy = mannequin and mannequin:FindFirstChild("Dummy")
        local p = dummy and dummy:FindFirstChildWhichIsA("BasePart")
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
    return true, "TP ke plot " .. tostring(plot:GetAttribute("DisplayName") or plot.Name)
end

local function tryTriggerBoost(afkBoost)
    local afk = playerGui:FindFirstChild("AfkStation")
    local tap = afk and afk:FindFirstChild("Tap")
    if tap and tap.Visible then
        pcall(function() afkBoost:FireServer() end)
    end
end

local function startTrain(onFail)
    if trainRunning then return end
    trainRunning = true
    trainSession = trainSession + 1
    local mySession = trainSession

    task.spawn(function()
        local afkBoost = getRemote("AfkBoost")
        if not afkBoost then
            trainRunning = false
            notify("Remote AfkBoost tidak ditemukan")
            onFail()
            return
        end

        local ok, msg = teleportToMyPlot()
        if not ok then
            trainRunning = false
            notify(msg)
            onFail()
            return
        end
        notify(msg)

        while trainRunning and trainSession == mySession do
            pcall(tryTriggerBoost, afkBoost)
            task.wait(0.3)
        end
    end)
end

local function stopTrain()
    trainRunning = false
    trainSession = trainSession + 1
end

-- ==========================================
-- BANGUN TAB & ISI
-- ==========================================
local pageSnipe = AddTab("Auto Snipe")
local pageTrain = AddTab("Auto Trainer")

local snipeToggle, trainToggle

-- ---- TAB: AUTO SNIPE ----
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
            startSnipe(function() snipeToggle.Set(false, true) end)
            notify("Auto Snipe: ON")
        else
            stopSnipe()
            notify("Auto Snipe: OFF")
        end
    end)
end

-- ---- TAB: AUTO TRAINER ----
do
    trainToggle = AddToggle(pageTrain, "Auto Trainer", 1, function(state)
        if state then
            if snipeToggle and snipeToggle.Get() then snipeToggle.Set(false) end
            startTrain(function() trainToggle.Set(false, true) end)
        else
            stopTrain()
            notify("Auto Trainer: OFF")
        end
    end)
end

selectTab(tabs[1])

-- ==========================================
-- MINIMIZE & CLOSE
-- ==========================================
local logoMin = Instance.new("ImageButton")
logoMin.Name = "LogoMinimize"
logoMin.Size = UDim2.new(1, 0, 1, 0)
logoMin.BackgroundTransparency = 1
logoMin.ScaleType = Enum.ScaleType.Fit
logoMin.ZIndex = 30
logoMin.Visible = false
logoMin.Parent = mainFrame
if logoAsset then
    logoMin.Image = logoAsset
else
    logoMin.Image = ""
    logoMin.BackgroundTransparency = 0
    logoMin.BackgroundColor3 = CONFIG.Accent
    logoMin.AutoButtonColor = false
    corner(logoMin, 12)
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
            if not isMinimized then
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
    stopSnipe()
    stopTrain()
    screenGui:Destroy()
end)

notify("Whanz Hub loaded")
