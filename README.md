# VirtualEstateDAO

Immersive property protocol creating tradeable synthetic instruments pegged to digital land valuation, virtual environment economy growth, and metaverse real estate indices.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

VirtualEstateDAO is a decentralized protocol built on the Stacks blockchain that enables users to tokenize, trade, and speculate on virtual real estate across multiple metaverse platforms. The protocol introduces synthetic instruments that track metaverse real estate indices, allowing users to gain exposure to the virtual property market without directly owning individual assets.

### Key Concepts

- **Virtual Property Deeds**: NFTs representing ownership of registered virtual properties
- **Synthetic Estate Tokens (VEST)**: Fungible tokens used for trading, staking, and governance
- **Metaverse Indices**: Aggregated valuation metrics tracking virtual real estate markets
- **Synthetic Positions**: Long/short derivatives on metaverse index performance

## Features

### Property Management
- Mint NFT property deeds for virtual real estate across any metaverse
- List and delist properties on the marketplace
- Purchase listed properties with automatic portfolio updates
- Track property valuations and ownership history

### Synthetic Instruments
- Mint and burn VEST tokens for protocol participation
- Open long or short positions on metaverse indices
- Collateralized trading with 50% minimum collateral requirement
- Automated profit/loss calculation on position closure

### Staking and Governance
- Stake VEST tokens to earn governance power
- Create and vote on protocol proposals
- Execute passed proposals for protocol parameter changes
- Proposal types include fee adjustments and protocol pause/unpause

