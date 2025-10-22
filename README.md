# MetaLand

A comprehensive smart contract for managing virtual land parcels, tracking sales, monitoring property development, and indexing spatial web metrics on the Stacks blockchain.

## Overview

MetaLand is a Clarity smart contract that enables the creation and management of a metaverse real estate index. It tracks virtual land sales, digital property development stages, and spatial web growth across a 3D coordinate system. The platform facilitates peer-to-peer transactions, development project tracking, and regional analytics for virtual land parcels.

## Features

- **Virtual Land Registry**: Register and manage virtual land parcels with 3D coordinates (x, y, z)
- **Marketplace Functionality**: List parcels for sale, purchase listed properties, and cancel listings
- **Development Tracking**: Monitor property development stages from undeveloped to completed
- **Sales Analytics**: Comprehensive sales history and volume tracking
- **Regional Metrics**: Track parcel density, development value, and activity scores by region
- **Platform Fee System**: Configurable fee structure (default 2.5%) for marketplace transactions
- **Owner Management**: Track parcel ownership and ownership counts per address
- **Metadata Support**: Associate metadata URIs with land parcels for enhanced property information

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Coordinate System

- X-axis range: -1000 to 1000
- Y-axis range: -1000 to 1000
- Z-axis range: -100 to 100
- Regional zones: 10x10 coordinate blocks

### Development Stages

- Stage 0: Undeveloped
- Stage 1: Planned
- Stage 2: In Development
- Stage 3: Completed

### Platform Fee

- Default: 250 basis points (2.5%)
- Maximum: 1000 basis points (10%)
- Configurable by contract owner only

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd MetaLand
```

2. Navigate to the contract directory:
```bash
cd MetaLand_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run Clarinet console:
```bash
clarinet console
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Register a New Land Parcel

```clarity
(contract-call? .MetaLand register-parcel
    100           ;; x-coordinate
    200           ;; y-coordinate
    0             ;; z-coordinate
    u1000         ;; size
    "ipfs://..."  ;; metadata-uri
)
```

### List a Parcel for Sale

```clarity
(contract-call? .MetaLand list-parcel-for-sale
    u1            ;; parcel-id
    u1000000      ;; price in microSTX
)
```

### Purchase a Listed Parcel

```clarity
(contract-call? .MetaLand purchase-parcel
    u1            ;; parcel-id
)
```

### Start a Development Project

```clarity
(contract-call? .MetaLand start-development
    u1                    ;; parcel-id
    "Virtual Mall"        ;; project-name
    u144                  ;; estimated-duration (in blocks)
    u5000000              ;; estimated-value in microSTX
)
```

### Complete Development

```clarity
(contract-call? .MetaLand complete-development
    u1            ;; parcel-id
)
```

### Cancel a Listing

```clarity
(contract-call? .MetaLand cancel-listing
    u1            ;; parcel-id
)
```

## Contract Functions Documentation

### Public Functions

#### register-parcel
Registers a new virtual land parcel with 3D coordinates and metadata.

**Parameters:**
- `x` (int): X-coordinate (-1000 to 1000)
- `y` (int): Y-coordinate (-1000 to 1000)
- `z` (int): Z-coordinate (-100 to 100)
- `size` (uint): Parcel size
- `metadata-uri` (string-ascii 256): URI pointing to parcel metadata

**Returns:** `(ok parcel-id)` on success

**Errors:**
- `err-invalid-coordinates (u105)`: Coordinates out of valid range

---

#### list-parcel-for-sale
Lists an owned parcel for sale at a specified price.

**Parameters:**
- `parcel-id` (uint): ID of the parcel to list
- `price` (uint): Sale price in microSTX

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-found (u101)`: Parcel does not exist
- `err-unauthorized (u104)`: Caller is not the parcel owner
- `err-invalid-price (u103)`: Price must be greater than zero

---

#### cancel-listing
Cancels an active listing for a parcel.

**Parameters:**
- `parcel-id` (uint): ID of the listed parcel

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-found (u101)`: Listing does not exist
- `err-unauthorized (u104)`: Caller is not the seller

---

#### purchase-parcel
Purchases a listed parcel, transferring ownership and STX.

**Parameters:**
- `parcel-id` (uint): ID of the parcel to purchase

**Returns:** `(ok sale-id)` on success

**Errors:**
- `err-not-found (u101)`: Parcel or listing does not exist
- `err-not-for-sale (u106)`: Listing is not active
- `err-unauthorized (u104)`: Buyer cannot be the seller

**Notes:**
- Platform fee is automatically deducted and sent to contract owner
- Seller receives (price - platform fee)
- Sale is recorded in sales history

---

#### start-development
Initiates a development project on an owned parcel.

**Parameters:**
- `parcel-id` (uint): ID of the parcel to develop
- `project-name` (string-ascii 100): Name of the development project
- `estimated-duration` (uint): Estimated completion time in blocks
- `estimated-value` (uint): Estimated project value in microSTX

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-found (u101)`: Parcel does not exist
- `err-unauthorized (u104)`: Caller is not the parcel owner

**Effects:**
- Updates parcel development stage to "in-development"
- Creates development project record
- Updates regional development value metrics

---

#### complete-development
Marks a development project as completed.

**Parameters:**
- `parcel-id` (uint): ID of the parcel with completed development

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-found (u101)`: Parcel or development project does not exist
- `err-unauthorized (u104)`: Caller is not the owner/developer

**Effects:**
- Updates parcel development stage to "completed"
- Increments regional activity score

---

#### set-platform-fee
Updates the platform fee percentage (owner only).

**Parameters:**
- `new-fee` (uint): New fee in basis points (max 1000 = 10%)

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only (u100)`: Caller is not the contract owner
- `err-invalid-price (u103)`: Fee exceeds maximum (10%)

