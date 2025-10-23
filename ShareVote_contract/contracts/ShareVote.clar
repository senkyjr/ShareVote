;; title: ShareVote
;; version: 1.0.0
;; summary: Token-gated shareholder resolution and proposal mechanism
;; description: A smart contract that enables token holders to create proposals and vote on resolutions

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-voting-closed (err u103))
(define-constant err-insufficient-tokens (err u104))
(define-constant err-proposal-active (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-invalid-duration (err u107))

;; Minimum tokens required to create a proposal
(define-data-var min-proposal-tokens uint u1000)
;; Minimum tokens required to vote
(define-data-var min-vote-tokens uint u1)
;; Default voting duration in blocks
(define-data-var default-voting-duration uint u1440) ;; ~10 days at 10 min/block

;; data vars
(define-data-var proposal-nonce uint u0)

;; data maps
;; Proposal structure
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 256),
        description: (string-utf8 1024),
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        executed: bool,
        cancelled: bool
    }
)

;; Track votes per proposal per user
(define-map votes
    { proposal-id: uint, voter: principal }
    {
        vote-weight: uint,
        vote-for: bool
    }
)

;; Track token balance snapshots at proposal creation
(define-map token-balances
    principal
    uint
)

;; Simple token ledger for demonstration
;; In production, this would integrate with an SIP-010 token
(define-map balances
    principal
    uint
)

;; Total supply tracking
(define-data-var total-supply uint u0)

;; private functions

;; Get token balance of an account
(define-private (get-balance-of (account principal))
    (default-to u0 (map-get? balances account))
)

;; Check if user has minimum tokens required
(define-private (has-minimum-tokens (account principal) (minimum uint))
    (>= (get-balance-of account) minimum)
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote details for a specific voter on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get token balance
(define-read-only (get-balance (account principal))
    (ok (get-balance-of account))
)

;; Get total supply
(define-read-only (get-total-supply)
    (ok (var-get total-supply))
)

;; Get current proposal nonce
(define-read-only (get-proposal-count)
    (ok (var-get proposal-nonce))
)

;; Get minimum tokens required for proposals
(define-read-only (get-min-proposal-tokens)
    (ok (var-get min-proposal-tokens))
)

;; Get minimum tokens required for voting
(define-read-only (get-min-vote-tokens)
    (ok (var-get min-vote-tokens))
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (ok (and
            (>= stacks-block-height (get start-block proposal))
            (<= stacks-block-height (get end-block proposal))
            (not (get executed proposal))
            (not (get cancelled proposal))
        ))
        (err err-not-found)
    )
)

;; Get proposal results
(define-read-only (get-proposal-results (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (ok {
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            total-votes: (+ (get votes-for proposal) (get votes-against proposal)),
            passed: (> (get votes-for proposal) (get votes-against proposal))
        })
        (err err-not-found)
    )
)

;; public functions

;; Initialize tokens (for testing purposes)
;; In production, this would be replaced with SIP-010 token integration
(define-public (mint (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (let
            (
                (current-balance (get-balance-of recipient))
                (new-balance (+ current-balance amount))
                (current-supply (var-get total-supply))
            )
            (map-set balances recipient new-balance)
            (var-set total-supply (+ current-supply amount))
            (ok new-balance)
        )
    )
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 256))
    (description (string-utf8 1024))
    (duration uint)
)
    (let
        (
            (proposer tx-sender)
            (proposer-balance (get-balance-of proposer))
            (proposal-id (var-get proposal-nonce))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height duration))
        )
        ;; Check if proposer has minimum tokens
        (asserts! (>= proposer-balance (var-get min-proposal-tokens)) err-insufficient-tokens)
        ;; Check if duration is valid (between 1 and 50000 blocks)
        (asserts! (and (> duration u0) (<= duration u50000)) err-invalid-duration)

        ;; Create proposal
        (map-set proposals proposal-id {
            proposer: proposer,
            title: title,
            description: description,
            start-block: start-block,
            end-block: end-block,
            votes-for: u0,
            votes-against: u0,
            executed: false,
            cancelled: false
        })

        ;; Increment nonce
        (var-set proposal-nonce (+ proposal-id u1))

        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let
        (
            (voter tx-sender)
            (voter-balance (get-balance-of voter))
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        ;; Check if voter has minimum tokens
        (asserts! (>= voter-balance (var-get min-vote-tokens)) err-insufficient-tokens)

        ;; Check if proposal is active
        (asserts! (>= stacks-block-height (get start-block proposal)) err-voting-closed)
        (asserts! (<= stacks-block-height (get end-block proposal)) err-voting-closed)
        (asserts! (not (get executed proposal)) err-voting-closed)
        (asserts! (not (get cancelled proposal)) err-voting-closed)

        ;; Check if user hasn't voted yet
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: voter })) err-already-voted)

        ;; Record vote
        (map-set votes
            { proposal-id: proposal-id, voter: voter }
            { vote-weight: voter-balance, vote-for: vote-for }
        )

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if vote-for
                    (+ (get votes-for proposal) voter-balance)
                    (get votes-for proposal)
                ),
                votes-against: (if (not vote-for)
                    (+ (get votes-against proposal) voter-balance)
                    (get votes-against proposal)
                )
            })
        )

        (ok true)
    )
)

;; Cancel a proposal (only by proposer or contract owner)
(define-public (cancel-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (caller tx-sender)
        )
        ;; Check authorization
        (asserts! (or
            (is-eq caller (get proposer proposal))
            (is-eq caller contract-owner)
        ) err-unauthorized)

        ;; Check if proposal is not executed
        (asserts! (not (get executed proposal)) err-proposal-active)

        ;; Cancel proposal
        (map-set proposals proposal-id
            (merge proposal { cancelled: true })
        )

        (ok true)
    )
)

;; Execute a proposal (mark as executed)
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        ;; Check if voting period has ended
        (asserts! (> stacks-block-height (get end-block proposal)) err-proposal-active)

        ;; Check if proposal is not already executed or cancelled
        (asserts! (not (get executed proposal)) err-proposal-active)
        (asserts! (not (get cancelled proposal)) err-voting-closed)

        ;; Check if proposal passed (more votes for than against)
        (asserts! (> (get votes-for proposal) (get votes-against proposal)) err-unauthorized)

        ;; Mark as executed
        (map-set proposals proposal-id
            (merge proposal { executed: true })
        )

        (ok true)
    )
)

;; Admin functions

;; Update minimum proposal tokens
(define-public (set-min-proposal-tokens (new-minimum uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set min-proposal-tokens new-minimum)
        (ok true)
    )
)

;; Update minimum vote tokens
(define-public (set-min-vote-tokens (new-minimum uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set min-vote-tokens new-minimum)
        (ok true)
    )
)

;; Update default voting duration
(define-public (set-default-voting-duration (new-duration uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (and (> new-duration u0) (<= new-duration u50000)) err-invalid-duration)
        (var-set default-voting-duration new-duration)
        (ok true)
    )
)
