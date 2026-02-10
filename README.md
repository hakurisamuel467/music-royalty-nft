
## Overview

This smart contract system handles the creation, transfer, and royalty distribution for music NFTs. Each music track is represented as a unique NFT with multiple stakeholders (artists, producers, collaborators) who receive automatic royalty payments based on their ownership percentages.

## Core Features

- **Music NFT Minting**: Create unique tokens representing music tracks with metadata
- **Multi-Stakeholder Royalties**: Define multiple beneficiaries per track with specific percentage splits
- **Automated Distribution**: Distribute royalties proportionally to all rights holders
- **Ownership Transfers**: Transfer NFT ownership while preserving royalty splits
- **Royalty History**: Track all payments made to stakeholders
- **Flexible Pricing**: Set and update track prices for sales and streaming royalties

## Contract Architecture

The system uses a single Clarity smart contract that manages:
- NFT minting and ownership tracking
- Royalty beneficiary configuration per track
- Payment collection and distribution logic
- Track metadata and pricing information

## Key Functions

### For Music Creators
- `mint-track`: Create a new music NFT with beneficiary splits
- `set-track-price`: Update the price for a track
- `transfer-nft`: Transfer ownership to another user

### For Revenue Distribution
- `distribute-royalties`: Process incoming royalties and split among beneficiaries
- `get-beneficiary-earnings`: Check total earnings for a beneficiary on a specific track

### For Information Retrieval
- `get-owner`: Check current NFT owner
- `get-track-info`: Retrieve track metadata and pricing
- `get-total-supply`: View total number of minted tracks

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
npm install
```

### Testing

```bash
clarinet check
clarinet test
```

## Usage Example

1. Mint a new music track with royalty splits
2. Set the track price for sales/streaming
3. Distribute incoming royalties to all beneficiaries
4. Beneficiaries receive proportional payments automatically

## Technical Details

- Built with Clarity smart contract language
- Uses SIP-009 NFT standard principles
- Implements percentage-based royalty splitting
- Stores beneficiary information on-chain
- Tracks cumulative earnings per stakeholder

## License

MIT
