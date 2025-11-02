;; Inspection Tracker Smart Contract
;; Record inspection results, track violations, monitor corrective actions, publish safety ratings, and ensure compliance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-data (err u104))
(define-constant err-inspection-finalized (err u105))
(define-constant err-not-corrected (err u106))

;; Data Variables
(define-data-var establishment-counter uint u0)
(define-data-var inspection-counter uint u0)
(define-data-var violation-counter uint u0)
(define-data-var action-counter uint u0)

;; Status constants
(define-constant status-active "active")
(define-constant status-suspended "suspended")
(define-constant status-closed "closed")
(define-constant inspection-pass "pass")
(define-constant inspection-fail "fail")
(define-constant inspection-conditional "conditional")
(define-constant severity-critical "critical")
(define-constant severity-major "major")
(define-constant severity-minor "minor")

;; Data Maps

;; Establishments
(define-map establishments
  { establishment-id: uint }
  {
    name: (string-utf8 128),
    owner: principal,
    license-id: (string-ascii 32),
    address: (string-utf8 256),
    registration-date: uint,
    status: (string-ascii 20),
    safety-rating: uint,
    last-inspection: uint
  }
)

;; License to establishment mapping
(define-map license-establishments
  { license-id: (string-ascii 32) }
  { establishment-id: uint }
)

;; Inspections
(define-map inspections
  { inspection-id: uint }
  {
    establishment-id: uint,
    inspector: principal,
    inspection-date: uint,
    inspection-type: (string-ascii 20),
    result: (string-ascii 20),
    violations-count: uint,
    notes: (string-utf8 512),
    finalized: bool
  }
)

;; Establishment inspection history
(define-map establishment-inspections
  { establishment-id: uint, inspection-number: uint }
  { inspection-id: uint }
)

;; Inspection count per establishment
(define-map establishment-inspection-count
  { establishment-id: uint }
  { count: uint }
)

;; Violations
(define-map violations
  { violation-id: uint }
  {
    inspection-id: uint,
    code-section: (string-ascii 10),
    severity: (string-ascii 10),
    description: (string-utf8 512),
    evidence-hash: (string-ascii 64),
    corrected: bool,
    correction-verified: bool
  }
)

;; Inspection violations
(define-map inspection-violations
  { inspection-id: uint, violation-number: uint }
  { violation-id: uint }
)

;; Corrective actions
(define-map corrective-actions
  { action-id: uint }
  {
    violation-id: uint,
    required-action: (string-utf8 512),
    deadline: uint,
    completed: bool,
    verified-by: (optional principal),
    verification-date: uint,
    completion-notes: (string-utf8 256)
  }
)

;; Violation to action mapping
(define-map violation-actions
  { violation-id: uint }
  { action-id: uint }
)

;; Health inspectors
(define-map inspectors
  { inspector: principal }
  {
    authorized: bool,
    name: (string-utf8 128),
    badge-number: (string-ascii 20)
  }
)

;; Initialize contract owner as inspector
(map-set inspectors
  { inspector: contract-owner }
  { authorized: true, name: u"Contract Owner", badge-number: "ADMIN-001" }
)

;; Private Functions

(define-private (is-inspector (user principal))
  (default-to false (get authorized (map-get? inspectors { inspector: user })))
)

(define-private (is-establishment-owner (establishment-id uint) (user principal))
  (match (map-get? establishments { establishment-id: establishment-id })
    establishment (is-eq (get owner establishment) user)
    false
  )
)

(define-private (calculate-safety-rating (critical uint) (major uint) (minor uint))
  (let
    (
      (deductions (+ (* critical u20) (* major u10) (* minor u3)))
      (rating (if (> deductions u100) u0 (- u100 deductions)))
    )
    rating
  )
)

;; Public Functions

;; Manage inspectors
(define-public (add-inspector (inspector principal) (name (string-utf8 128)) (badge-number (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set inspectors
      { inspector: inspector }
      { authorized: true, name: name, badge-number: badge-number }
    ))
  )
)

(define-public (remove-inspector (inspector principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? inspectors { inspector: inspector })
      existing (ok (map-set inspectors
        { inspector: inspector }
        (merge existing { authorized: false })
      ))
      err-not-found
    )
  )
)

