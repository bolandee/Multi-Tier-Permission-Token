# Multi-Tier Permission Token (MTPT)

A Clarity smart contract implementing a fungible token with role-based access control and tiered permissions on the Stacks blockchain.

## Overview

The Multi-Tier Permission Token (MTPT) is a SIP-010 compliant fungible token that extends standard token functionality with a sophisticated permission system. Users are assigned tiers that determine their transfer limits and access privileges, making it ideal for regulated environments, loyalty programs, or DeFi protocols requiring gradual privilege escalation.

## Features

### Core Token Functionality
- **SIP-010 Compliant**: Full compatibility with Stacks token standards
- **Mint & Burn**: Token supply management by contract owner
- **Transfer**: Standard token transfers with built-in permission checks
- **Balance Queries**: Real-time balance and supply information

### Permission System
- **Four-Tier Structure**:
  - **Tier 0 (None)**: No transfer privileges
  - **Tier 1 (Basic)**: 1,000,000 token transfer limit
  - **Tier 2 (Premium)**: 10,000,000 token transfer limit
  - **Tier 3 (Admin)**: 100,000,000 token transfer limit

### Security Features
- **Account Freezing**: Contract owner can freeze/unfreeze accounts
- **Transfer Limits**: Per-tier maximum transfer amounts
- **Owner-Only Functions**: Critical operations restricted to contract deployer
- **Frozen Account Protection**: Prevents transfers to/from frozen accounts

### Administrative Tools
- **Batch Tier Assignment**: Set multiple users' tiers in a single transaction
- **Dynamic Tier Limits**: Update transfer limits for each tier
- **Admin Transfer**: Bypass tier limits for emergency operations
- **Token URI Management**: Set metadata URI for token information

## Contract Constants

### Error Codes
- `u100`: Owner-only operation
- `u101`: Not authorized
- `u102`: Invalid tier
- `u103`: Insufficient balance
- `u104`: Invalid amount
- `u105`: Tier requirement not met

### Permission Tiers
```clarity
tier-none:    u0
tier-basic:   u1
tier-premium: u2
tier-admin:   u3
```

## Functions

### Read-Only Functions

#### `get-name`
Returns the token name.
```clarity
(get-name)
```

#### `get-symbol`
Returns the token symbol (MTPT).
```clarity
(get-symbol)
```

#### `get-decimals`
Returns the number of decimals (6).
```clarity
(get-decimals)
```

#### `get-balance`
Returns the token balance for a given account.
```clarity
(get-balance (account principal))
```

#### `get-total-supply`
Returns the total token supply.
```clarity
(get-total-supply)
```

#### `get-user-tier`
Returns the tier level for a specific user.
```clarity
(get-user-tier (user principal))
```

#### `get-tier-limit`
Returns the transfer limit for a specific tier.
```clarity
(get-tier-limit (tier uint))
```

#### `is-account-frozen`
Checks if an account is frozen.
```clarity
(is-account-frozen (account principal))
```

### Public Functions

#### `transfer`
Transfer tokens from sender to recipient with tier-based limit checks.
```clarity
(transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
```
- Validates sender is tx-sender
- Checks both accounts are not frozen
- Verifies amount is within sender's tier limit
- Includes optional memo field

#### `mint`
Mint new tokens to a recipient (owner only).
```clarity
(mint (amount uint) (recipient principal))
```

#### `burn`
Burn tokens from an account.
```clarity
(burn (amount uint) (sender principal))
```
- Can be called by token holder or contract owner

#### `set-user-tier`
Assign a tier to a user (owner only).
```clarity
(set-user-tier (user principal) (tier uint))
```
- Valid tiers: 0-3

#### `update-tier-limit`
Update the transfer limit for a specific tier (owner only).
```clarity
(update-tier-limit (tier uint) (new-limit uint))
```

#### `freeze-account`
Freeze an account, preventing all transfers (owner only).
```clarity
(freeze-account (account principal))
```

#### `unfreeze-account`
Unfreeze a previously frozen account (owner only).
```clarity
(unfreeze-account (account principal))
```

