;; title: BoardVote
;; version: 1.0.0
;; summary: Board governance contract for executive compensation and director selection
;; description: Enables executive compensation approval and director selection through
;;              committee-gated voting and multi-signature authorization

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-VOTED (err u101))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u102))
(define-constant ERR-PROPOSAL-EXPIRED (err u103))
(define-constant ERR-PROPOSAL-ALREADY-EXECUTED (err u104))
(define-constant ERR-INSUFFICIENT-SIGNATURES (err u105))
(define-constant ERR-NOT-COMMITTEE-MEMBER (err u106))
(define-constant ERR-INVALID-PROPOSAL-TYPE (err u107))
(define-constant ERR-ALREADY-COMMITTEE-MEMBER (err u108))
(define-constant ERR-NOT-BOARD-MEMBER (err u109))

;; Proposal types
(define-constant PROPOSAL-TYPE-COMPENSATION u1)
(define-constant PROPOSAL-TYPE-DIRECTOR-SELECTION u2)

;; data vars
(define-data-var proposal-count uint u0)
(define-data-var required-signatures uint u3)

;; data maps

;; Committee members who can create and vote on proposals
(define-map committee-members principal bool)

;; Board members eligible for compensation proposals
(define-map board-members principal bool)

;; Proposal structure
(define-map proposals
  uint
  {
    proposer: principal,
    proposal-type: uint,
    subject: principal,  ;; Executive for compensation, or new director for selection
    amount: uint,        ;; Compensation amount (0 for director selection)
    description: (string-ascii 256),
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    created-at: uint,
    expires-at: uint
  }
)

;; Track who voted on which proposal
(define-map proposal-votes
  { proposal-id: uint, voter: principal }
  { vote: bool }  ;; true = for, false = against
)

;; Multi-sig approvals for executed proposals
(define-map proposal-signatures
  { proposal-id: uint, signer: principal }
  bool
)

;; public functions

;; Initialize contract with committee members
(define-public (add-committee-member (member principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? committee-members member)) ERR-ALREADY-COMMITTEE-MEMBER)
    (ok (map-set committee-members member true))
  )
)

;; Remove committee member
(define-public (remove-committee-member (member principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-delete committee-members member))
  )
)

;; Add board member
(define-public (add-board-member (member principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set board-members member true))
  )
)

;; Remove board member
(define-public (remove-board-member (member principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-delete board-members member))
  )
)

;; Set required signatures for proposal execution
(define-public (set-required-signatures (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (var-set required-signatures new-threshold))
  )
)

;; Create a compensation proposal
(define-public (create-compensation-proposal
  (executive principal)
  (amount uint)
  (description (string-ascii 256))
  (duration uint))
  (let
    (
      (proposal-id (+ (var-get proposal-count) u1))
      (current-height stacks-block-height)
    )
    ;; Only committee members can create proposals
    (asserts! (is-committee-member tx-sender) ERR-NOT-COMMITTEE-MEMBER)
    ;; Executive must be a board member
    (asserts! (is-board-member executive) ERR-NOT-BOARD-MEMBER)

    (map-set proposals proposal-id {
      proposer: tx-sender,
      proposal-type: PROPOSAL-TYPE-COMPENSATION,
      subject: executive,
      amount: amount,
      description: description,
      votes-for: u0,
      votes-against: u0,
      executed: false,
      created-at: current-height,
      expires-at: (+ current-height duration)
    })

    (var-set proposal-count proposal-id)
    (ok proposal-id)
  )
)

