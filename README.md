# Food Safety Inspection System

A blockchain-based restaurant inspection tracking system built on Stacks that records health code violations, corrective actions, and public safety ratings with complete transparency and immutability.

## Overview

This smart contract system provides a transparent, tamper-proof infrastructure for food safety compliance. The platform enables health inspectors to record inspection results, track violations, monitor corrective actions, publish safety ratings, and ensure public health compliance with complete audit trails.

## Features

### Inspection Management
- Record comprehensive inspection results with timestamps
- Document violations with severity levels and descriptions
- Track follow-up inspections and reinspections
- Link inspections to specific establishments and inspectors

### Violation Tracking
- Categorize violations by health code sections
- Assign severity ratings (critical, major, minor)
- Record photographic evidence hashes
- Monitor violation trends over time

### Corrective Actions
- Document required corrective measures
- Set deadlines for compliance
- Track completion status and verification
- Record evidence of corrections

### Public Safety Ratings
- Calculate ratings based on inspection history
- Publish ratings for public transparency
- Update ratings after reinspections
- Provide rating appeal mechanisms

### Compliance Monitoring
- Track establishment compliance history
- Monitor repeat violations
- Flag high-risk establishments
- Generate compliance reports

## Technical Architecture

### Data Structures

**Establishments**: Restaurant/facility records with owner, location, license info, and current safety rating

**Inspections**: Complete inspection records with results, violations found, inspector ID, and timestamps

**Violations**: Individual violation records with severity, health code reference, and corrective action status

**Corrective Actions**: Required remediation steps with deadlines and completion verification

### Core Functions

- `register-establishment`: Register food service establishments
- `conduct-inspection`: Record inspection results
- `record-violation`: Document health code violations
- `assign-corrective-action`: Specify required fixes
- `verify-correction`: Confirm compliance restoration
- `publish-safety-rating`: Update public safety scores
- `get-inspection-history`: Retrieve establishment records

## Use Cases

### For Health Inspectors
- Conduct and record inspections digitally
- Document violations with evidence
- Track corrective action completion
- Generate inspection reports
- Monitor compliance trends

### For Restaurant Owners
- View inspection history
- Track violation resolution
- Monitor safety ratings
- Appeal unfair ratings
- Demonstrate compliance

### For Public/Consumers
- Check restaurant safety ratings
- View recent inspection results
- Access violation history
- Make informed dining choices
- Report food safety concerns

### For Health Departments
- Monitor inspector performance
- Track jurisdiction-wide compliance
- Identify recurring issues
- Generate statistical reports
- Enforce health regulations

## Benefits

### Transparency
Public access to inspection records and safety ratings builds consumer confidence and encourages compliance.

### Accountability
Immutable blockchain records prevent tampering and ensure inspector and establishment accountability.

### Efficiency
Digital record-keeping reduces paperwork and accelerates violation resolution tracking.

### Public Health
Transparent safety information protects consumers and incentivizes food safety improvements.

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for contract deployment
- Node.js for running tests

### Installation

```bash
git clone <repository-url>
cd Food-safety-inspection
npm install
clarinet test
clarinet check
```

### Deployment

```bash
clarinet deploy --testnet
clarinet deploy --mainnet
```

## Contract Interface

### Register Establishment
```clarity
(register-establishment (name (string-utf8 128))
                       (license-id (string-ascii 32))
                       (address (string-utf8 256)))
```

### Conduct Inspection
```clarity
(conduct-inspection (establishment-id uint)
                    (inspection-type (string-ascii 20))
                    (result (string-ascii 20)))
```

### Record Violation
```clarity
(record-violation (inspection-id uint)
                  (code-section (string-ascii 10))
                  (severity (string-ascii 10))
                  (description (string-utf8 512)))
```

## Security Considerations

- Only authorized health inspectors can record inspections
- Inspection records are immutable once finalized
- Corrective action verification requires inspector approval
- Safety ratings calculated algorithmically from inspection data
- All modifications logged with timestamps and inspector IDs

## Future Enhancements

- Mobile inspection apps with photo upload
- Automated violation categorization using AI
- Real-time consumer alerts for critical violations
- Integration with licensing systems
- Predictive analytics for risk assessment
- Multi-language support for diverse communities

## License

MIT License

## Acknowledgments

Built on Stacks blockchain to ensure food safety records benefit from Bitcoin's security and permanence.
