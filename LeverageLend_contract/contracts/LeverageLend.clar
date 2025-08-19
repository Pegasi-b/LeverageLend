
;; LeverageLend - DeFi Lending with Leverage Trading
;; A decentralized lending protocol with built-in leverage trading capabilities

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_OWNER_ONLY (err u100))
(define-constant ERR_NOT_TOKEN_OWNER (err u101))
(define-constant ERR_INSUFFICIENT_BALANCE (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_POOL_NOT_FOUND (err u104))
(define-constant ERR_INSUFFICIENT_COLLATERAL (err u105))
(define-constant ERR_LIQUIDATION_THRESHOLD_REACHED (err u106))
(define-constant ERR_POSITION_NOT_FOUND (err u107))
(define-constant ERR_UNAUTHORIZED (err u108))

;; Minimum collateral ratio (150% = 15000 basis points)
(define-constant MIN_COLLATERAL_RATIO u15000)
(define-constant BASIS_POINTS u10000)
(define-constant LIQUIDATION_PENALTY u500) ;; 5% penalty

;; Data Variables
(define-data-var next-pool-id uint u1)
(define-data-var next-position-id uint u1)
(define-data-var protocol-fee uint u100) ;; 1% fee in basis points

;; Data Maps
(define-map lending-pools
    { pool-id: uint }
    {
        asset: principal,
        total-supplied: uint,
        total-borrowed: uint,
        supply-apy: uint,
        borrow-apy: uint,
        utilization-rate: uint
    }
)

(define-map user-deposits
    { user: principal, pool-id: uint }
    { amount: uint, last-updated: uint }
)

(define-map leverage-positions
    { position-id: uint }
    {
        user: principal,
        collateral-pool: uint,
        borrowed-pool: uint,
        collateral-amount: uint,
        borrowed-amount: uint,
        leverage-ratio: uint,
        created-at: uint,
        is-active: bool
    }
)

(define-map user-positions
    { user: principal }
    { position-ids: (list 100 uint) }
)

(define-map pool-assets
    { asset: principal }
    { pool-id: uint }
)

;; Public Functions

;; Initialize a new lending pool
(define-public (create-lending-pool (asset principal) (initial-supply-apy uint) (initial-borrow-apy uint))
    (let (
        (pool-id (var-get next-pool-id))
    )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
        (map-set lending-pools
            { pool-id: pool-id }
            {
                asset: asset,
                total-supplied: u0,
                total-borrowed: u0,
                supply-apy: initial-supply-apy,
                borrow-apy: initial-borrow-apy,
                utilization-rate: u0
            }
        )
        (map-set pool-assets { asset: asset } { pool-id: pool-id })
        (var-set next-pool-id (+ pool-id u1))
        (ok pool-id)
    )
)

;; Supply assets to a lending pool
(define-public (supply (pool-id uint) (amount uint))
    (let (
        (pool (unwrap! (map-get? lending-pools { pool-id: pool-id }) ERR_POOL_NOT_FOUND))
        (current-deposit (default-to { amount: u0, last-updated: u0 } 
                         (map-get? user-deposits { user: tx-sender, pool-id: pool-id })))
    )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        ;; Update pool totals
        (map-set lending-pools 
            { pool-id: pool-id }
            (merge pool { total-supplied: (+ (get total-supplied pool) amount) })
        )
        ;; Update user deposit
        (map-set user-deposits
            { user: tx-sender, pool-id: pool-id }
            { 
                amount: (+ (get amount current-deposit) amount),
                last-updated: block-height
            }
        )
        ;; Transfer tokens (simplified - in real implementation would use SIP-010)
        (ok amount)
    )
)

;; Withdraw supplied assets
(define-public (withdraw (pool-id uint) (amount uint))
    (let (
        (pool (unwrap! (map-get? lending-pools { pool-id: pool-id }) ERR_POOL_NOT_FOUND))
        (user-deposit (unwrap! (map-get? user-deposits { user: tx-sender, pool-id: pool-id }) ERR_INSUFFICIENT_BALANCE))
    )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (>= (get amount user-deposit) amount) ERR_INSUFFICIENT_BALANCE)
        ;; Update pool totals
        (map-set lending-pools 
            { pool-id: pool-id }
            (merge pool { total-supplied: (- (get total-supplied pool) amount) })
        )
        ;; Update user deposit
        (map-set user-deposits
            { user: tx-sender, pool-id: pool-id }
            { 
                amount: (- (get amount user-deposit) amount),
                last-updated: block-height
            }
        )
        (ok amount)
    )
)