### Oracle Integration
- Authorized oracle system for price feed updates
- Real-time metaverse index value tracking
- Admin controls for oracle authorization

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity 3 |
| Token Standard | SIP-010 (Fungible), SIP-009 (NFT) |
| Token Symbol | VEST |
| Token Decimals | 6 |
| Minimum Stake | 100,000,000 micro-VEST (100 tokens) |
| Voting Period | 1,440 blocks (~10 days) |
| Quorum Threshold | 50% |
| Default Protocol Fee | 2.5% (250 basis points) |
| Precision | 1,000,000 |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-INVALID-AMOUNT | Invalid amount provided |
| u102 | ERR-INSUFFICIENT-BALANCE | Insufficient token balance |
| u103 | ERR-PROPERTY-NOT-FOUND | Property does not exist |
| u104 | ERR-PROPERTY-ALREADY-EXISTS | Property already registered |
| u105 | ERR-INDEX-NOT-FOUND | Metaverse index not found |
| u106 | ERR-PROPOSAL-NOT-FOUND | Governance proposal not found |
| u107 | ERR-ALREADY-VOTED | User has already voted |
| u108 | ERR-VOTING-CLOSED | Voting period has ended |
| u109 | ERR-INVALID-PRICE | Invalid price value |
| u110 | ERR-TRANSFER-FAILED | Token transfer failed |
| u111 | ERR-MINTING-FAILED | Token minting failed |
| u112 | ERR-BURNING-FAILED | Token burning failed |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- [Node.js](https://nodejs.org/) v18 or higher (for testing)
- Git

### Setup

1. Clone the repository:

```bash
git clone https://github.com/your-org/VirtualEstateDAO.git
cd VirtualEstateDAO
```

2. Navigate to the contract directory:

```bash
cd VirtualEstateDAO_contract
```

3. Install dependencies and verify setup:

```bash
clarinet check
```

4. Run the test suite:

```bash
clarinet test
```

5. Launch the local development console:

```bash
clarinet console
```

## Usage Examples

### Minting a Virtual Property

```clarity
;; Mint a property in Decentraland
(contract-call? .VirtualEstateDAO mint-property
    "Prime Location Tower"
    "decentraland"
    "-45,120"
    u500000000000)
```

### Listing Property for Sale

```clarity
;; List property ID 1 for 600 million micro-units
(contract-call? .VirtualEstateDAO list-property u1 u600000000000)
```

### Purchasing a Listed Property

```clarity
;; Purchase property ID 1
(contract-call? .VirtualEstateDAO purchase-property u1)
```

### Minting Synthetic Tokens

```clarity
;; Mint 1000 VEST tokens
(contract-call? .VirtualEstateDAO mint-synthetic-tokens u1000000000)
```

### Opening a Synthetic Position

```clarity
;; Open a long position on Decentraland index
(contract-call? .VirtualEstateDAO open-synthetic-position
    "decentraland"
    u1000000000     ;; position size
    u500000000      ;; collateral (50% of position)
    true)           ;; is-long
```

### Closing a Synthetic Position

```clarity
;; Close position on Decentraland index
(contract-call? .VirtualEstateDAO close-synthetic-position "decentraland")
```

### Staking Tokens for Governance

```clarity
;; Stake 200 VEST tokens
(contract-call? .VirtualEstateDAO stake-tokens u200000000)
```

### Creating a Governance Proposal

```clarity
;; Create a fee change proposal
(contract-call? .VirtualEstateDAO create-proposal
    "Reduce Protocol Fee to 2%"
    "Proposal to reduce the protocol fee from 2.5% to 2% to encourage more trading activity"
    "fee-change"
    u200)           ;; new fee in basis points
```

### Voting on a Proposal

```clarity
;; Vote in favor of proposal ID 1
(contract-call? .VirtualEstateDAO vote-on-proposal u1 true)
```

## Contract Functions

### Public Functions

#### Property Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `mint-property` | name, metaverse, coordinates, initial-valuation | Mint a new virtual property NFT |
| `list-property` | property-id, price | List owned property for sale |
| `delist-property` | property-id | Remove property from marketplace |
| `purchase-property` | property-id | Purchase a listed property |

#### Token Operations

| Function | Parameters | Description |
|----------|------------|-------------|
| `mint-synthetic-tokens` | amount | Mint VEST tokens |
| `burn-synthetic-tokens` | amount | Burn VEST tokens |
| `transfer` | amount, sender, recipient, memo | Transfer VEST tokens |

#### Synthetic Positions

| Function | Parameters | Description |
|----------|------------|-------------|
| `open-synthetic-position` | index-type, position-size, collateral, is-long | Open long/short position |
| `close-synthetic-position` | index-type | Close existing position |

#### Staking

| Function | Parameters | Description |
|----------|------------|-------------|
| `stake-tokens` | amount | Stake VEST for governance power |
| `unstake-tokens` | amount | Unstake VEST tokens |

#### Governance

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-proposal` | title, description, proposal-type, value | Create governance proposal |
| `vote-on-proposal` | proposal-id, vote-for | Cast vote on proposal |
| `execute-proposal` | proposal-id | Execute passed proposal |

#### Admin Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `authorize-oracle` | oracle | Authorize price feed oracle |
| `revoke-oracle` | oracle | Revoke oracle authorization |
| `update-price-feed` | index-type, new-price | Update metaverse index price |
| `update-global-index` | new-value | Update global estate index |
| `initialize-metaverse-index` | metaverse, initial-value | Initialize new metaverse index |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-property` | property-id | Property details or none |
| `get-portfolio` | user | User portfolio data |
| `get-metaverse-index` | metaverse | Index data for metaverse |
| `get-synthetic-position` | user, index-type | User's synthetic position |
| `get-proposal` | proposal-id | Proposal details |
| `get-vote` | proposal-id, voter | Vote record |
| `get-price-feed` | index-type | Price feed data |
| `get-balance` | account | VEST token balance |
| `get-total-supply` | - | Total VEST supply |
| `get-global-estate-index` | - | Global index value |
| `get-treasury-balance` | - | Protocol treasury balance |
| `get-property-count` | - | Total registered properties |
| `get-proposal-count` | - | Total proposals created |
| `get-protocol-fee` | - | Current protocol fee |
| `is-protocol-paused` | - | Protocol pause status |
| `get-name` | - | Token name |
| `get-symbol` | - | Token symbol (VEST) |
| `get-decimals` | - | Token decimals (6) |
| `get-token-uri` | - | Token metadata URI |

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks testnet wallet in Clarinet:

```bash
clarinet integrate
```

2. Deploy to testnet:

```bash
clarinet deployments apply --testnet
```

3. Verify deployment on the [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Configure mainnet deployment settings in `Clarinet.toml`
3. Deploy to mainnet:

```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

1. Initialize metaverse indices for supported platforms:

```clarity
(contract-call? .VirtualEstateDAO initialize-metaverse-index "decentraland" u1000000)
(contract-call? .VirtualEstateDAO initialize-metaverse-index "sandbox" u1000000)
(contract-call? .VirtualEstateDAO initialize-metaverse-index "otherside" u1000000)
```

2. Authorize trusted price oracles:

```clarity
(contract-call? .VirtualEstateDAO authorize-oracle 'SP2ORACLE...)
```

## Security Notes

### Access Control
- Contract owner privileges are assigned at deployment and cannot be transferred
- Only the contract owner can authorize/revoke oracles and initialize indices
- Oracle functions are restricted to authorized addresses

### Collateral Requirements
- Synthetic positions require minimum 50% collateral
- Positions can be liquidated if collateral falls below threshold (implementation-dependent)
- Users should monitor position health during volatile market conditions

### Protocol Pause
- The protocol can be paused through governance to halt critical operations
- Paused state prevents minting of properties and synthetic tokens
- Pause/unpause requires successful governance proposal

### Token Security
- VEST tokens follow SIP-010 standard for compatibility
- Property NFTs follow SIP-009 standard
- All token transfers validate sender authorization

### Governance Security
- Minimum stake of 100 VEST required to create proposals
- 10-day voting period allows adequate community review
- Proposals require majority vote to pass
- Users cannot vote twice on the same proposal

### Oracle Trust Model
- Price feeds rely on authorized oracles
- Oracle manipulation could affect synthetic position outcomes
- Multiple oracles recommended for production deployment

### Recommendations
- Conduct independent security audits before mainnet deployment
- Implement multi-sig for contract owner operations
- Monitor oracle health and implement fallback mechanisms
- Consider time-locks for sensitive governance actions

## Data Structures

### Property Registry

```clarity
{
    name: (string-ascii 64),
    metaverse: (string-ascii 32),
    coordinates: (string-ascii 64),
    base-valuation: uint,
    current-valuation: uint,
    owner: principal,
    created-at: uint,
    last-updated: uint,
    is-listed: bool,
    listing-price: uint
}
```

### User Portfolio

```clarity
{
    total-value: uint,
    property-count: uint,
    synthetic-balance: uint,
    staked-amount: uint,
    rewards-earned: uint
}
```

### Synthetic Position

```clarity
{
    position-size: uint,
    entry-price: uint,
    is-long: bool,
    opened-at: uint,
    collateral: uint
}
```

### Governance Proposal

```clarity
{
    proposer: principal,
    title: (string-ascii 128),
    description: (string-ascii 256),
    proposal-type: (string-ascii 32),
    value: uint,
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    passed: bool
}
```

## License

This project is licensed under the MIT License. See the LICENSE file for details.

---

For questions and support, please open an issue on GitHub or contact the development team.
