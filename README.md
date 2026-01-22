# Documentation-Debt-Phantom

A Clarity smart contract system that tracks technical debt by hiding it in Slack threads and forgotten GitHub discussions. This project implements two core contracts to manage documentation debt through obfuscation and deadline negotiation.

## Overview

Documentation-Debt-Phantom is a blockchain-based system built on the Stacks blockchain using Clarity smart contracts. The system provides a decentralized approach to managing documentation debt through two specialized contracts that handle obfuscation and deadline negotiation.

### Key Features

- **Decentralized Debt Tracking**: Track technical documentation debt on-chain
- **Obfuscation Management**: Transform unclear documentation into artfully incomprehensible formats
- **Deadline Negotiation**: Convert hard deadlines into open-ended philosophical questions
- **Immutable Records**: All debt entries are permanently recorded on the blockchain
- **Community Governance**: Allow stakeholders to participate in debt management

## Architecture

The system consists of two main smart contracts:

### 1. Obfuscation Poet Contract
Rewrites unclear documentation to be artfully incomprehensible. This contract handles:
- Documentation entry submission
- Obfuscation level management
- Original and obfuscated text storage
- Retrieval and querying of obfuscated documentation

### 2. Deadline Negotiator Contract
Converts 'doc this by Friday' into open-ended philosophical questions. This contract manages:
- Deadline submission and tracking
- Philosophical question generation
- Deadline status management
- Historical deadline records

## Smart Contract Features

- **Data Persistence**: All records stored in maps and data variables
- **Access Control**: Principal-based authentication for contract interactions
- **Read-Only Functions**: Public queries for transparency
- **State Management**: Efficient tracking of debt entries and statuses
- **Event Logging**: Comprehensive logging through return values

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a CLI
- [Node.js](https://nodejs.org/) (v14 or higher)
- Git

### Installation

1. Clone the repository:
```bash
git clone https://github.com/sadiqibrahi48-lab/Documentation-Debt-Phantom.git
cd Documentation-Debt-Phantom
```

2. Install dependencies:
```bash
npm install
```

3. Check contracts:
```bash
clarinet check
```

### Running Tests

```bash
clarinet test
```

### Local Development

Start the Clarinet console for interactive development:
```bash
clarinet console
```

## Contract Usage

### Obfuscation Poet

Submit documentation for obfuscation:
```clarity
(contract-call? .obfuscation-poet submit-documentation "Original unclear text" u5)
```

Retrieve obfuscated documentation:
```clarity
(contract-call? .obfuscation-poet get-obfuscated-doc u1)
```

### Deadline Negotiator

Submit a deadline for negotiation:
```clarity
(contract-call? .deadline-negotiator submit-deadline "Doc this by Friday" u1234567890)
```

Get philosophical question:
```clarity
(contract-call? .deadline-negotiator get-philosophical-question u1)
```

## Project Structure

```
Documentation-Debt-Phantom/
├── contracts/
│   ├── obfuscation-poet.clar
│   └── deadline-negotiator.clar
├── tests/
│   ├── obfuscation-poet.test.ts
│   └── deadline-negotiator.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Development Workflow

1. Create new contracts with `clarinet contract new <contract-name>`
2. Write contract logic in `contracts/` directory
3. Add tests in `tests/` directory
4. Validate with `clarinet check`
5. Run tests with `clarinet test`
6. Deploy to testnet/mainnet when ready

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet
- **Testing Framework**: Vitest
- **Runtime**: Node.js

## Security Considerations

- All contract functions include proper error handling
- Principal validation on sensitive operations
- Immutable data structures prevent tampering
- Public read functions for transparency

## License

MIT License - see LICENSE file for details

## Contact

GitHub: [@sadiqibrahi48-lab](https://github.com/sadiqibrahi48-lab)

## Acknowledgments

- Built with Clarinet by Hiro Systems
- Deployed on the Stacks blockchain
- Inspired by the eternal struggle with documentation debt

---

**Note**: This project is for educational and demonstration purposes. Always audit smart contracts before deploying to mainnet with real value.