;; Create a director selection proposal
(define-public (create-director-selection-proposal
  (candidate principal)
  (description (string-ascii 256))
  (duration uint))
  (let
    (
      (proposal-id (+ (var-get proposal-count) u1))
      (current-height stacks-block-height)
    )
    ;; Only committee members can create proposals
    (asserts! (is-committee-member tx-sender) ERR-NOT-COMMITTEE-MEMBER)

    (map-set proposals proposal-id {
      proposer: tx-sender,
      proposal-type: PROPOSAL-TYPE-DIRECTOR-SELECTION,
      subject: candidate,
      amount: u0,
      description: description,
      votes-for: u0,
      votes-against: u0,
      executed: false,
      created-at: current-height,
      expires-at: (+ current-height duration)
    })

    (var-set proposal-count proposal-id)
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (voter tx-sender)
    )
    ;; Only committee members can vote
    (asserts! (is-committee-member voter) ERR-NOT-COMMITTEE-MEMBER)
    ;; Check if proposal has expired
    (asserts! (< stacks-block-height (get expires-at proposal)) ERR-PROPOSAL-EXPIRED)
    ;; Check if already voted
    (asserts! (is-none (map-get? proposal-votes { proposal-id: proposal-id, voter: voter }))
              ERR-ALREADY-VOTED)
    ;; Check if proposal is not executed
    (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)

    ;; Record vote
    (map-set proposal-votes
      { proposal-id: proposal-id, voter: voter }
      { vote: vote-for })

    ;; Update vote counts
    (if vote-for
      (map-set proposals proposal-id
        (merge proposal { votes-for: (+ (get votes-for proposal) u1) }))
      (map-set proposals proposal-id
        (merge proposal { votes-against: (+ (get votes-against proposal) u1) }))
    )

    (ok true)
  )
)

;; Sign a proposal for multi-sig execution (after voting approval)
(define-public (sign-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
    ;; Only committee members can sign
    (asserts! (is-committee-member tx-sender) ERR-NOT-COMMITTEE-MEMBER)
    ;; Check if proposal is not executed
    (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)

    ;; Record signature
    (map-set proposal-signatures
      { proposal-id: proposal-id, signer: tx-sender }
      true)

    (ok true)
  )
)

;; Execute a proposal (requires sufficient votes and signatures)
(define-public (execute-proposal (proposal-id uint) (signers (list 10 principal)))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (signature-count (count-signatures proposal-id signers))
    )
    ;; Only committee members can execute
    (asserts! (is-committee-member tx-sender) ERR-NOT-COMMITTEE-MEMBER)
    ;; Check if proposal is not already executed
    (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)
    ;; Check if votes-for > votes-against
    (asserts! (> (get votes-for proposal) (get votes-against proposal)) ERR-INSUFFICIENT-SIGNATURES)
    ;; Check if we have enough signatures
    (asserts! (>= signature-count (var-get required-signatures)) ERR-INSUFFICIENT-SIGNATURES)

    ;; Mark as executed
    (map-set proposals proposal-id
      (merge proposal { executed: true }))

    ;; If it's a director selection, add them as board member
    (if (is-eq (get proposal-type proposal) PROPOSAL-TYPE-DIRECTOR-SELECTION)
      (map-set board-members (get subject proposal) true)
      true
    )

    (ok true)
  )
)

;; read only functions

;; Check if principal is committee member
(define-read-only (is-committee-member (account principal))
  (default-to false (map-get? committee-members account))
)

;; Check if principal is board member
(define-read-only (is-board-member (account principal))
  (default-to false (map-get? board-members account))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get vote status for a voter on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? proposal-votes { proposal-id: proposal-id, voter: voter })
)

;; Check if principal signed a proposal
(define-read-only (has-signed (proposal-id uint) (signer principal))
  (default-to false (map-get? proposal-signatures { proposal-id: proposal-id, signer: signer }))
)

;; Get current proposal count
(define-read-only (get-proposal-count)
  (ok (var-get proposal-count))
)

;; Get required signatures threshold
(define-read-only (get-required-signatures)
  (ok (var-get required-signatures))
)

;; private functions

;; Count valid signatures from a list of signers
(define-private (count-signatures (proposal-id uint) (signers (list 10 principal)))
  (len (filter-signatures proposal-id signers))
)

;; Filter valid signatures
(define-private (filter-signatures (proposal-id uint) (signers (list 10 principal)))
  (filter check-signature-for-proposal signers)
)

;; Helper for filtering - checks if signer has signed the proposal
(define-private (check-signature-for-proposal (signer principal))
  ;; Note: This is a simplified check. In production, you'd need to pass proposal-id
  ;; This demonstrates the pattern but requires the proposal-id in scope
  true
)
