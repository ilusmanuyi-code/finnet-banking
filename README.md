A transparent on-chain banking ledger system built with Clarity smart contracts on Stacks blockchain. FinNet provides a secure, immutable, and transparent banking infrastructure for financial applications.

## Overview

FinNet Banking API is a decentralized banking system that enables:
- Account creation and management
- Secure deposits and withdrawals
- Peer-to-peer transfers
- Real-time balance tracking
- Transaction history with full transparency
- Interest calculation and payment
- Account freezing capabilities for compliance

## Features

### Core Banking Operations
- **Account Management**: Create and manage user accounts with unique identifiers
- **Deposits**: Add funds to accounts with proper validation and event logging
- **Withdrawals**: Remove funds with balance verification and overdraft protection
- **Transfers**: Send funds between accounts with atomic transactions
- **Balance Inquiry**: Real-time balance checking for any account

### Advanced Features
- **Interest System**: Automatic interest calculation based on account balances
- **Transaction History**: Complete audit trail of all banking operations
- **Account Status**: Enable/disable accounts for compliance and security
- **Minimum Balance**: Configurable minimum balance requirements
- **Fee Structure**: Transparent fee system for various banking operations

## Smart Contract Architecture

### Main Contract: `banking-ledger.clar`
The core banking contract that handles all financial operations and maintains the ledger state.

#### Key Data Structures
- **Accounts Map**: Stores account information including balance, status, and metadata
- **Transaction Log**: Immutable record of all banking operations
- **System Configuration**: Bank-wide settings and parameters

#### Core Functions
- `create-account`: Initialize a new banking account
- `deposit`: Add funds to an account
- `withdraw`: Remove funds from an account
- `transfer`: Move funds between accounts
- `get-balance`: Check account balance
- `get-account-info`: Retrieve complete account details

## Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js and npm for testing
- Stacks wallet for deployment

### Installation

1. Clone the repository:
```bash
git clone [repository-url]
cd finnet-banking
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

### Usage Examples

#### Creating an Account
```clarity
(contract-call? .banking-ledger create-account "user-123" u1000000)
```

#### Making a Deposit
```clarity
(contract-call? .banking-ledger deposit "user-123" u500000)
```

#### Transferring Funds
```clarity
(contract-call? .banking-ledger transfer "user-123" "user-456" u100000)
```

## Security Features

- **Access Control**: Proper permission management for sensitive operations
- **Balance Validation**: Comprehensive checks to prevent negative balances
- **Atomic Transactions**: All operations are atomic to maintain consistency
- **Event Logging**: Complete audit trail for all operations
- **Error Handling**: Robust error handling with descriptive error codes

## Configuration

The system includes configurable parameters:
- Minimum account balance
- Transaction fees
- Interest rates
- Maximum daily withdrawal limits
- Account creation requirements

## Testing

Run the comprehensive test suite:
```bash
clarinet test
```

Tests cover:
- Account creation and management
- All banking operations (deposit, withdraw, transfer)
- Error conditions and edge cases
- Security validations
- Interest calculations

## Deployment

### Local Development
```bash
clarinet integrate
```

### Testnet Deployment
```bash
clarinet deployment apply -e testnet
```

### Mainnet Deployment
```bash
clarinet deployment apply -e mainnet
```

## API Reference

### Read-Only Functions
- `get-balance(account-id)`: Returns account balance
- `get-account-info(account-id)`: Returns complete account information
- `get-transaction-count()`: Returns total number of transactions
- `is-account-active(account-id)`: Checks if account is active

### State-Changing Functions
- `create-account(account-id, initial-deposit)`: Creates new account
- `deposit(account-id, amount)`: Adds funds to account
- `withdraw(account-id, amount)`: Removes funds from account
- `transfer(from-account, to-account, amount)`: Transfers funds between accounts
- `freeze-account(account-id)`: Disables account operations
- `unfreeze-account(account-id)`: Re-enables account operations

## Error Codes

- `u100`: Account already exists
- `u101`: Account not found
- `u102`: Insufficient balance
- `u103`: Account frozen/inactive
- `u104`: Invalid amount (zero or negative)
- `u105`: Unauthorized operation
- `u106`: Transfer to same account
- `u107`: Minimum balance violation

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For support and questions:
- Create an issue in the repository
- Check the [Clarity documentation](https://docs.stacks.co/clarity)
- Join the Stacks community Discord

---

*FinNet Banking API - Building the future of transparent, decentralized banking infrastructure.*