--[[
    GARDEN GROWING GAME - SELF-CONTAINED INSTALLATION SCRIPT

    Copy this entire script and paste it into Roblox Studio Command Bar, then press Enter.

    The script will create:
    - Player data system with 100 starting coins
    - Seeds Sailer NPC
    - 9 garden plots (3x3 grid)
    - Shop GUI for buying/selling
    - Plant growth system with 4 stages
    - Harvesting system
    - Inventory UI

    NO EXTERNAL FILES NEEDED - Everything is embedded in this script!
]]

print("=== GARDEN GROWING GAME - INSTALLATION STARTED ===")

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

-- ============================================
-- CLEANUP
-- ============================================
print("\n[1/7] Cleaning up existing objects...")

local function safeDestroy(parent, childName)
    local child = parent:FindFirstChild(childName)
    if child then child:Destroy() end
end

safeDestroy(ReplicatedStorage, "GameModules")
safeDestroy(ReplicatedStorage, "ShopEvent")
safeDestroy(ReplicatedStorage, "PlantEvent")
safeDestroy(ReplicatedStorage, "HarvestEvent")
safeDestroy(Workspace, "SeedsSailer")
safeDestroy(Workspace, "GardenArea")
safeDestroy(StarterGui, "ShopGui")
safeDestroy(StarterGui, "SeedSelectorGui")
safeDestroy(StarterGui, "InventoryGui")
safeDestroy(ServerScriptService, "PlayerDataScript")
safeDestroy(ServerScriptService, "ShopHandler")
safeDestroy(ServerScriptService, "PlantingScript")
safeDestroy(ServerScriptService, "GrowthScript")
safeDestroy(ServerScriptService, "HarvestScript")

local StarterPlayerScripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
if StarterPlayerScripts then
    safeDestroy(StarterPlayerScripts, "ShopClient")
    safeDestroy(StarterPlayerScripts, "PlantingClient")
    safeDestroy(StarterPlayerScripts, "HarvestClient")
    safeDestroy(StarterPlayerScripts, "InventoryClient")
end

print("✓ Cleanup complete")

-- ============================================
-- STEP 1: CREATE SEED DATA MODULE
-- ============================================
print("\n[2/7] Creating SeedData module...")

local GameModules = Instance.new("Folder")
GameModules.Name = "GameModules"
GameModules.Parent = ReplicatedStorage

local SeedData = Instance.new("ModuleScript")
SeedData.Name = "SeedData"
SeedData.Parent = GameModules
SeedData.Source = [[
local SeedData = {
    Carrot = {
        Name = "Carrot",
        Cost = 10,
        GrowTime = 30,
        SellPrice = 25,
        Color = Color3.fromRGB(255, 140, 0)
    },
    Tomato = {
        Name = "Tomato",
        Cost = 25,
        GrowTime = 60,
        SellPrice = 60,
        Color = Color3.fromRGB(255, 50, 50)
    },
    Wheat = {
        Name = "Wheat",
        Cost = 50,
        GrowTime = 90,
        SellPrice = 120,
        Color = Color3.fromRGB(255, 215, 0)
    }
}
return SeedData
]]

print("✓ SeedData module created")

-- ============================================
-- STEP 2: CREATE SERVER SCRIPTS
-- ============================================
print("\n[3/7] Creating server scripts...")

-- PlayerDataScript
local PlayerDataScript = Instance.new("Script")
PlayerDataScript.Name = "PlayerDataScript"
PlayerDataScript.Parent = ServerScriptService
PlayerDataScript.Source = [[
local Players = game:GetService("Players")
local PlayerData = {}

local function createPlayerData(player)
    PlayerData[player.UserId] = {
        Coins = 100,
        Inventory = {},
        PlantedCrops = {}
    }
    local leaderstats = Instance.new("Folder")
    leaderstats.Name = "leaderstats"
    leaderstats.Parent = player
    local coins = Instance.new("IntValue")
    coins.Name = "Coins"
    coins.Value = 100
    coins.Parent = leaderstats
    print("Player data created for: " .. player.Name .. " with 100 coins")
end

local function removePlayerData(player)
    PlayerData[player.UserId] = nil
end

Players.PlayerAdded:Connect(createPlayerData)
Players.PlayerRemoving:Connect(removePlayerData)

for _, player in ipairs(Players:GetPlayers()) do
    createPlayerData(player)
end

_G.PlayerData = PlayerData
]]

