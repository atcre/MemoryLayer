# MemoryLayer

Next-gen data storage and memory technology sector primitives for the Stacks blockchain. MemoryLayer provides advanced memory management capabilities with tiered storage, access control, and comprehensive tracking for decentralized data storage applications.

## Overview

MemoryLayer is a Clarity smart contract that implements sophisticated data storage primitives with memory management functionality. It enables developers to build applications requiring organized, secure, and efficient data storage with granular access controls and multi-tier storage capabilities.

## Features

- **Tiered Storage System**: Four storage tiers (Hot, Warm, Cold, Archive) with configurable capacity management
- **Memory Block Allocation**: Create and manage discrete memory blocks with metadata and size tracking
- **Access Control**: Fine-grained permissions system with read/write access controls
- **Storage Analytics**: Comprehensive tracking of storage usage, access patterns, and user statistics
- **Tier Migration**: Move data between storage tiers based on access patterns or requirements
- **User Storage Quotas**: Track allocated and used storage per user with block counting
- **Access Auditing**: Monitor and record access frequency and timestamps for each memory block

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3.0
- **Contract Version**: 1.0.0
- **Epoch**: Latest

### Storage Tiers

| Tier | Identifier | Default Capacity | Use Case |
|------|-----------|------------------|----------|
| Hot | 1 | 1,000,000 units | Frequently accessed data |
| Warm | 2 | 5,000,000 units | Regularly accessed data |
| Cold | 3 | 10,000,000 units | Infrequently accessed data |
| Archive | 4 | 50,000,000 units | Long-term storage |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Memory block not found |
| u102 | err-unauthorized | Caller lacks required permissions |
| u103 | err-already-exists | Resource already exists |
| u104 | err-invalid-tier | Invalid storage tier specified |
| u105 | err-insufficient-capacity | Tier lacks sufficient capacity |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- [Node.js](https://nodejs.org/) v18 or higher (for testing)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd MemoryLayer
```

2. Navigate to the contract directory:
```bash
cd MemoryLayer_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
clarinet test
```

5. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Initialize Storage Tiers

The contract owner must initialize storage tiers before any memory blocks can be allocated:

```clarity
(contract-call? .MemoryLayer initialize-tiers)
```

### Allocate a Memory Block

Create a new memory block with specified parameters:

```clarity
(contract-call? .MemoryLayer allocate-memory-block
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; data-hash
    u1024  ;; size in bytes
    u1     ;; tier (hot storage)
    u"User profile data"  ;; metadata
)
```

Returns: `(ok u1)` where u1 is the assigned block-id

### Grant Access Permissions

Allow another principal to read or write to your memory block:

```clarity
(contract-call? .MemoryLayer grant-access
    u1                    ;; block-id
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; accessor principal
    true                  ;; can-read
    false                 ;; can-write
)
```

### Access a Memory Block

Read a memory block (increments access counter):

```clarity
(contract-call? .MemoryLayer access-block u1)
```

Returns the complete memory block data structure including owner, data-hash, size, tier, timestamps, and access statistics.

### Update Block Metadata

Modify metadata for an existing block:

```clarity
(contract-call? .MemoryLayer update-block-metadata
    u1  ;; block-id
    u"Updated profile data"  ;; new-metadata
)
```

### Migrate to Different Tier

Move a block between storage tiers:

```clarity
(contract-call? .MemoryLayer migrate-tier
    u1  ;; block-id
    u3  ;; new-tier (cold storage)
)
```

### Deallocate a Memory Block

Remove a memory block and free up storage:

```clarity
(contract-call? .MemoryLayer deallocate-block u1)
```

### Query Storage Statistics

Get user storage information:

```clarity
(contract-call? .MemoryLayer get-user-storage tx-sender)
```

Returns: `{ allocated: uint, used: uint, block-count: uint }`

Get tier capacity information:

```clarity
(contract-call? .MemoryLayer get-tier-capacity u1)
```

Returns: `{ total-capacity: uint, used-capacity: uint }`

## Contract Functions Documentation

### Public Functions

#### initialize-tiers
```clarity
(define-public (initialize-tiers))
```
Initializes all storage tiers with default capacities. Can only be called by contract owner.

**Returns**: `(ok true)` on success

**Access**: Owner only

#### allocate-memory-block
```clarity
(define-public (allocate-memory-block
    (data-hash (buff 32))
    (size uint)
    (tier uint)
    (metadata (string-utf8 256))
))
```
Creates a new memory block in the specified storage tier.

**Parameters**:
- `data-hash`: 32-byte hash identifying the stored data
- `size`: Size of the data in storage units
- `tier`: Storage tier (1-4)
- `metadata`: UTF-8 string describing the data (max 256 chars)

**Returns**: `(ok block-id)` containing the new block identifier

**Validations**:
- Tier must be valid (1-4)
- Sufficient tier capacity must be available

#### grant-access
```clarity
(define-public (grant-access
    (block-id uint)
    (accessor principal)
    (can-read bool)
    (can-write bool)
))
```
Grants read and/or write access to another principal.

**Parameters**:
- `block-id`: Target memory block
- `accessor`: Principal to grant access to
- `can-read`: Grant read permissions
- `can-write`: Grant write permissions

**Returns**: `(ok true)` on success

**Access**: Block owner only

#### revoke-access
```clarity
(define-public (revoke-access
    (block-id uint)
    (accessor principal)
))
```
Removes all access permissions for a principal.

**Parameters**:
- `block-id`: Target memory block
- `accessor`: Principal to revoke access from

**Returns**: `(ok true)` on success

**Access**: Block owner only

#### access-block
```clarity
(define-public (access-block (block-id uint)))
```
Reads a memory block and updates access statistics.

**Parameters**:
- `block-id`: Block to access

**Returns**: `(ok block-data)` containing complete block information

**Access**: Block owner or principals with read permissions

**Side Effects**:
- Increments access counter
- Updates last-accessed timestamp

#### update-block-metadata
```clarity
(define-public (update-block-metadata
    (block-id uint)
    (new-metadata (string-utf8 256))
))
```
Updates the metadata field of a memory block.

**Parameters**:
- `block-id`: Target block
- `new-metadata`: New metadata string

**Returns**: `(ok true)` on success

**Access**: Block owner or principals with write permissions

#### migrate-tier
```clarity
(define-public (migrate-tier
    (block-id uint)
    (new-tier uint)
))
```
Moves a memory block to a different storage tier.

**Parameters**:
- `block-id`: Block to migrate
- `new-tier`: Destination tier (1-4)

**Returns**: `(ok true)` on success

**Access**: Block owner only

**Validations**:
- New tier must be valid
- Sufficient capacity in destination tier

#### deallocate-block
```clarity
(define-public (deallocate-block (block-id uint)))
```
Permanently removes a memory block and frees storage.

**Parameters**:
- `block-id`: Block to deallocate

**Returns**: `(ok true)` on success

**Access**: Block owner only

**Side Effects**:
- Updates user storage statistics
- Frees tier capacity
- Updates global storage counters

### Read-Only Functions

#### get-memory-block
```clarity
(define-read-only (get-memory-block (block-id uint)))
```
Retrieves complete memory block data without incrementing access counter.

**Returns**: `(some block-data)` or `none`

#### get-access-rights
```clarity
(define-read-only (get-access-rights
    (block-id uint)
    (accessor principal)
))
```
Checks access permissions for a specific principal and block.

**Returns**: `(some { can-read: bool, can-write: bool, granted-at: uint })` or `none`

#### get-user-storage
```clarity
(define-read-only (get-user-storage (user principal)))
```
Retrieves storage statistics for a user.

**Returns**: `{ allocated: uint, used: uint, block-count: uint }`

#### get-tier-capacity
```clarity
(define-read-only (get-tier-capacity (tier uint)))
```
Gets capacity information for a storage tier.

**Returns**: `(some { total-capacity: uint, used-capacity: uint })` or `none`

#### get-total-storage-used
```clarity
(define-read-only (get-total-storage-used))
```
Returns total storage used across all tiers.

**Returns**: `(ok uint)`

#### get-total-blocks
```clarity
(define-read-only (get-total-blocks))
```
Returns total number of allocated memory blocks.

**Returns**: `(ok uint)`

#### get-next-block-id
```clarity
(define-read-only (get-next-block-id))
```
Returns the next block ID that will be assigned.

**Returns**: `(ok uint)`

#### can-read-block
```clarity
(define-read-only (can-read-block
    (block-id uint)
    (user principal)
))
```
Checks if a user has read access to a block.

**Returns**: `(ok bool)` or error

#### can-write-block
```clarity
(define-read-only (can-write-block
    (block-id uint)
    (user principal)
))
```
Checks if a user has write access to a block.

**Returns**: `(ok bool)` or error

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `MemoryLayer_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

3. Initialize storage tiers after deployment:
```bash
clarinet console --testnet
```
```clarity
(contract-call? .MemoryLayer initialize-tiers)
```

### Mainnet Deployment

1. Review and configure mainnet settings in `MemoryLayer_contract/settings/Mainnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Apply deployment:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

5. Initialize tiers using contract owner wallet

### Post-Deployment Checklist

- [ ] Verify contract deployment on explorer
- [ ] Initialize storage tiers
- [ ] Verify tier capacities are set correctly
- [ ] Test basic operations (allocate, access, deallocate)
- [ ] Verify access control functionality
- [ ] Document deployed contract address
- [ ] Update frontend configuration if applicable

## Development

### Running Tests

Execute the test suite:
```bash
cd MemoryLayer_contract
clarinet test
```

### Local Development

Start a local development environment:
```bash
clarinet devnet start
```

Check contract in console:
```bash
clarinet console
```

### Code Structure

```
MemoryLayer_contract/
├── contracts/
│   └── MemoryLayer.clar          # Main contract
├── tests/
│   └── MemoryLayer.test.ts       # Test suite
├── settings/
│   ├── Devnet.toml              # Development network config
│   ├── Testnet.toml             # Testnet config
│   └── Mainnet.toml             # Mainnet config
└── Clarinet.toml                # Project configuration
```

## Security Considerations

### Access Control
- All memory blocks are owned by their creator
- Owner permissions cannot be transferred
- Access grants are explicit and revocable
- Read and write permissions are independent

### Data Integrity
- Data is referenced by cryptographic hash (32 bytes)
- Block metadata is immutable except through authorized updates
- Access history is permanently recorded

### Resource Management
- Tier capacities prevent resource exhaustion
- User storage tracking enables quota enforcement
- Deallocation properly cleans up all references

### Best Practices

1. **Initialize Tiers First**: Always call `initialize-tiers` immediately after deployment
2. **Validate Data Hashes**: Store actual data off-chain and use the contract for indexing and access control
3. **Monitor Capacity**: Regularly check tier capacity to prevent allocation failures
4. **Revoke Unused Access**: Remove access permissions when no longer needed
5. **Use Appropriate Tiers**: Match storage tier to access patterns for efficiency
6. **Test Permissions**: Verify access control settings before sharing sensitive data
7. **Audit Access Logs**: Review access counts and timestamps for anomalous patterns

### Known Limitations

- Maximum metadata length: 256 UTF-8 characters
- Block IDs are sequential and predictable
- No built-in data encryption (store encrypted hashes)
- Tier capacities are set at initialization and require owner action to modify
- Access permissions are binary (no role-based access control)

## Architecture

### Data Structures

**memory-blocks map**:
```clarity
{
    owner: principal,
    data-hash: (buff 32),
    size: uint,
    tier: uint,
    created-at: uint,
    last-accessed: uint,
    access-count: uint,
    metadata: (string-utf8 256)
}
```

**block-access map**:
```clarity
{
    can-read: bool,
    can-write: bool,
    granted-at: uint
}
```

**user-storage map**:
```clarity
{
    allocated: uint,
    used: uint,
    block-count: uint
}
```

**tier-capacity map**:
```clarity
{
    total-capacity: uint,
    used-capacity: uint
}
```

### State Variables

- `total-storage-used`: Aggregate storage across all tiers
- `total-memory-blocks`: Count of all allocated blocks
- `next-block-id`: Auto-incrementing block identifier

## Use Cases

- **Decentralized File Storage**: Index and manage distributed file storage with access controls
- **Data Marketplaces**: Track data ownership and control access to purchased datasets
- **Content Distribution**: Manage tiered content delivery with usage analytics
- **Archive Systems**: Long-term data preservation with lifecycle management
- **Collaborative Storage**: Shared data repositories with granular permissions
- **IoT Data Management**: Organize sensor data with automatic tier migration based on age

## Contributing

Contributions are welcome. Please ensure all tests pass and follow Clarity best practices.

## License

This project's license is specified in the LICENSE file in the repository root.

## Support

For issues, questions, or contributions, please open an issue in the project repository.

## Version History

- **1.0.0** (Initial Release)
  - Four-tier storage system
  - Memory block allocation and management
  - Access control system
  - Storage analytics and tracking
  - Tier migration capabilities
