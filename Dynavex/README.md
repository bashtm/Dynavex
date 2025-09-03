# Dynavex

> A decentralized succession protocol smart contract for space colony management on the Stacks blockchain.

## Overview

Dynavex is a sophisticated smart contract system designed to manage succession protocols for space colonies operating in decentralized environments. Built on the Stacks blockchain, it enables colony commanders to establish automated succession plans, resource allocation protocols, and operational status monitoring to ensure continuity of critical space operations.

## Features

### 🚀 Core Functionality
- **Colony Establishment**: Create and register new space colonies with designated deputy commanders
- **Succession Planning**: Assign multiple successors with specific resource allocations
- **Automated Protocol Execution**: Trigger succession protocols based on commander status
- **Resource Management**: Track and allocate critical space resources across colony operations
- **Status Monitoring**: Monitor commander vitals and mission cycles

### 🔐 Security Features
- Role-based access control (Commanders, Deputies, Fleet Admiral)
- Input validation and sanitization
- Protocol execution safeguards
- Resource allocation limits and validation

### 📊 Resource Types Supported
- `OXYGEN` - Life support systems
- `FUEL` - Propulsion and energy systems
- `MINERALS` - Raw materials and construction resources
- `TECHNOLOGY` - Advanced systems and equipment
- `HABITAT-MODULES` - Living and working spaces
- `RESEARCH-DATA` - Scientific findings and protocols

## Getting Started

### Prerequisites
- Stacks blockchain access
- Clarity smart contract deployment environment
- Stacks wallet for transaction signing

### Deployment
1. Deploy the Dynavex contract to the Stacks blockchain
2. The deployer automatically becomes the fleet admiral
3. Begin establishing colonies using the public functions

## Usage Guide

### 1. Establishing a Colony

```clarity
(contract-call? .dynavex establish-colony 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

**Parameters:**
- `deputy-commander`: Principal address of the deputy who can execute succession protocols

### 2. Assigning Successors

```clarity
(contract-call? .dynavex assign-successor 
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; successor
    u25                                            ;; allocation percentage
    "OXYGEN"                                       ;; resource type
    (some u"Critical life support systems")       ;; mission log
)
```

**Parameters:**
- `successor`: Principal address of the succession candidate
- `allocation`: Resource allocation percentage (1-100)
- `resource`: Resource type from supported list
- `log`: Optional mission log entry (up to 256 characters)

### 3. Status Reporting

```clarity
(contract-call? .dynavex submit-status-report (some u2592000))
```

**Parameters:**
- `optional-cycle`: Optional mission cycle duration in seconds (30-365 days)

### 4. Executing Succession Protocol

```clarity
(contract-call? .dynavex execute-succession-protocol 
    'SP1H1B54HJ2X4H2VQZ9E9B4N5XM8W7K9C2Q3R4S5T)
```

**Parameters:**
- `colony-commander`: Principal address of the commander whose succession is being executed

### 5. Colony Management

#### Update Deputy Commander
```clarity
(contract-call? .dynavex update-deputy-commander 
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Deactivate Colony
```clarity
(contract-call? .dynavex deactivate-colony)
```

## Read-Only Functions

### Query Colony Information
```clarity
(contract-call? .dynavex get-colony 'SP1H1B54HJ2X4H2VQZ9E9B4N5XM8W7K9C2Q3R4S5T)
```

### Query Successor Details
```clarity
(contract-call? .dynavex get-successor 
    'SP1H1B54HJ2X4H2VQZ9E9B4N5XM8W7K9C2Q3R4S5T  ;; commander
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; successor
)
```

### Check Colony Status
```clarity
(contract-call? .dynavex is-colony-operational 
    'SP1H1B54HJ2X4H2VQZ9E9B4N5XM8W7K9C2Q3R4S5T)
```

### Get Commander Vitals
```clarity
(contract-call? .dynavex get-commander-vitals 
    'SP1H1B54HJ2X4H2VQZ9E9B4N5XM8W7K9C2Q3R4S5T)
```

### Get Valid Resource Types
```clarity
(contract-call? .dynavex get-valid-resource-types)
```

## Data Structures

### Colony Structure
```clarity
{
    operational: bool,              ;; Colony operational status
    deputy-commander: principal,    ;; Deputy commander address
    last-protocol-update: uint,     ;; Last update block height
    protocol-executed: bool,        ;; Whether succession was executed
    total-allocations: uint         ;; Total resource allocations
}
```

### Successor Structure
```clarity
{
    resource-allocation: uint,      ;; Allocation percentage
    resource-type: (string-ascii 14), ;; Resource type
    mission-log: (optional (string-utf8 256)) ;; Optional log entry
}
```

### Commander Vitals Structure
```clarity
{
    last-status-report: uint,       ;; Last status report block height
    mission-cycle: uint             ;; Mission cycle duration in seconds
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | `ERR-ACCESS-DENIED` | Insufficient permissions |
| 101 | `ERR-COLONY-ALREADY-ESTABLISHED` | Colony already exists |
| 102 | `ERR-COLONY-NOT-FOUND` | Colony does not exist |
| 103 | `ERR-INVALID-COLONIST` | Invalid colonist/successor |
| 104 | `ERR-PROTOCOL-EXECUTED` | Succession protocol already executed |
| 105 | `ERR-INSUFFICIENT-RESOURCES` | Not enough resources |
| 106 | `ERR-INVALID-CYCLE-DURATION` | Invalid mission cycle duration |
| 107 | `ERR-ZERO-ALLOCATION` | Zero or invalid allocation |
| 108 | `ERR-INVALID-DEPUTY` | Invalid deputy commander |
| 109 | `ERR-INVALID-RESOURCE-TYPE` | Unsupported resource type |
| 110 | `ERR-INVALID-MISSION-LOG` | Invalid mission log format |
| 111 | `ERR-INVALID-ALLOCATION-RATIO` | Allocation ratio exceeds limits |

## Validation Rules

### Resource Allocation
- Minimum allocation: 1%
- Maximum allocation: 100%
- Total colony allocations cannot exceed 100%

### Mission Cycles
- Minimum cycle: 30 days (2,592,000 seconds)
- Maximum cycle: 365 days (31,536,000 seconds)

### Mission Logs
- Maximum length: 256 UTF-8 characters
- Must be non-empty if provided
- Automatically sanitized for invalid inputs

## Security Considerations

### Access Control
- Only colony commanders can assign successors and manage their colonies
- Only deputy commanders can execute succession protocols
- Fleet admiral has system-wide administrative privileges

### Succession Triggers
- Succession can only be executed after a commander misses their mission cycle deadline
- Protocol execution is irreversible
- Colony becomes non-operational after succession execution

### Input Validation
- All inputs are validated and sanitized
- Invalid inputs are either rejected or sanitized to safe defaults
- Resource types are restricted to predefined list