-- ShopHandler
local ShopHandler = Instance.new("Script")
ShopHandler.Name = "ShopHandler"
ShopHandler.Parent = ServerScriptService
ShopHandler.Source = [[
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RemoteEvent = Instance.new("RemoteEvent")
RemoteEvent.Name = "ShopEvent"
RemoteEvent.Parent = ReplicatedStorage

local SeedData = require(ReplicatedStorage.GameModules.SeedData)

RemoteEvent.OnServerEvent:Connect(function(player, action, itemName)
    local leaderstats = player:FindFirstChild("leaderstats")
    if not leaderstats then return end
    local coins = leaderstats:FindFirstChild("Coins")
    if not coins then return end
    local playerData = _G.PlayerData[player.UserId]
    if not playerData then return end

    if action == "BuySeed" then
        local seedInfo = SeedData[itemName]
        if not seedInfo then return end
        if coins.Value >= seedInfo.Cost then
            coins.Value = coins.Value - seedInfo.Cost
            playerData.Coins = coins.Value
            if not playerData.Inventory[itemName] then
                playerData.Inventory[itemName] = 0
            end
            playerData.Inventory[itemName] = playerData.Inventory[itemName] + 1
            print(player.Name .. " bought " .. itemName .. " seed")
            RemoteEvent:FireClient(player, "UpdateInventory", playerData.Inventory)
        else
            RemoteEvent:FireClient(player, "Error", "Not enough coins!")
        end
    elseif action == "SellProduct" then
        local seedInfo = SeedData[itemName]
        if not seedInfo then return end
        local productName = itemName .. "Product"
        if playerData.Inventory[productName] and playerData.Inventory[productName] > 0 then
            playerData.Inventory[productName] = playerData.Inventory[productName] - 1
            coins.Value = coins.Value + seedInfo.SellPrice
            playerData.Coins = coins.Value
            print(player.Name .. " sold " .. itemName .. " for " .. seedInfo.SellPrice)
            RemoteEvent:FireClient(player, "UpdateInventory", playerData.Inventory)
        else
            RemoteEvent:FireClient(player, "Error", "You don't have any " .. itemName .. " to sell!")
        end
    end
end)
]]

-- PlantingScript
local PlantingScript = Instance.new("Script")
PlantingScript.Name = "PlantingScript"
PlantingScript.Parent = ServerScriptService
PlantingScript.Source = [[
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local workspace = game:GetService("Workspace")

local PlantEvent = Instance.new("RemoteEvent")
PlantEvent.Name = "PlantEvent"
PlantEvent.Parent = ReplicatedStorage

local SeedData = require(ReplicatedStorage.GameModules.SeedData)
local GardenArea = workspace:WaitForChild("GardenArea")

PlantEvent.OnServerEvent:Connect(function(player, action, plotName, seedType)
    if action == "Plant" then
        local playerData = _G.PlayerData[player.UserId]
        if not playerData then return end
        if not playerData.Inventory[seedType] or playerData.Inventory[seedType] <= 0 then
            PlantEvent:FireClient(player, "Error", "You don't have any " .. seedType .. " seeds!")
            return
        end
        local plot = GardenArea:FindFirstChild(plotName)
        if not plot then return end
        local isPlanted = plot:FindFirstChild("IsPlanted")
        if not isPlanted or isPlanted.Value then
            PlantEvent:FireClient(player, "Error", "This plot is already planted!")
            return
        end
        playerData.Inventory[seedType] = playerData.Inventory[seedType] - 1
        isPlanted.Value = true
        plot.PlantType.Value = seedType
        plot.PlantTime.Value = tick()
        local ground = plot.PrimaryPart
        local plant = Instance.new("Part")
        plant.Name = "Plant"
        plant.Size = Vector3.new(1, 0.5, 1)
        plant.Position = ground.Position + Vector3.new(0, 1, 0)
        plant.BrickColor = BrickColor.new("Camo")
        plant.Anchored = true
        plant.Parent = plot
        print(player.Name .. " planted " .. seedType .. " in " .. plotName)
        PlantEvent:FireClient(player, "PlantSuccess", seedType)
    end
end)

for _, plot in pairs(GardenArea:GetChildren()) do
    local ground = plot:FindFirstChild("Ground")
    if ground then
        local clickDetector = ground:FindFirstChild("ClickDetector")
        if clickDetector then
            clickDetector.MouseClick:Connect(function(player)
                local isPlanted = plot:FindFirstChild("IsPlanted")
                if isPlanted and not isPlanted.Value then
                    PlantEvent:FireClient(player, "ShowSeedSelector", plot.Name)
                end
            end)
        end
    end
end
]]

