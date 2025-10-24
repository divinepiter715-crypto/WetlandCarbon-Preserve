;; protection-payments.clar
;; Compensate landowners for preventing drainage, grazing restrictions, and fire management

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u400))
(define-constant err-not-found (err u401))
(define-constant err-unauthorized (err u402))
(define-constant err-insufficient-funds (err u403))
(define-constant err-already-claimed (err u404))
(define-constant err-invalid-amount (err u405))

;; Protection activity types
(define-constant activity-drainage-prevention u1)
(define-constant activity-grazing-restriction u2)
(define-constant activity-fire-management u3)
(define-constant activity-vegetation-maintenance u4)
(define-constant activity-boundary-monitoring u5)

;; Compliance levels
(define-constant compliance-excellent u1)
(define-constant compliance-good u2)
(define-constant compliance-satisfactory u3)
(define-constant compliance-poor u4)

;; Data variables
(define-data-var payment-counter uint u0)
(define-data-var total-disbursed uint u0)
(define-data-var contract-balance uint u0)

;; Data maps
(define-map landowner-registrations
  { wetland-id: uint, landowner: principal }
  {
    area-hectares: uint,
    registered-at: uint,
    active: bool,
    compliance-score: uint
  }
)

(define-map protection-agreements
  { agreement-id: uint }
  {
    wetland-id: uint,
    landowner: principal,
    activity-types: (list 5 uint),
    annual-payment: uint,
    start-height: uint,
    duration-years: uint,
    active: bool
  }
)

(define-map payment-records
  { payment-id: uint }
  {
    agreement-id: uint,
    recipient: principal,
    amount: uint,
    payment-period: uint,
    disbursed-at: uint,
    compliance-level: uint
  }
)

(define-map compliance-verifications
  { agreement-id: uint, verification-period: uint }
  {
    verified-by: principal,
    compliance-level: uint,
    drainage-prevented: bool,
    grazing-restricted: bool,
    fire-managed: bool,
    notes: (string-ascii 200),
    verified-at: uint
  }
)

(define-map payment-claims
  { agreement-id: uint, period: uint }
  { claimed: bool, claimed-at: uint }
)

(define-map landowner-total-received
  { landowner: principal }
  { total-amount: uint }
)

(define-map authorized-verifiers
  { verifier: principal }
  { authorized: bool, added-at: uint }
)

;; Private functions
(define-private (is-verifier (caller principal))
  (or
    (is-eq caller contract-owner)
    (default-to false (get authorized (map-get? authorized-verifiers { verifier: caller })))
  )
)

;; Read-only functions
(define-read-only (get-landowner-registration (wetland-id uint) (landowner principal))
  (map-get? landowner-registrations { wetland-id: wetland-id, landowner: landowner })
)

(define-read-only (get-agreement (agreement-id uint))
  (map-get? protection-agreements { agreement-id: agreement-id })
)

(define-read-only (get-payment (payment-id uint))
  (map-get? payment-records { payment-id: payment-id })
)

(define-read-only (get-compliance-verification (agreement-id uint) (verification-period uint))
  (map-get? compliance-verifications { agreement-id: agreement-id, verification-period: verification-period })
)

(define-read-only (get-total-disbursed)
  (var-get total-disbursed)
)

(define-read-only (get-contract-balance)
  (var-get contract-balance)
)

(define-read-only (get-landowner-total (landowner principal))
  (default-to u0 (get total-amount (map-get? landowner-total-received { landowner: landowner })))
)

(define-read-only (is-authorized-verifier (verifier principal))
  (default-to false (get authorized (map-get? authorized-verifiers { verifier: verifier })))
)

(define-read-only (has-claimed (agreement-id uint) (period uint))
  (default-to false (get claimed (map-get? payment-claims { agreement-id: agreement-id, period: period })))
)

;; Public functions
(define-public (register-landowner
  (wetland-id uint)
  (area-hectares uint)
)
  (begin
    ;; Validate area
    (asserts! (> area-hectares u0) err-invalid-amount)
    
    ;; Register landowner
    (map-set landowner-registrations
      { wetland-id: wetland-id, landowner: tx-sender }
      {
        area-hectares: area-hectares,
        registered-at: stacks-block-height,
        active: true,
        compliance-score: u100
      }
    )
    
    (ok true)
  )
)

(define-public (create-protection-agreement
  (wetland-id uint)
  (landowner principal)
  (activity-types (list 5 uint))
  (annual-payment uint)
  (duration-years uint)
)
  (let
    (
      (new-id (+ (var-get payment-counter) u1))
    )
    ;; Only contract owner can create agreements
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    ;; Validate payment amount
    (asserts! (> annual-payment u0) err-invalid-amount)
    ;; Validate duration
    (asserts! (and (> duration-years u0) (<= duration-years u20)) err-invalid-amount)
    
    ;; Create agreement
    (map-set protection-agreements
      { agreement-id: new-id }
      {
        wetland-id: wetland-id,
        landowner: landowner,
        activity-types: activity-types,
        annual-payment: annual-payment,
        start-height: stacks-block-height,
        duration-years: duration-years,
        active: true
      }
    )
    
    ;; Update counter
    (var-set payment-counter new-id)
    
    (ok new-id)
  )
)

