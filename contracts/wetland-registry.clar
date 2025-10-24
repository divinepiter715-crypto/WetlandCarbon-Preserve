;; wetland-registry.clar
;; Document wetland type, hydrology patterns, vegetation zones, and degradation status

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-data (err u104))

;; Wetland type classifications
(define-constant wetland-type-peatland u1)
(define-constant wetland-type-marsh u2)
(define-constant wetland-type-bog u3)
(define-constant wetland-type-fen u4)
(define-constant wetland-type-swamp u5)

;; Degradation status levels
(define-constant status-pristine u1)
(define-constant status-minor-degradation u2)
(define-constant status-moderate-degradation u3)
(define-constant status-severe-degradation u4)
(define-constant status-critical u5)

;; Data variables
(define-data-var wetland-counter uint u0)
(define-data-var total-area uint u0)

;; Data maps
(define-map wetlands
  { wetland-id: uint }
  {
    name: (string-ascii 100),
    wetland-type: uint,
    latitude: int,
    longitude: int,
    area-hectares: uint,
    registered-by: principal,
    registration-height: uint,
    degradation-status: uint,
    active: bool
  }
)

(define-map hydrology-patterns
  { wetland-id: uint }
  {
    water-regime: (string-ascii 50),
    seasonal-variation: uint,
    water-source: (string-ascii 50),
    flooding-frequency: uint,
    last-updated: uint
  }
)

(define-map vegetation-zones
  { wetland-id: uint, zone-id: uint }
  {
    dominant-species: (string-ascii 100),
    canopy-cover: uint,
    vegetation-health: uint,
    invasive-presence: bool,
    last-surveyed: uint
  }
)

(define-map wetland-managers
  { wetland-id: uint, manager: principal }
  { authorized: bool, added-at: uint }
)

(define-map manager-wetlands
  { manager: principal }
  { wetland-count: uint }
)

;; Authorization check
(define-private (is-authorized (wetland-id uint) (caller principal))
  (or
    (is-eq caller contract-owner)
    (default-to false
      (get authorized (map-get? wetland-managers { wetland-id: wetland-id, manager: caller }))
    )
  )
)

;; Read-only functions
(define-read-only (get-wetland (wetland-id uint))
  (map-get? wetlands { wetland-id: wetland-id })
)

(define-read-only (get-hydrology (wetland-id uint))
  (map-get? hydrology-patterns { wetland-id: wetland-id })
)

(define-read-only (get-vegetation-zone (wetland-id uint) (zone-id uint))
  (map-get? vegetation-zones { wetland-id: wetland-id, zone-id: zone-id })
)

(define-read-only (get-wetland-count)
  (var-get wetland-counter)
)

(define-read-only (get-total-area)
  (var-get total-area)
)

(define-read-only (is-manager (wetland-id uint) (manager principal))
  (default-to false
    (get authorized (map-get? wetland-managers { wetland-id: wetland-id, manager: manager }))
  )
)

;; Public functions
(define-public (register-wetland
  (name (string-ascii 100))
  (wetland-type uint)
  (latitude int)
  (longitude int)
  (area-hectares uint)
  (degradation-status uint)
)
  (let
    (
      (new-id (+ (var-get wetland-counter) u1))
    )
    ;; Validate wetland type
    (asserts! (and (>= wetland-type u1) (<= wetland-type u5)) err-invalid-data)
    ;; Validate degradation status
    (asserts! (and (>= degradation-status u1) (<= degradation-status u5)) err-invalid-data)
    ;; Validate area
    (asserts! (> area-hectares u0) err-invalid-data)
    
    ;; Store wetland data
    (map-set wetlands
      { wetland-id: new-id }
      {
        name: name,
        wetland-type: wetland-type,
        latitude: latitude,
        longitude: longitude,
        area-hectares: area-hectares,
        registered-by: tx-sender,
        registration-height: stacks-block-height,
        degradation-status: degradation-status,
        active: true
      }
    )
    
    ;; Add registrant as manager
    (map-set wetland-managers
      { wetland-id: new-id, manager: tx-sender }
      { authorized: true, added-at: stacks-block-height }
    )
    
    ;; Update manager count
    (map-set manager-wetlands
      { manager: tx-sender }
      { wetland-count: (+ (default-to u0 (get wetland-count (map-get? manager-wetlands { manager: tx-sender }))) u1) }
    )
    
    ;; Update counters
    (var-set wetland-counter new-id)
    (var-set total-area (+ (var-get total-area) area-hectares))
    
    (ok new-id)
  )
)

