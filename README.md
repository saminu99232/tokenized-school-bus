
A blockchain-based platform for managing school bus transportation services with tokenized ride payments and transparent trip tracking.

## Overview

This smart contract system enables parents to purchase ride tokens, track their children's bus trips, and manage payments transparently on the Stacks blockchain. Bus operators can register routes, record trips, and receive automated payments based on ride completion.

## Core Features

### For Parents
- Purchase ride tokens with STX cryptocurrency
- Monitor remaining token balance
- View complete trip history for their children
- Track spending and usage patterns
- Request refunds for unused tokens

### For Bus Operators
- Register and manage bus routes
- Record trip completions with passenger manifests
- Receive automatic payment in STX
- Update route information and capacity
- Manage fleet operations

### For Administrators
- Set token pricing and conversion rates
- Approve operator registrations
- Process refund requests
- Monitor system-wide metrics
- Pause operations for emergencies

## Technical Architecture

Built on Stacks blockchain using Clarity smart contract language. The contract maintains three primary data structures:
- Parent accounts with token balances
- Operator profiles with route information  
- Trip records with timestamp and passenger data

## Token Economics

Parents purchase tokens at a fixed STX rate. Each completed trip deducts tokens from parent accounts and credits operators proportionally. Unused tokens can be refunded following administrator approval.

## Security Model

- Role-based access control for operators and admins
- Balance checks prevent overdrafts
- Trip validation ensures data integrity
- Emergency pause mechanism for critical situations

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet configured
- Basic understanding of Clarity syntax

### Installation

```bash
clarinet check
clarinet test
```

### Usage Examples

Parents can purchase tokens and view balances. Operators register routes and log completed trips. Administrators oversee the entire ecosystem with governance controls.

## Development

This project follows standard Clarinet project structure with contracts in `/contracts` and test suites in `/tests`. Configuration files are located in `/settings` for different network environments.

## License

MIT License - Open source and freely available for educational and commercial use.
