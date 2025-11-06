# Budget Health Illusionist

> Turns impulse purchases into 'strategic investments' in personal growth.

## Overview

Budget Health Illusionist is a blockchain-based smart contract system built on Stacks that helps users manage their spending habits through gamification and behavioral insights. The system analyzes receipt patterns and subscription behaviors to provide transparency and accountability in personal finance management.

## Features

### Receipt Red Flag Minifier
- Analyzes receipt line items for potential overspending indicators
- Identifies "express shipping" and "limited edition" purchases
- Provides spending pattern analysis
- Tracks impulse purchase metrics

### Subscription Amnesia Simulator
- Monitors active subscriptions and free trials
- Predicts cancellation likelihood based on user behavior
- Sends proactive reminders for trial expirations
- Calculates potential savings from unused subscriptions

## Architecture

The system consists of two main smart contracts:

1. **receipt-red-flag-minifier.clar** - Handles receipt analysis and spending pattern recognition
2. **subscription-amnesia-simulator.clar** - Manages subscription tracking and trial monitoring

### Technology Stack
- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (v16 or higher)
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/hauwasuleiman6424-sketch/Budget-Health-Illusionist.git

# Navigate to project directory
cd Budget-Health-Illusionist

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Open Clarinet console
clarinet console
```

## Smart Contract Details

### Receipt Red Flag Minifier
Analyzes spending patterns and flags potential impulse purchases. The contract stores receipt data on-chain and provides analytics to help users understand their spending behavior.

**Key Functions:**
- Add receipt entries
- Flag high-risk purchases
- Generate spending reports
- Calculate impulse purchase ratios

### Subscription Amnesia Simulator
Tracks subscriptions and predicts which free trials users are likely to forget to cancel, helping prevent unwanted charges.

**Key Functions:**
- Register new subscriptions
- Track trial periods
- Calculate cancellation probability
- Send reminder alerts

## Project Structure

```
Budget-Health-Illusionist/
├── contracts/              # Clarity smart contracts
├── tests/                  # Contract tests
├── settings/               # Network configuration
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml          # Project configuration
├── package.json           # Node dependencies
└── README.md              # Project documentation
```

## Testing

Run the test suite:

```bash
npm test
```

Verify contract syntax:

```bash
clarinet check
```

## Deployment

### Testnet Deployment
```bash
clarinet deploy --testnet
```

### Mainnet Deployment
```bash
clarinet deploy --mainnet
```

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Security Considerations

- All financial data is stored on-chain with appropriate access controls
- User privacy is maintained through principal-based authentication
- No cross-contract calls to minimize attack surface
- Comprehensive input validation on all public functions

## License

MIT License - see LICENSE file for details

## Acknowledgments

Built with [Clarinet](https://github.com/hirosystems/clarinet) by Hiro Systems

## Contact

For questions or support, please open an issue on GitHub.

---

**Disclaimer**: This project is for educational and entertainment purposes. Always consult with financial professionals for serious financial planning.