-- GrowthScript
local GrowthScript = Instance.new("Script")
GrowthScript.Name = "GrowthScript"
GrowthScript.Parent = ServerScriptService
GrowthScript.Source = [[
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local workspace = game:GetService("Workspace")

local SeedData = require(ReplicatedStorage:WaitForChild("GameModules"):WaitForChild("SeedData"))
local GardenArea = workspace:WaitForChild("GardenArea")

local function updatePlantGrowth(plot)
    local isPlanted = plot:FindFirstChild("IsPlanted")
    local plantType = plot:FindFirstChild("PlantType")
    local plantTime = plot:FindFirstChild("PlantTime")
    local plant = plot:FindFirstChild("Plant")

    if not isPlanted or not isPlanted.Value or not plant then return end
    if not plantType or plantType.Value == "" then return end

    local seedInfo = SeedData[plantType.Value]
    if not seedInfo then return end

    local elapsedTime = tick() - plantTime.Value
    local growthProgress = math.min(elapsedTime / seedInfo.GrowTime, 1)

    if growthProgress < 0.33 then
        plant.Size = Vector3.new(0.5, 0.5, 0.5)
        plant.BrickColor = BrickColor.new("Camo")
        plant.Transparency = 0
    elseif growthProgress < 0.66 then
        plant.Size = Vector3.new(1, 1.5, 1)
        plant.BrickColor = BrickColor.new("Earth green")
        plant.Transparency = 0
    elseif growthProgress < 1 then
        plant.Size = Vector3.new(1.5, 2, 1.5)
        plant.BrickColor = BrickColor.new("Bright green")
        plant.Transparency = 0
    else
        plant.Size = Vector3.new(2, 2.5, 2)
        plant.BrickColor = BrickColor.new(seedInfo.Color)
        plant.Transparency = 0
        local readyToHarvest = plot:FindFirstChild("ReadyToHarvest")
        if not readyToHarvest then
            readyToHarvest = Instance.new("BoolValue")
            readyToHarvest.Name = "ReadyToHarvest"
            readyToHarvest.Value = true
            readyToHarvest.Parent = plot
        else
            readyToHarvest.Value = true
        end
        if not plant:FindFirstChild("Sparkle") then
            local sparkle = Instance.new("Sparkles")
            sparkle.Name = "Sparkle"
            sparkle.SparkleColor = seedInfo.Color
            sparkle.Parent = plant
        end
    end

    local ground = plot.PrimaryPart
    plant.Position = ground.Position + Vector3.new(0, ground.Size.Y/2 + plant.Size.Y/2, 0)
end

while true do
    task.wait(1)
    for _, plot in pairs(GardenArea:GetChildren()) do
        if plot:IsA("Model") then
            updatePlantGrowth(plot)
        end
    end
end
]]

-- HarvestScript
local HarvestScript = Instance.new("Script")
HarvestScript.Name = "HarvestScript"
HarvestScript.Parent = ServerScriptService
HarvestScript.Source = [[
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local workspace = game:GetService("Workspace")

local HarvestEvent = Instance.new("RemoteEvent")
HarvestEvent.Name = "HarvestEvent"
HarvestEvent.Parent = ReplicatedStorage

local SeedData = require(ReplicatedStorage.GameModules.SeedData)
local GardenArea = workspace:WaitForChild("GardenArea")

HarvestEvent.OnServerEvent:Connect(function(player, action, plotName)
    if action == "Harvest" then
        local playerData = _G.PlayerData[player.UserId]
        if not playerData then return end
        local plot = GardenArea:FindFirstChild(plotName)
        if not plot then return end
        local isPlanted = plot:FindFirstChild("IsPlanted")
        local readyToHarvest = plot:FindFirstChild("ReadyToHarvest")
        local plantType = plot:FindFirstChild("PlantType")

        if not isPlanted or not isPlanted.Value then
            HarvestEvent:FireClient(player, "Error", "Nothing planted here!")
            return
        end
        if not readyToHarvest or not readyToHarvest.Value then
            HarvestEvent:FireClient(player, "Error", "Plant is not ready to harvest yet!")
            return
        end

        local cropType = plantType.Value
        local productName = cropType .. "Product"
        if not playerData.Inventory[productName] then
            playerData.Inventory[productName] = 0
        end
        playerData.Inventory[productName] = playerData.Inventory[productName] + 1
        local plant = plot:FindFirstChild("Plant")
        if plant then plant:Destroy() end
        isPlanted.Value = false
        plantType.Value = ""
        readyToHarvest.Value = false
        plot.PlantTime.Value = 0
        print(player.Name .. " harvested " .. cropType)
        HarvestEvent:FireClient(player, "HarvestSuccess", cropType, playerData.Inventory)
    end
end)

for _, plot in pairs(GardenArea:GetChildren()) do
    local ground = plot:FindFirstChild("Ground")
    if ground then
        local clickDetector = ground:FindFirstChild("ClickDetector")
        if clickDetector then
            clickDetector.MouseClick:Connect(function(player)
                local isPlanted = plot:FindFirstChild("IsPlanted")
                local readyToHarvest = plot:FindFirstChild("ReadyToHarvest")
                if isPlanted then
                    if isPlanted.Value and readyToHarvest and readyToHarvest.Value then
                        HarvestEvent:FireServer("Harvest", plot.Name)
                    elseif not isPlanted.Value then
                        local PlantEvent = ReplicatedStorage:FindFirstChild("PlantEvent")
                        if PlantEvent then
                            PlantEvent:FireClient(player, "ShowSeedSelector", plot.Name)
                        end
                    end
                end
            end)
        end
    end
end
]]

print("✓ 5 server scripts created")

-- ============================================
-- STEP 3: CREATE WORKSPACE OBJECTS
-- ============================================
print("\n[4/7] Creating workspace objects...")

-- Seeds Sailer NPC
local SeedsSailer = Instance.new("Model")
SeedsSailer.Name = "SeedsSailer"
SeedsSailer.Parent = Workspace

