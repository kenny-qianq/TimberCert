# TimberCert

A Clarity smart contract for minting NFT certificates for timber batches, providing on-chain verification of origin and sustainable forestry practices on the Stacks blockchain.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Data Structures](#data-structures)
- [Deployment Guide](#deployment-guide)
- [Security Considerations](#security-considerations)
- [Error Codes](#error-codes)
- [License](#license)

## Overview

TimberCert is a decentralized certification system that enables authorized certifiers to issue NFT-based certificates for timber batches. Each certificate contains comprehensive metadata about the timber's origin, species, volume, harvest date, and sustainability score, creating an immutable record of sustainable forestry practices.

## Features

- **NFT-Based Certificates**: Each timber batch certificate is minted as a unique non-fungible token
- **Certifier Registry**: Only authorized certifiers can issue certificates
- **Comprehensive Metadata**: Certificates include origin, species, volume, harvest date, sustainability score, and certification standard
- **Certificate Verification**: On-chain verification of certificate authenticity and validity
- **Revocation System**: Certificates can be revoked by the original certifier or contract owner
- **Batch ID Lookup**: Quick lookup of certificates by batch ID
- **Transfer Capability**: Certificate ownership can be transferred between parties
- **Sustainability Scoring**: Each certificate includes a sustainability score for the timber batch

## Technical Specifications

| Specification | Value |
|--------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Token Standard | Non-Fungible Token (NFT) |
| Contract Version | 1.0.0 |

### Dependencies

- Clarinet (for local development and testing)
- Node.js (for running tests)
- Stacks CLI (for deployment)

## Installation

### Prerequisites

1. Install Clarinet:
```bash
# macOS
brew install clarinet

# Windows (using winget)
winget install clarinet

# Linux
wget -qO- https://raw.githubusercontent.com/hirosystems/clarinet/main/scripts/install.sh | sh
```

2. Install Node.js dependencies:
```bash
cd TimberCert_contract
npm install
```

### Local Development

1. Clone the repository:
```bash
git clone <repository-url>
cd TimberCert
```

2. Check the contract syntax:
```bash
cd TimberCert_contract
clarinet check
```

3. Run tests:
```bash
clarinet test
```

4. Start a local development console:
```bash
clarinet console
```

## Usage Examples

### Register a Certifier

Only the contract owner can register new certifiers:

```clarity
(contract-call? .TimberCert register-certifier
    'ST1CERTIFIER...
    "Forest Stewardship Council"
    "FSC International")
```

### Mint a Certificate

Registered certifiers can mint certificates for timber batches:

```clarity
(contract-call? .TimberCert mint-certificate
    "BATCH-2024-001"                    ;; batch-id
    "Pacific Northwest, Oregon, USA"     ;; origin
    "Douglas Fir"                        ;; species
    u500                                 ;; volume in cubic meters
    u1704067200                          ;; harvest date (Unix timestamp)
    u95                                  ;; sustainability score (0-100)
    "FSC-STD-01-001"                     ;; certification standard
    'ST1RECIPIENT...)                    ;; recipient principal
```

### Verify a Certificate

Anyone can verify a certificate's authenticity:

```clarity
(contract-call? .TimberCert verify-certificate u1)
```

Returns:
```clarity
(ok {
    exists: true,
    is-valid: true,
    batch-id: "BATCH-2024-001",
    origin: "Pacific Northwest, Oregon, USA",
    certifier: 'ST1CERTIFIER...,
    sustainability-score: u95,
    certification-standard: "FSC-STD-01-001",
    owner: (some 'ST1RECIPIENT...)
})
```

### Transfer a Certificate

Certificate owners can transfer ownership:

```clarity
(contract-call? .TimberCert transfer-certificate
    u1
    'ST1SENDER...
    'ST1NEWOWNER...)
```

### Revoke a Certificate

Certifiers or the contract owner can revoke certificates:

```clarity
(contract-call? .TimberCert revoke-certificate u1)
```

## Contract Functions

### Public Functions

| Function | Description | Access |
|----------|-------------|--------|
| `register-certifier` | Register a new authorized certifier | Contract Owner |
| `deactivate-certifier` | Deactivate an existing certifier | Contract Owner |
| `mint-certificate` | Mint a new timber certificate NFT | Active Certifiers |
| `transfer-certificate` | Transfer certificate ownership | Certificate Owner |
| `revoke-certificate` | Revoke a certificate | Certifier or Contract Owner |

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-certificate` | Get certificate metadata by ID |
| `get-certificate-by-batch` | Get certificate ID by batch ID |
| `get-certificate-owner` | Get the owner of a certificate |
| `is-certificate-valid` | Check if certificate exists and is not revoked |
| `get-certifier` | Get certifier information |
| `is-active-certifier` | Check if an address is an active certifier |
| `get-last-certificate-id` | Get the most recent certificate ID |
| `verify-certificate` | Get full verification details for a certificate |

## Data Structures

### Certificate Data

```clarity
{
    batch-id: (string-ascii 64),           ;; Unique batch identifier
    origin: (string-ascii 128),            ;; Geographic origin of timber
    species: (string-ascii 64),            ;; Tree species
    volume-cubic-meters: uint,             ;; Volume in cubic meters
    harvest-date: uint,                    ;; Unix timestamp of harvest
    certifier: principal,                  ;; Certifier's address
    sustainability-score: uint,            ;; Score from 0-100
    certification-standard: (string-ascii 64), ;; Standard name (e.g., FSC)
    is-revoked: bool,                      ;; Revocation status
    created-at: uint                       ;; Block height at creation
}
```

### Certifier Data

```clarity
{
    name: (string-ascii 64),               ;; Certifier name
    certification-body: (string-ascii 128), ;; Certification organization
    is-active: bool,                       ;; Active status
    registered-at: uint                    ;; Block height at registration
}
```

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks wallet and ensure you have testnet STX tokens

2. Update `settings/Devnet.toml` or create a testnet configuration

3. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Apply the deployment:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Setup

1. Register initial certifiers:
```clarity
(contract-call? 'SP...TimberCert register-certifier
    'SP1CERTIFIER...
    "Certifier Name"
    "Certification Body")
```

2. Verify the contract is functioning:
```clarity
(contract-call? 'SP...TimberCert get-last-certificate-id)
```

## Security Considerations

### Access Control

- **Contract Owner**: Only the deployer (CONTRACT-OWNER) can register or deactivate certifiers
- **Certifiers**: Only registered and active certifiers can mint certificates
- **Certificate Owners**: Only the current owner can transfer a certificate
- **Revocation**: Only the original certifier or contract owner can revoke certificates

### Best Practices

1. **Certifier Vetting**: Thoroughly vet certifiers before registration to maintain system integrity

2. **Batch ID Uniqueness**: The contract prevents duplicate batch IDs, but ensure your batch ID naming convention is consistent

3. **Sustainability Score Validation**: Implement off-chain validation for sustainability scores before minting

4. **Private Key Security**: Protect certifier private keys as compromised keys could issue fraudulent certificates

5. **Regular Audits**: Periodically audit certifier activity and certificate issuance

6. **Revoked Certificate Handling**: Implement client-side checks for revoked certificates before accepting timber

### Limitations

- Certificates cannot be burned, only revoked
- Certificate metadata is immutable after minting
- No on-chain mechanism for updating certifier information (must deactivate and re-register)

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not authorized for this action |
| u101 | ERR-CERTIFICATE-NOT-FOUND | Certificate ID does not exist |
| u102 | ERR-CERTIFICATE-ALREADY-EXISTS | Batch ID already has a certificate |
| u103 | ERR-INVALID-BATCH-ID | Batch ID is empty or invalid |
| u104 | ERR-NOT-CERTIFICATE-OWNER | Caller is not the certificate owner |
| u105 | ERR-CERTIFIER-NOT-REGISTERED | Certifier is not registered |
| u106 | ERR-CERTIFIER-ALREADY-REGISTERED | Certifier is already registered |
| u107 | ERR-CERTIFICATE-REVOKED | Certificate has been revoked |

## Testing

Run the test suite:

```bash
cd TimberCert_contract
npm test
```

Or using Clarinet directly:

```bash
clarinet test
```

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/new-feature`)
3. Commit your changes (`git commit -am 'Add new feature'`)
4. Push to the branch (`git push origin feature/new-feature`)
5. Create a Pull Request

## Support

For questions and support, please open an issue in the repository.
