-- ============================================
-- WhnzLoader - Main Loader (Fixed)
-- ============================================

local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")

-- URL GitHub lu (Pastiin pakai 'main' atau 'master' sesuai branch lu)
local BASE_URL = "https://raw.githubusercontent.com/juanazza151-byte/Whnz-Loader/main/"
local LOADER_URL = BASE_URL .. "loader.lua"

-- ============================================
-- UI NOTIFIKASI (Sederhana & Modern)
-- ============================================
local function notify(title, text, duration)
    duration = duration or 5
    
    local oldGui = CoreGui:FindFirstChild("WhnzNotifyGui")
    if oldGui then oldGui:Destroy() end

    local gui = Instance.new("ScreenGui")
    gui.Name = "WhnzNotifyGui"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    gui.Parent = CoreGui

    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 260, 0, 0)
    -- Posisi di kanan bawah, agak naik dikit
    frame.Position = UDim2.new(1, -280, 1, -130)
    frame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
    frame.BackgroundTransparency = 0.05
    frame.BorderSizePixel = 0
    frame.ClipsDescendants = true
    frame.Parent = gui

    -- Sudut membulat
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = frame

    -- Garis tepi (border) ungu tipis
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(120, 80, 255)
    stroke.Thickness = 1
    stroke.Transparency = 0.3
    stroke.Parent = frame

    -- Garis aksen ungu di kiri
    local accent = Instance.new("Frame")
    accent.Size = UDim2.new(0, 3, 1, 0)
    accent.BackgroundColor3 = Color3.fromRGB(120, 80, 255)
    accent.BorderSizePixel = 0
    accent.Parent = frame

    -- Judul (Bold)
    local titleLbl = Instance.new("TextLabel")
    titleLbl.Size = UDim2.new(1, -15, 0, 20)
    titleLbl.Position = UDim2.new(0, 12, 0, 8)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Text = title
    titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    titleLbl.TextSize = 14
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.Parent = frame

    -- Isi teks
    local textLbl = Instance.new("TextLabel")
    textLbl.Size = UDim2.new(1, -15, 0, 40)
    textLbl.Position = UDim2.new(0, 12, 0, 30)
    textLbl.BackgroundTransparency = 1
    textLbl.Text = text
    textLbl.TextColor3 = Color3.fromRGB(180, 180, 190)
    textLbl.TextSize = 12
    textLbl.Font = Enum.Font.Gotham
    textLbl.TextWrapped = true
    textLbl.TextXAlignment = Enum.TextXAlignment.Left
    textLbl.TextYAlignment = Enum.TextYAlignment.Top
    textLbl.Parent = frame

    -- Animasi Slide & Fade (Masuk)
    frame.Position = UDim2.new(1, -250, 1, -130) -- Mulai dari luar layar dikit
    TweenService:Create(frame, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, 260, 0, 75),
        Position = UDim2.new(1, -280, 1, -130)
    }):Play()

    -- Animasi Keluar
    task.delay(duration, function()
        if frame and frame.Parent then
            TweenService:Create(frame, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                Size = UDim2.new(0, 260, 0, 0),
                BackgroundTransparency = 1
            }):Play()
            if stroke then stroke.Transparency = 1 end
            task.wait(0.35)
            if gui then gui:Destroy() end
        end
    end)
end

-- ============================================
-- 1. AMBIL NAMA GAME & NOTIF PERTAMA
-- ============================================
local function getGameName()
    -- Coba ambil via API resmi
    local ok, res = pcall(function()
        return HttpService:GetAsync("https://games.roblox.com/v1/games?universeIds=" .. game.GameId)
    end)
    
    if ok and res then
        local data = HttpService:JSONDecode(res)
        if data.data and data.data[1] and data.data[1].name then
            return data.data[1].name
        end
    end
    
    -- Jika gagal (API Block), pakai alternatif lain (Place Name)
    local ok2, res2 = pcall(function()
        return HttpService:GetAsync("https://games.roblox.com/v1/games/multiget-place-details?placeIds=" .. game.PlaceId)
    end)
    
    if ok2 and res2 then
        local data2 = HttpService:JSONDecode(res2)
        if data2 and data2[1] and data2[1].name then
            return data2[1].name
        end
    end
    
    -- Fallback terakhir: ambil nama dari DataModel game lu sendiri (biasanya nama Place)
    return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name or "Roblox Game"
end

local gameName = getGameName()
notify("WhnzLoaderOnTop", "Loading game: " .. gameName, 5)

task.wait(1.5)

-- ============================================
-- 2. TARIK INDEX.LUA & CARI SCRIPT
-- ============================================
local mapOk, mapData = pcall(function()
    -- Gunakan HttpGet (lebih stabil di executor) dan tambahkan header user-agent
    return game:HttpGet(BASE_URL .. "index.lua?v=" .. tostring(os.time()))
end)

if not mapOk or not mapData or mapData:find("404: Not Found") then
    notify("WhnzLoaderOnTop", "Gagal load index.lua!\nCek koneksi / URL GitHub.", 6)
    return
end

local mapFunc, gameMap = pcall(function() return loadstring(mapData)() end)

if not mapFunc or not gameMap then
    notify("WhnzLoaderOnTop", "Format index.lua error!\nCek kodingan index.lua.", 6)
    return
end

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
    return game:HttpGet(entry.url .. "?v=" .. tostring(os.time()))
end)

if not scriptOk or not scriptCode then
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

-- Auto Execute setelah teleport (opsional, aman)
local qot = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
if qot then
    pcall(function()
        qot('loadstring(game:HttpGet("' .. LOADER_URL .. '?v=' .. tostring(os.time()) .. '"))()')
    end)
end