local Torso = Instance.new("Part")
Torso.Name = "Torso"
Torso.Size = Vector3.new(2, 2, 1)
Torso.Position = Vector3.new(0, 3, -10)
Torso.BrickColor = BrickColor.new("Bright green")
Torso.Anchored = true
Torso.Parent = SeedsSailer

local Head = Instance.new("Part")
Head.Name = "Head"
Head.Size = Vector3.new(1.5, 1.5, 1.5)
Head.Position = Vector3.new(0, 5, -10)
Head.BrickColor = BrickColor.new("Light orange")
Head.Shape = Enum.PartType.Ball
Head.Anchored = true
Head.Parent = SeedsSailer

local Humanoid = Instance.new("Humanoid")
Humanoid.Parent = SeedsSailer

SeedsSailer.PrimaryPart = Torso

local BillboardGui = Instance.new("BillboardGui")
BillboardGui.Size = UDim2.new(0, 200, 0, 50)
BillboardGui.StudsOffset = Vector3.new(0, 3, 0)
BillboardGui.AlwaysOnTop = true
BillboardGui.Parent = Head

local NameLabel = Instance.new("TextLabel")
NameLabel.Size = UDim2.new(1, 0, 1, 0)
NameLabel.BackgroundTransparency = 1
NameLabel.Text = "Seeds Sailer"
NameLabel.TextColor3 = Color3.new(1, 1, 1)
NameLabel.TextScaled = true
NameLabel.Font = Enum.Font.SourceSansBold
NameLabel.Parent = BillboardGui

local ProximityPrompt = Instance.new("ProximityPrompt")
ProximityPrompt.ObjectText = "Seeds Sailer"
ProximityPrompt.ActionText = "Open Shop"
ProximityPrompt.MaxActivationDistance = 10
ProximityPrompt.Parent = Torso

-- Garden Plots
local GardenArea = Instance.new("Folder")
GardenArea.Name = "GardenArea"
GardenArea.Parent = Workspace

local plotSize = 4
local spacing = 1
local startX = -10
local startZ = 5

for row = 0, 2 do
    for col = 0, 2 do
        local Plot = Instance.new("Model")
        Plot.Name = "GardenPlot_" .. (row * 3 + col + 1)
        Plot.Parent = GardenArea

        local Ground = Instance.new("Part")
        Ground.Name = "Ground"
        Ground.Size = Vector3.new(plotSize, 0.5, plotSize)
        Ground.Position = Vector3.new(
            startX + col * (plotSize + spacing),
            0.25,
            startZ + row * (plotSize + spacing)
        )
        Ground.BrickColor = BrickColor.new("Dirt brown")
        Ground.Anchored = true
        Ground.Parent = Plot

        local Border = Instance.new("SelectionBox")
        Border.Adornee = Ground
        Border.Color3 = Color3.fromRGB(100, 70, 50)
        Border.LineThickness = 0.05
        Border.Parent = Ground

        local ClickDetector = Instance.new("ClickDetector")
        ClickDetector.MaxActivationDistance = 15
        ClickDetector.Parent = Ground

        local IsPlanted = Instance.new("BoolValue")
        IsPlanted.Name = "IsPlanted"
        IsPlanted.Value = false
        IsPlanted.Parent = Plot

        local PlantType = Instance.new("StringValue")
        PlantType.Name = "PlantType"
        PlantType.Value = ""
        PlantType.Parent = Plot

        local PlantTime = Instance.new("NumberValue")
        PlantTime.Name = "PlantTime"
        PlantTime.Value = 0
        PlantTime.Parent = Plot

        Plot.PrimaryPart = Ground
    end
end

print("✓ NPC and 9 garden plots created")

-- ============================================
-- STEP 4: CREATE GUI ELEMENTS
-- ============================================
print("\n[5/7] Creating GUI elements...")

-- Shop GUI
local ShopGui = Instance.new("ScreenGui")
ShopGui.Name = "ShopGui"
ShopGui.ResetOnSpawn = false
ShopGui.Parent = StarterGui

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 500, 0, 400)
MainFrame.Position = UDim2.new(0.5, -250, 0.5, -200)
MainFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
MainFrame.BorderSizePixel = 2
MainFrame.Visible = false
MainFrame.Parent = ShopGui

local Title = Instance.new("TextLabel")
Title.Name = "Title"
Title.Size = UDim2.new(1, 0, 0, 40)
Title.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
Title.Text = "Seeds Sailer Shop"
Title.TextColor3 = Color3.new(1, 1, 1)
Title.TextSize = 24
Title.Font = Enum.Font.SourceSansBold
Title.Parent = MainFrame

local CloseButton = Instance.new("TextButton")
CloseButton.Name = "CloseButton"
CloseButton.Size = UDim2.new(0, 30, 0, 30)
CloseButton.Position = UDim2.new(1, -35, 0, 5)
CloseButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
CloseButton.Text = "X"
CloseButton.TextColor3 = Color3.new(1, 1, 1)
CloseButton.TextSize = 20
CloseButton.Font = Enum.Font.SourceSansBold
CloseButton.Parent = MainFrame

