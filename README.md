# FeatureBounty

A decentralized smart contract system built on the Stacks blockchain that enables open-source project communities to pool funds and incentivize feature development. Contributors can propose features, backers can fund proposals, and maintainers can approve and release bounties to implementers.

## Overview

FeatureBounty solves the coordination problem in open-source development by creating a transparent, trustless system for feature funding. The contract manages the entire lifecycle of feature proposals from creation through funding, approval, implementation, and payment distribution.

## Features

- **Decentralized Proposal System**: Anyone can create feature proposals with detailed descriptions
- **Community Funding**: Multiple contributors can pool funds toward feature bounties
- **Maintainer Governance**: Designated maintainers approve proposals and verify implementations
- **Transparent Fund Management**: All contributions and payments are tracked on-chain
- **Flexible Contributions**: Contributors can add multiple contributions to proposals they support
- **Withdrawal Protection**: Contributors can withdraw funds from unapproved proposals
- **Secure Payment Distribution**: Funds are released only after maintainer verification of implementation

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity (Version 3)
- **Epoch**: Latest

### Contract Details
- **Contract Name**: FeatureBounty
- **Version**: 1.0.0
- **Token**: STX (native Stacks token)

### Data Structures

#### Proposals Map
Stores proposal information indexed by proposal ID:
- `creator`: Principal who created the proposal
- `title`: ASCII string up to 256 characters
- `description`: ASCII string up to 1024 characters
- `total-bounty`: Accumulated funds in microSTX
- `approved`: Boolean approval status
- `completed`: Boolean completion status
- `implementer`: Optional principal of the implementer

#### Contributions Map
Tracks individual contributions by proposal ID and contributor:
- `amount`: Contribution amount in microSTX

