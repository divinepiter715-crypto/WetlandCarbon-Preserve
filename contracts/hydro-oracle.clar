;; hydro-oracle.clar
;; Water level sensors, methane flux monitors, and peat depth measurements

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-unauthorized (err u202))
(define-constant err-invalid-reading (err u203))
(define-constant err-sensor-inactive (err u204))

;; Sensor type constants
(define-constant sensor-type-water-level u1)
(define-constant sensor-type-methane-flux u2)
(define-constant sensor-type-peat-depth u3)
(define-constant sensor-type-temperature u4)
(define-constant sensor-type-ph u5)

;; Data variables
(define-data-var sensor-counter uint u0)
(define-data-var reading-counter uint u0)
(define-data-var oracle-operators (list 10 principal) (list))

;; Data maps
(define-map sensors
  { sensor-id: uint }
  {
    wetland-id: uint,
    sensor-type: uint,
    location-name: (string-ascii 100),
    latitude: int,
    longitude: int,
    installed-by: principal,
    installation-height: uint,
    active: bool,
    last-maintenance: uint
  }
)

(define-map sensor-readings
  { reading-id: uint }
  {
    sensor-id: uint,
    value: int,
    unit: (string-ascii 20),
    recorded-at: uint,
    recorded-by: principal,
    quality-flag: uint
  }
)

(define-map latest-readings
  { sensor-id: uint }
  { reading-id: uint, value: int, timestamp: uint }
)

(define-map water-level-history
  { sensor-id: uint, timestamp: uint }
  { level-cm: int, trend: int }
)

(define-map methane-flux-data
  { sensor-id: uint, timestamp: uint }
  { flux-mg-per-m2: uint, temperature: int }
)

(define-map peat-depth-measurements
  { sensor-id: uint, timestamp: uint }
  { depth-cm: uint, carbon-content: uint }
)

(define-map authorized-operators
  { operator: principal }
  { authorized: bool, added-at: uint }
)

;; Private functions
(define-private (is-operator (caller principal))
  (or
    (is-eq caller contract-owner)
    (default-to false (get authorized (map-get? authorized-operators { operator: caller })))
  )
)

;; Read-only functions
(define-read-only (get-sensor (sensor-id uint))
  (map-get? sensors { sensor-id: sensor-id })
)

(define-read-only (get-reading (reading-id uint))
  (map-get? sensor-readings { reading-id: reading-id })
)

(define-read-only (get-latest-reading (sensor-id uint))
  (map-get? latest-readings { sensor-id: sensor-id })
)

(define-read-only (get-water-level (sensor-id uint) (timestamp uint))
  (map-get? water-level-history { sensor-id: sensor-id, timestamp: timestamp })
)

(define-read-only (get-methane-flux (sensor-id uint) (timestamp uint))
  (map-get? methane-flux-data { sensor-id: sensor-id, timestamp: timestamp })
)

(define-read-only (get-peat-depth (sensor-id uint) (timestamp uint))
  (map-get? peat-depth-measurements { sensor-id: sensor-id, timestamp: timestamp })
)

(define-read-only (get-sensor-count)
  (var-get sensor-counter)
)

(define-read-only (get-reading-count)
  (var-get reading-counter)
)

(define-read-only (is-authorized-operator (operator principal))
  (default-to false (get authorized (map-get? authorized-operators { operator: operator })))
)

;; Public functions
(define-public (register-sensor
  (wetland-id uint)
  (sensor-type uint)
  (location-name (string-ascii 100))
  (latitude int)
  (longitude int)
)
  (let
    (
      (new-id (+ (var-get sensor-counter) u1))
    )
    ;; Validate sensor type
    (asserts! (and (>= sensor-type u1) (<= sensor-type u5)) err-invalid-reading)
    ;; Only operators can register sensors
    (asserts! (is-operator tx-sender) err-unauthorized)
    
    ;; Store sensor data
    (map-set sensors
      { sensor-id: new-id }
      {
        wetland-id: wetland-id,
        sensor-type: sensor-type,
        location-name: location-name,
        latitude: latitude,
        longitude: longitude,
        installed-by: tx-sender,
        installation-height: stacks-block-height,
        active: true,
        last-maintenance: stacks-block-height
      }
    )
    
    ;; Update counter
    (var-set sensor-counter new-id)
    
    (ok new-id)
  )
)

(define-public (record-reading
  (sensor-id uint)
  (value int)
  (unit (string-ascii 20))
  (quality-flag uint)
)
  (let
    (
      (sensor (unwrap! (map-get? sensors { sensor-id: sensor-id }) err-not-found))
      (new-reading-id (+ (var-get reading-counter) u1))
    )
    ;; Check sensor is active
    (asserts! (get active sensor) err-sensor-inactive)
    ;; Only operators can record readings
    (asserts! (is-operator tx-sender) err-unauthorized)
    ;; Validate quality flag (1-5)
    (asserts! (and (>= quality-flag u1) (<= quality-flag u5)) err-invalid-reading)
    
    ;; Store reading
    (map-set sensor-readings
      { reading-id: new-reading-id }
      {
        sensor-id: sensor-id,
        value: value,
        unit: unit,
        recorded-at: stacks-block-height,
        recorded-by: tx-sender,
        quality-flag: quality-flag
      }
    )
    
    ;; Update latest reading
    (map-set latest-readings
      { sensor-id: sensor-id }
      { reading-id: new-reading-id, value: value, timestamp: stacks-block-height }
    )
    
    ;; Update counter
    (var-set reading-counter new-reading-id)
    
    (ok new-reading-id)
  )
)

