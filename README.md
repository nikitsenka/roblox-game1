# Garden Growing Game - Roblox

A simple garden simulation game where players grow and sell crops to earn coins.

## Game Overview

Players start with 100 coins and can:
- Buy seeds from the Seeds Sailer NPC
- Plant seeds in garden plots
- Watch plants grow through 4 visual stages
- Harvest mature crops (marked with sparkles)
- Sell products back to the Seeds Sailer for profit

## Game Structure

### Workspace
- **SeedsSailer** - NPC located at position (0, 3, -10) with ProximityPrompt
- **GardenArea** - Contains 9 garden plots in a 3x3 grid
  - Each plot has: Ground part, IsPlanted flag, PlantType, PlantTime, ReadyToHarvest flag

### ServerScriptService Scripts
1. **PlayerDataScript** - Manages player data (coins, inventory, planted crops)
2. **ShopHandler** - Handles buy/sell transactions via RemoteEvent
3. **PlantingScript** - Manages planting seeds in plots
4. **GrowthScript** - Updates plant growth stages every second
5. **HarvestScript** - Handles harvesting mature crops

### ReplicatedStorage
- **GameModules/SeedData** - Module containing seed configurations
- **ShopEvent** - RemoteEvent for shop transactions
- **PlantEvent** - RemoteEvent for planting actions
- **HarvestEvent** - RemoteEvent for harvesting actions

### StarterGui
1. **ShopGui** - Buy/sell interface (opens via Seeds Sailer NPC)
2. **SeedSelectorGui** - Seed selection when planting
3. **InventoryGui** - Shows coins, seeds, and products (left side of screen)

### StarterPlayerScripts (LocalScripts)
1. **ShopClient** - Handles shop GUI interactions
2. **PlantingClient** - Handles seed selection and planting
3. **HarvestClient** - Handles harvesting clicks
4. **InventoryClient** - Updates inventory UI display

## Seed Types

| Seed | Cost | Grow Time | Sell Price | Profit |
|------|------|-----------|------------|--------|
| Carrot | 10 coins | 30 seconds | 25 coins | 15 coins |
| Tomato | 25 coins | 60 seconds | 60 coins | 35 coins |
| Wheat | 50 coins | 90 seconds | 120 coins | 70 coins |

## How to Play

1. Approach the Seeds Sailer NPC and press E to open shop
2. Buy seeds with your starting 100 coins
3. Click on empty garden plots to select and plant seeds
4. Wait for plants to grow (4 stages: sprout → growing → almost mature → fully grown)
5. When fully grown (with sparkles), click to harvest
6. Return to Seeds Sailer to sell products for coins

## Technical Notes

- Player data stored in `_G.PlayerData[userId]`
- Growth system updates every 1 second
- Plants have 4 visual growth stages based on elapsed time vs grow time
- Fully grown plants display sparkle effects
- All transactions use RemoteEvents for client-server communication