---

### Read-Only Functions

#### get-parcel-info
Retrieves information about a specific parcel.

**Parameters:**
- `parcel-id` (uint): Parcel ID

**Returns:** `(ok (optional parcel-data))`

---

#### get-listing-info
Retrieves listing information for a parcel.

**Parameters:**
- `parcel-id` (uint): Parcel ID

**Returns:** `(ok (optional listing-data))`

---

#### get-development-info
Retrieves development project information for a parcel.

**Parameters:**
- `parcel-id` (uint): Parcel ID

**Returns:** `(ok (optional development-data))`

---

#### get-sale-info
Retrieves historical sale information.

**Parameters:**
- `sale-id` (uint): Sale ID

**Returns:** `(ok (optional sale-data))`

---

#### get-region-metrics
Retrieves metrics for a specific region zone.

**Parameters:**
- `x-zone` (int): X-zone coordinate (x / 10)
- `y-zone` (int): Y-zone coordinate (y / 10)

**Returns:** `(ok (optional metrics-data))`

**Metrics include:**
- `parcel-count`: Number of parcels in the region
- `total-development-value`: Cumulative development value
- `activity-score`: Development completion count
- `last-updated`: Last update block height

---

#### get-owner-parcel-count
Returns the number of parcels owned by an address.

**Parameters:**
- `owner` (principal): Owner address

**Returns:** `(ok uint)` - Count of owned parcels

---

#### get-platform-stats
Retrieves overall platform statistics.

**Returns:** `(ok stats-object)` containing:
- `total-parcels`: Total registered parcels
- `total-sales`: Total completed sales
- `total-volume`: Total sales volume in microSTX
- `platform-fee`: Current platform fee in basis points

---

#### get-average-sale-price
Calculates the average sale price across all transactions.

**Returns:** `(ok uint)` - Average price in microSTX (0 if no sales)

---

## Data Structures

### Land Parcel
```clarity
{
    owner: principal,
    x-coordinate: int,
    y-coordinate: int,
    z-coordinate: int,
    size: uint,
    development-stage: uint,
    created-at: uint,
    last-sale-price: uint,
    metadata-uri: (string-ascii 256)
}
```

### Listing
```clarity
{
    seller: principal,
    price: uint,
    listed-at: uint,
    active: bool
}
```

### Sale History
```clarity
{
    parcel-id: uint,
    seller: principal,
    buyer: principal,
    price: uint,
    timestamp: uint
}
```

### Development Project
```clarity
{
    developer: principal,
    project-name: (string-ascii 100),
    start-block: uint,
    completion-block: uint,
    estimated-value: uint
}
```

### Region Metrics
```clarity
{
    parcel-count: uint,
    total-development-value: uint,
    activity-score: uint,
    last-updated: uint
}
```

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Check the contract with Clarinet:
```bash
clarinet check
```

3. Deploy to testnet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Verify contract integrity:
```bash
clarinet check
```

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

**Important:** Ensure you have sufficient STX in your deployment wallet for transaction fees.

### Deployment Checklist

- [ ] All tests passing
- [ ] Contract verified with `clarinet check`
- [ ] Network configuration reviewed
- [ ] Deployment wallet funded
- [ ] Platform fee percentage reviewed (default: 2.5%)
- [ ] Contract owner address verified
- [ ] Backup of deployment keys secured

## Security Notes

### Access Control

- **Contract Owner Privileges**: Only the contract owner (deployer) can modify the platform fee
- **Parcel Ownership**: Only parcel owners can list, develop, or complete development on their parcels
- **Seller Authorization**: Only the listing creator can cancel their own listings
- **Developer Verification**: Development completion requires both owner and developer authorization

### Transaction Safety

- **Payment Verification**: All STX transfers use `try!` to ensure atomic transactions
- **Price Validation**: Zero or negative prices are rejected
- **Coordinate Bounds**: Strict validation prevents registration outside defined coordinate space
- **Listing State**: Inactive listings cannot be purchased
- **Self-Purchase Prevention**: Users cannot purchase their own listings

### Fee Structure

- Platform fee is capped at 10% maximum
- Fee calculation uses basis points to avoid rounding errors
- Fee is automatically deducted during purchase and sent to contract owner

### Data Integrity

- Parcel IDs are sequential and unique
- Sale IDs are sequential and immutable
- Regional metrics are automatically updated during parcel operations
- Owner parcel counts are maintained consistently across transfers

### Best Practices

1. **Verify Listing Status**: Always check listing information before attempting to purchase
2. **Coordinate Validation**: Ensure coordinates are within valid ranges before registration
3. **Price Setting**: Set reasonable prices considering the 2.5% platform fee
4. **Development Tracking**: Monitor development projects using block height estimates
5. **Regional Analysis**: Use region metrics to identify high-activity zones
6. **Metadata**: Store comprehensive parcel data off-chain (IPFS recommended) and reference via URI

### Known Limitations

- No built-in auction mechanism (fixed-price sales only)
- Parcel transfers must go through the marketplace (no direct transfers)
- Development stage cannot be reverted once advanced
- Regional zones are fixed at 10x10 coordinate blocks
- No built-in dispute resolution mechanism

### Recommended Security Audits

Before mainnet deployment, consider:
- Professional smart contract audit
- Stress testing with high transaction volumes
- Testing fee calculations with edge cases
- Verification of all error conditions
- Review of regional metric calculations

## Contributing

Contributions are welcome. Please ensure all changes pass Clarinet checks and include appropriate test coverage.

## License

This project is provided as-is for educational and commercial use.

## Support

For issues, questions, or feature requests, please open an issue in the repository.

---

**Version**: 1.0.0
**Last Updated**: 2024
**Contract Language**: Clarity
**Blockchain**: Stacks