(define-public (update-degradation-status (wetland-id uint) (new-status uint))
  (let
    (
      (wetland (unwrap! (map-get? wetlands { wetland-id: wetland-id }) err-not-found))
    )
    ;; Check authorization
    (asserts! (is-authorized wetland-id tx-sender) err-unauthorized)
    ;; Validate status
    (asserts! (and (>= new-status u1) (<= new-status u5)) err-invalid-data)
    
    ;; Update status
    (map-set wetlands
      { wetland-id: wetland-id }
      (merge wetland { degradation-status: new-status })
    )
    
    (ok true)
  )
)

(define-public (set-hydrology-pattern
  (wetland-id uint)
  (water-regime (string-ascii 50))
  (seasonal-variation uint)
  (water-source (string-ascii 50))
  (flooding-frequency uint)
)
  (begin
    ;; Check wetland exists
    (asserts! (is-some (map-get? wetlands { wetland-id: wetland-id })) err-not-found)
    ;; Check authorization
    (asserts! (is-authorized wetland-id tx-sender) err-unauthorized)
    
    ;; Store hydrology data
    (map-set hydrology-patterns
      { wetland-id: wetland-id }
      {
        water-regime: water-regime,
        seasonal-variation: seasonal-variation,
        water-source: water-source,
        flooding-frequency: flooding-frequency,
        last-updated: stacks-block-height
      }
    )
    
    (ok true)
  )
)

(define-public (add-vegetation-zone
  (wetland-id uint)
  (zone-id uint)
  (dominant-species (string-ascii 100))
  (canopy-cover uint)
  (vegetation-health uint)
  (invasive-presence bool)
)
  (begin
    ;; Check wetland exists
    (asserts! (is-some (map-get? wetlands { wetland-id: wetland-id })) err-not-found)
    ;; Check authorization
    (asserts! (is-authorized wetland-id tx-sender) err-unauthorized)
    ;; Validate percentages
    (asserts! (<= canopy-cover u100) err-invalid-data)
    (asserts! (and (>= vegetation-health u1) (<= vegetation-health u5)) err-invalid-data)
    
    ;; Store vegetation zone data
    (map-set vegetation-zones
      { wetland-id: wetland-id, zone-id: zone-id }
      {
        dominant-species: dominant-species,
        canopy-cover: canopy-cover,
        vegetation-health: vegetation-health,
        invasive-presence: invasive-presence,
        last-surveyed: stacks-block-height
      }
    )
    
    (ok true)
  )
)

(define-public (add-manager (wetland-id uint) (new-manager principal))
  (let
    (
      (wetland (unwrap! (map-get? wetlands { wetland-id: wetland-id }) err-not-found))
    )
    ;; Only wetland registrant or contract owner can add managers
    (asserts! (or (is-eq tx-sender (get registered-by wetland)) (is-eq tx-sender contract-owner)) err-unauthorized)
    
    ;; Add manager
    (map-set wetland-managers
      { wetland-id: wetland-id, manager: new-manager }
      { authorized: true, added-at: stacks-block-height }
    )
    
    ;; Update manager count
    (map-set manager-wetlands
      { manager: new-manager }
      { wetland-count: (+ (default-to u0 (get wetland-count (map-get? manager-wetlands { manager: new-manager }))) u1) }
    )
    
    (ok true)
  )
)

(define-public (deactivate-wetland (wetland-id uint))
  (let
    (
      (wetland (unwrap! (map-get? wetlands { wetland-id: wetland-id }) err-not-found))
    )
    ;; Only contract owner can deactivate
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Deactivate wetland
    (map-set wetlands
      { wetland-id: wetland-id }
      (merge wetland { active: false })
    )
    
    (ok true)
  )
)

;; title: wetland-registry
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

