
WindFi is a decentralized platform for fractional ownership of wind farms built on the Stacks blockchain using Clarity smart contracts. The system enables investors to purchase tokenized shares of wind energy assets and receive proportional returns based on energy production.

## 🌟 Features

### Core Functionality
- **Fractional Ownership**: Purchase tokens representing shares in wind farm assets
- **Asset Registry**: Comprehensive tracking of wind farm properties and performance
- **Revenue Distribution**: Automatic distribution of earnings based on token ownership
- **Transparent Operations**: All transactions and asset data recorded on blockchain
- **Secure Trading**: Built-in marketplace for token trading between investors

### Wind Farm Management
- Asset registration with detailed specifications
- Performance tracking (energy output, maintenance costs)
- Revenue calculation and distribution
- Ownership verification and transfers
- Historical data preservation

## 📁 Project Structure

```
windfi/
├── contracts/
│   ├── wind-farm-token.clar      # Main tokenization contract
│   └── wind-farm-registry.clar   # Asset registry and management
├── tests/
├── settings/
├── Clarinet.toml
├── package.json
└── README.md
```

## 🔧 Smart Contracts

### 1. Wind Farm Token Contract (`wind-farm-token.clar`)
The primary contract handling:
- Token minting and burning
- Ownership transfers
- Revenue distribution
- Trading functionality
- Balance tracking

### 2. Wind Farm Registry Contract (`wind-farm-registry.clar`)
Asset management contract for:
- Wind farm registration
- Performance data updates
- Asset valuation
- Maintenance records
- Energy production tracking

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js (for testing framework)
- Git

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd windfi
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## 💰 Economic Model

### Token Economics
- **Total Supply**: Dynamic based on registered wind farm assets
- **Token Value**: Backed by underlying wind farm asset value
- **Revenue Sharing**: Proportional to token ownership percentage
- **Trading**: Peer-to-peer marketplace with transparent pricing

### Revenue Sources
1. **Energy Sales**: Primary revenue from electricity generation
2. **Green Credits**: Additional income from renewable energy certificates
3. **Government Incentives**: Tax credits and subsidies
4. **Asset Appreciation**: Long-term value growth of wind farm assets

## 🔒 Security Features

- **Access Control**: Role-based permissions for critical functions
- **Input Validation**: Comprehensive parameter checking
- **Overflow Protection**: Safe arithmetic operations
- **Ownership Verification**: Secure transfer mechanisms
- **Emergency Controls**: Admin functions for critical situations

## 📊 Key Data Structures

### Wind Farm Asset
```clarity
{
  id: uint,
  name: (string-ascii 50),
  location: (string-ascii 100),
  capacity: uint,          ; in MW
  installation-date: uint,
  total-tokens: uint,
  energy-produced: uint,   ; in MWh
  maintenance-cost: uint,
  revenue: uint,
  owner: principal,
  active: bool
}
```

### Token Holder
```clarity
{
  holder: principal,
  farm-id: uint,
  tokens: uint,
  purchase-date: uint,
  last-dividend: uint
}
```

## 🌍 Environmental Impact

WindFi promotes renewable energy adoption by:
- **Democratizing Access**: Enabling small investors to participate in clean energy
- **Scaling Investment**: Aggregating capital for large-scale wind projects  
- **Transparency**: Providing clear metrics on environmental impact
- **Incentive Alignment**: Rewarding long-term sustainable energy production

## 📈 Usage Examples

### Investor Operations
1. **Purchase Tokens**: Buy fractional ownership in wind farms
2. **Track Performance**: Monitor energy production and returns
3. **Claim Dividends**: Receive proportional revenue distributions
4. **Trade Tokens**: Buy/sell ownership stakes in marketplace

### Asset Manager Operations  
1. **Register Farms**: Add new wind farm assets to the platform
2. **Update Performance**: Record energy production and maintenance
3. **Distribute Revenue**: Calculate and distribute earnings to token holders
4. **Manage Assets**: Update asset information and status

## 🛠️ Development

### Running Tests
```bash
# Check all contracts
clarinet check

# Run specific tests
clarinet test tests/wind-farm-token_test.ts

# Run all tests
clarinet test
```

### Deployment
```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## 📜 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

## 📞 Support

For questions and support:
- Create an issue on GitHub
- Join our Discord community
- Check the documentation

---

**Disclaimer**: WindFi is experimental software. Cryptocurrency investments carry risk. Please conduct thorough research before investing.