#### Maintainers Map
Records authorized maintainers who can approve proposals

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u102 | ERR-PROPOSAL-ALREADY-APPROVED | Cannot modify approved proposal |
| u103 | ERR-PROPOSAL-ALREADY-COMPLETED | Proposal already finalized |
| u104 | ERR-INVALID-AMOUNT | Amount must be greater than zero |
| u105 | ERR-ALREADY-CONTRIBUTED | Duplicate contribution attempt |
| u106 | ERR-NOT-CONTRIBUTOR | No contribution found for withdrawal |
| u107 | ERR-PROPOSAL-NOT-APPROVED | Proposal requires approval first |
| u108 | ERR-INSUFFICIENT-FUNDS | Proposal has no bounty funds |
| u109 | ERR-ALREADY-MAINTAINER | Principal is already a maintainer |
| u110 | ERR-NOT-MAINTAINER | Principal is not a maintainer |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks Wallet](https://www.hiro.so/wallet) - For interacting with deployed contracts

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd FeatureBounty
```

2. Install Clarinet (if not already installed):
```bash
# macOS
brew install clarinet

# Linux/Windows - see https://github.com/hirosystems/clarinet
```

3. Verify installation:
```bash
cd FeatureBounty_contract
clarinet --version
```

4. Run contract checks:
```bash
clarinet check
```

## Usage Examples

### Creating a Feature Proposal

```clarity
;; Create a new feature proposal
(contract-call? .FeatureBounty create-proposal
  "Add dark mode support"
  "Implement a dark mode theme that persists user preference across sessions. Should include toggle in settings and system preference detection.")
```

### Contributing to a Proposal

```clarity
;; Contribute 10 STX (10000000 microSTX) to proposal #1
(contract-call? .FeatureBounty contribute-to-proposal u1 u10000000)

;; Add another contribution to the same proposal
(contract-call? .FeatureBounty contribute-to-proposal u1 u5000000)
```

### Viewing Proposal Details

```clarity
;; Get proposal information
(contract-call? .FeatureBounty get-proposal u1)

;; Check specific contribution
(contract-call? .FeatureBounty get-contribution u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get total proposal count
(contract-call? .FeatureBounty get-proposal-count)
```

### Maintainer Operations

```clarity
;; Add a new maintainer (existing maintainer only)
(contract-call? .FeatureBounty add-maintainer 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)

;; Check if address is a maintainer
(contract-call? .FeatureBounty check-maintainer 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)

;; Approve a proposal
(contract-call? .FeatureBounty approve-proposal u1)

;; Complete proposal and release funds to implementer
(contract-call? .FeatureBounty complete-proposal u1 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC)

;; Remove a maintainer
(contract-call? .FeatureBounty remove-maintainer 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Withdrawing Contributions

```clarity
;; Withdraw contribution from unapproved proposal
(contract-call? .FeatureBounty withdraw-contribution u1)
```

## Contract Functions Documentation

### Public Functions

#### create-proposal
Creates a new feature proposal.

**Parameters:**
- `title` (string-ascii 256): Proposal title
- `description` (string-ascii 1024): Detailed feature description

**Returns:** `(response uint uint)` - Proposal ID on success

**Access:** Any user

---

#### contribute-to-proposal
Adds funds to an existing proposal bounty.

**Parameters:**
- `proposal-id` (uint): Target proposal ID
- `amount` (uint): Contribution amount in microSTX

**Returns:** `(response bool uint)` - Success boolean

**Access:** Any user

**Requirements:**
- Proposal must exist
- Proposal must not be completed
- Amount must be greater than zero
- Contributor must have sufficient STX balance

---

#### approve-proposal
Marks a proposal as approved by maintainers.

**Parameters:**
- `proposal-id` (uint): Proposal to approve

**Returns:** `(response bool uint)` - Success boolean

**Access:** Maintainers only

**Requirements:**
- Proposal must exist
- Proposal must not already be approved
- Proposal must not be completed

---

#### complete-proposal
Marks a proposal as completed and releases bounty to implementer.

**Parameters:**
- `proposal-id` (uint): Proposal to complete
- `implementer` (principal): Address to receive bounty

**Returns:** `(response bool uint)` - Success boolean

**Access:** Maintainers only

**Requirements:**
- Proposal must exist and be approved
- Proposal must not already be completed
- Proposal must have bounty funds

---

#### withdraw-contribution
Allows contributors to withdraw their funds from unapproved proposals.

**Parameters:**
- `proposal-id` (uint): Proposal to withdraw from

**Returns:** `(response bool uint)` - Success boolean

**Access:** Contributors only

**Requirements:**
- Proposal must exist
- Caller must have an active contribution
- Proposal must not be approved or completed

---

#### add-maintainer
Adds a new maintainer to the contract.

**Parameters:**
- `new-maintainer` (principal): Address to grant maintainer status

**Returns:** `(response bool uint)` - Success boolean

**Access:** Existing maintainers only

**Requirements:**
- Address must not already be a maintainer

---

#### remove-maintainer
Removes maintainer status from an address.

**Parameters:**
- `maintainer` (principal): Address to revoke maintainer status

**Returns:** `(response bool uint)` - Success boolean

**Access:** Existing maintainers only

**Requirements:**
- Address must currently be a maintainer

---

### Read-Only Functions

#### get-proposal
Retrieves proposal details by ID.

**Parameters:**
- `proposal-id` (uint): Proposal ID to query

**Returns:** `(optional {...})` - Proposal data or none

---

#### get-contribution
Retrieves contribution amount for a specific contributor and proposal.

**Parameters:**
- `proposal-id` (uint): Proposal ID
- `contributor` (principal): Contributor address

**Returns:** `(optional {amount: uint})` - Contribution data or none

---

#### get-proposal-count
Returns the total number of proposals created.

**Returns:** `uint` - Proposal counter value

---

#### check-maintainer
Checks if an address has maintainer privileges.

**Parameters:**
- `account` (principal): Address to check

**Returns:** `bool` - True if maintainer, false otherwise

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
cd FeatureBounty_contract
clarinet console
```

2. Deploy and test within the console:
```clarity
(contract-call? .FeatureBounty create-proposal "Test Feature" "Test Description")
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment in Stacks Explorer:
```
https://explorer.stacks.co/txid/<transaction-id>?chain=testnet
```

### Mainnet Deployment

1. Review and audit the contract thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify deployment:
```
https://explorer.stacks.co/txid/<transaction-id>?chain=mainnet
```

## Security Notes

### Audit Status
This contract has not been formally audited. Use at your own risk in production environments.

### Security Considerations

1. **Maintainer Trust**: The contract owner is automatically set as the first maintainer. Maintainers have significant control over proposal approval and fund distribution. Choose maintainers carefully.

2. **Fund Safety**:
   - Contributors can withdraw funds only from unapproved proposals
   - Once approved, funds are locked until completion
   - Funds are transferred directly to implementers upon completion

3. **No Refund Mechanism**: After a proposal is approved, there is no mechanism to refund contributors if the implementation is unsatisfactory. This requires trust in maintainer judgment.

4. **Maintainer Coordination**: Multiple maintainers can approve and complete proposals independently. Consider implementing additional coordination mechanisms for high-value proposals.

5. **Front-Running**: Proposal creation and contribution operations could be front-run. Consider implementing measures if this becomes a concern.

6. **Integer Overflow**: Clarity provides built-in overflow protection, but ensure contribution amounts remain reasonable.

### Best Practices

- **Start Small**: Test with small amounts on testnet before mainnet deployment
- **Verify Implementers**: Maintainers should thoroughly verify implementations before releasing funds
- **Clear Proposals**: Create detailed, unambiguous proposal descriptions
- **Transparent Governance**: Establish clear criteria for proposal approval
- **Regular Audits**: Review maintainer list and active proposals periodically
- **Backup Plans**: Consider what happens if maintainers become unavailable

## Development Workflow

### Testing

Run contract tests using Clarinet:
```bash
clarinet test
```

### Contract Analysis

Run static analysis checks:
```bash
clarinet check
```

### Interactive Development

Use Clarinet console for interactive testing:
```bash
clarinet console
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Test thoroughly on devnet and testnet
4. Submit a pull request with detailed description

## License

Specify your license here (e.g., MIT, Apache 2.0, etc.)

## Support

For questions, issues, or feature requests, please open an issue in the repository.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language.
