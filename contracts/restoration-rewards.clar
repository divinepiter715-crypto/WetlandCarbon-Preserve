;; restoration-rewards.clar
;; Tokenize rewetting projects, invasive cattail removal, and hydrological restoration

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u500))
(define-constant err-not-found (err u501))
(define-constant err-unauthorized (err u502))
(define-constant err-invalid-project (err u503))
(define-constant err-milestone-incomplete (err u504))
(define-constant err-already-rewarded (err u505))

;; Project types
(define-constant project-rewetting u1)
(define-constant project-cattail-removal u2)
(define-constant project-hydro-restoration u3)
(define-constant project-species-reintroduction u4)
(define-constant project-community-engagement u5)

;; Milestone status
(define-constant status-planned u1)
(define-constant status-in-progress u2)
(define-constant status-completed u3)
(define-constant status-verified u4)

;; Data variables
(define-data-var project-counter uint u0)
(define-data-var milestone-counter uint u0)
(define-data-var reward-counter uint u0)
(define-data-var total-rewards-distributed uint u0)

;; Data maps
(define-map restoration-projects
  { project-id: uint }
  {
    wetland-id: uint,
    project-type: uint,
    project-name: (string-ascii 100),
    coordinator: principal,
    start-height: uint,
    target-completion: uint,
    total-budget: uint,
    active: bool
  }
)

(define-map project-milestones
  { project-id: uint, milestone-id: uint }
  {
    description: (string-ascii 200),
    reward-amount: uint,
    target-height: uint,
    status: uint,
    completion-evidence: (string-ascii 200),
    completed-at: uint
  }
)

(define-map rewetting-data
  { project-id: uint }
  {
    area-hectares: uint,
    water-level-increase-cm: uint,
    hydrology-restored: bool,
    vegetation-recovery: uint,
    last-updated: uint
  }
)

(define-map cattail-removal-data
  { project-id: uint }
  {
    area-cleared-hectares: uint,
    biomass-removed-tons: uint,
    native-species-planted: uint,
    regrowth-prevention: bool,
    last-updated: uint
  }
)

(define-map hydro-restoration-data
  { project-id: uint }
  {
    channels-restored: uint,
    flow-rate-improvement: uint,
    connectivity-score: uint,
    sediment-managed: bool,
    last-updated: uint
  }
)

(define-map reward-tokens
  { reward-id: uint }
  {
    project-id: uint,
    milestone-id: uint,
    recipient: principal,
    amount: uint,
    issued-at: uint,
    project-type: uint
  }
)

(define-map participant-rewards
  { participant: principal }
  { total-earned: uint, projects-contributed: uint }
)

(define-map milestone-verifications
  { project-id: uint, milestone-id: uint, verifier: principal }
  { verified: bool, verified-at: uint, notes: (string-ascii 200) }
)

(define-map authorized-coordinators
  { coordinator: principal }
  { authorized: bool, added-at: uint }
)

;; Private functions
(define-private (is-coordinator (caller principal))
  (or
    (is-eq caller contract-owner)
    (default-to false (get authorized (map-get? authorized-coordinators { coordinator: caller })))
  )
)

;; Read-only functions
(define-read-only (get-project (project-id uint))
  (map-get? restoration-projects { project-id: project-id })
)

(define-read-only (get-milestone (project-id uint) (milestone-id uint))
  (map-get? project-milestones { project-id: project-id, milestone-id: milestone-id })
)

(define-read-only (get-rewetting-data (project-id uint))
  (map-get? rewetting-data { project-id: project-id })
)

(define-read-only (get-cattail-removal-data (project-id uint))
  (map-get? cattail-removal-data { project-id: project-id })
)

(define-read-only (get-hydro-restoration-data (project-id uint))
  (map-get? hydro-restoration-data { project-id: project-id })
)

(define-read-only (get-reward (reward-id uint))
  (map-get? reward-tokens { reward-id: reward-id })
)

(define-read-only (get-participant-stats (participant principal))
  (map-get? participant-rewards { participant: participant })
)

(define-read-only (get-total-rewards-distributed)
  (var-get total-rewards-distributed)
)

(define-read-only (is-authorized-coordinator (coordinator principal))
  (default-to false (get authorized (map-get? authorized-coordinators { coordinator: coordinator })))
)