local BuyFrame = Instance.new("Frame")
BuyFrame.Name = "BuyFrame"
BuyFrame.Size = UDim2.new(0.48, 0, 0, 300)
BuyFrame.Position = UDim2.new(0.02, 0, 0, 50)
BuyFrame.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
BuyFrame.Parent = MainFrame

local BuyTitle = Instance.new("TextLabel")
BuyTitle.Name = "BuyTitle"
BuyTitle.Size = UDim2.new(1, 0, 0, 30)
BuyTitle.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
BuyTitle.Text = "Buy Seeds"
BuyTitle.TextColor3 = Color3.new(1, 1, 1)
BuyTitle.TextSize = 18
BuyTitle.Font = Enum.Font.SourceSansBold
BuyTitle.Parent = BuyFrame

local SellFrame = Instance.new("Frame")
SellFrame.Name = "SellFrame"
SellFrame.Size = UDim2.new(0.48, 0, 0, 300)
SellFrame.Position = UDim2.new(0.5, 0, 0, 50)
SellFrame.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
SellFrame.Parent = MainFrame

local SellTitle = Instance.new("TextLabel")
SellTitle.Name = "SellTitle"
SellTitle.Size = UDim2.new(1, 0, 0, 30)
SellTitle.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
SellTitle.Text = "Sell Products"
SellTitle.TextColor3 = Color3.new(1, 1, 1)
SellTitle.TextSize = 18
SellTitle.Font = Enum.Font.SourceSansBold
SellTitle.Parent = SellFrame

local seedTypes = {"Carrot", "Tomato", "Wheat"}
local seedCosts = {10, 25, 50}
local seedSellPrices = {25, 60, 120}

for i, seedName in ipairs(seedTypes) do
    local BuyButton = Instance.new("TextButton")
    BuyButton.Name = "Buy" .. seedName
    BuyButton.Size = UDim2.new(0.9, 0, 0, 60)
    BuyButton.Position = UDim2.new(0.05, 0, 0, 40 + (i-1) * 70)
    BuyButton.BackgroundColor3 = Color3.fromRGB(70, 130, 70)
    BuyButton.Text = seedName .. " Seed\n" .. seedCosts[i] .. " coins"
    BuyButton.TextColor3 = Color3.new(1, 1, 1)
    BuyButton.TextSize = 16
    BuyButton.Font = Enum.Font.SourceSans
    BuyButton.Parent = BuyFrame

    local SellButton = Instance.new("TextButton")
    SellButton.Name = "Sell" .. seedName
    SellButton.Size = UDim2.new(0.9, 0, 0, 60)
    SellButton.Position = UDim2.new(0.05, 0, 0, 40 + (i-1) * 70)
    SellButton.BackgroundColor3 = Color3.fromRGB(130, 100, 70)
    SellButton.Text = "Sell " .. seedName .. "\n" .. seedSellPrices[i] .. " coins (Have: 0)"
    SellButton.TextColor3 = Color3.new(1, 1, 1)
    SellButton.TextSize = 16
    SellButton.Font = Enum.Font.SourceSans
    SellButton.Parent = SellFrame
end

-- Seed Selector GUI
local SeedSelectorGui = Instance.new("ScreenGui")
SeedSelectorGui.Name = "SeedSelectorGui"
SeedSelectorGui.ResetOnSpawn = false
SeedSelectorGui.Parent = StarterGui

local SelectorFrame = Instance.new("Frame")
SelectorFrame.Name = "SelectorFrame"
SelectorFrame.Size = UDim2.new(0, 300, 0, 250)
SelectorFrame.Position = UDim2.new(0.5, -150, 0.5, -125)
SelectorFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
SelectorFrame.BorderSizePixel = 2
SelectorFrame.Visible = false
SelectorFrame.Parent = SeedSelectorGui

local SelectorTitle = Instance.new("TextLabel")
SelectorTitle.Name = "SelectorTitle"
SelectorTitle.Size = UDim2.new(1, 0, 0, 40)
SelectorTitle.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
SelectorTitle.Text = "Select Seed to Plant"
SelectorTitle.TextColor3 = Color3.new(1, 1, 1)
SelectorTitle.TextSize = 20
SelectorTitle.Font = Enum.Font.SourceSansBold
SelectorTitle.Parent = SelectorFrame

local CloseSelector = Instance.new("TextButton")
CloseSelector.Name = "CloseSelector"
CloseSelector.Size = UDim2.new(0, 30, 0, 30)
CloseSelector.Position = UDim2.new(1, -35, 0, 5)
CloseSelector.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
CloseSelector.Text = "X"
CloseSelector.TextColor3 = Color3.new(1, 1, 1)
CloseSelector.TextSize = 18
CloseSelector.Font = Enum.Font.SourceSansBold
CloseSelector.Parent = SelectorFrame