;; Open a leverage position
(define-public (open-leverage-position 
    (collateral-pool-id uint) 
    (borrowed-pool-id uint) 
    (collateral-amount uint) 
    (borrowed-amount uint)
    (leverage-ratio uint))
    (let (
        (position-id (var-get next-position-id))
        (collateral-pool (unwrap! (map-get? lending-pools { pool-id: collateral-pool-id }) ERR_POOL_NOT_FOUND))
        (borrowed-pool (unwrap! (map-get? lending-pools { pool-id: borrowed-pool-id }) ERR_POOL_NOT_FOUND))
        (current-user-positions (default-to { position-ids: (list) } 
                                (map-get? user-positions { user: tx-sender })))
        (user-positions-list (get position-ids current-user-positions))
    )
        (asserts! (> collateral-amount u0) ERR_INVALID_AMOUNT)
        (asserts! (> borrowed-amount u0) ERR_INVALID_AMOUNT)
        (asserts! (>= leverage-ratio u10000) ERR_INVALID_AMOUNT) ;; Min 1x leverage
        
        ;; Check collateral ratio
        (asserts! (>= (calculate-collateral-ratio collateral-amount borrowed-amount) MIN_COLLATERAL_RATIO) 
                 ERR_INSUFFICIENT_COLLATERAL)
        
        ;; Create leverage position
        (map-set leverage-positions
            { position-id: position-id }
            {
                user: tx-sender,
                collateral-pool: collateral-pool-id,
                borrowed-pool: borrowed-pool-id,
                collateral-amount: collateral-amount,
                borrowed-amount: borrowed-amount,
                leverage-ratio: leverage-ratio,
                created-at: block-height,
                is-active: true
            }
        )
        
        ;; Update user positions list
        (map-set user-positions
            { user: tx-sender }
            { position-ids: (unwrap! (as-max-len? (append user-positions-list position-id) u100) ERR_INVALID_AMOUNT) }
        )
        
        ;; Update borrowed pool
        (map-set lending-pools
            { pool-id: borrowed-pool-id }
            (merge borrowed-pool { total-borrowed: (+ (get total-borrowed borrowed-pool) borrowed-amount) })
        )
        
        (var-set next-position-id (+ position-id u1))
        (ok position-id)
    )
)

;; Close a leverage position
(define-public (close-leverage-position (position-id uint))
    (let (
        (position (unwrap! (map-get? leverage-positions { position-id: position-id }) ERR_POSITION_NOT_FOUND))
        (borrowed-pool (unwrap! (map-get? lending-pools { pool-id: (get borrowed-pool position) }) ERR_POOL_NOT_FOUND))
    )
        (asserts! (is-eq (get user position) tx-sender) ERR_UNAUTHORIZED)
        (asserts! (get is-active position) ERR_POSITION_NOT_FOUND)
        
        ;; Mark position as inactive
        (map-set leverage-positions
            { position-id: position-id }
            (merge position { is-active: false })
        )
        
        ;; Update borrowed pool
        (map-set lending-pools
            { pool-id: (get borrowed-pool position) }
            (merge borrowed-pool { total-borrowed: (- (get total-borrowed borrowed-pool) (get borrowed-amount position)) })
        )
        
        (ok position-id)
    )
)

;; Liquidate an undercollateralized position
(define-public (liquidate-position (position-id uint))
    (let (
        (position (unwrap! (map-get? leverage-positions { position-id: position-id }) ERR_POSITION_NOT_FOUND))
        (collateral-ratio (calculate-collateral-ratio (get collateral-amount position) (get borrowed-amount position)))
    )
        (asserts! (get is-active position) ERR_POSITION_NOT_FOUND)
        (asserts! (< collateral-ratio MIN_COLLATERAL_RATIO) ERR_LIQUIDATION_THRESHOLD_REACHED)
        
        ;; Mark position as inactive
        (map-set leverage-positions
            { position-id: position-id }
            (merge position { is-active: false })
        )
        
        ;; Calculate liquidation bonus for liquidator
        (let (
            (liquidation-bonus (/ (* (get collateral-amount position) LIQUIDATION_PENALTY) BASIS_POINTS))
        )
            (ok liquidation-bonus)
        )
    )
)

;; Read-only Functions

;; Get lending pool information
(define-read-only (get-lending-pool (pool-id uint))
    (map-get? lending-pools { pool-id: pool-id })
)

;; Get user deposit information
(define-read-only (get-user-deposit (user principal) (pool-id uint))
    (map-get? user-deposits { user: user, pool-id: pool-id })
)

;; Get leverage position information
(define-read-only (get-leverage-position (position-id uint))
    (map-get? leverage-positions { position-id: position-id })
)

;; Get user's position IDs
(define-read-only (get-user-positions (user principal))
    (map-get? user-positions { user: user })
)

;; Calculate collateral ratio (in basis points)
(define-read-only (calculate-collateral-ratio (collateral-amount uint) (borrowed-amount uint))
    (if (is-eq borrowed-amount u0)
        u0
        (/ (* collateral-amount BASIS_POINTS) borrowed-amount)
    )
)

;; Check if position is liquidatable
(define-read-only (is-position-liquidatable (position-id uint))
    (match (map-get? leverage-positions { position-id: position-id })
        position (let (
            (collateral-ratio (calculate-collateral-ratio (get collateral-amount position) (get borrowed-amount position)))
        )
            (and (get is-active position) (< collateral-ratio MIN_COLLATERAL_RATIO))
        )
        false
    )
)

;; Calculate pool utilization rate
(define-read-only (calculate-utilization-rate (pool-id uint))
    (match (map-get? lending-pools { pool-id: pool-id })
        pool (if (is-eq (get total-supplied pool) u0)
                u0
                (/ (* (get total-borrowed pool) BASIS_POINTS) (get total-supplied pool))
             )
        u0
    )
)

;; Private Functions

;; Update pool interest rates based on utilization
(define-private (update-pool-rates (pool-id uint))
    (let (
        (pool (unwrap! (map-get? lending-pools { pool-id: pool-id }) ERR_POOL_NOT_FOUND))
        (utilization (calculate-utilization-rate pool-id))
        (new-borrow-apy (+ u200 (/ (* utilization u800) BASIS_POINTS))) ;; 2% base + utilization based rate
        (new-supply-apy (/ (* new-borrow-apy utilization) BASIS_POINTS)) ;; Supply APY based on utilization
    )
        (map-set lending-pools
            { pool-id: pool-id }
            (merge pool {
                supply-apy: new-supply-apy,
                borrow-apy: new-borrow-apy,
                utilization-rate: utilization
            })
        )
        (ok true)
    )
)