;; Public functions
(define-public (create-restoration-project
  (wetland-id uint)
  (project-type uint)
  (project-name (string-ascii 100))
  (target-completion uint)
  (total-budget uint)
)
  (let
    (
      (new-id (+ (var-get project-counter) u1))
    )
    ;; Only coordinators can create projects
    (asserts! (is-coordinator tx-sender) err-unauthorized)
    ;; Validate project type
    (asserts! (and (>= project-type u1) (<= project-type u5)) err-invalid-project)
    
    ;; Create project
    (map-set restoration-projects
      { project-id: new-id }
      {
        wetland-id: wetland-id,
        project-type: project-type,
        project-name: project-name,
        coordinator: tx-sender,
        start-height: stacks-block-height,
        target-completion: target-completion,
        total-budget: total-budget,
        active: true
      }
    )
    
    ;; Update counter
    (var-set project-counter new-id)
    
    (ok new-id)
  )
)

(define-public (add-milestone
  (project-id uint)
  (milestone-id uint)
  (description (string-ascii 200))
  (reward-amount uint)
  (target-height uint)
)
  (let
    (
      (project (unwrap! (map-get? restoration-projects { project-id: project-id }) err-not-found))
    )
    ;; Only project coordinator can add milestones
    (asserts! (is-eq tx-sender (get coordinator project)) err-unauthorized)
    
    ;; Create milestone
    (map-set project-milestones
      { project-id: project-id, milestone-id: milestone-id }
      {
        description: description,
        reward-amount: reward-amount,
        target-height: target-height,
        status: status-planned,
        completion-evidence: "",
        completed-at: u0
      }
    )
    
    ;; Update counter
    (var-set milestone-counter (+ (var-get milestone-counter) u1))
    
    (ok true)
  )
)

(define-public (update-milestone-status
  (project-id uint)
  (milestone-id uint)
  (new-status uint)
  (evidence (string-ascii 200))
)
  (let
    (
      (project (unwrap! (map-get? restoration-projects { project-id: project-id }) err-not-found))
      (milestone (unwrap! (map-get? project-milestones { project-id: project-id, milestone-id: milestone-id }) err-not-found))
    )
    ;; Only project coordinator can update
    (asserts! (is-eq tx-sender (get coordinator project)) err-unauthorized)
    ;; Validate status
    (asserts! (and (>= new-status u1) (<= new-status u4)) err-invalid-project)
    
    ;; Update milestone
    (map-set project-milestones
      { project-id: project-id, milestone-id: milestone-id }
      (merge milestone
        {
          status: new-status,
          completion-evidence: evidence,
          completed-at: (if (is-eq new-status status-completed) stacks-block-height u0)
        }
      )
    )
    
    (ok true)
  )
)

(define-public (record-rewetting-progress
  (project-id uint)
  (area-hectares uint)
  (water-level-increase-cm uint)
  (hydrology-restored bool)
  (vegetation-recovery uint)
)
  (let
    (
      (project (unwrap! (map-get? restoration-projects { project-id: project-id }) err-not-found))
    )
    ;; Verify project type
    (asserts! (is-eq (get project-type project) project-rewetting) err-invalid-project)
    ;; Only coordinator can record
    (asserts! (is-eq tx-sender (get coordinator project)) err-unauthorized)
    
    ;; Record data
    (map-set rewetting-data
      { project-id: project-id }
      {
        area-hectares: area-hectares,
        water-level-increase-cm: water-level-increase-cm,
        hydrology-restored: hydrology-restored,
        vegetation-recovery: vegetation-recovery,
        last-updated: stacks-block-height
      }
    )
    
    (ok true)
  )
)

(define-public (record-cattail-removal
  (project-id uint)
  (area-cleared-hectares uint)
  (biomass-removed-tons uint)
  (native-species-planted uint)
  (regrowth-prevention bool)
)
  (let
    (
      (project (unwrap! (map-get? restoration-projects { project-id: project-id }) err-not-found))
    )
    ;; Verify project type
    (asserts! (is-eq (get project-type project) project-cattail-removal) err-invalid-project)
    ;; Only coordinator can record
    (asserts! (is-eq tx-sender (get coordinator project)) err-unauthorized)
    
    ;; Record data
    (map-set cattail-removal-data
      { project-id: project-id }
      {
        area-cleared-hectares: area-cleared-hectares,
        biomass-removed-tons: biomass-removed-tons,
        native-species-planted: native-species-planted,
        regrowth-prevention: regrowth-prevention,
        last-updated: stacks-block-height
      }
    )
    
    (ok true)
  )
)