for i, seedName in ipairs(seedTypes) do
    local SeedButton = Instance.new("TextButton")
    SeedButton.Name = "Select" .. seedName
    SeedButton.Size = UDim2.new(0.9, 0, 0, 50)
    SeedButton.Position = UDim2.new(0.05, 0, 0, 50 + (i-1) * 60)
    SeedButton.BackgroundColor3 = Color3.fromRGB(70, 130, 70)
    SeedButton.Text = seedName .. " (Have: 0)"
    SeedButton.TextColor3 = Color3.new(1, 1, 1)
    SeedButton.TextSize = 18
    SeedButton.Font = Enum.Font.SourceSans
    SeedButton.Parent = SelectorFrame
end

-- Inventory GUI
local InventoryGui = Instance.new("ScreenGui")
InventoryGui.Name = "InventoryGui"
InventoryGui.ResetOnSpawn = false
InventoryGui.Parent = StarterGui

local InventoryFrame = Instance.new("Frame")
InventoryFrame.Name = "InventoryFrame"
InventoryFrame.Size = UDim2.new(0, 250, 0, 300)
InventoryFrame.Position = UDim2.new(0, 10, 0.5, -150)
InventoryFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
InventoryFrame.BackgroundTransparency = 0.2
InventoryFrame.BorderSizePixel = 2
InventoryFrame.Parent = InventoryGui

local InvTitle = Instance.new("TextLabel")
InvTitle.Size = UDim2.new(1, 0, 0, 35)
InvTitle.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
InvTitle.BackgroundTransparency = 0.3
InvTitle.Text = "Inventory"
InvTitle.TextColor3 = Color3.new(1, 1, 1)
InvTitle.TextSize = 20
InvTitle.Font = Enum.Font.SourceSansBold
InvTitle.Parent = InventoryFrame

local CoinsLabel = Instance.new("TextLabel")
CoinsLabel.Name = "CoinsLabel"
CoinsLabel.Size = UDim2.new(1, -10, 0, 30)
CoinsLabel.Position = UDim2.new(0, 5, 0, 40)
CoinsLabel.BackgroundTransparency = 1
CoinsLabel.Text = "Coins: 100"
CoinsLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
CoinsLabel.TextSize = 18
CoinsLabel.Font = Enum.Font.SourceSansBold
CoinsLabel.TextXAlignment = Enum.TextXAlignment.Left
CoinsLabel.Parent = InventoryFrame

local SeedsLabel = Instance.new("TextLabel")
SeedsLabel.Size = UDim2.new(1, -10, 0, 25)
SeedsLabel.Position = UDim2.new(0, 5, 0, 75)
SeedsLabel.BackgroundTransparency = 1
SeedsLabel.Text = "Seeds:"
SeedsLabel.TextColor3 = Color3.new(1, 1, 1)
SeedsLabel.TextSize = 16
SeedsLabel.Font = Enum.Font.SourceSansBold
SeedsLabel.TextXAlignment = Enum.TextXAlignment.Left
SeedsLabel.Parent = InventoryFrame

for i, seedName in ipairs(seedTypes) do
    local SeedItem = Instance.new("TextLabel")
    SeedItem.Name = seedName .. "Count"
    SeedItem.Size = UDim2.new(1, -20, 0, 20)
    SeedItem.Position = UDim2.new(0, 10, 0, 100 + (i-1) * 25)
    SeedItem.BackgroundTransparency = 1
    SeedItem.Text = "  " .. seedName .. ": 0"
    SeedItem.TextColor3 = Color3.new(0.9, 0.9, 0.9)
    SeedItem.TextSize = 14
    SeedItem.Font = Enum.Font.SourceSans
    SeedItem.TextXAlignment = Enum.TextXAlignment.Left
    SeedItem.Parent = InventoryFrame
end

local ProductsLabel = Instance.new("TextLabel")
ProductsLabel.Size = UDim2.new(1, -10, 0, 25)
ProductsLabel.Position = UDim2.new(0, 5, 0, 180)
ProductsLabel.BackgroundTransparency = 1
ProductsLabel.Text = "Products:"
ProductsLabel.TextColor3 = Color3.new(1, 1, 1)
ProductsLabel.TextSize = 16
ProductsLabel.Font = Enum.Font.SourceSansBold
ProductsLabel.TextXAlignment = Enum.TextXAlignment.Left
ProductsLabel.Parent = InventoryFrame

for i, seedName in ipairs(seedTypes) do
    local ProductItem = Instance.new("TextLabel")
    ProductItem.Name = seedName .. "ProductCount"
    ProductItem.Size = UDim2.new(1, -20, 0, 20)
    ProductItem.Position = UDim2.new(0, 10, 0, 205 + (i-1) * 25)
    ProductItem.BackgroundTransparency = 1
    ProductItem.Text = "  " .. seedName .. ": 0"
    ProductItem.TextColor3 = Color3.new(0.9, 0.9, 0.9)
    ProductItem.TextSize = 14
    ProductItem.Font = Enum.Font.SourceSans
    ProductItem.TextXAlignment = Enum.TextXAlignment.Left
    ProductItem.Parent = InventoryFrame
end

print("✓ 3 GUI elements created")

-- ============================================
-- STEP 5: CREATE CLIENT SCRIPTS
-- ============================================
print("\n[6/7] Creating client scripts...")