(define-public (verify-compliance
  (agreement-id uint)
  (verification-period uint)
  (compliance-level uint)
  (drainage-prevented bool)
  (grazing-restricted bool)
  (fire-managed bool)
  (notes (string-ascii 200))
)
  (let
    (
      (agreement (unwrap! (map-get? protection-agreements { agreement-id: agreement-id }) err-not-found))
    )
    ;; Only verifiers can verify compliance
    (asserts! (is-verifier tx-sender) err-unauthorized)
    ;; Validate compliance level
    (asserts! (and (>= compliance-level u1) (<= compliance-level u4)) err-invalid-amount)
    
    ;; Record verification
    (map-set compliance-verifications
      { agreement-id: agreement-id, verification-period: verification-period }
      {
        verified-by: tx-sender,
        compliance-level: compliance-level,
        drainage-prevented: drainage-prevented,
        grazing-restricted: grazing-restricted,
        fire-managed: fire-managed,
        notes: notes,
        verified-at: stacks-block-height
      }
    )
    
    ;; Update landowner compliance score
    (map-set landowner-registrations
      { wetland-id: (get wetland-id agreement), landowner: (get landowner agreement) }
      (merge
        (unwrap! (map-get? landowner-registrations { wetland-id: (get wetland-id agreement), landowner: (get landowner agreement) }) err-not-found)
        { compliance-score: (* compliance-level u25) }
      )
    )
    
    (ok true)
  )
)

(define-public (claim-payment
  (agreement-id uint)
  (period uint)
)
  (let
    (
      (agreement (unwrap! (map-get? protection-agreements { agreement-id: agreement-id }) err-not-found))
      (verification (unwrap! (map-get? compliance-verifications { agreement-id: agreement-id, verification-period: period }) err-not-found))
      (new-payment-id (+ (var-get payment-counter) u1))
      (payment-amount (get annual-payment agreement))
    )
    ;; Only landowner can claim
    (asserts! (is-eq tx-sender (get landowner agreement)) err-unauthorized)
    ;; Check agreement is active
    (asserts! (get active agreement) err-unauthorized)
    ;; Check not already claimed
    (asserts! (not (has-claimed agreement-id period)) err-already-claimed)
    ;; Check contract has sufficient balance
    (asserts! (>= (var-get contract-balance) payment-amount) err-insufficient-funds)
    
    ;; Adjust payment based on compliance
    (let
      (
        (adjusted-payment
          (if (is-eq (get compliance-level verification) compliance-excellent)
            payment-amount
            (if (is-eq (get compliance-level verification) compliance-good)
              (/ (* payment-amount u90) u100)
              (if (is-eq (get compliance-level verification) compliance-satisfactory)
                (/ (* payment-amount u75) u100)
                (/ (* payment-amount u50) u100)
              )
            )
          )
        )
      )
      
      ;; Record payment
      (map-set payment-records
        { payment-id: new-payment-id }
        {
          agreement-id: agreement-id,
          recipient: tx-sender,
          amount: adjusted-payment,
          payment-period: period,
          disbursed-at: stacks-block-height,
          compliance-level: (get compliance-level verification)
        }
      )
      
      ;; Mark as claimed
      (map-set payment-claims
        { agreement-id: agreement-id, period: period }
        { claimed: true, claimed-at: stacks-block-height }
      )
      
      ;; Update landowner total
      (map-set landowner-total-received
        { landowner: tx-sender }
        { total-amount: (+ (get-landowner-total tx-sender) adjusted-payment) }
      )
      
      ;; Update counters
      (var-set payment-counter new-payment-id)
      (var-set total-disbursed (+ (var-get total-disbursed) adjusted-payment))
      (var-set contract-balance (- (var-get contract-balance) adjusted-payment))
      
      (ok adjusted-payment)
    )
  )
)

(define-public (fund-contract (amount uint))
  (begin
    ;; Anyone can fund the contract
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Update balance
    (var-set contract-balance (+ (var-get contract-balance) amount))
    
    (ok true)
  )
)

(define-public (terminate-agreement (agreement-id uint))
  (let
    (
      (agreement (unwrap! (map-get? protection-agreements { agreement-id: agreement-id }) err-not-found))
    )
    ;; Only contract owner can terminate
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Deactivate agreement
    (map-set protection-agreements
      { agreement-id: agreement-id }
      (merge agreement { active: false })
    )
    
    (ok true)
  )
)

(define-public (add-verifier (new-verifier principal))
  (begin
    ;; Only contract owner can add verifiers
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Add verifier
    (map-set authorized-verifiers
      { verifier: new-verifier }
      { authorized: true, added-at: stacks-block-height }
    )
    
    (ok true)
  )
)

(define-public (remove-verifier (verifier principal))
  (begin
    ;; Only contract owner can remove verifiers
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Remove verifier
    (map-set authorized-verifiers
      { verifier: verifier }
      { authorized: false, added-at: stacks-block-height }
    )
    
    (ok true)
  )
)

;; title: protection-payments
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

