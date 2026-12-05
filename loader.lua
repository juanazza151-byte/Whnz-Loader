-- ============================================
-- WhnzLoader - Main Loader
-- ============================================

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")

-- URL GitHub lu
local BASE_URL = "https://raw.githubusercontent.com/juanazza151-byte/Whnz-Loader/main/"
local LOADER_URL = BASE_URL .. "loader.lua"

-- ============================================
-- FUNGSI NOTIFIKASI (Kanan Bawah)
-- ============================================
local function notify(title, text, duration)
    duration = duration or 5
    local existing = CoreGui:FindFirstChild("WhnzNotifyGui")
    if existing then existing:Destroy() end

    local gui = Instance.new("ScreenGui")
    gui.Name = "WhnzNotifyGui"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    gui.Parent = CoreGui

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 280, 0, 0)
    frame.Position = UDim2.new(1, -300, 1, -150)
    frame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
    frame.BackgroundTransparency = 0.1
    frame.BorderSizePixel = 0
    frame.ClipsDescendants = true
    frame.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = frame

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(120, 80, 255)
    stroke.Thickness = 1.5
    stroke.Parent = frame

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Size = UDim2.new(1, -20, 0, 24)
    titleLbl.Position = UDim2.new(0, 10, 0, 8)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Text = title
    titleLbl.TextColor3 = Color3.fromRGB(180, 150, 255)
    titleLbl.TextSize = 16
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.Parent = frame

    local textLbl = Instance.new("TextLabel")
    textLbl.Size = UDim2.new(1, -20, 0, 60)
    textLbl.Position = UDim2.new(0, 10, 0, 32)
    textLbl.BackgroundTransparency = 1
    textLbl.Text = text
    textLbl.TextColor3 = Color3.fromRGB(230, 230, 230)
    textLbl.TextSize = 13
    textLbl.Font = Enum.Font.Gotham
    textLbl.TextWrapped = true
    textLbl.TextXAlignment = Enum.TextXAlignment.Left
    textLbl.TextYAlignment = Enum.TextYAlignment.Top
    textLbl.Parent = frame

    -- Animasi masuk
    TweenService:Create(frame, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, 280, 0, 100)
    }):Play()

    -- Animasi keluar
    task.delay(duration, function()
        if frame and frame.Parent then
            TweenService:Create(frame, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                Size = UDim2.new(0, 280, 0, 0),
                BackgroundTransparency = 1
            }):Play()
            task.wait(0.35)
            if gui then gui:Destroy() end
        end
    end)
end

-- ============================================
-- 1. AMBIL NAMA GAME & NOTIF PERTAMA
-- ============================================
local function getGameName()
    local ok, res = pcall(function()
        return HttpService:GetAsync("https://games.roblox.com/v1/games?universeIds=" .. game.GameId)
    end)
    if ok and res then
        local data = HttpService:JSONDecode(res)
        if data.data and data.data[1] then
            return data.data[1].name
        end
    end
    return "Unknown Game"
end

local gameName = getGameName()
notify("WhnzLoaderOnTop", "Loading game: " .. gameName, 5)

task.wait(1.5) -- Jeda dikit biar notif pertama kebaca

-- ============================================
-- 2. TARIK INDEX.LUA & CARI SCRIPT
-- ============================================
local mapOk, mapData = pcall(function()
    return HttpService:GetAsync(BASE_URL .. "index.lua?v=" .. tostring(os.time()))
end)

if not mapOk then
    notify("WhnzLoaderOnTop", "Gagal load index.lua!\nCek koneksi / URL GitHub.", 6)
    return
end

local gameMap = loadstring(mapData)()
local placeId = tostring(game.PlaceId)
local entry = gameMap[placeId] or gameMap["Default"]

if not entry or not entry.url or entry.url == "" then
    notify("WhnzLoaderOnTop", "Game ini belum didukung.\nPlaceId: " .. placeId, 6)
    return
end

-- ============================================
-- 3. TARIK SCRIPT GAME & EKSEKUSI
-- ============================================
local scriptOk, scriptCode = pcall(function()
    return HttpService:GetAsync(entry.url .. "?v=" .. tostring(os.time()))
end)

if not scriptOk then
    notify("WhnzLoaderOnTop", "Gagal download script game!", 6)
    return
end

local runOk, runErr = pcall(function()
    loadstring(scriptCode)()
end)

if runOk then
    notify("WhnzLoaderOnTop", "All Script Has Succes Load!\nHave Fun!", 5)
else
    notify("WhnzLoaderOnTop", "Error saat eksekusi:\n" .. tostring(runErr), 6)
end