if not StarterPlayerScripts then
    StarterPlayerScripts = Instance.new("Folder")
    StarterPlayerScripts.Name = "StarterPlayerScripts"
    StarterPlayerScripts.Parent = StarterPlayer
end

-- ShopClient
local ShopClient = Instance.new("LocalScript")
ShopClient.Name = "ShopClient"
ShopClient.Parent = StarterPlayerScripts
ShopClient.Source = [[
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local ShopGui = playerGui:WaitForChild("ShopGui")
local MainFrame = ShopGui:WaitForChild("MainFrame")
local CloseButton = MainFrame:WaitForChild("CloseButton")

repeat task.wait() until ReplicatedStorage:FindFirstChild("ShopEvent")
local ShopEvent = ReplicatedStorage.ShopEvent

local SeedData = require(ReplicatedStorage:WaitForChild("GameModules"):WaitForChild("SeedData"))

local workspace = game:GetService("Workspace")
local SeedsSailer = workspace:WaitForChild("SeedsSailer")
local Torso = SeedsSailer:WaitForChild("Torso")
local ProximityPrompt = Torso:WaitForChild("ProximityPrompt")

ProximityPrompt.Triggered:Connect(function()
    MainFrame.Visible = true
end)

CloseButton.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
end)

local BuyFrame = MainFrame:WaitForChild("BuyFrame")
for seedName, seedInfo in pairs(SeedData) do
    local buyButton = BuyFrame:FindFirstChild("Buy" .. seedName)
    if buyButton then
        buyButton.MouseButton1Click:Connect(function()
            ShopEvent:FireServer("BuySeed", seedName)
        end)
    end
end

local SellFrame = MainFrame:WaitForChild("SellFrame")
for seedName, seedInfo in pairs(SeedData) do
    local sellButton = SellFrame:FindFirstChild("Sell" .. seedName)
    if sellButton then
        sellButton.MouseButton1Click:Connect(function()
            ShopEvent:FireServer("SellProduct", seedName)
        end)
    end
end

ShopEvent.OnClientEvent:Connect(function(action, data)
    if action == "UpdateInventory" then
        for seedName in pairs(SeedData) do
            local productName = seedName .. "Product"
            local count = data[productName] or 0
            local sellButton = SellFrame:FindFirstChild("Sell" .. seedName)
            if sellButton then
                local seedInfo = SeedData[seedName]
                sellButton.Text = "Sell " .. seedName .. "\n" .. seedInfo.SellPrice .. " coins (Have: " .. count .. ")"
            end
        end
    elseif action == "Error" then
        print("Shop Error: " .. data)
    end
end)
]]

-- PlantingClient
local PlantingClient = Instance.new("LocalScript")
PlantingClient.Name = "PlantingClient"
PlantingClient.Parent = StarterPlayerScripts
PlantingClient.Source = [[
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

repeat task.wait() until ReplicatedStorage:FindFirstChild("PlantEvent")
local PlantEvent = ReplicatedStorage.PlantEvent

local SeedSelectorGui = playerGui:WaitForChild("SeedSelectorGui")
local SelectorFrame = SeedSelectorGui:WaitForChild("SelectorFrame")
local CloseSelector = SelectorFrame:WaitForChild("CloseSelector")

local SeedData = require(ReplicatedStorage:WaitForChild("GameModules"):WaitForChild("SeedData"))
local currentPlot = nil

CloseSelector.MouseButton1Click:Connect(function()
    SelectorFrame.Visible = false
    currentPlot = nil
end)

local function updateSeedCounts(inventory)
    for seedName in pairs(SeedData) do
        local button = SelectorFrame:FindFirstChild("Select" .. seedName)
        if button then
            local count = inventory[seedName] or 0
            button.Text = seedName .. " (Have: " .. count .. ")"
        end
    end
end

for seedName in pairs(SeedData) do
    local button = SelectorFrame:FindFirstChild("Select" .. seedName)
    if button then
        button.MouseButton1Click:Connect(function()
            if currentPlot then
                PlantEvent:FireServer("Plant", currentPlot, seedName)
                SelectorFrame.Visible = false
                currentPlot = nil
            end
        end)
    end
end

PlantEvent.OnClientEvent:Connect(function(action, data)
    if action == "ShowSeedSelector" then
        currentPlot = data
        SelectorFrame.Visible = true
        task.wait(0.1)
    elseif action == "PlantSuccess" then
        print("Successfully planted " .. data)
    elseif action == "Error" then
        print("Planting Error: " .. data)
    end
end)

local ShopEvent = ReplicatedStorage:WaitForChild("ShopEvent")
ShopEvent.OnClientEvent:Connect(function(action, data)
    if action == "UpdateInventory" then
        updateSeedCounts(data)
    end
end)
]]

