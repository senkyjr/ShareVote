# ShareVote

A token-gated shareholder resolution and proposal mechanism built on the Stacks blockchain using Clarity smart contracts. ShareVote enables token holders to create proposals and vote on resolutions with their voting power proportional to their token holdings.

## Overview

ShareVote is a decentralized governance system that allows token holders to participate in decision-making processes. The contract implements a weighted voting mechanism where voting power is determined by token balance, ensuring that stakeholders have proportional influence over governance decisions.

## Features

- **Token-Gated Proposal Creation**: Only users holding a minimum threshold of tokens can create proposals
- **Weighted Voting System**: Voting power is proportional to token holdings at the time of voting
- **Flexible Voting Duration**: Proposal creators can set custom voting periods (1 to 50,000 blocks)
- **Proposal Management**: Proposers and contract owners can cancel active proposals
- **Execution Tracking**: Proposals that pass can be marked as executed
- **Comprehensive Querying**: Read-only functions for checking proposal status, results, and voting history
- **Configurable Parameters**: Contract owner can adjust minimum token requirements and voting durations
- **Vote Integrity**: Prevents double voting and ensures votes are only counted during active voting periods

## Technical Specifications

### Blockchain Details
- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Default Parameters
- **Minimum Proposal Tokens**: 1,000 tokens
- **Minimum Vote Tokens**: 1 token
- **Default Voting Duration**: 1,440 blocks (~10 days at 10 minutes/block)
- **Maximum Voting Duration**: 50,000 blocks

### Data Structures

#### Proposal Structure
```clarity
{
    proposer: principal,
    title: (string-ascii 256),
    description: (string-utf8 1024),
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    cancelled: bool
}
```

#### Vote Structure
```clarity
{
    vote-weight: uint,
    vote-for: bool
}
```

### Error Codes
- `u100` - Owner-only function
- `u101` - Proposal not found
- `u102` - User has already voted
- `u103` - Voting period closed
- `u104` - Insufficient tokens
- `u105` - Proposal is active (cannot be executed yet)
- `u106` - Unauthorized action
- `u107` - Invalid duration

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js and npm (for additional tooling)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ShareVote
```

2. Navigate to the contract directory:
```bash
cd ShareVote_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Creating a Proposal

```clarity
;; Create a proposal with a 1440-block voting period
(contract-call? .ShareVote create-proposal
    "Increase Marketing Budget"
    u"Proposal to increase marketing budget by 20% for Q2 to expand market reach."
    u1440
)
```

### Voting on a Proposal

```clarity
;; Vote in favor of proposal #0
(contract-call? .ShareVote vote u0 true)

;; Vote against proposal #1
(contract-call? .ShareVote vote u1 false)
```

### Querying Proposal Information

```clarity
;; Get proposal details
(contract-call? .ShareVote get-proposal u0)

;; Get proposal results
(contract-call? .ShareVote get-proposal-results u0)

;; Check if proposal is active
(contract-call? .ShareVote is-proposal-active u0)
```

### Executing a Passed Proposal

```clarity
;; Execute proposal #0 after voting period ends
(contract-call? .ShareVote execute-proposal u0)
```

### Cancelling a Proposal

```clarity
;; Cancel proposal #0 (only proposer or contract owner)
(contract-call? .ShareVote cancel-proposal u0)
```

## Contract Functions Documentation

### Public Functions

#### `mint (amount uint) (recipient principal)`
**Access**: Contract owner only
**Description**: Mints new tokens for testing purposes. In production, integrate with SIP-010 token standard.
**Returns**: `(response uint uint)` - New balance on success

#### `create-proposal (title (string-ascii 256)) (description (string-utf8 1024)) (duration uint)`
**Access**: Users with minimum proposal tokens
**Description**: Creates a new proposal for voting
**Parameters**:
- `title`: Proposal title (max 256 ASCII characters)
- `description`: Detailed description (max 1024 UTF-8 characters)
- `duration`: Voting period in blocks (1 to 50,000)

**Returns**: `(response uint uint)` - Proposal ID on success

#### `vote (proposal-id uint) (vote-for bool)`
**Access**: Users with minimum vote tokens
**Description**: Cast a vote on an active proposal
**Parameters**:
- `proposal-id`: ID of the proposal to vote on
- `vote-for`: true for yes, false for no

**Returns**: `(response bool uint)`

#### `cancel-proposal (proposal-id uint)`
**Access**: Proposal creator or contract owner
**Description**: Cancels an active proposal
**Returns**: `(response bool uint)`