(define-public (record-hydro-restoration
  (project-id uint)
  (channels-restored uint)
  (flow-rate-improvement uint)
  (connectivity-score uint)
  (sediment-managed bool)
)
  (let
    (
      (project (unwrap! (map-get? restoration-projects { project-id: project-id }) err-not-found))
    )
    ;; Verify project type
    (asserts! (is-eq (get project-type project) project-hydro-restoration) err-invalid-project)
    ;; Only coordinator can record
    (asserts! (is-eq tx-sender (get coordinator project)) err-unauthorized)
    
    ;; Record data
    (map-set hydro-restoration-data
      { project-id: project-id }
      {
        channels-restored: channels-restored,
        flow-rate-improvement: flow-rate-improvement,
        connectivity-score: connectivity-score,
        sediment-managed: sediment-managed,
        last-updated: stacks-block-height
      }
    )
    
    (ok true)
  )
)

(define-public (verify-and-reward-milestone
  (project-id uint)
  (milestone-id uint)
  (recipient principal)
  (notes (string-ascii 200))
)
  (let
    (
      (project (unwrap! (map-get? restoration-projects { project-id: project-id }) err-not-found))
      (milestone (unwrap! (map-get? project-milestones { project-id: project-id, milestone-id: milestone-id }) err-not-found))
      (new-reward-id (+ (var-get reward-counter) u1))
    )
    ;; Only contract owner or coordinators can verify and reward
    (asserts! (is-coordinator tx-sender) err-unauthorized)
    ;; Milestone must be completed
    (asserts! (is-eq (get status milestone) status-completed) err-milestone-incomplete)
    
    ;; Record verification
    (map-set milestone-verifications
      { project-id: project-id, milestone-id: milestone-id, verifier: tx-sender }
      { verified: true, verified-at: stacks-block-height, notes: notes }
    )
    
    ;; Update milestone to verified
    (map-set project-milestones
      { project-id: project-id, milestone-id: milestone-id }
      (merge milestone { status: status-verified })
    )
    
    ;; Issue reward token
    (map-set reward-tokens
      { reward-id: new-reward-id }
      {
        project-id: project-id,
        milestone-id: milestone-id,
        recipient: recipient,
        amount: (get reward-amount milestone),
        issued-at: stacks-block-height,
        project-type: (get project-type project)
      }
    )
    
    ;; Update participant stats
    (let
      (
        (current-stats (default-to
          { total-earned: u0, projects-contributed: u0 }
          (map-get? participant-rewards { participant: recipient })
        ))
      )
      (map-set participant-rewards
        { participant: recipient }
        {
          total-earned: (+ (get total-earned current-stats) (get reward-amount milestone)),
          projects-contributed: (+ (get projects-contributed current-stats) u1)
        }
      )
    )
    
    ;; Update counters
    (var-set reward-counter new-reward-id)
    (var-set total-rewards-distributed
      (+ (var-get total-rewards-distributed) (get reward-amount milestone))
    )
    
    (ok new-reward-id)
  )
)

(define-public (add-coordinator (new-coordinator principal))
  (begin
    ;; Only contract owner can add coordinators
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Add coordinator
    (map-set authorized-coordinators
      { coordinator: new-coordinator }
      { authorized: true, added-at: stacks-block-height }
    )
    
    (ok true)
  )
)

(define-public (remove-coordinator (coordinator principal))
  (begin
    ;; Only contract owner can remove coordinators
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Remove coordinator
    (map-set authorized-coordinators
      { coordinator: coordinator }
      { authorized: false, added-at: stacks-block-height }
    )
    
    (ok true)
  )
)

(define-public (deactivate-project (project-id uint))
  (let
    (
      (project (unwrap! (map-get? restoration-projects { project-id: project-id }) err-not-found))
    )
    ;; Only contract owner can deactivate
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Deactivate project
    (map-set restoration-projects
      { project-id: project-id }
      (merge project { active: false })
    )
    
    (ok true)
  )
)

;; title: restoration-rewards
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

