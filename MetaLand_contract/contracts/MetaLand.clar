;; title: MetaLand
;; version: 1.0.0
;; summary: Metaverse real estate index tracking virtual land sales, digital property development, and spatial web growth
;; description: A comprehensive smart contract for managing virtual land parcels, tracking sales, monitoring property development, and indexing spatial web metrics

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-price (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-coordinates (err u105))
(define-constant err-not-for-sale (err u106))
(define-constant err-insufficient-payment (err u107))

;; Property development stages
(define-constant stage-undeveloped u0)
(define-constant stage-planned u1)
(define-constant stage-in-development u2)
(define-constant stage-completed u3)

;; data vars
;;
(define-data-var total-parcels uint u0)
(define-data-var total-sales uint u0)
(define-data-var total-volume uint u0)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% = 250 basis points

;; data maps
;;

;; Virtual land parcel registry
(define-map land-parcels
    { parcel-id: uint }
    {
        owner: principal,
        x-coordinate: int,
        y-coordinate: int,
        z-coordinate: int,
        size: uint,
        development-stage: uint,
        created-at: uint,
        last-sale-price: uint,
        metadata-uri: (string-ascii 256)
    }
)

;; Track parcels owned by each address
(define-map owner-parcel-count
    { owner: principal }
    { count: uint }
)

;; Sales listings
(define-map listings
    { parcel-id: uint }
    {
        seller: principal,
        price: uint,
        listed-at: uint,
        active: bool
    }
)

;; Sales history for analytics
(define-map sales-history
    { sale-id: uint }
    {
        parcel-id: uint,
        seller: principal,
        buyer: principal,
        price: uint,
        timestamp: uint
    }
)

;; Property development tracking
(define-map development-projects
    { parcel-id: uint }
    {
        developer: principal,
        project-name: (string-ascii 100),
        start-block: uint,
        completion-block: uint,
        estimated-value: uint
    }
)

;; Spatial web growth metrics by region
(define-map region-metrics
    { x-zone: int, y-zone: int }
    {
        parcel-count: uint,
        total-development-value: uint,
        activity-score: uint,
        last-updated: uint
    }
)

;; public functions
;;

;; Register a new virtual land parcel
(define-public (register-parcel (x int) (y int) (z int) (size uint) (metadata-uri (string-ascii 256)))
    (let
        (
            (parcel-id (+ (var-get total-parcels) u1))
            (current-count (default-to u0 (get count (map-get? owner-parcel-count { owner: tx-sender }))))
        )
        ;; Validate coordinates
        (asserts! (and (>= x -1000) (<= x 1000)) err-invalid-coordinates)
        (asserts! (and (>= y -1000) (<= y 1000)) err-invalid-coordinates)
        (asserts! (and (>= z -100) (<= z 100)) err-invalid-coordinates)

        ;; Register the parcel
        (map-set land-parcels
            { parcel-id: parcel-id }
            {
                owner: tx-sender,
                x-coordinate: x,
                y-coordinate: y,
                z-coordinate: z,
                size: size,
                development-stage: stage-undeveloped,
                created-at: stacks-block-height,
                last-sale-price: u0,
                metadata-uri: metadata-uri
            }
        )

        ;; Update owner's parcel count
        (map-set owner-parcel-count
            { owner: tx-sender }
            { count: (+ current-count u1) }
        )

        ;; Update total parcels
        (var-set total-parcels parcel-id)

        ;; Update region metrics
        (update-region-metrics x y stacks-block-height)

        (ok parcel-id)
    )
)

;; List a parcel for sale
(define-public (list-parcel-for-sale (parcel-id uint) (price uint))
    (let
        (
            (parcel (unwrap! (map-get? land-parcels { parcel-id: parcel-id }) err-not-found))
        )
        ;; Verify ownership
        (asserts! (is-eq (get owner parcel) tx-sender) err-unauthorized)
        ;; Validate price
        (asserts! (> price u0) err-invalid-price)

        ;; Create listing
        (map-set listings
            { parcel-id: parcel-id }
            {
                seller: tx-sender,
                price: price,
                listed-at: stacks-block-height,
                active: true
            }
        )

        (ok true)
    )
)

