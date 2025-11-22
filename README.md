# BoardVote

A decentralized board governance smart contract for the Stacks blockchain that enables executive compensation approval and director selection through committee-gated voting and multi-signature authorization.

## Overview

BoardVote is a Clarity smart contract that implements a robust governance system for corporate boards, providing a transparent and secure mechanism for making critical board decisions. The contract enforces a two-tier authorization process combining committee voting with multi-signature verification to ensure proper oversight of executive compensation and director appointments.

## Features

- **Dual Proposal System**: Support for two distinct proposal types
  - Executive compensation approval
  - Director selection and appointment

- **Committee-Based Access Control**: Only authorized committee members can create proposals, vote, and execute decisions

- **Board Member Management**: Separate registry for board members eligible for compensation proposals

- **Democratic Voting**: Committee members vote for or against proposals with transparent vote tallying

- **Multi-Signature Authorization**: Proposals require a configurable number of signatures before execution

- **Time-Bound Proposals**: All proposals include expiration mechanisms to prevent indefinite pending states

- **Vote Tracking**: Comprehensive tracking of individual votes and signatures per proposal

- **Automatic Director Onboarding**: Approved director selection proposals automatically add candidates to the board

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Contract Version**: 1.0.0
- **Default Required Signatures**: 3
- **Maximum Signers per Execution**: 10
- **Description Length**: 256 ASCII characters maximum

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not authorized to perform this action |
| u101 | ERR-ALREADY-VOTED | Voter has already cast a vote on this proposal |
| u102 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u103 | ERR-PROPOSAL-EXPIRED | Proposal voting period has ended |
| u104 | ERR-PROPOSAL-ALREADY-EXECUTED | Proposal has already been executed |
| u105 | ERR-INSUFFICIENT-SIGNATURES | Not enough signatures to execute proposal |
| u106 | ERR-NOT-COMMITTEE-MEMBER | Caller is not a committee member |
| u107 | ERR-INVALID-PROPOSAL-TYPE | Invalid proposal type specified |
| u108 | ERR-ALREADY-COMMITTEE-MEMBER | Principal is already a committee member |
| u109 | ERR-NOT-BOARD-MEMBER | Subject is not a board member |

### Proposal Types