-- HarvestClient
local HarvestClient = Instance.new("LocalScript")
HarvestClient.Name = "HarvestClient"
HarvestClient.Parent = StarterPlayerScripts
HarvestClient.Source = [[
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local workspace = game:GetService("Workspace")

repeat task.wait() until ReplicatedStorage:FindFirstChild("HarvestEvent")
local HarvestEvent = ReplicatedStorage.HarvestEvent

local GardenArea = workspace:WaitForChild("GardenArea")

for _, plot in pairs(GardenArea:GetChildren()) do
    local ground = plot:FindFirstChild("Ground")
    if ground then
        local clickDetector = ground:FindFirstChild("ClickDetector")
        if clickDetector then
            clickDetector.MouseClick:Connect(function()
                local isPlanted = plot:FindFirstChild("IsPlanted")
                local readyToHarvest = plot:FindFirstChild("ReadyToHarvest")
                if isPlanted and isPlanted.Value and readyToHarvest and readyToHarvest.Value then
                    HarvestEvent:FireServer("Harvest", plot.Name)
                end
            end)
        end
    end
end

HarvestEvent.OnClientEvent:Connect(function(action, data, inventory)
    if action == "HarvestSuccess" then
        print("Successfully harvested " .. data)
        local ShopEvent = ReplicatedStorage:FindFirstChild("ShopEvent")
        if ShopEvent and inventory then
            ShopEvent:FireClient(Players.LocalPlayer, "UpdateInventory", inventory)
        end
    elseif action == "Error" then
        print("Harvest Error: " .. data)
    end
end)
]]

-- InventoryClient
local InventoryClient = Instance.new("LocalScript")
InventoryClient.Name = "InventoryClient"
InventoryClient.Parent = StarterPlayerScripts
InventoryClient.Source = [[
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local InventoryGui = playerGui:WaitForChild("InventoryGui")
local InventoryFrame = InventoryGui:WaitForChild("InventoryFrame")
local CoinsLabel = InventoryFrame:WaitForChild("CoinsLabel")

local SeedData = require(ReplicatedStorage:WaitForChild("GameModules"):WaitForChild("SeedData"))

local leaderstats = player:WaitForChild("leaderstats")
local coins = leaderstats:WaitForChild("Coins")

local function updateCoins()
    CoinsLabel.Text = "Coins: " .. coins.Value
end

coins.Changed:Connect(updateCoins)
updateCoins()

local ShopEvent = ReplicatedStorage:WaitForChild("ShopEvent")
ShopEvent.OnClientEvent:Connect(function(action, data)
    if action == "UpdateInventory" then
        for seedName in pairs(SeedData) do
            local seedCount = data[seedName] or 0
            local seedLabel = InventoryFrame:FindFirstChild(seedName .. "Count")
            if seedLabel then
                seedLabel.Text = "  " .. seedName .. ": " .. seedCount
            end
            local productName = seedName .. "Product"
            local productCount = data[productName] or 0
            local productLabel = InventoryFrame:FindFirstChild(seedName .. "ProductCount")
            if productLabel then
                productLabel.Text = "  " .. seedName .. ": " .. productCount
            end
        end
    end
end)
]]

print("✓ 4 client scripts created")

-- ============================================
-- STEP 6: VERIFICATION
-- ============================================
print("\n[7/7] Verifying installation...")

local function verifyExists(service, path)
    local obj = service
    for _, name in ipairs(path) do
        obj = obj:FindFirstChild(name)
        if not obj then
            warn("✗ Missing: " .. table.concat(path, " > "))
            return false
        end
    end
    return true
end

local allGood = true
allGood = verifyExists(ReplicatedStorage, {"GameModules", "SeedData"}) and allGood
allGood = verifyExists(ServerScriptService, {"PlayerDataScript"}) and allGood
allGood = verifyExists(ServerScriptService, {"ShopHandler"}) and allGood
allGood = verifyExists(ServerScriptService, {"PlantingScript"}) and allGood
allGood = verifyExists(ServerScriptService, {"GrowthScript"}) and allGood
allGood = verifyExists(ServerScriptService, {"HarvestScript"}) and allGood
allGood = verifyExists(Workspace, {"SeedsSailer"}) and allGood
allGood = verifyExists(Workspace, {"GardenArea"}) and allGood
allGood = verifyExists(StarterGui, {"ShopGui"}) and allGood
allGood = verifyExists(StarterGui, {"SeedSelectorGui"}) and allGood
allGood = verifyExists(StarterGui, {"InventoryGui"}) and allGood
allGood = verifyExists(StarterPlayerScripts, {"ShopClient"}) and allGood
allGood = verifyExists(StarterPlayerScripts, {"PlantingClient"}) and allGood
allGood = verifyExists(StarterPlayerScripts, {"HarvestClient"}) and allGood
allGood = verifyExists(StarterPlayerScripts, {"InventoryClient"}) and allGood

if allGood then
    print("✓ All components verified")
else
    warn("⚠ Some components missing - check warnings above")
end

print("\n=== INSTALLATION COMPLETE ===")
print("\n📋 Game Summary:")
print("  • Seeds: Carrot (10), Tomato (25), Wheat (50) coins")
print("  • Starting Coins: 100")
print("  • Garden Plots: 9 (3x3 grid)")
print("  • Growth Time: 30s, 60s, 90s")
print("\n🎮 Press Play to test the game!")