(define-public (record-water-level
  (sensor-id uint)
  (level-cm int)
  (trend int)
)
  (let
    (
      (sensor (unwrap! (map-get? sensors { sensor-id: sensor-id }) err-not-found))
    )
    ;; Verify sensor type
    (asserts! (is-eq (get sensor-type sensor) sensor-type-water-level) err-invalid-reading)
    ;; Check sensor is active
    (asserts! (get active sensor) err-sensor-inactive)
    ;; Only operators can record
    (asserts! (is-operator tx-sender) err-unauthorized)
    
    ;; Store water level data
    (map-set water-level-history
      { sensor-id: sensor-id, timestamp: stacks-block-height }
      { level-cm: level-cm, trend: trend }
    )
    
    (ok true)
  )
)

(define-public (record-methane-flux
  (sensor-id uint)
  (flux-mg-per-m2 uint)
  (temperature int)
)
  (let
    (
      (sensor (unwrap! (map-get? sensors { sensor-id: sensor-id }) err-not-found))
    )
    ;; Verify sensor type
    (asserts! (is-eq (get sensor-type sensor) sensor-type-methane-flux) err-invalid-reading)
    ;; Check sensor is active
    (asserts! (get active sensor) err-sensor-inactive)
    ;; Only operators can record
    (asserts! (is-operator tx-sender) err-unauthorized)
    
    ;; Store methane flux data
    (map-set methane-flux-data
      { sensor-id: sensor-id, timestamp: stacks-block-height }
      { flux-mg-per-m2: flux-mg-per-m2, temperature: temperature }
    )
    
    (ok true)
  )
)

(define-public (record-peat-depth
  (sensor-id uint)
  (depth-cm uint)
  (carbon-content uint)
)
  (let
    (
      (sensor (unwrap! (map-get? sensors { sensor-id: sensor-id }) err-not-found))
    )
    ;; Verify sensor type
    (asserts! (is-eq (get sensor-type sensor) sensor-type-peat-depth) err-invalid-reading)
    ;; Check sensor is active
    (asserts! (get active sensor) err-sensor-inactive)
    ;; Only operators can record
    (asserts! (is-operator tx-sender) err-unauthorized)
    ;; Validate carbon content percentage
    (asserts! (<= carbon-content u100) err-invalid-reading)
    
    ;; Store peat depth data
    (map-set peat-depth-measurements
      { sensor-id: sensor-id, timestamp: stacks-block-height }
      { depth-cm: depth-cm, carbon-content: carbon-content }
    )
    
    (ok true)
  )
)

(define-public (update-sensor-maintenance (sensor-id uint))
  (let
    (
      (sensor (unwrap! (map-get? sensors { sensor-id: sensor-id }) err-not-found))
    )
    ;; Only operators can update maintenance
    (asserts! (is-operator tx-sender) err-unauthorized)
    
    ;; Update maintenance timestamp
    (map-set sensors
      { sensor-id: sensor-id }
      (merge sensor { last-maintenance: stacks-block-height })
    )
    
    (ok true)
  )
)

(define-public (deactivate-sensor (sensor-id uint))
  (let
    (
      (sensor (unwrap! (map-get? sensors { sensor-id: sensor-id }) err-not-found))
    )
    ;; Only operators can deactivate
    (asserts! (is-operator tx-sender) err-unauthorized)
    
    ;; Deactivate sensor
    (map-set sensors
      { sensor-id: sensor-id }
      (merge sensor { active: false })
    )
    
    (ok true)
  )
)

(define-public (reactivate-sensor (sensor-id uint))
  (let
    (
      (sensor (unwrap! (map-get? sensors { sensor-id: sensor-id }) err-not-found))
    )
    ;; Only operators can reactivate
    (asserts! (is-operator tx-sender) err-unauthorized)
    
    ;; Reactivate sensor
    (map-set sensors
      { sensor-id: sensor-id }
      (merge sensor { active: true, last-maintenance: stacks-block-height })
    )
    
    (ok true)
  )
)

(define-public (add-operator (new-operator principal))
  (begin
    ;; Only contract owner can add operators
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Add operator
    (map-set authorized-operators
      { operator: new-operator }
      { authorized: true, added-at: stacks-block-height }
    )
    
    (ok true)
  )
)

(define-public (remove-operator (operator principal))
  (begin
    ;; Only contract owner can remove operators
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Remove operator
    (map-set authorized-operators
      { operator: operator }
      { authorized: false, added-at: stacks-block-height }
    )
    
    (ok true)
  )
)

;; title: hydro-oracle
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

