;; Music Royalty Distribution System
;; A smart contract for managing music NFTs and distributing royalties to artists and producers

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-token-not-found (err u102))
(define-constant err-invalid-beneficiary (err u103))
(define-constant err-invalid-percentage (err u104))
(define-constant err-token-exists (err u105))
(define-constant err-insufficient-balance (err u106))
(define-constant err-transfer-failed (err u107))
(define-constant err-invalid-price (err u108))
(define-constant err-max-beneficiaries (err u109))
(define-constant err-beneficiary-not-found (err u110))
(define-constant err-invalid-token-id (err u111))

(define-constant max-beneficiaries u10)

;; Data Variables
(define-data-var last-token-id uint u0)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% in basis points

;; Data Maps
(define-map token-owners uint principal)
(define-map token-metadata uint {
    title: (string-ascii 100),
    artist: (string-ascii 100),
    uri: (string-ascii 256),
    price: uint,
    total-earnings: uint,
    created-at: uint
})

(define-map token-beneficiaries { token-id: uint, beneficiary: principal } {
    percentage: uint,
    total-earned: uint
})

(define-map token-beneficiary-list uint (list 10 principal))
(define-map token-beneficiary-count uint uint)

(define-map user-created-tracks principal (list 100 uint))
(define-map user-beneficiary-tracks principal (list 100 uint))

;; Read-only functions
(define-read-only (get-last-token-id)
    (ok (var-get last-token-id))
)

(define-read-only (get-owner (token-id uint))
    (ok (map-get? token-owners token-id))
)

(define-read-only (get-token-metadata (token-id uint))
    (ok (map-get? token-metadata token-id))
)

(define-read-only (get-beneficiary-info (token-id uint) (beneficiary principal))
    (ok (map-get? token-beneficiaries { token-id: token-id, beneficiary: beneficiary }))
)

(define-read-only (get-beneficiary-list (token-id uint))
    (ok (map-get? token-beneficiary-list token-id))
)

(define-read-only (get-beneficiary-count (token-id uint))
    (ok (default-to u0 (map-get? token-beneficiary-count token-id)))
)

(define-read-only (get-track-price (token-id uint))
    (ok (get price (default-to 
        { title: "", artist: "", uri: "", price: u0, total-earnings: u0, created-at: u0 }
        (map-get? token-metadata token-id)
    )))
)

(define-read-only (get-total-earnings (token-id uint))
    (ok (get total-earnings (default-to 
        { title: "", artist: "", uri: "", price: u0, total-earnings: u0, created-at: u0 }
        (map-get? token-metadata token-id)
    )))
)

(define-read-only (get-beneficiary-earnings (token-id uint) (beneficiary principal))
    (ok (get total-earned (default-to 
        { percentage: u0, total-earned: u0 }
        (map-get? token-beneficiaries { token-id: token-id, beneficiary: beneficiary })
    )))
)

(define-read-only (get-user-created-tracks (user principal))
    (ok (default-to (list) (map-get? user-created-tracks user)))
)

(define-read-only (get-platform-fee)
    (ok (var-get platform-fee-percentage))
)

(define-read-only (calculate-platform-fee (amount uint))
    (ok (/ (* amount (var-get platform-fee-percentage)) u10000))
)

(define-read-only (calculate-beneficiary-share (amount uint) (percentage uint))
    (ok (/ (* amount percentage) u10000))
)

;; Private functions
(define-private (add-beneficiary-to-list (token-id uint) (beneficiary principal))
    (let (
        (current-list (default-to (list) (map-get? token-beneficiary-list token-id)))
    )
        (begin
            (map-set token-beneficiary-list token-id (unwrap-panic (as-max-len? (append current-list beneficiary) u10)))
            true
        )
    )
)

(define-private (increment-beneficiary-count (token-id uint))
    (let (
        (current-count (default-to u0 (map-get? token-beneficiary-count token-id)))
    )
        (begin
            (map-set token-beneficiary-count token-id (+ current-count u1))
            true
        )
    )
)

(define-private (add-track-to-user-list (user principal) (token-id uint))
    (let (
        (current-list (default-to (list) (map-get? user-created-tracks user)))
    )
        (begin
            (map-set user-created-tracks user (unwrap-panic (as-max-len? (append current-list token-id) u100)))
            true
        )
    )
)

;; Public functions
(define-public (mint-track 
    (title (string-ascii 100))
    (artist (string-ascii 100))
    (uri (string-ascii 256))
    (price uint)
    (beneficiaries (list 10 { address: principal, percentage: uint }))
)
    (let (
        (new-token-id (+ (var-get last-token-id) u1))
        (total-percentage (fold + (map get-percentage beneficiaries) u0))
    )
        (asserts! (> price u0) err-invalid-price)
        (asserts! (is-eq total-percentage u10000) err-invalid-percentage)
        (asserts! (<= (len beneficiaries) max-beneficiaries) err-max-beneficiaries)
        
        (map-set token-owners new-token-id tx-sender)
        (map-set token-metadata new-token-id {
            title: title,
            artist: artist,
            uri: uri,
            price: price,
            total-earnings: u0,
            created-at: stacks-block-height
        })
        
        (var-set last-token-id new-token-id)
        (add-track-to-user-list tx-sender new-token-id)
        (process-beneficiaries new-token-id beneficiaries)
        
        (ok new-token-id)
    )
)

