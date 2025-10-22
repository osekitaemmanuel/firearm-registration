# Firearm Registration System

A blockchain-based firearm registration system built on Stacks using Clarity smart contracts for law enforcement agencies to track legal firearm ownership and transfer history with background check integration.

## Overview

This system provides a secure, transparent, and immutable record of firearm ownership and transfers. It enables law enforcement agencies to maintain accurate records while ensuring compliance with firearm regulations and background check requirements.

## Real-World Application

States with firearm registration requirements track legal ownership to enhance public safety and aid law enforcement investigations. This blockchain solution provides:

- **Immutable Records**: Tamper-proof ownership and transfer history
- **Background Check Integration**: Verification before registration and transfers
- **Law Enforcement Access**: Quick lookup for authorized personnel
- **Transfer Tracking**: Complete chain of custody for each firearm
- **Compliance Monitoring**: Automated verification of legal requirements

## Features

### Core Functionality

- **Firearm Registration**: Register new firearms with detailed specifications
- **Ownership Tracking**: Maintain current and historical ownership records
- **Transfer Management**: Process ownership transfers with background checks
- **Background Check Verification**: Integration with background check systems
- **Law Enforcement Queries**: Authorized access for investigations
- **Status Management**: Track active, transferred, stolen, or seized status

### Smart Contract Features

- Owner-based access control for administrative functions
- Background check validation before registration and transfers
- Complete transfer history for each firearm
- Serial number uniqueness enforcement
- Status tracking and updates
- Timestamp recording for all transactions

## Technical Architecture

### Smart Contracts

- **firearm-registry.clar**: Main contract managing all firearm registration and transfer operations

### Data Structures

- **Firearm Registry**: Maps firearm ID to detailed specifications and ownership
- **Background Checks**: Records of cleared background checks
- **Transfer History**: Complete audit trail of ownership changes
- **Owner Inventory**: Index of firearms by current owner

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/osekitaemmanuel/firearm-registration.git
cd firearm-registration

# Install dependencies
npm install

# Run Clarinet checks
clarinet check
```

### Running Tests

```bash
# Run all tests
npm test

# Check contract syntax
clarinet check

# Open Clarinet console
clarinet console
```

## Usage Examples

### Register a New Firearm

```clarity
(contract-call? .firearm-registry register-firearm
  "SMITH12345XYZ"           ;; serial-number
  "Smith & Wesson"           ;; manufacturer
  "M&P Shield"               ;; model
  "9mm"                      ;; caliber
  "Pistol"                   ;; firearm-type
  "BG-CHECK-2024-001"        ;; background-check-id
)
```

### Transfer Firearm Ownership

```clarity
(contract-call? .firearm-registry transfer-firearm
  u1                         ;; firearm-id
  'ST2JHG321N6GEFD1XYJ12345  ;; new-owner
  "BG-CHECK-2024-002"        ;; new background-check-id
)
```

### Query Firearm Information

```clarity
(contract-call? .firearm-registry get-firearm u1)
```

## Security Considerations

- Only contract owner can perform administrative functions
- Background checks must be cleared before registration or transfer
- Serial numbers must be unique in the system
- All transfers are permanently recorded
- Status updates restricted to authorized personnel

## Compliance

This system is designed to support compliance with:

- State firearm registration laws
- Federal background check requirements
- Chain of custody documentation
- Law enforcement investigation protocols

## Development Roadmap

- [ ] Multi-signature authorization for sensitive operations
- [ ] Integration with national background check databases
- [ ] Automated compliance reporting
- [ ] Mobile application for law enforcement access
- [ ] Stolen firearm alert system
- [ ] Batch registration processing

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet check`
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions or support:
- Open an issue on GitHub
- Contact the development team
- Review documentation at [Clarity Documentation](https://docs.stacks.co/clarity)

## Acknowledgments

Built with [Clarinet](https://github.com/hirosystems/clarinet) and the Stacks blockchain platform.

---

**Disclaimer**: This is a demonstration project. Production deployment requires legal review and integration with authorized background check systems and law enforcement databases.
