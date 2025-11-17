
A blockchain-based decentralized knowledge graph system for open-sourced academic mapping and knowledge sharing.

## Overview

KnowNet is a smart contract that enables the creation and management of a decentralized knowledge graph. It allows users to submit academic knowledge nodes (papers, concepts, theories), create relationships between knowledge nodes, verify and endorse content, and maintain a reputation-based system for contributors.

## Features

- **Knowledge Node Management**: Create and store academic knowledge entries with metadata
- **Relationship Mapping**: Link knowledge nodes to create a comprehensive knowledge graph
- **Reputation System**: Track contributor reputation based on quality and endorsements
- **Endorsement Mechanism**: Community-driven validation of knowledge entries
- **Citation Tracking**: Maintain references and citations between knowledge nodes
- **Access Control**: Owner-based permissions for administrative functions
- **Query Interface**: Retrieve knowledge nodes and their relationships

## Core Components

### Knowledge Nodes
Each knowledge node represents a piece of academic knowledge with:
- Unique identifier
- Title and description
- Category (paper, concept, theory, methodology, etc.)
- Contributor address
- Creation timestamp
- Endorsement count
- Active status

### Relationships
Connections between knowledge nodes with:
- Source and target node IDs
- Relationship type (cites, builds-on, contradicts, supports, etc.)
- Creation timestamp

### Reputation System
Contributors earn reputation through:
- Creating knowledge nodes
- Receiving endorsements
- Active participation

## Smart Contract Functions

### Public Functions

- `create-knowledge-node`: Submit a new knowledge entry
- `create-relationship`: Link two knowledge nodes
- `endorse-node`: Validate and support a knowledge entry
- `update-node-status`: Enable/disable knowledge nodes (owner only)
- `update-node-description`: Modify node content (creator only)

### Read-Only Functions

- `get-knowledge-node`: Retrieve node details
- `get-relationship`: Retrieve relationship details
- `get-contributor-reputation`: Check contributor's reputation score
- `get-node-endorsements`: Get endorsement count for a node
- `get-total-nodes`: Get total number of knowledge nodes
- `get-total-relationships`: Get total number of relationships

## Usage

### Creating a Knowledge Node

```clarity
(contract-call? .knownet create-knowledge-node 
  u"Quantum Computing Fundamentals"
  u"A comprehensive overview of quantum computing principles and applications"
  u"paper")
```

### Creating a Relationship

```clarity
(contract-call? .knownet create-relationship 
  u1    ;; source node
  u2    ;; target node
  u"cites")
```

### Endorsing a Node

```clarity
(contract-call? .knownet endorse-node u1)
```

## Development

### Prerequisites

- Clarinet CLI installed
- Node.js and npm

### Setup

```bash
cd knownet
clarinet check
```

### Testing

```bash
clarinet test
```

## Project Structure

```
knownet/
├── contracts/
│   └── knownet.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## Error Codes

- `u100`: Unauthorized access
- `u101`: Node not found
- `u102`: Invalid relationship (nodes must be different)
- `u103`: Node not active
- `u104`: Already endorsed by this contributor
- `u105`: Cannot endorse own node
- `u106`: Relationship not found
- `u107`: Invalid input (empty strings or invalid IDs)

## License

MIT License

## Contributing

Contributions are welcome! This is an open-source academic mapping tool designed to benefit the research community.

## Contact

For questions and support, please open an issue in the project repository.