(define-private (get-percentage (beneficiary-data { address: principal, percentage: uint }))
    (get percentage beneficiary-data)
)

(define-private (process-beneficiaries (token-id uint) (beneficiaries (list 10 { address: principal, percentage: uint })))
    (begin
        (fold process-single-beneficiary beneficiaries { token-id: token-id, success: true })
        true
    )
)

(define-private (process-single-beneficiary 
    (beneficiary-data { address: principal, percentage: uint })
    (state { token-id: uint, success: bool })
)
    (let (
        (token-id (get token-id state))
        (beneficiary-address (get address beneficiary-data))
        (beneficiary-percentage (get percentage beneficiary-data))
    )
        (map-set token-beneficiaries 
            { token-id: token-id, beneficiary: beneficiary-address }
            { percentage: beneficiary-percentage, total-earned: u0 }
        )
        (add-beneficiary-to-list token-id beneficiary-address)
        (increment-beneficiary-count token-id)
        state
    )
)

(define-public (transfer-nft (token-id uint) (recipient principal))
    (let (
        (current-owner (unwrap! (map-get? token-owners token-id) err-token-not-found))
    )
        (asserts! (is-eq tx-sender current-owner) err-not-token-owner)
        (map-set token-owners token-id recipient)
        (ok true)
    )
)

(define-public (set-track-price (token-id uint) (new-price uint))
    (let (
        (owner (unwrap! (map-get? token-owners token-id) err-token-not-found))
        (metadata (unwrap! (map-get? token-metadata token-id) err-token-not-found))
    )
        (asserts! (is-eq tx-sender owner) err-not-token-owner)
        (asserts! (> new-price u0) err-invalid-price)
        
        (map-set token-metadata token-id (merge metadata { price: new-price }))
        (ok true)
    )
)

(define-public (distribute-royalties (token-id uint) (amount uint))
    (let (
        (metadata (unwrap! (map-get? token-metadata token-id) err-token-not-found))
        (beneficiary-list (unwrap! (map-get? token-beneficiary-list token-id) err-beneficiary-not-found))
        (platform-fee (unwrap! (calculate-platform-fee amount) err-invalid-price))
        (distributable-amount (- amount platform-fee))
    )
        (asserts! (> amount u0) err-invalid-price)
        
        (try! (stx-transfer? platform-fee tx-sender contract-owner))
        (distribute-to-beneficiaries token-id distributable-amount beneficiary-list)
        
        (map-set token-metadata token-id 
            (merge metadata { total-earnings: (+ (get total-earnings metadata) amount) })
        )
        
        (ok true)
    )
)

(define-private (distribute-to-beneficiaries (token-id uint) (amount uint) (beneficiaries (list 10 principal)))
    (begin
        (fold distribute-to-single-beneficiary 
            beneficiaries 
            { token-id: token-id, amount: amount, success: true }
        )
        true
    )
)

(define-private (distribute-to-single-beneficiary 
    (beneficiary principal)
    (state { token-id: uint, amount: uint, success: bool })
)
    (let (
        (token-id (get token-id state))
        (amount (get amount state))
        (beneficiary-data (unwrap-panic (map-get? token-beneficiaries { token-id: token-id, beneficiary: beneficiary })))
        (percentage (get percentage beneficiary-data))
        (share (unwrap-panic (calculate-beneficiary-share amount percentage)))
    )
        (unwrap-panic (stx-transfer? share tx-sender beneficiary))
        
        (map-set token-beneficiaries 
            { token-id: token-id, beneficiary: beneficiary }
            (merge beneficiary-data { total-earned: (+ (get total-earned beneficiary-data) share) })
        )
        
        state
    )
)

(define-public (update-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u1000) err-invalid-percentage)
        (var-set platform-fee-percentage new-fee)
        (ok true)
    )
)

(define-public (batch-mint-tracks 
    (track-data (list 5 {
        title: (string-ascii 100),
        artist: (string-ascii 100),
        uri: (string-ascii 256),
        price: uint,
        beneficiaries: (list 10 { address: principal, percentage: uint })
    }))
)
    (ok (map mint-single-track track-data))
)

(define-private (mint-single-track (data {
    title: (string-ascii 100),
    artist: (string-ascii 100),
    uri: (string-ascii 256),
    price: uint,
    beneficiaries: (list 10 { address: principal, percentage: uint })
}))
    (unwrap-panic (mint-track 
        (get title data)
        (get artist data)
        (get uri data)
        (get price data)
        (get beneficiaries data)
    ))
)

;; title: music-royalty
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

