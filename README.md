# LeverageLend

**A DeFi lending protocol with built-in leverage trading capabilities on the Stacks blockchain**

LeverageLend is a comprehensive decentralized finance (DeFi) smart contract that combines traditional lending and borrowing with sophisticated leverage trading functionality. Built on the Stacks blockchain using Clarity, it enables users to supply liquidity, borrow assets, and open leveraged positions with automated margin management and liquidation mechanisms.

## 🚀 Features

### Core Lending Features
- **Multi-Asset Lending Pools**: Create and manage lending pools for various assets
- **Supply & Withdraw**: Earn interest by supplying assets to lending pools
- **Dynamic Interest Rates**: Automatic APY adjustments based on pool utilization
- **Pool Management**: Real-time tracking of total supplied, borrowed amounts, and utilization rates

### Advanced Leverage Trading
- **Leveraged Positions**: Open positions with customizable leverage ratios (minimum 1x)
- **Cross-Pool Trading**: Use collateral from one pool to borrow from another
- **Position Management**: Open, close, and monitor multiple positions per user
- **Automated Margin Calls**: Positions are automatically liquidatable when undercollateralized

### Risk Management & Security
- **Collateral Ratio Protection**: Minimum 150% collateral ratio requirement
- **Liquidation System**: 5% liquidation penalty to incentivize healthy liquidations
- **Position Tracking**: Comprehensive position monitoring and user portfolio management
- **Owner-Controlled Pool Creation**: Secure pool initialization by contract owner only

## 🛠 Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2.0
- **Epoch**: 2.5
- **Minimum Collateral Ratio**: 150% (15,000 basis points)
- **Liquidation Penalty**: 5% (500 basis points)
- **Protocol Fee**: 1% (100 basis points)
- **Maximum Positions per User**: 100

### Contract Architecture

```
LeverageLend.clar
├── Data Variables
│   ├── next-pool-id
│   ├── next-position-id
│   └── protocol-fee
├── Data Maps
│   ├── lending-pools
│   ├── user-deposits
│   ├── leverage-positions
│   ├── user-positions
│   └── pool-assets
└── Functions
    ├── Public Functions (11)
    ├── Read-Only Functions (7)
    └── Private Functions (1)
```

## 📦 Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (v18 or higher)
- npm or yarn package manager

### Setup
1. Clone the repository:
```bash
git clone <repository-url>
cd LeverageLend
```

2. Navigate to the contract directory:
```bash
cd LeverageLend_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

5. Start development environment:
```bash
clarinet console
```

## 🎯 Usage Examples

### Creating a Lending Pool (Owner Only)
```clarity
;; Create a new lending pool for STX with 5% supply APY and 8% borrow APY
(contract-call? .LeverageLend create-lending-pool 'SP000000000000000000002Q6VF78.pox u500 u800)
```

### Supplying Assets
```clarity
;; Supply 1000 tokens to pool #1
(contract-call? .LeverageLend supply u1 u1000)
```

### Withdrawing Assets
```clarity
;; Withdraw 500 tokens from pool #1
(contract-call? .LeverageLend withdraw u1 u500)
```

### Opening a Leverage Position
```clarity
;; Open a leveraged position with 1000 collateral, borrowing 600, at 2x leverage
(contract-call? .LeverageLend open-leverage-position u1 u2 u1000 u600 u20000)
```

### Closing a Position
```clarity
;; Close position #1
(contract-call? .LeverageLend close-leverage-position u1)
```

### Liquidating an Undercollateralized Position
```clarity
;; Liquidate position #1 (if collateral ratio < 150%)
(contract-call? .LeverageLend liquidate-position u1)
```

## 📚 Contract Functions Documentation

### Public Functions

#### Pool Management
- `create-lending-pool(asset, initial-supply-apy, initial-borrow-apy)` - Create new lending pool (owner only)
- `supply(pool-id, amount)` - Supply assets to earn interest
- `withdraw(pool-id, amount)` - Withdraw supplied assets

#### Leverage Trading
- `open-leverage-position(collateral-pool-id, borrowed-pool-id, collateral-amount, borrowed-amount, leverage-ratio)` - Open leveraged position
- `close-leverage-position(position-id)` - Close active position
- `liquidate-position(position-id)` - Liquidate undercollateralized position

### Read-Only Functions

#### Pool Information
- `get-lending-pool(pool-id)` - Get pool details
- `get-user-deposit(user, pool-id)` - Get user's deposit information
- `calculate-utilization-rate(pool-id)` - Calculate pool utilization percentage

#### Position Information
- `get-leverage-position(position-id)` - Get position details
- `get-user-positions(user)` - Get user's position IDs
- `calculate-collateral-ratio(collateral-amount, borrowed-amount)` - Calculate collateral ratio
- `is-position-liquidatable(position-id)` - Check if position can be liquidated

## 🚀 Deployment Guide

### Local Testing (Simnet)
```bash
# Start Clarinet console
clarinet console

# Deploy contract
::deploy_contracts

# Test contract functions
(contract-call? .LeverageLend create-lending-pool 'SP000000000000000000002Q6VF78.pox u500 u800)
```

### Testnet Deployment
1. Configure network settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deployment generate --testnet
clarinet deployment apply --testnet
```

### Mainnet Deployment
1. Configure network settings in `settings/Mainnet.toml`
2. Ensure thorough testing on testnet
3. Deploy using Clarinet:
```bash
clarinet deployment generate --mainnet
clarinet deployment apply --mainnet
```

## 🔒 Security Notes

### Risk Considerations
- **Smart Contract Risk**: As with all DeFi protocols, smart contract bugs could lead to loss of funds
- **Liquidation Risk**: Leveraged positions may be liquidated if collateral ratio falls below 150%
- **Market Risk**: Asset price volatility can affect position values and collateral ratios
- **Concentration Risk**: Large positions in single assets may increase liquidation risk

### Security Features
- **Minimum Collateral Requirements**: 150% overcollateralization protects against minor price fluctuations
- **Automated Liquidations**: Prevents protocol insolvency through timely position closures
- **Owner Controls**: Critical functions like pool creation restricted to contract owner
- **Input Validation**: Comprehensive checks on all user inputs and amounts

### Best Practices
1. **Monitor Positions**: Regularly check collateral ratios to avoid liquidation
2. **Diversify Collateral**: Use multiple asset types to reduce correlation risk
3. **Conservative Leverage**: Start with lower leverage ratios to understand the system
4. **Emergency Procedures**: Always maintain access to close positions quickly

### Audit Status
⚠️ **This contract has not been audited**. Use at your own risk in production environments.

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## 📄 License

This project is licensed under the ISC License.

## 🔗 Links

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)

---

**Disclaimer**: This software is experimental and provided "as is". Users should conduct their own research and exercise caution when interacting with DeFi protocols.