;; Cancel a listing
(define-public (cancel-listing (parcel-id uint))
    (let
        (
            (listing (unwrap! (map-get? listings { parcel-id: parcel-id }) err-not-found))
        )
        ;; Verify seller
        (asserts! (is-eq (get seller listing) tx-sender) err-unauthorized)

        ;; Mark listing as inactive
        (map-set listings
            { parcel-id: parcel-id }
            (merge listing { active: false })
        )

        (ok true)
    )
)

;; Purchase a listed parcel
(define-public (purchase-parcel (parcel-id uint))
    (let
        (
            (parcel (unwrap! (map-get? land-parcels { parcel-id: parcel-id }) err-not-found))
            (listing (unwrap! (map-get? listings { parcel-id: parcel-id }) err-not-found))
            (price (get price listing))
            (seller (get seller listing))
            (platform-fee (/ (* price (var-get platform-fee-percentage)) u10000))
            (seller-proceeds (- price platform-fee))
            (sale-id (+ (var-get total-sales) u1))
            (seller-count (default-to u0 (get count (map-get? owner-parcel-count { owner: seller }))))
            (buyer-count (default-to u0 (get count (map-get? owner-parcel-count { owner: tx-sender }))))
        )
        ;; Verify listing is active
        (asserts! (get active listing) err-not-for-sale)
        ;; Verify buyer is not seller
        (asserts! (not (is-eq tx-sender seller)) err-unauthorized)

        ;; Transfer STX to seller
        (try! (stx-transfer? seller-proceeds tx-sender seller))

        ;; Transfer platform fee to contract owner
        (try! (stx-transfer? platform-fee tx-sender contract-owner))

        ;; Update parcel ownership
        (map-set land-parcels
            { parcel-id: parcel-id }
            (merge parcel {
                owner: tx-sender,
                last-sale-price: price
            })
        )

        ;; Update owner counts
        (map-set owner-parcel-count
            { owner: seller }
            { count: (- seller-count u1) }
        )
        (map-set owner-parcel-count
            { owner: tx-sender }
            { count: (+ buyer-count u1) }
        )

        ;; Deactivate listing
        (map-set listings
            { parcel-id: parcel-id }
            (merge listing { active: false })
        )

        ;; Record sale in history
        (map-set sales-history
            { sale-id: sale-id }
            {
                parcel-id: parcel-id,
                seller: seller,
                buyer: tx-sender,
                price: price,
                timestamp: stacks-block-height
            }
        )

        ;; Update metrics
        (var-set total-sales sale-id)
        (var-set total-volume (+ (var-get total-volume) price))

        (ok sale-id)
    )
)

;; Start a development project
(define-public (start-development (parcel-id uint) (project-name (string-ascii 100)) (estimated-duration uint) (estimated-value uint))
    (let
        (
            (parcel (unwrap! (map-get? land-parcels { parcel-id: parcel-id }) err-not-found))
        )
        ;; Verify ownership
        (asserts! (is-eq (get owner parcel) tx-sender) err-unauthorized)

        ;; Create development project
        (map-set development-projects
            { parcel-id: parcel-id }
            {
                developer: tx-sender,
                project-name: project-name,
                start-block: stacks-block-height,
                completion-block: (+ stacks-block-height estimated-duration),
                estimated-value: estimated-value
            }
        )

        ;; Update parcel development stage
        (map-set land-parcels
            { parcel-id: parcel-id }
            (merge parcel { development-stage: stage-in-development })
        )

        ;; Update region metrics with development value
        (update-region-development-value (get x-coordinate parcel) (get y-coordinate parcel) estimated-value stacks-block-height)

        (ok true)
    )
)

;; Complete a development project
(define-public (complete-development (parcel-id uint))
    (let
        (
            (parcel (unwrap! (map-get? land-parcels { parcel-id: parcel-id }) err-not-found))
            (project (unwrap! (map-get? development-projects { parcel-id: parcel-id }) err-not-found))
        )
        ;; Verify ownership
        (asserts! (is-eq (get owner parcel) tx-sender) err-unauthorized)
        ;; Verify developer
        (asserts! (is-eq (get developer project) tx-sender) err-unauthorized)

        ;; Update parcel development stage
        (map-set land-parcels
            { parcel-id: parcel-id }
            (merge parcel { development-stage: stage-completed })
        )

        ;; Update region activity score
        (increment-region-activity (get x-coordinate parcel) (get y-coordinate parcel) stacks-block-height)

        (ok true)
    )
)

