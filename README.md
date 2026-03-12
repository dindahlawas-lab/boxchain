
BoxChain is a blockchain-based smart container registry system that enables digital tagging and insurance management for shipping containers. Built on Clarity smart contracts, BoxChain provides a secure, transparent, and immutable system for tracking container ownership, status, and insurance coverage throughout the global supply chain.

## Features

### Container Management
- **Digital Registration**: Register shipping containers with unique identifiers
- **Ownership Tracking**: Transfer container ownership with full audit trail
- **Status Management**: Track container lifecycle (available, in-transit, delivered, damaged, decommissioned)
- **Metadata Storage**: Store container details including type, capacity, manufacturer, and manufacture date

### Insurance System
- **Policy Creation**: Create insurance policies with coverage amounts and premium rates
- **Premium Payments**: Process insurance premium payments
- **Claims Management**: File and process insurance claims for damaged containers
- **Automatic Status Updates**: Container status automatically updates upon claim approval

### Administrative Functions
- **Authority Management**: Designate and revoke administrative authorities
- **Fee Collection**: Collect registration fees for new containers
- **System Statistics**: Track total containers, active policies, and total claims

## Technical Architecture

### Core Components

1. **Container Registry**
   - Unique container ID assignment
   - Owner verification and tracking
   - Status lifecycle management
   - Comprehensive metadata storage

2. **Insurance Module**
   - Policy lifecycle management
   - Premium calculation and collection
   - Claims processing workflow
   - Coverage validation

3. **Access Control**
   - Contract owner privileges
   - Authority-based operations
   - Owner-specific actions

## Smart Contract Functions

### Public Functions

#### Container Operations
- `register-container`: Register a new container with metadata
- `transfer-container`: Transfer container ownership
- `update-container-status`: Update container status (authority only)
- `get-container`: Retrieve container information
- `get-container-count`: Get total registered containers

#### Insurance Operations
- `create-insurance-policy`: Create insurance policy for a container
- `pay-insurance-premium`: Pay insurance premium
- `file-claim`: File an insurance claim
- `approve-claim`: Approve insurance claim (authority only)
- `get-insurance-policy`: Retrieve policy information

#### Administrative Operations
- `set-registration-fee`: Update registration fee (owner only)
- `add-authority`: Add administrative authority (owner only)
- `revoke-authority`: Remove administrative authority (owner only)
- `withdraw-fees`: Withdraw collected fees (owner only)

### Read-Only Functions
- `is-authority`: Check if address is an authority
- `get-total-claims`: Get total claim amount
- `get-active-policies`: Get count of active policies

## Data Structures

### Container
- `id`: Unique identifier
- `owner`: Principal address
- `status`: Container status code
- `container-type`: Type description
- `capacity`: Volume in cubic meters
- `manufacturer`: Manufacturer name
- `manufacture-date`: Production date
- `insured`: Insurance status flag

### Insurance Policy
- `container-id`: Associated container
- `policy-holder`: Owner principal
- `coverage-amount`: Maximum coverage
- `premium`: Premium amount
- `active`: Policy status
- `start-block`: Policy start block height
- `last-premium-block`: Last payment block

### Insurance Claim
- `container-id`: Container identifier
- `policy-holder`: Claimant principal
- `claim-amount`: Requested amount
- `approved`: Approval status
- `processed`: Processing status
- `claim-block`: Filing block height

## Usage Examples

### Register a Container
```clarity
(contract-call? .boxchain register-container 
  "TYPE-A" 
  u25 
  "ShipCo Manufacturing" 
  u20230101)
```

### Create Insurance Policy
```clarity
(contract-call? .boxchain create-insurance-policy 
  u1 
  u100000 
  u1000)
```

### Transfer Ownership
```clarity
(contract-call? .boxchain transfer-container 
  u1 
  'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC)
```

## Security Features

- Owner-only administrative functions
- Authority-based status management
- Ownership verification for transfers
- Insurance policy validation
- Claim amount verification against coverage
- Premium payment tracking

## Development

### Prerequisites
- Clarinet CLI
- Node.js and npm

### Setup
```bash
cd boxchain
clarinet check
```

### Testing
```bash
clarinet test
```

## Configuration

See `Clarinet.toml` and `package.json` for project configuration.

## License

MIT License

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting.
