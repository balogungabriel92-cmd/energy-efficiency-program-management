;; Energy Efficiency Program Management Contract
;; Manages utility programs with contractor coordination and incentive processing

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))

;; Data Variables
(define-data-var program-counter uint u0)

;; Data Maps
(define-map programs
    { program-id: uint }
    {
        name: (string-ascii 100),
        manager: principal,
        budget: uint,
        spent: uint,
        active: bool
    }
)

(define-map contractors
    { contractor-id: principal }
    {
        name: (string-ascii 100),
        programs-assigned: (list 10 uint),
        total-incentives: uint,
        verified: bool
    }
)

(define-map incentives
    { incentive-id: uint }
    {
        program-id: uint,
        contractor: principal,
        amount: uint,
        processed: bool,
        impact-metric: uint
    }
)

(define-data-var incentive-counter uint u0)

;; Program Management Functions
(define-public (create-program (name (string-ascii 100)) (budget uint))
    (let
        (
            (program-id (+ (var-get program-counter) u1))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> budget u0) err-invalid-amount)
        (map-set programs
            { program-id: program-id }
            {
                name: name,
                manager: tx-sender,
                budget: budget,
                spent: u0,
                active: true
            }
        )
        (var-set program-counter program-id)
        (ok program-id)
    )
)

(define-public (register-contractor (contractor principal) (name (string-ascii 100)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? contractors { contractor-id: contractor })) err-already-exists)
        (map-set contractors
            { contractor-id: contractor }
            {
                name: name,
                programs-assigned: (list),
                total-incentives: u0,
                verified: true
            }
        )
        (ok true)
    )
)

(define-public (process-incentive (program-id uint) (contractor principal) (amount uint) (impact uint))
    (let
        (
            (program (unwrap! (map-get? programs { program-id: program-id }) err-not-found))
            (contractor-data (unwrap! (map-get? contractors { contractor-id: contractor }) err-not-found))
            (incentive-id (+ (var-get incentive-counter) u1))
            (new-spent (+ (get spent program) amount))
        )
        (asserts! (is-eq tx-sender (get manager program)) err-unauthorized)
        (asserts! (get active program) err-unauthorized)
        (asserts! (<= new-spent (get budget program)) err-invalid-amount)
        (asserts! (get verified contractor-data) err-unauthorized)
        
        (map-set programs
            { program-id: program-id }
            (merge program { spent: new-spent })
        )
        
        (map-set contractors
            { contractor-id: contractor }
            (merge contractor-data { total-incentives: (+ (get total-incentives contractor-data) amount) })
        )
        
        (map-set incentives
            { incentive-id: incentive-id }
            {
                program-id: program-id,
                contractor: contractor,
                amount: amount,
                processed: true,
                impact-metric: impact
            }
        )
        
        (var-set incentive-counter incentive-id)
        (ok incentive-id)
    )
)

(define-public (toggle-program-status (program-id uint))
    (let
        (
            (program (unwrap! (map-get? programs { program-id: program-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set programs
            { program-id: program-id }
            (merge program { active: (not (get active program)) })
        )
        (ok true)
    )
)

;; Read-only Functions
(define-read-only (get-program (program-id uint))
    (ok (map-get? programs { program-id: program-id }))
)

(define-read-only (get-contractor (contractor principal))
    (ok (map-get? contractors { contractor-id: contractor }))
)

(define-read-only (get-incentive (incentive-id uint))
    (ok (map-get? incentives { incentive-id: incentive-id }))
)

(define-read-only (get-program-count)
    (ok (var-get program-counter))
)

