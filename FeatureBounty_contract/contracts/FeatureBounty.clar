;; title: FeatureBounty
;; version: 1.0.0
;; summary: A smart contract for pooling funds to incentivize feature proposals in open-source projects
;; description: Users can create feature proposals, contribute funds to proposals, and maintainers can approve proposals to release funds to implementers

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-ALREADY-APPROVED (err u102))
(define-constant ERR-PROPOSAL-ALREADY-COMPLETED (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-ALREADY-CONTRIBUTED (err u105))
(define-constant ERR-NOT-CONTRIBUTOR (err u106))
(define-constant ERR-PROPOSAL-NOT-APPROVED (err u107))
(define-constant ERR-INSUFFICIENT-FUNDS (err u108))
(define-constant ERR-ALREADY-MAINTAINER (err u109))
(define-constant ERR-NOT-MAINTAINER (err u110))

;; data vars
(define-data-var proposal-counter uint u0)

;; data maps
(define-map proposals
  uint
  {
    creator: principal,
    title: (string-ascii 256),
    description: (string-ascii 1024),
    total-bounty: uint,
    approved: bool,
    completed: bool,
    implementer: (optional principal)
  }
)

(define-map contributions
  { proposal-id: uint, contributor: principal }
  { amount: uint }
)

(define-map maintainers
  principal
  bool
)

;; Initialize contract owner as first maintainer
(map-set maintainers CONTRACT-OWNER true)

;; private functions
(define-private (is-maintainer (account principal))
  (default-to false (map-get? maintainers account))
)

;; read-only functions
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-contribution (proposal-id uint) (contributor principal))
  (map-get? contributions { proposal-id: proposal-id, contributor: contributor })
)

(define-read-only (get-proposal-count)
  (var-get proposal-counter)
)

(define-read-only (check-maintainer (account principal))
  (is-maintainer account)
)

;; public functions

;; Add a new maintainer (only contract owner or existing maintainers can add)
(define-public (add-maintainer (new-maintainer principal))
  (begin
    (asserts! (is-maintainer tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-maintainer new-maintainer)) ERR-ALREADY-MAINTAINER)
    (ok (map-set maintainers new-maintainer true))
  )
)

;; Remove a maintainer (only contract owner or existing maintainers can remove)
(define-public (remove-maintainer (maintainer principal))
  (begin
    (asserts! (is-maintainer tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-maintainer maintainer) ERR-NOT-MAINTAINER)
    (ok (map-delete maintainers maintainer))
  )
)

;; Create a new feature proposal
(define-public (create-proposal (title (string-ascii 256)) (description (string-ascii 1024)))
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
    )
    (map-set proposals proposal-id
      {
        creator: tx-sender,
        title: title,
        description: description,
        total-bounty: u0,
        approved: false,
        completed: false,
        implementer: none
      }
    )
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

;; Contribute funds to a proposal
(define-public (contribute-to-proposal (proposal-id uint) (amount uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (existing-contribution (map-get? contributions { proposal-id: proposal-id, contributor: tx-sender }))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (not (get completed proposal)) ERR-PROPOSAL-ALREADY-COMPLETED)

    ;; Transfer STX from contributor to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

    ;; Update or create contribution record
    (match existing-contribution
      existing-record
        (map-set contributions
          { proposal-id: proposal-id, contributor: tx-sender }
          { amount: (+ (get amount existing-record) amount) }
        )
      (map-set contributions
        { proposal-id: proposal-id, contributor: tx-sender }
        { amount: amount }
      )
    )

    ;; Update total bounty
    (map-set proposals proposal-id
      (merge proposal { total-bounty: (+ (get total-bounty proposal) amount) })
    )

    (ok true)
  )
)

;; Approve a proposal (only maintainers can approve)
(define-public (approve-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
    (asserts! (is-maintainer tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get approved proposal)) ERR-PROPOSAL-ALREADY-APPROVED)
    (asserts! (not (get completed proposal)) ERR-PROPOSAL-ALREADY-COMPLETED)

    (map-set proposals proposal-id
      (merge proposal { approved: true })
    )

    (ok true)
  )
)

;; Complete a proposal and release funds to implementer (only maintainers can complete)
(define-public (complete-proposal (proposal-id uint) (implementer principal))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (bounty-amount (get total-bounty proposal))
    )
    (asserts! (is-maintainer tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get approved proposal) ERR-PROPOSAL-NOT-APPROVED)
    (asserts! (not (get completed proposal)) ERR-PROPOSAL-ALREADY-COMPLETED)
    (asserts! (> bounty-amount u0) ERR-INSUFFICIENT-FUNDS)

    ;; Transfer bounty to implementer
    (try! (as-contract (stx-transfer? bounty-amount tx-sender implementer)))

    ;; Mark proposal as completed
    (map-set proposals proposal-id
      (merge proposal {
        completed: true,
        implementer: (some implementer)
      })
    )

    (ok true)
  )
)

;; Withdraw contribution from a proposal (only if not yet approved)
(define-public (withdraw-contribution (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (contribution (unwrap! (map-get? contributions { proposal-id: proposal-id, contributor: tx-sender }) ERR-NOT-CONTRIBUTOR))
      (amount (get amount contribution))
    )
    (asserts! (not (get approved proposal)) ERR-PROPOSAL-ALREADY-APPROVED)
    (asserts! (not (get completed proposal)) ERR-PROPOSAL-ALREADY-COMPLETED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)

    ;; Transfer STX back to contributor
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))

    ;; Remove contribution record
    (map-delete contributions { proposal-id: proposal-id, contributor: tx-sender })

    ;; Update total bounty
    (map-set proposals proposal-id
      (merge proposal { total-bounty: (- (get total-bounty proposal) amount) })
    )

    (ok true)
  )
)
