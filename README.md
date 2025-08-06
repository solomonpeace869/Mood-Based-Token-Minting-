# 🎭 Mood-Based Token Minting Contract

> 🚀 **Mint tokens based on oracle sentiment data!** Perfect for learning external input integration and dynamic token minting in Clarity smart contracts.

## 📖 Overview

The Mood-Based Token Minting contract demonstrates how to create a fungible token system that mints tokens based on sentiment/mood data provided by authorized oracles. The contract teaches key concepts like external data integration, oracle authorization, and dynamic minting mechanics.

## ✨ Features

- 🎯 **Oracle-Based Minting**: Authorized oracles can update mood sentiment (-100 to +100)
- 💰 **Dynamic Token Amounts**: Mint amounts scale based on mood intensity
- ⏰ **Cooldown Protection**: Prevents spam minting with configurable cooldown periods
- 🔒 **Access Control**: Owner-managed oracle authorization system
- 📊 **Mood History**: Track sentiment changes over time
- 🔥 **Token Management**: Standard transfer, burn, and emergency mint functions

## 🎭 Mood Categories

| Range | Category | Multiplier |
|-------|----------|------------|
| 75-100 | 😍 Euphoric | 10x |
| 50-74 | 😊 Very Positive | 5x |
| 25-49 | 🙂 Positive | 3x |
| 1-24 | 😐 Slightly Positive | 2x |
| 0 | 😑 Neutral | 1x |
| -1 to -24 | 😕 Slightly Negative | 0.5x |
| -25 to -49 | 😞 Negative | 0.33x |
| -50 to -74 | 😢 Very Negative | 0.2x |
| -75 to -100 | 😱 Despair | 0.1x |

## 🛠 Usage Instructions

### 🏗 Setup

```bash
clarinet new mood-token-project
cd mood-token-project
```

Copy the contract code to `contracts/mood-based-token-minting.clar`

### 👑 Owner Functions

```clarity
;; Authorize an oracle
(contract-call? .mood-based-token-minting authorize-oracle 'SP1234...)

;; Set mint multiplier (base amount)
(contract-call? .mood-based-token-minting set-mint-multiplier u200)

;; Set maximum mint per update
(contract-call? .mood-based-token-minting set-max-mint-per-update u2000)

;; Set cooldown period (in blocks)
(contract-call? .mood-based-token-minting set-cooldown-period u100)
```

### 🔮 Oracle Functions

```clarity
;; Update mood sentiment
(contract-call? .mood-based-token-minting update-mood 75)

;; Mint tokens for specific mood and recipient
(contract-call? .mood-based-token-minting mint-tokens-for-mood 'SP1234... 50)

;; Batch update multiple moods
(contract-call? .mood-based-token-minting batch-update-mood (list 25 50 75))
```

### 👤 User Functions

```clarity
;; Mint tokens based on current mood
(contract-call? .mood-based-token-minting mint-based-on-mood)

;; Transfer tokens
(contract-call? .mood-based-token-minting transfer u100 tx-sender 'SP1234... none)

;; Burn tokens
(contract-call? .mood-based-token-minting burn u50)
```

### 📊 Rea