;; Register establishment
(define-public (register-establishment
    (name (string-utf8 128))
    (license-id (string-ascii 32))
    (address (string-utf8 256))
  )
  (let
    (
      (establishment-id (+ (var-get establishment-counter) u1))
    )
    (asserts! (is-none (map-get? license-establishments { license-id: license-id })) err-already-exists)
    (map-set establishments
      { establishment-id: establishment-id }
      {
        name: name,
        owner: tx-sender,
        license-id: license-id,
        address: address,
        registration-date: block-height,
        status: status-active,
        safety-rating: u100,
        last-inspection: u0
      }
    )
    (map-set license-establishments
      { license-id: license-id }
      { establishment-id: establishment-id }
    )
    (map-set establishment-inspection-count
      { establishment-id: establishment-id }
      { count: u0 }
    )
    (var-set establishment-counter establishment-id)
    (ok establishment-id)
  )
)

;; Conduct inspection
(define-public (conduct-inspection
    (establishment-id uint)
    (inspection-type (string-ascii 20))
    (notes (string-utf8 512))
  )
  (let
    (
      (inspection-id (+ (var-get inspection-counter) u1))
      (establishment (unwrap! (map-get? establishments { establishment-id: establishment-id }) err-not-found))
      (inspection-count (default-to { count: u0 } (map-get? establishment-inspection-count { establishment-id: establishment-id })))
      (next-inspection-number (+ (get count inspection-count) u1))
    )
    (asserts! (is-inspector tx-sender) err-unauthorized)
    (map-set inspections
      { inspection-id: inspection-id }
      {
        establishment-id: establishment-id,
        inspector: tx-sender,
        inspection-date: block-height,
        inspection-type: inspection-type,
        result: inspection-pass,
        violations-count: u0,
        notes: notes,
        finalized: false
      }
    )
    (map-set establishment-inspections
      { establishment-id: establishment-id, inspection-number: next-inspection-number }
      { inspection-id: inspection-id }
    )
    (map-set establishment-inspection-count
      { establishment-id: establishment-id }
      { count: next-inspection-number }
    )
    (map-set establishments
      { establishment-id: establishment-id }
      (merge establishment { last-inspection: block-height })
    )
    (var-set inspection-counter inspection-id)
    (ok inspection-id)
  )
)

;; Record violation
(define-public (record-violation
    (inspection-id uint)
    (code-section (string-ascii 10))
    (severity (string-ascii 10))
    (description (string-utf8 512))
    (evidence-hash (string-ascii 64))
  )
  (let
    (
      (violation-id (+ (var-get violation-counter) u1))
      (inspection (unwrap! (map-get? inspections { inspection-id: inspection-id }) err-not-found))
      (current-violations (get violations-count inspection))
    )
    (asserts! (is-inspector tx-sender) err-unauthorized)
    (asserts! (not (get finalized inspection)) err-inspection-finalized)
    (map-set violations
      { violation-id: violation-id }
      {
        inspection-id: inspection-id,
        code-section: code-section,
        severity: severity,
        description: description,
        evidence-hash: evidence-hash,
        corrected: false,
        correction-verified: false
      }
    )
    (map-set inspection-violations
      { inspection-id: inspection-id, violation-number: (+ current-violations u1) }
      { violation-id: violation-id }
    )
    (map-set inspections
      { inspection-id: inspection-id }
      (merge inspection { violations-count: (+ current-violations u1) })
    )
    (var-set violation-counter violation-id)
    (ok violation-id)
  )
)

;; Assign corrective action
(define-public (assign-corrective-action
    (violation-id uint)
    (required-action (string-utf8 512))
    (deadline uint)
  )
  (let
    (
      (action-id (+ (var-get action-counter) u1))
      (violation (unwrap! (map-get? violations { violation-id: violation-id }) err-not-found))
    )
    (asserts! (is-inspector tx-sender) err-unauthorized)
    (map-set corrective-actions
      { action-id: action-id }
      {
        violation-id: violation-id,
        required-action: required-action,
        deadline: deadline,
        completed: false,
        verified-by: none,
        verification-date: u0,
        completion-notes: u""
      }
    )
    (map-set violation-actions
      { violation-id: violation-id }
      { action-id: action-id }
    )
    (var-set action-counter action-id)
    (ok action-id)
  )
)

