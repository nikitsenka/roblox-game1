# Garden Growing Game - Design & Implementation Plan

## Game Concept
A simple garden simulation game where players grow and sell crops to earn coins.

## Core Gameplay
- Players start with 100 coins
- Buy seeds from the Seeds Sailer NPC
- Plant seeds in garden plots
- Wait for plants to grow through visual stages
- Harvest mature crops
- Sell products back to Seeds Sailer for profit

## Implementation Checklist

### Phase 1: Core Systems ✅ DONE
- [x] Set up player data system (100 starting coins, inventory)
- [x] Create Seeds Sailer NPC with interaction prompt
- [x] Implement shop GUI for buying seeds and selling products

### Phase 2: Seed & Garden Mechanics ✅ DONE
- [x] Create seed types with properties (cost, grow time, sell price)
- [x] Create garden plot system where players can plant seeds
- [x] Implement planting mechanic (select seed, click plot to plant)

### Phase 3: Growth & Harvesting ✅ DONE
- [x] Create growth system with visual stages for plants
- [x] Implement harvesting mechanic to collect grown products

### Phase 4: UI & Polish ✅ DONE
- [x] Add UI to display coins, inventory, and planted crops
- [x] Test complete gameplay loop (buy, plant, grow, harvest, sell)

## ✅ GAME IS COMPLETE AND WORKING!

## Seed Types (Example)
- **Carrot**: Cost 10 coins, Grow time 30s, Sell price 25 coins
- **Tomato**: Cost 25 coins, Grow time 60s, Sell price 60 coins
- **Wheat**: Cost 50 coins, Grow time 90s, Sell price 120 coins

## Technical Architecture
- **ServerScriptService**: Player data, game logic, shop transactions
- **ReplicatedStorage**: Seed configurations, shared modules
- **StarterGui**: Shop UI, player stats UI
- **Workspace**: Garden plots, Seeds Sailer NPC, growing plants
