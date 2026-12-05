-- ============================================
-- Test Script: TP 10 Stud Loop (WhnzLoader)
-- ============================================

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer

-- Hapus GUI lama kalau ada
local old = CoreGui:FindFirstChild("WhnzTestGui")
if old then old:Destroy() end

local running = false
local stopFlag = false

-- ============================================
-- GUI kecil (kiri atas)
-- ============================================
local gui = Instance.new("ScreenGui")
gui.Name = "WhnzTestGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 500
gui.Parent = CoreGui

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 200, 0, 110)
main.Position = UDim2.new(0, 20, 0, 20)
main.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
main.BorderSizePixel = 0
main.Active = true
main.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = main

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(120, 80, 255)
stroke.Thickness = 1.5
stroke.Parent = main

-- Judul
local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 24)
title.BackgroundTransparency = 1
title.Text = "WhnzLoader • Test"
title.TextColor3 = Color3.fromRGB(180, 150, 255)
title.TextSize = 13
title.Font = Enum.Font.GothamBold
title.Parent = main

-- Status
local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -10, 0, 16)
status.Position = UDim2.new(0, 5, 0, 24)
status.BackgroundTransparency = 1
status.Text = "Status: Idle"
status.TextColor3 = Color3.fromRGB(200, 200, 200)
status.TextSize = 11
status.Font = Enum.Font.Gotham
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = main

-- Container tombol
local btnHolder = Instance.new("Frame")
btnHolder.Size = UDim2.new(1, -10, 0, 30)
btnHolder.Position = UDim2.new(0, 5, 0, 45)
btnHolder.BackgroundTransparency = 1
btnHolder.Parent = main

local function makeBtn(text, color, posX)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 60, 1, 0)
    b.Position = UDim2.new(0, posX, 0, 0)
    b.BackgroundColor3 = color
    b.Text = text
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.TextSize = 12
    b.Font = Enum.Font.GothamBold
    b.AutoButtonColor = true
    b.BorderSizePixel = 0
    b.Parent = btnHolder
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 6)
    c.Parent = b
    return b
end

local startBtn = makeBtn("Start", Color3.fromRGB(60, 160, 80), 0)
local stopBtn  = makeBtn("Stop",  Color3.fromRGB(180, 60, 60), 65)
local closeBtn = makeBtn("Close", Color3.fromRGB(80, 80, 90), 130)

-- ============================================
-- Logika TP
-- ============================================
local function getChar()
    local char = player.Character
    if not char then return nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    return char, hrp
end

local function tpLoop()
    while running and not stopFlag do
        local char, hrp = getChar()
        if char and hrp then
            local look = hrp.CFrame.LookVector
            hrp.CFrame = hrp.CFrame + look * 10
        end
        task.wait(0.1)
    end
    running = false
    stopFlag = false
    status.Text = "Status: Stopped"
end

startBtn.MouseButton1Click:Connect(function()
    if running then return end
    running = true
    stopFlag = false
    status.Text = "Status: Running..."
    task.spawn(tpLoop)
end)

stopBtn.MouseButton1Click:Connect(function()
    stopFlag = true
    running = false
    status.Text = "Status: Stopped"
end)

closeBtn.MouseButton1Click:Connect(function()
    stopFlag = true
    running = false
    gui:Destroy()
end)

-- ============================================
-- Fitur Drag GUI
-- ============================================
local dragging, dragStart, startPos

main.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = main.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,
                                  startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)