;; Verify correction
(define-public (verify-correction (action-id uint) (completion-notes (string-utf8 256)))
  (let
    (
      (action (unwrap! (map-get? corrective-actions { action-id: action-id }) err-not-found))
      (violation-id (get violation-id action))
      (violation (unwrap! (map-get? violations { violation-id: violation-id }) err-not-found))
    )
    (asserts! (is-inspector tx-sender) err-unauthorized)
    (map-set corrective-actions
      { action-id: action-id }
      (merge action {
        completed: true,
        verified-by: (some tx-sender),
        verification-date: block-height,
        completion-notes: completion-notes
      })
    )
    (map-set violations
      { violation-id: violation-id }
      (merge violation {
        corrected: true,
        correction-verified: true
      })
    )
    (ok true)
  )
)

;; Finalize inspection and update rating
(define-public (finalize-inspection (inspection-id uint))
  (let
    (
      (inspection (unwrap! (map-get? inspections { inspection-id: inspection-id }) err-not-found))
      (establishment-id (get establishment-id inspection))
      (establishment (unwrap! (map-get? establishments { establishment-id: establishment-id }) err-not-found))
      (violations-count (get violations-count inspection))
      ;; Simplified rating calculation
      (new-rating (if (is-eq violations-count u0) u100 (if (> violations-count u5) u60 u80)))
      (result (if (is-eq violations-count u0) inspection-pass
                (if (> violations-count u3) inspection-fail inspection-conditional)))
    )
    (asserts! (is-inspector tx-sender) err-unauthorized)
    (asserts! (not (get finalized inspection)) err-inspection-finalized)
    (map-set inspections
      { inspection-id: inspection-id }
      (merge inspection {
        finalized: true,
        result: result
      })
    )
    (map-set establishments
      { establishment-id: establishment-id }
      (merge establishment { safety-rating: new-rating })
    )
    (ok new-rating)
  )
)

;; Update establishment status
(define-public (update-establishment-status (establishment-id uint) (new-status (string-ascii 20)))
  (let
    (
      (establishment (unwrap! (map-get? establishments { establishment-id: establishment-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set establishments
      { establishment-id: establishment-id }
      (merge establishment { status: new-status })
    )
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-establishment (establishment-id uint))
  (map-get? establishments { establishment-id: establishment-id })
)

(define-read-only (get-establishment-by-license (license-id (string-ascii 32)))
  (match (map-get? license-establishments { license-id: license-id })
    mapping (get-establishment (get establishment-id mapping))
    none
  )
)

(define-read-only (get-inspection (inspection-id uint))
  (map-get? inspections { inspection-id: inspection-id })
)

(define-read-only (get-establishment-inspection (establishment-id uint) (inspection-number uint))
  (map-get? establishment-inspections { establishment-id: establishment-id, inspection-number: inspection-number })
)

(define-read-only (get-establishment-inspection-count (establishment-id uint))
  (map-get? establishment-inspection-count { establishment-id: establishment-id })
)

(define-read-only (get-violation (violation-id uint))
  (map-get? violations { violation-id: violation-id })
)

(define-read-only (get-inspection-violation (inspection-id uint) (violation-number uint))
  (map-get? inspection-violations { inspection-id: inspection-id, violation-number: violation-number })
)

(define-read-only (get-corrective-action (action-id uint))
  (map-get? corrective-actions { action-id: action-id })
)

(define-read-only (get-violation-action (violation-id uint))
  (map-get? violation-actions { violation-id: violation-id })
)

(define-read-only (is-authorized-inspector (inspector principal))
  (is-inspector inspector)
)

(define-read-only (get-establishment-count)
  (var-get establishment-counter)
)

(define-read-only (get-inspection-count)
  (var-get inspection-counter)
)

(define-read-only (get-violation-count)
  (var-get violation-counter)
)


;; title: inspection-tracker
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

