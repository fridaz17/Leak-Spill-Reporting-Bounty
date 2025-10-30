;; title: Leak-Spill-Reporting-Bounty
;; version: 1.0.0
;; summary: A decentralized system for reporting environmental leaks and spills with STX bounty rewards
;; description: Citizens can submit geo-tagged reports of oil leaks and spills. Verified reports receive STX bounties.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-invalid-coordinates (err u104))
(define-constant err-not-verifier (err u105))
(define-constant err-already-verified (err u106))
(define-constant err-already-rejected (err u107))
(define-constant err-invalid-report (err u108))
(define-constant err-bounty-claimed (err u109))
(define-constant err-report-expired (err u110))

(define-constant report-pending u0)
(define-constant report-verified u1)
(define-constant report-rejected u2)
(define-constant report-bounty-claimed u3)
(define-constant report-expired u4)

(define-constant min-bounty-amount u100000)
(define-constant max-coordinate 90000000)
(define-constant coordinate-precision u1000000)
(define-constant report-expiry-blocks u144)

;; data vars
(define-data-var next-report-id uint u1)
(define-data-var total-bounty-pool uint u0)
(define-data-var total-reports-submitted uint u0)
(define-data-var total-reports-verified uint u0)
(define-data-var default-bounty-amount uint u500000)

;; data maps
(define-map reports
    uint
    {
        reporter: principal,
        latitude: int,
        longitude: int,
        description: (string-ascii 500),
        severity: uint,
        timestamp: uint,
        status: uint,
        verifier: (optional principal),
        bounty-amount: uint,
        verification-timestamp: (optional uint)
    }
)

(define-map verifiers principal bool)

(define-map user-stats
    principal
    {
        reports-submitted: uint,
        reports-verified: uint,
        total-bounty-earned: uint,
        reputation-score: uint
    }
)

(define-map report-evidence
    uint
    {
        photo-hash: (optional (string-ascii 100)),
        additional-notes: (optional (string-ascii 1000)),
        witness-count: uint
    }
)

(define-map bounty-contributions
    uint
    (list 50 {contributor: principal, amount: uint})
)

;; public functions

(define-public (add-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set verifiers verifier true))
    )
)

(define-public (remove-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-delete verifiers verifier))
    )
)

(define-public (submit-report 
    (latitude int) 
    (longitude int) 
    (description (string-ascii 500)) 
    (severity uint)
    (photo-hash (optional (string-ascii 100)))
    (additional-notes (optional (string-ascii 1000)))
)
    (let
        (
            (report-id (var-get next-report-id))
            (current-block burn-block-height)
        )
        (asserts! (and (>= latitude (- max-coordinate)) (<= latitude max-coordinate)) err-invalid-coordinates)
        (asserts! (and (>= longitude (- max-coordinate)) (<= longitude max-coordinate)) err-invalid-coordinates)
        (asserts! (and (>= severity u1) (<= severity u5)) err-invalid-report)
        (asserts! (> (len description) u10) err-invalid-report)
        
        (map-set reports report-id
            {
                reporter: tx-sender,
                latitude: latitude,
                longitude: longitude,
                description: description,
                severity: severity,
                timestamp: current-block,
                status: report-pending,
                verifier: none,
                bounty-amount: (var-get default-bounty-amount),
                verification-timestamp: none
            }
        )
        
        (map-set report-evidence report-id
            {
                photo-hash: photo-hash,
                additional-notes: additional-notes,
                witness-count: u0
            }
        )
        
        (var-set next-report-id (+ report-id u1))
        (var-set total-reports-submitted (+ (var-get total-reports-submitted) u1))
        
        (update-user-stats tx-sender u1 u0 u0)
        
        (ok report-id)
    )
)

(define-public (verify-report (report-id uint) (is-valid bool))
    (let
        (
            (report (unwrap! (map-get? reports report-id) err-not-found))
            (current-block burn-block-height)
        )
        (asserts! (default-to false (map-get? verifiers tx-sender)) err-not-verifier)
        (asserts! (is-eq (get status report) report-pending) err-already-verified)
        
        (if is-valid
            (begin
                (map-set reports report-id (merge report {
                    status: report-verified,
                    verifier: (some tx-sender),
                    verification-timestamp: (some current-block)
                }))
                (var-set total-reports-verified (+ (var-get total-reports-verified) u1))
                (update-user-stats (get reporter report) u0 u1 u0)
            )
            (map-set reports report-id (merge report {
                status: report-rejected,
                verifier: (some tx-sender),
                verification-timestamp: (some current-block)
            }))
        )
        
        (ok is-valid)
    )
)

