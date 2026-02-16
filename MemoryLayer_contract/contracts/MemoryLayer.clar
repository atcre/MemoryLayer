;; title: MemoryLayer
;; version: 1.0.0
;; summary: Next-gen data storage and memory technology sector primitives
;; description: A smart contract implementing advanced data storage primitives with memory management,
;; access control, and tiered storage capabilities for the Stacks blockchain.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-tier (err u104))
(define-constant err-insufficient-capacity (err u105))

;; Storage tier definitions
(define-constant tier-hot u1)
(define-constant tier-warm u2)
(define-constant tier-cold u3)
(define-constant tier-archive u4)

;; data vars
;;
(define-data-var total-storage-used uint u0)
(define-data-var total-memory-blocks uint u0)
(define-data-var next-block-id uint u1)

;; data maps
;;

;; Memory block structure
(define-map memory-blocks
    { block-id: uint }
    {
        owner: principal,
        data-hash: (buff 32),
        size: uint,
        tier: uint,
        created-at: uint,
        last-accessed: uint,
        access-count: uint,
        metadata: (string-utf8 256)
    }
)

;; Access control list for memory blocks
(define-map block-access
    { block-id: uint, accessor: principal }
    { can-read: bool, can-write: bool, granted-at: uint }
)

;; User storage allocation tracking
(define-map user-storage
    { user: principal }
    { allocated: uint, used: uint, block-count: uint }
)

;; Storage tier capacity tracking
(define-map tier-capacity
    { tier: uint }
    { total-capacity: uint, used-capacity: uint }
)

;; public functions
;;

;; Initialize storage tiers with capacity
(define-public (initialize-tiers)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set tier-capacity { tier: tier-hot } { total-capacity: u1000000, used-capacity: u0 })
        (map-set tier-capacity { tier: tier-warm } { total-capacity: u5000000, used-capacity: u0 })
        (map-set tier-capacity { tier: tier-cold } { total-capacity: u10000000, used-capacity: u0 })
        (map-set tier-capacity { tier: tier-archive } { total-capacity: u50000000, used-capacity: u0 })
        (ok true)
    )
)

;; Allocate a new memory block
(define-public (allocate-memory-block (data-hash (buff 32)) (size uint) (tier uint) (metadata (string-utf8 256)))
    (let
        (
            (block-id (var-get next-block-id))
            (user-stats (default-to { allocated: u0, used: u0, block-count: u0 }
                        (map-get? user-storage { user: tx-sender })))
            (tier-stats (unwrap! (map-get? tier-capacity { tier: tier }) err-invalid-tier))
        )
        ;; Validate tier
        (asserts! (and (>= tier tier-hot) (<= tier tier-archive)) err-invalid-tier)

        ;; Check tier capacity
        (asserts! (<= (+ (get used-capacity tier-stats) size) (get total-capacity tier-stats))
                  err-insufficient-capacity)

        ;; Create memory block
        (map-set memory-blocks
            { block-id: block-id }
            {
                owner: tx-sender,
                data-hash: data-hash,
                size: size,
                tier: tier,
                created-at: stacks-block-height,
                last-accessed: stacks-block-height,
                access-count: u0,
                metadata: metadata
            }
        )

        ;; Update user storage stats
        (map-set user-storage
            { user: tx-sender }
            {
                allocated: (get allocated user-stats),
                used: (+ (get used user-stats) size),
                block-count: (+ (get block-count user-stats) u1)
            }
        )

        ;; Update tier capacity
        (map-set tier-capacity
            { tier: tier }
            {
                total-capacity: (get total-capacity tier-stats),
                used-capacity: (+ (get used-capacity tier-stats) size)
            }
        )

        ;; Update global stats
        (var-set total-storage-used (+ (var-get total-storage-used) size))
        (var-set total-memory-blocks (+ (var-get total-memory-blocks) u1))
        (var-set next-block-id (+ block-id u1))

        (ok block-id)
    )
)