;; Update platform fee (owner only)
(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u1000) err-invalid-price) ;; Max 10%
        (var-set platform-fee-percentage new-fee)
        (ok true)
    )
)

;; read only functions
;;

;; Get parcel information
(define-read-only (get-parcel-info (parcel-id uint))
    (ok (map-get? land-parcels { parcel-id: parcel-id }))
)

;; Get listing information
(define-read-only (get-listing-info (parcel-id uint))
    (ok (map-get? listings { parcel-id: parcel-id }))
)

;; Get development project info
(define-read-only (get-development-info (parcel-id uint))
    (ok (map-get? development-projects { parcel-id: parcel-id }))
)

;; Get sale history
(define-read-only (get-sale-info (sale-id uint))
    (ok (map-get? sales-history { sale-id: sale-id }))
)

;; Get region metrics
(define-read-only (get-region-metrics (x-zone int) (y-zone int))
    (ok (map-get? region-metrics { x-zone: x-zone, y-zone: y-zone }))
)

;; Get owner's parcel count
(define-read-only (get-owner-parcel-count (owner principal))
    (ok (default-to u0 (get count (map-get? owner-parcel-count { owner: owner }))))
)

;; Get platform statistics
(define-read-only (get-platform-stats)
    (ok {
        total-parcels: (var-get total-parcels),
        total-sales: (var-get total-sales),
        total-volume: (var-get total-volume),
        platform-fee: (var-get platform-fee-percentage)
    })
)

;; Get average sale price
(define-read-only (get-average-sale-price)
    (let
        (
            (sales (var-get total-sales))
            (volume (var-get total-volume))
        )
        (if (> sales u0)
            (ok (/ volume sales))
            (ok u0)
        )
    )
)

;; private functions
;;

;; Update region metrics when a new parcel is registered
(define-private (update-region-metrics (x int) (y int) (current-block uint))
    (let
        (
            (x-zone (/ x 10))
            (y-zone (/ y 10))
            (current-metrics (default-to
                { parcel-count: u0, total-development-value: u0, activity-score: u0, last-updated: u0 }
                (map-get? region-metrics { x-zone: x-zone, y-zone: y-zone })
            ))
        )
        (map-set region-metrics
            { x-zone: x-zone, y-zone: y-zone }
            (merge current-metrics {
                parcel-count: (+ (get parcel-count current-metrics) u1),
                last-updated: current-block
            })
        )
    )
)

;; Update region development value
(define-private (update-region-development-value (x int) (y int) (value uint) (current-block uint))
    (let
        (
            (x-zone (/ x 10))
            (y-zone (/ y 10))
            (current-metrics (default-to
                { parcel-count: u0, total-development-value: u0, activity-score: u0, last-updated: u0 }
                (map-get? region-metrics { x-zone: x-zone, y-zone: y-zone })
            ))
        )
        (map-set region-metrics
            { x-zone: x-zone, y-zone: y-zone }
            (merge current-metrics {
                total-development-value: (+ (get total-development-value current-metrics) value),
                last-updated: current-block
            })
        )
    )
)

;; Increment region activity score
(define-private (increment-region-activity (x int) (y int) (current-block uint))
    (let
        (
            (x-zone (/ x 10))
            (y-zone (/ y 10))
            (current-metrics (default-to
                { parcel-count: u0, total-development-value: u0, activity-score: u0, last-updated: u0 }
                (map-get? region-metrics { x-zone: x-zone, y-zone: y-zone })
            ))
        )
        (map-set region-metrics
            { x-zone: x-zone, y-zone: y-zone }
            (merge current-metrics {
                activity-score: (+ (get activity-score current-metrics) u1),
                last-updated: current-block
            })
        )
    )
)
