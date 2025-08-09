# Blockchain-Based Public Signage and Wayfinding Systems

A comprehensive smart contract system for managing public signage infrastructure using Clarity on the Stacks blockchain.

## Overview

This system provides decentralized management of various types of public signage through five specialized smart contracts:

1. **Street Sign Installation Contract** - Manages placement and maintenance of traffic and street name signs
2. **Directional Signage Management Contract** - Handles wayfinding signs for public buildings and tourist attractions
3. **Digital Billboard Regulation Contract** - Issues permits and monitors content on electronic advertising displays
4. **Braille Signage Compliance Contract** - Ensures proper tactile signage for visually impaired visitors
5. **Multilingual Signage Coordination Contract** - Manages translation and installation of multilingual signs

## Features

### Street Sign Installation
- Register new street signs with location coordinates
- Track installation status and maintenance schedules
- Manage sign types (street names, traffic signs, regulatory signs)
- Record installation costs and contractor information

### Directional Signage Management
- Create wayfinding sign networks for public spaces
- Link signs to destinations and calculate routes
- Track sign condition and replacement needs
- Manage tourist attraction signage

### Digital Billboard Regulation
- Issue permits for electronic advertising displays
- Monitor content compliance and approval status
- Track permit expiration and renewal
- Manage advertising revenue and fees

### Braille Signage Compliance
- Ensure ADA compliance for public building signage
- Track Braille sign installation and inspection
- Manage compliance certificates and violations
- Schedule regular accessibility audits

### Multilingual Signage Coordination
- Coordinate translation services for public signs
- Track language requirements by location
- Manage installation of multilingual signage
- Monitor translation accuracy and updates

## Contract Architecture

Each contract operates independently with its own data structures and functions:

- **Data Maps**: Store sign information, permits, compliance records
- **Public Functions**: Allow authorized users to create, update, and manage signs
- **Read-Only Functions**: Provide public access to sign information
- **Error Handling**: Comprehensive error codes for all operations
- **Access Control**: Role-based permissions for different user types

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm for testing
- Stacks wallet for deployment

### Installation

\`\`\`bash
git clone <repository-url>
cd signage-wayfinding-system
npm install
\`\`\`

### Testing

\`\`\`bash
npm test
\`\`\`

### Deployment

\`\`\`bash
clarinet deploy
\`\`\`

## Usage Examples

### Register a Street Sign
\`\`\`clarity
(contract-call? .street-sign-installation register-sign
"Main St & 1st Ave"
{x: 100, y: 200}
"street-name"
u1000)
\`\`\`

### Issue Digital Billboard Permit
\`\`\`clarity
(contract-call? .digital-billboard-regulation issue-permit
'SP1234...
{x: 500, y: 600}
u365
u5000)
\`\`\`

### Register Braille Signage
\`\`\`clarity
(contract-call? .braille-signage-compliance register-braille-sign
"City Hall Entrance"
{x: 300, y: 400}
"Welcome to City Hall")
\`\`\`

## Error Codes

Each contract uses standardized error codes:
- u100-199: Input validation errors
- u200-299: Permission and authorization errors
- u300-399: State and data errors
- u400-499: Business logic errors

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

MIT License - see LICENSE file for details