;; Grant access to a memory block
(define-public (grant-access (block-id uint) (accessor principal) (can-read bool) (can-write bool))
    (let
        (
            (block (unwrap! (map-get? memory-blocks { block-id: block-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner block)) err-unauthorized)

        (map-set block-access
            { block-id: block-id, accessor: accessor }
            { can-read: can-read, can-write: can-write, granted-at: stacks-block-height }
        )

        (ok true)
    )
)

;; Revoke access to a memory block
(define-public (revoke-access (block-id uint) (accessor principal))
    (let
        (
            (block (unwrap! (map-get? memory-blocks { block-id: block-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner block)) err-unauthorized)
        (map-delete block-access { block-id: block-id, accessor: accessor })
        (ok true)
    )
)

;; Access a memory block (increments access counter)
(define-public (access-block (block-id uint))
    (let
        (
            (block (unwrap! (map-get? memory-blocks { block-id: block-id }) err-not-found))
            (access-rights (map-get? block-access { block-id: block-id, accessor: tx-sender }))
        )
        ;; Check if caller is owner or has read access
        (asserts! (or
                    (is-eq tx-sender (get owner block))
                    (match access-rights
                        rights (get can-read rights)
                        false
                    )
                  )
                  err-unauthorized)

        ;; Update access statistics
        (map-set memory-blocks
            { block-id: block-id }
            (merge block {
                last-accessed: stacks-block-height,
                access-count: (+ (get access-count block) u1)
            })
        )

        (ok block)
    )
)

;; Update memory block metadata
(define-public (update-block-metadata (block-id uint) (new-metadata (string-utf8 256)))
    (let
        (
            (block (unwrap! (map-get? memory-blocks { block-id: block-id }) err-not-found))
            (access-rights (map-get? block-access { block-id: block-id, accessor: tx-sender }))
        )
        ;; Check if caller is owner or has write access
        (asserts! (or
                    (is-eq tx-sender (get owner block))
                    (match access-rights
                        rights (get can-write rights)
                        false
                    )
                  )
                  err-unauthorized)

        (map-set memory-blocks
            { block-id: block-id }
            (merge block { metadata: new-metadata })
        )

        (ok true)
    )
)

;; Migrate block to different storage tier
(define-public (migrate-tier (block-id uint) (new-tier uint))
    (let
        (
            (block (unwrap! (map-get? memory-blocks { block-id: block-id }) err-not-found))
            (old-tier (get tier block))
            (size (get size block))
            (old-tier-stats (unwrap! (map-get? tier-capacity { tier: old-tier }) err-invalid-tier))
            (new-tier-stats (unwrap! (map-get? tier-capacity { tier: new-tier }) err-invalid-tier))
        )
        ;; Only owner can migrate
        (asserts! (is-eq tx-sender (get owner block)) err-unauthorized)

        ;; Validate new tier
        (asserts! (and (>= new-tier tier-hot) (<= new-tier tier-archive)) err-invalid-tier)

        ;; Check new tier capacity
        (asserts! (<= (+ (get used-capacity new-tier-stats) size) (get total-capacity new-tier-stats))
                  err-insufficient-capacity)

        ;; Update block tier
        (map-set memory-blocks
            { block-id: block-id }
            (merge block { tier: new-tier })
        )

        ;; Update old tier capacity
        (map-set tier-capacity
            { tier: old-tier }
            {
                total-capacity: (get total-capacity old-tier-stats),
                used-capacity: (- (get used-capacity old-tier-stats) size)
            }
        )

        ;; Update new tier capacity
        (map-set tier-capacity
            { tier: new-tier }
            {
                total-capacity: (get total-capacity new-tier-stats),
                used-capacity: (+ (get used-capacity new-tier-stats) size)
            }
        )

        (ok true)
    )
)

;; Deallocate a memory block
(define-public (deallocate-block (block-id uint))
    (let
        (
            (block (unwrap! (map-get? memory-blocks { block-id: block-id }) err-not-found))
            (size (get size block))
            (tier (get tier block))
            (user-stats (unwrap! (map-get? user-storage { user: tx-sender }) err-not-found))
            (tier-stats (unwrap! (map-get? tier-capacity { tier: tier }) err-invalid-tier))
        )
        ;; Only owner can deallocate
        (asserts! (is-eq tx-sender (get owner block)) err-unauthorized)

        ;; Remove block
        (map-delete memory-blocks { block-id: block-id })

        ;; Update user stats
        (map-set user-storage
            { user: tx-sender }
            {
                allocated: (get allocated user-stats),
                used: (- (get used user-stats) size),
                block-count: (- (get block-count user-stats) u1)
            }
        )

        ;; Update tier capacity
        (map-set tier-capacity
            { tier: tier }
            {
                total-capacity: (get total-capacity tier-stats),
                used-capacity: (- (get used-capacity tier-stats) size)
            }
        )

        ;; Update global stats
        (var-set total-storage-used (- (var-get total-storage-used) size))
        (var-set total-memory-blocks (- (var-get total-memory-blocks) u1))

        (ok true)
    )
)

;; read only functions
;;

;; Get memory block details
(define-read-only (get-memory-block (block-id uint))
    (map-get? memory-blocks { block-id: block-id })
)

;; Get access rights for a block
(define-read-only (get-access-rights (block-id uint) (accessor principal))
    (map-get? block-access { block-id: block-id, accessor: accessor })
)

;; Get user storage statistics
(define-read-only (get-user-storage (user principal))
    (default-to { allocated: u0, used: u0, block-count: u0 }
                (map-get? user-storage { user: user }))
)

;; Get tier capacity information
(define-read-only (get-tier-capacity (tier uint))
    (map-get? tier-capacity { tier: tier })
)

;; Get total storage used across all tiers
(define-read-only (get-total-storage-used)
    (ok (var-get total-storage-used))
)

;; Get total number of memory blocks
(define-read-only (get-total-blocks)
    (ok (var-get total-memory-blocks))
)

;; Get next block ID
(define-read-only (get-next-block-id)
    (ok (var-get next-block-id))
)

;; Check if user has read access to a block
(define-read-only (can-read-block (block-id uint) (user principal))
    (match (map-get? memory-blocks { block-id: block-id })
        block (if (is-eq user (get owner block))
                  (ok true)
                  (match (map-get? block-access { block-id: block-id, accessor: user })
                      rights (ok (get can-read rights))
                      (ok false)
                  ))
        err-not-found
    )
)

;; Check if user has write access to a block
(define-read-only (can-write-block (block-id uint) (user principal))
    (match (map-get? memory-blocks { block-id: block-id })
        block (if (is-eq user (get owner block))
                  (ok true)
                  (match (map-get? block-access { block-id: block-id, accessor: user })
                      rights (ok (get can-write rights))
                      (ok false)
                  ))
        err-not-found
    )
)

;; private functions
;;