#### `execute-proposal (proposal-id uint)`
**Access**: Anyone (if proposal passed)
**Description**: Marks a passed proposal as executed after voting period ends
**Requirements**:
- Voting period must be over
- Proposal must have passed (votes-for > votes-against)

**Returns**: `(response bool uint)`

#### `set-min-proposal-tokens (new-minimum uint)`
**Access**: Contract owner only
**Description**: Updates the minimum tokens required to create proposals
**Returns**: `(response bool uint)`

#### `set-min-vote-tokens (new-minimum uint)`
**Access**: Contract owner only
**Description**: Updates the minimum tokens required to vote
**Returns**: `(response bool uint)`

#### `set-default-voting-duration (new-duration uint)`
**Access**: Contract owner only
**Description**: Updates the default voting duration
**Parameters**: Duration must be between 1 and 50,000 blocks
**Returns**: `(response bool uint)`

### Read-Only Functions

#### `get-proposal (proposal-id uint)`
Returns complete proposal details including vote counts and status.

#### `get-vote (proposal-id uint) (voter principal)`
Returns voting record for a specific voter on a proposal.

#### `get-balance (account principal)`
Returns the token balance of an account.

#### `get-total-supply ()`
Returns the total supply of tokens in circulation.

#### `get-proposal-count ()`
Returns the total number of proposals created.

#### `get-min-proposal-tokens ()`
Returns the minimum tokens required to create a proposal.

#### `get-min-vote-tokens ()`
Returns the minimum tokens required to vote.

#### `is-proposal-active (proposal-id uint)`
Checks if a proposal is currently active and accepting votes.

#### `get-proposal-results (proposal-id uint)`
Returns voting results including total votes and whether the proposal passed.

## Deployment Guide

### Deploy to Devnet

1. Start local devnet:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deployments apply -p deployments/default.devnet-plan.yaml
```

### Deploy to Testnet

1. Configure your Testnet settings in `settings/Testnet.toml`

2. Deploy to Testnet:
```bash
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Deploy to Mainnet

1. Review and configure Mainnet settings in `settings/Mainnet.toml`

2. Ensure thorough testing on Testnet

3. Deploy to Mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

**Warning**: Always perform comprehensive testing on Testnet before deploying to Mainnet. Smart contract deployments are immutable.

## Security Considerations

### Current Implementation Notes

1. **Token Integration**: The current contract includes a basic token ledger for demonstration purposes. For production use, integrate with an SIP-010 compliant token contract.

2. **Vote Weight Calculation**: Voting power is based on token balance at the time of voting. Consider implementing snapshot-based voting to prevent vote manipulation through token transfers.

3. **Proposal Execution**: The `execute-proposal` function only marks proposals as executed but does not trigger on-chain actions. Implement specific execution logic based on your use case.

4. **Access Control**: Contract owner has privileged access to configuration parameters. Consider implementing multi-signature or DAO-based governance for parameter changes.

### Best Practices

- **Audit Before Deployment**: Have the contract audited by security professionals before mainnet deployment
- **Test Thoroughly**: Write comprehensive tests covering all edge cases
- **Monitor Voting Activity**: Implement off-chain monitoring for unusual voting patterns
- **Document Proposals**: Maintain off-chain documentation for proposal details and outcomes
- **Gas Optimization**: Test gas costs for all operations under various scenarios
- **Upgrade Strategy**: Plan for contract upgrades or implement a proxy pattern if modifications may be needed

### Known Limitations

- Voters cannot change their vote once cast
- No quorum requirements (consider adding minimum participation thresholds)
- No vote delegation mechanism
- Proposal titles are limited to ASCII characters (descriptions support UTF-8)

## Development

### Project Structure

```
ShareVote/
├── ShareVote_contract/
│   ├── contracts/
│   │   └── ShareVote.clar          # Main contract
│   ├── settings/
│   │   ├── Devnet.toml             # Devnet configuration
│   │   ├── Testnet.toml            # Testnet configuration
│   │   └── Mainnet.toml            # Mainnet configuration
│   ├── Clarinet.toml               # Project configuration
│   ├── package.json                # Node.js dependencies
│   └── tsconfig.json               # TypeScript configuration
└── README.md                        # This file
```

### Running Tests

```bash
cd ShareVote_contract
clarinet test
```

### Interactive Console

```bash
clarinet console
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

This project is provided as-is for educational and demonstration purposes. Review and modify according to your specific requirements before production use.

## Support

For questions, issues, or contributions, please open an issue in the repository or contact the development team.

---

**Disclaimer**: This smart contract is provided as-is without warranties. Users are responsible for conducting their own security audits and testing before deployment to production environments.