(define-public (claim-bounty (report-id uint))
    (let
        (
            (report (unwrap! (map-get? reports report-id) err-not-found))
            (bounty-amount (get bounty-amount report))
        )
        (asserts! (is-eq tx-sender (get reporter report)) err-owner-only)
        (asserts! (is-eq (get status report) report-verified) err-invalid-report)
        (asserts! (>= (stx-get-balance (as-contract tx-sender)) bounty-amount) err-insufficient-funds)
        
        (try! (as-contract (stx-transfer? bounty-amount tx-sender (get reporter report))))
        
        (map-set reports report-id (merge report {status: report-bounty-claimed}))
        (update-user-stats (get reporter report) u0 u0 bounty-amount)
        
        (ok bounty-amount)
    )
)

(define-public (contribute-to-bounty-pool (amount uint))
    (begin
        (asserts! (>= amount min-bounty-amount) err-insufficient-funds)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set total-bounty-pool (+ (var-get total-bounty-pool) amount))
        (ok amount)
    )
)

(define-public (set-default-bounty-amount (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (>= amount min-bounty-amount) err-insufficient-funds)
        (ok (var-set default-bounty-amount amount))
    )
)

(define-public (add-witness (report-id uint))
    (let
        (
            (evidence (unwrap! (map-get? report-evidence report-id) err-not-found))
            (report (unwrap! (map-get? reports report-id) err-not-found))
        )
        (asserts! (is-eq (get status report) report-pending) err-already-verified)
        
        (map-set report-evidence report-id (merge evidence {
            witness-count: (+ (get witness-count evidence) u1)
        }))
        
        (ok (+ (get witness-count evidence) u1))
    )
)

(define-public (expire-report (report-id uint))
    (let
        (
            (report (unwrap! (map-get? reports report-id) err-not-found))
            (current-block burn-block-height)
            (report-age (- current-block (get timestamp report)))
        )
        (asserts! (is-eq (get status report) report-pending) err-already-verified)
        (asserts! (>= report-age report-expiry-blocks) err-invalid-report)
        
        (map-set reports report-id (merge report {status: report-expired}))
        
        (ok true)
    )
)

(define-public (emergency-withdraw (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (>= (stx-get-balance (as-contract tx-sender)) amount) err-insufficient-funds)
        (as-contract (stx-transfer? amount tx-sender contract-owner))
    )
)

;; read only functions

(define-read-only (get-report (report-id uint))
    (map-get? reports report-id)
)

(define-read-only (get-report-evidence (report-id uint))
    (map-get? report-evidence report-id)
)

(define-read-only (get-user-stats (user principal))
    (default-to {reports-submitted: u0, reports-verified: u0, total-bounty-earned: u0, reputation-score: u0}
        (map-get? user-stats user))
)

(define-read-only (is-verifier (user principal))
    (default-to false (map-get? verifiers user))
)

(define-read-only (get-contract-stats)
    {
        total-reports: (var-get total-reports-submitted),
        verified-reports: (var-get total-reports-verified),
        bounty-pool: (var-get total-bounty-pool),
        default-bounty: (var-get default-bounty-amount),
        contract-balance: (stx-get-balance (as-contract tx-sender))
    }
)

(define-read-only (get-reports-by-status (status uint) (limit uint))
    (ok "Use get-report with specific IDs to filter by status")
)

(define-read-only (get-reports-in-area (min-lat int) (max-lat int) (min-lon int) (max-lon int))
    (ok "Use get-report with specific IDs to filter by area")
)

(define-read-only (calculate-reputation-score (user principal))
    (let
        (
            (stats (get-user-stats user))
            (submitted (get reports-submitted stats))
            (verified (get reports-verified stats))
            (bounty-earned (get total-bounty-earned stats))
        )
        (if (is-eq submitted u0)
            u0
            (+ (* verified u10) (/ bounty-earned u100000))
        )
    )
)

(define-read-only (is-report-expired (report-id uint))
    (match (map-get? reports report-id)
        report
        (let
            (
                (current-block burn-block-height)
                (report-age (- current-block (get timestamp report)))
            )
            (and 
                (is-eq (get status report) report-pending)
                (>= report-age report-expiry-blocks)
            )
        )
        false
    )
)

;; private functions

(define-private (update-user-stats (user principal) (submitted-delta uint) (verified-delta uint) (bounty-delta uint))
    (let
        (
            (current-stats (get-user-stats user))
            (new-submitted (+ (get reports-submitted current-stats) submitted-delta))
            (new-verified (+ (get reports-verified current-stats) verified-delta))
            (new-bounty (+ (get total-bounty-earned current-stats) bounty-delta))
        )
        (map-set user-stats user {
            reports-submitted: new-submitted,
            reports-verified: new-verified,
            total-bounty-earned: new-bounty,
            reputation-score: (calculate-reputation-score user)
        })
    )
)