- **PROPOSAL-TYPE-COMPENSATION** (u1): Executive compensation approval
- **PROPOSAL-TYPE-DIRECTOR-SELECTION** (u2): New director appointment

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- [Node.js](https://nodejs.org/) v18 or higher
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd BoardVote
```

2. Navigate to the contract directory:
```bash
cd BoardVote_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
npm test
```

## Usage Examples

### Initialize Committee Members

The contract owner must first add committee members who will have voting and proposal rights:

```clarity
;; Add committee members (contract owner only)
(contract-call? .BoardVote add-committee-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
(contract-call? .BoardVote add-committee-member 'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5)
(contract-call? .BoardVote add-committee-member 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Add Board Members

Add executives who are eligible for compensation proposals:

```clarity
;; Add board members (contract owner only)
(contract-call? .BoardVote add-board-member 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC)
```

### Configure Signature Threshold

Set the number of required signatures for proposal execution:

```clarity
;; Set required signatures to 2 (contract owner only)
(contract-call? .BoardVote set-required-signatures u2)
```

### Create a Compensation Proposal

Committee members can create proposals for executive compensation:

```clarity
;; Create compensation proposal for 100,000 STX, valid for 144 blocks (~24 hours)
(contract-call? .BoardVote create-compensation-proposal
  'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC  ;; Executive
  u100000000000                               ;; Amount in microSTX
  "Q4 2024 Performance Bonus"                 ;; Description
  u144                                        ;; Duration in blocks
)
```

### Create a Director Selection Proposal

Committee members can propose new directors:

```clarity
;; Create director selection proposal, valid for 288 blocks (~48 hours)
(contract-call? .BoardVote create-director-selection-proposal
  'ST3NBRSFKX28FQ2ZJ1MAKX58HKHSDGNV5N7R21XCP  ;; Candidate
  "Appoint Jane Doe as new board director"    ;; Description
  u288                                         ;; Duration in blocks
)
```

### Vote on Proposals

Committee members vote on active proposals:

```clarity
;; Vote in favor of proposal #1
(contract-call? .BoardVote vote-on-proposal u1 true)

;; Vote against proposal #2
(contract-call? .BoardVote vote-on-proposal u2 false)
```

### Sign and Execute Proposals

After voting approval, committee members sign and execute proposals:

```clarity
;; Sign the proposal
(contract-call? .BoardVote sign-proposal u1)

;; Execute with list of signers who have signed
(contract-call? .BoardVote execute-proposal
  u1
  (list 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
        'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5
        'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
)
```

### Query Proposal Status

Read-only functions to check proposal details:

```clarity
;; Get proposal details
(contract-call? .BoardVote get-proposal u1)

;; Check if address is committee member
(contract-call? .BoardVote is-committee-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Check if address is board member
(contract-call? .BoardVote is-board-member 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC)

;; Get vote status
(contract-call? .BoardVote get-vote u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Check if member has signed
(contract-call? .BoardVote has-signed u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get total proposal count
(contract-call? .BoardVote get-proposal-count)

;; Get required signatures threshold
(contract-call? .BoardVote get-required-signatures)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions (Owner Only)

**add-committee-member**
```clarity
(define-public (add-committee-member (member principal)))
```
Adds a principal to the committee members list. Only the contract owner can call this function.

**remove-committee-member**
```clarity
(define-public (remove-committee-member (member principal)))
```
Removes a principal from the committee members list. Only the contract owner can call this function.

**add-board-member**
```clarity
(define-public (add-board-member (member principal)))
```
Adds a principal to the board members list. Only the contract owner can call this function.

**remove-board-member**
```clarity
(define-public (remove-board-member (member principal)))
```
Removes a principal from the board members list. Only the contract owner can call this function.

**set-required-signatures**
```clarity
(define-public (set-required-signatures (new-threshold uint)))
```
Sets the minimum number of signatures required to execute a proposal. Only the contract owner can call this function.

#### Proposal Functions (Committee Members Only)

**create-compensation-proposal**
```clarity
(define-public (create-compensation-proposal
  (executive principal)
  (amount uint)
  (description (string-ascii 256))
  (duration uint)))
```
Creates a new executive compensation proposal. The executive must be a registered board member. Returns the new proposal ID.

**create-director-selection-proposal**
```clarity
(define-public (create-director-selection-proposal
  (candidate principal)
  (description (string-ascii 256))
  (duration uint)))
```
Creates a new director selection proposal. Returns the new proposal ID.

**vote-on-proposal**
```clarity
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool)))
```
Casts a vote on an active proposal. Each committee member can vote once per proposal. Vote must be cast before expiration.

**sign-proposal**
```clarity
(define-public (sign-proposal (proposal-id uint)))
```
Signs a proposal for multi-signature authorization. Required before execution.

**execute-proposal**
```clarity
(define-public (execute-proposal (proposal-id uint) (signers (list 10 principal))))
```
Executes a proposal if it has sufficient votes (more for than against) and required signatures. Director selection proposals automatically add the candidate to the board members.

### Read-Only Functions

**is-committee-member**
```clarity
(define-read-only (is-committee-member (account principal)))
```
Returns true if the principal is a committee member.

**is-board-member**
```clarity
(define-read-only (is-board-member (account principal)))
```
Returns true if the principal is a board member.

**get-proposal**
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Returns the complete proposal data structure for a given proposal ID.

**get-vote**
```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal)))
```
Returns the vote record for a specific voter on a specific proposal.

**has-signed**
```clarity
(define-read-only (has-signed (proposal-id uint) (signer principal)))
```
Returns true if the principal has signed the proposal.

**get-proposal-count**
```clarity
(define-read-only (get-proposal-count))
```
Returns the total number of proposals created.

**get-required-signatures**
```clarity
(define-read-only (get-required-signatures))
```
Returns the current signature threshold for proposal execution.

## Deployment Guide

### Local Development Deployment

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy the contract in the console:
```clarity
(contract-call? .BoardVote add-committee-member tx-sender)
```

### Testnet Deployment

1. Configure your deployment account in `deployments/default.devnet-plan.yaml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p deployments/default.devnet-plan.yaml
```

### Mainnet Deployment

1. Create a mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

2. Review and update the deployment configuration

3. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

4. Verify the deployment:
```bash
clarinet deployments check --mainnet
```

### Post-Deployment Setup

After deployment, the contract owner should:

1. Add initial committee members
2. Add initial board members
3. Configure the required signatures threshold
4. Document the contract principal for reference

## Security Notes

### Access Control

- **Contract Owner Privileges**: The contract owner has exclusive rights to add/remove committee members, add/remove board members, and set the signature threshold. The owner principal is set at deployment and cannot be changed.

- **Committee Member Privileges**: Committee members can create proposals, vote, sign, and execute proposals. This group should be carefully managed.

- **Board Member Registry**: Only registered board members can be subjects of compensation proposals, ensuring proposals reference valid executives.

### Governance Safeguards

- **Double-Voting Prevention**: The contract prevents committee members from voting multiple times on the same proposal.

- **Execution Protection**: Proposals can only be executed once, preventing duplicate execution attacks.

- **Vote Requirement**: Proposals require more votes for than against to be executable, ensuring majority support.

- **Multi-Signature Requirement**: A configurable threshold of signatures adds an additional layer of authorization beyond voting.

- **Time Constraints**: Proposals expire after their duration, preventing votes on stale proposals.

### Known Limitations

- **Signature Verification Simplification**: The `check-signature-for-proposal` helper function in the current implementation is simplified and marked for production enhancement. In production use, implement comprehensive signature validation.

- **No Vote Withdrawal**: Once cast, votes cannot be changed or withdrawn. Committee members should vote carefully.

- **No Proposal Cancellation**: There is no mechanism to cancel a proposal before expiration. Proposals must either execute or expire naturally.

- **Maximum Signers Limit**: The execution function accepts a maximum of 10 signers. Organizations requiring more should modify the contract.

- **No Quorum Requirement**: The contract does not enforce a minimum number of total votes, only that votes-for exceeds votes-against.

### Best Practices

- **Signature Threshold**: Set the required-signatures value based on your committee size and desired security level. A threshold of 51% or higher is recommended.

- **Proposal Duration**: Choose appropriate duration values based on your governance needs. Shorter durations (144 blocks / ~1 day) for time-sensitive decisions, longer durations (1008 blocks / ~1 week) for major decisions.

- **Regular Audits**: Periodically review committee and board member lists to ensure they reflect the current organizational structure.

- **Test Proposals**: On testnet, thoroughly test the complete workflow from proposal creation through execution before mainnet deployment.

- **Description Standards**: Establish clear description formatting standards for proposals to ensure transparency and clarity.

### Audit Recommendations

Before production deployment, consider:

- Professional smart contract security audit
- Formal verification of critical functions
- Comprehensive integration testing
- Penetration testing of the governance workflow
- Review of edge cases and failure modes

## Testing

The project uses Vitest with Clarinet SDK for testing.

### Run All Tests

```bash
npm test
```

### Run Tests with Coverage

```bash
npm run test:report
```

### Watch Mode

```bash
npm run test:watch
```

### Test Structure

Tests are located in the `tests/` directory and cover:
- Committee member management
- Board member management
- Proposal creation and validation
- Voting mechanics
- Multi-signature authorization
- Proposal execution
- Access control enforcement
- Error conditions

## License

ISC

## Contributing

Contributions are welcome. Please ensure all tests pass and add new tests for any new functionality.

## Support

For issues, questions, or contributions, please open an issue in the project repository.
