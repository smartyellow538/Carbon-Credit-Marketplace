# 🌍 Carbon Credit Marketplace

A decentralized marketplace for trading verified carbon credits built on the Stacks blockchain using Clarity smart contracts.

## 🌟 Features

- **🎯 Create Carbon Credits**: List new carbon offset projects with detailed metadata
- **✅ Credit Verification**: Authorized verifiers can certify credits for authenticity
- **💰 Marketplace Trading**: Buy and sell carbon credits with automatic STX payments
- **🔄 Credit Transfer**: Send credits to other users directly
- **♻️ Credit Retirement**: Permanently retire credits to claim environmental benefits
- **📊 Balance Tracking**: Track your carbon credit portfolio across different projects
- **💸 Platform Fees**: Built-in fee structure to sustain the marketplace

## 📋 Contract Functions

### Public Functions

#### 🏭 `create-carbon-credit`
Create a new carbon credit project
- **Parameters**: `project-name`, `credit-type`, `amount`, `price-per-credit`, `vintage-year`
- **Returns**: Credit ID
- **Example**: Create 1000 credits for a reforestation project

#### 🏷️ `list-credit-for-sale`
List your credits for sale in the marketplace
- **Parameters**: `credit-id`, `price-per-credit`
- **Returns**: Success/failure

#### ❌ `remove-from-sale`
Remove your credits from marketplace
- **Parameters**: `credit-id`
- **Returns**: Success/failure

#### 🛒 `purchase-credits`
Buy credits from the marketplace
- **Parameters**: `credit-id`, `amount`
- **Returns**: Success/failure
- **Note**: Automatically handles STX payment and platform fees

#### 📤 `transfer-credits`
Send credits to another user
- **Parameters**: `credit-id`, `amount`, `recipient`
- **Returns**: Success/failure

#### ✅ `verify-credit`
Verify credits (verifiers only)
- **Parameters**: `credit-id`
- **Returns**: Success/failure

#### ♻️ `retire-credits`
Permanently retire credits to claim environmental benefits
- **Parameters**: `credit-id`, `amount`
- **Returns**: Success/failure

#### 👥 `add-verifier` / `remove-verifier`
Manage authorized verifiers (contract owner only)
- **Parameters**: `verifier` (principal)
- **Returns**: Success/failure

#### 💰 `update-platform-fee`
Update platform fee percentage (contract owner only)
- **Parameters**: `new-fee` (basis points, max 1000 = 10%)
- **Returns**: Success/failure

#### 💸 `withdraw-platform-revenue`
Withdraw collected fees (contract owner only)
- **Parameters**: `amount`
- **Returns**: Success/failure

### Read-Only Functions

#### 📖 `get-credit-info`
Get complete information about a credit
- **Parameters**: `credit-id`
- **Returns**: Credit details or none

#### 💰 `get-user-balance`
Check user's balance for specific credit
- **Parameters**: `user`, `credit-id`
- **Returns**: Balance amount

#### 🔢 `get-credit-counter`
Get the next credit ID that will be assigned
- **Returns**: Next credit ID

#### 💸 `get-platform-fee`
Get current platform fee percentage
- **Returns**: Fee in basis points

#### ✅ `is-verifier`
Check if a user is an authorized verifier
- **Parameters**: `user`
- **Returns**: Boolean

#### 📊 `get-platform-revenue-for-block`
Get platform revenue collected at specific block
- **Parameters**: `block-height-param`
- **Returns**: Revenue amount

#### 🧮 `calculate-purchase-cost`
Calculate total cost including fees for a purchase
- **Parameters**: `credit-id`, `amount`
- **Returns**: Cost breakdown or none

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Stacks CLI](https://github.com/stacks-network/cli) for deployment

### Installation

1. Clone this repository
```bash
git clone https://github.com/smartyellow538/Carbon-Credit-Marketplace.git
cd Carbon-Credit-Marketplace
```

2. Check contract syntax
```bash
clarinet check
```

3. Run tests
```bash
npm install
npm test
```

### 📝 Usage Examples

#### Creating a Carbon Credit Project
```clarity
(contract-call? .carbon-credit-marketplace create-carbon-credit 
  "Amazon Reforestation Project" 
  "Forestry" 
  u1000 
  u50 
  u2024)
```

#### Listing Credits for Sale
```clarity
(contract-call? .carbon-credit-marketplace list-credit-for-sale u1 u75)
```

#### Purchasing Credits
```clarity
(contract-call? .carbon-credit-marketplace purchase-credits u1 u100)
```

#### Retiring Credits
```clarity
(contract-call? .carbon-credit-marketplace retire-credits u1 u50)
```

## 📊 Data Structure

### Carbon Credit Schema
- **owner**: Principal who owns the credits
- **project-name**: Name of the environmental project
- **credit-type**: Type of carbon offset (Forestry, Renewable Energy, etc.)
- **amount**: Total number of credits created
- **price-per-credit**: Price in microSTX per credit
- **is-verified**: Whether credits are verified by authorized verifier
- **is-for-sale**: Whether credits are available for purchase
- **vintage-year**: Year the environmental benefit was realized
- **created-at**: Block height when credit was created
- **verifier**: Principal who verified the credit (if any)

## 💡 Error Codes

- `u100`: Not authorized
- `u101`: Credit not found
- `u102`: Insufficient payment
- `u103`: Credit not for sale
- `u104`: Invalid amount
- `u105`: Already verified
- `u106`: Not a verifier
- `u107`: Insufficient balance

## 🔒 Security Features

- Owner-only functions for platform management
- Balance checks prevent overselling
- Verification system ensures credit authenticity
- Automatic fee collection and distribution



## 📄 License

This project is open source and available under the [MIT License](LICENSE).

## 🤝 Support

For questions and support, please open an issue on GitHub or contact the development team.

---

**🌱 Help fight climate change, one credit at a time! 🌱**