#### `set-token-uri`
Set or update the token metadata URI (owner only).
```clarity
(set-token-uri (new-uri (optional (string-utf8 256))))
```

#### `batch-set-tiers`
Set tiers for multiple users in a single transaction (owner only).
```clarity
(batch-set-tiers (users (list 50 {user: principal, tier: uint})))
```
- Maximum 50 users per batch

#### `admin-transfer`
Emergency transfer function that bypasses tier limits (owner only).
```clarity
(admin-transfer (amount uint) (sender principal) (recipient principal))
```

## Usage Examples

### Deploying the Contract
```bash
clarinet contract deploy multi-tier-token
```

### Setting User Tiers
```clarity
;; Assign basic tier to a user
(contract-call? .multi-tier-token set-user-tier 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)

;; Batch assign tiers
(contract-call? .multi-tier-token batch-set-tiers 
  (list 
    {user: 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM, tier: u1}
    {user: 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG, tier: u2}
  )
)
```

### Minting Tokens
```clarity
;; Mint 1,000,000 tokens to a user
(contract-call? .multi-tier-token mint u1000000 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Transferring Tokens
```clarity
;; Transfer 500,000 tokens
(contract-call? .multi-tier-token transfer 
  u500000 
  tx-sender 
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG 
  none
)
```

### Managing Account Security
```clarity
;; Freeze a suspicious account
(contract-call? .multi-tier-token freeze-account 'ST3NBRSFKX28FQ2ZJ1MAKX58HKHSDGNV5N7R21XCP)

;; Unfreeze after review
(contract-call? .multi-tier-token unfreeze-account 'ST3NBRSFKX28FQ2ZJ1MAKX58HKHSDGNV5N7R21XCP)
```

## Use Cases

### 1. Regulated Token Ecosystem
- Implement KYC/AML tiers with corresponding transfer limits
- Basic tier for verified users, premium for institutional clients
- Admin tier for market makers and liquidity providers

### 2. Loyalty & Rewards Program
- Tier-based benefits for loyal customers
- Progressive unlock of transfer privileges
- Freeze accounts suspected of abuse

### 3. DeFi Protocol Governance
- Gradual privilege escalation for new members
- Higher tiers unlock larger governance proposal limits
- Emergency freeze for compromised accounts

### 4. Gaming Economy
- Player progression tied to tier levels
- Anti-botting through transfer restrictions
- Seasonal tier resets and promotions

## Security Considerations

### Access Control
- Only contract owner can mint, burn (others can burn own tokens), and modify tiers
- Transfer limits prevent unauthorized large movements
- Frozen accounts completely blocked from transactions

### Best Practices
1. **Tier Assignment**: Carefully vet users before assigning higher tiers
2. **Limit Updates**: Document all tier limit changes for audit trails
3. **Freeze Usage**: Use account freezing only for legitimate security concerns
4. **Admin Transfers**: Reserve for genuine emergencies only

### Potential Risks
- **Centralization**: Contract owner has significant control
- **Tier Gaming**: Users might split transfers to bypass limits
- **Irreversible Actions**: Carefully review before executing owner functions

## Testing

```bash
# Run all tests
clarinet test

# Check contract syntax
clarinet check

# Console testing
clarinet console
```

### Test Scenarios
1. Token minting and burning
2. Transfers at different tier levels
3. Tier limit enforcement
4. Account freezing/unfreezing
5. Batch tier operations
6. Admin transfer functionality

## Development Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0+
- Node.js v16+ (for testing scripts)
- Stacks CLI (optional)

### Installation
```bash
# Clone the repository
git clone <repository-url>
cd multi-tier-token

# Install dependencies
npm install

# Run tests
clarinet test
```

## Deployment

### Testnet Deployment
```bash
clarinet deploy --testnet
```

### Mainnet Deployment
```bash
# Review contract thoroughly
clarinet check

# Deploy to mainnet
clarinet deploy --mainnet
```

## Contributing

Contributions are welcome! Please follow these steps:
1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Submit a pull request

## Support

For issues, questions, or contributions:
- Open an issue on GitHub
- Review existing documentation
- Check Clarity language resources at [clarity-lang.org](https://clarity-lang.org)