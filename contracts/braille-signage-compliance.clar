;; Braille Signage Compliance Contract
;; Ensures public buildings have proper tactile signage for visually impaired visitors

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-SIGN-EXISTS (err u300))
(define-constant ERR-SIGN-NOT-FOUND (err u301))
(define-constant ERR-BUILDING-NOT-FOUND (err u302))
(define-constant ERR-INVALID-COORDINATES (err u100))
(define-constant ERR-INVALID-TEXT (err u101))

;; Data Variables
(define-data-var next-sign-id uint u1)
(define-data-var next-building-id uint u1)
(define-data-var next-inspection-id uint u1)

;; Data Maps
(define-map braille-signs
  uint
  {
    building-id: uint,
    location: {x: uint, y: uint},
    text-content: (string-ascii 200),
    braille-content: (string-ascii 400),
    installation-date: uint,
    last-inspection: uint,
    compliance-status: (string-ascii 20),
    inspector: (optional principal)
  }
)

(define-map buildings
  uint
  {
    name: (string-ascii 100),
    address: (string-ascii 200),
    building-type: (string-ascii 50),
    required-signs: uint,
    compliant-signs: uint,
    compliance-certificate: (optional uint),
    last-audit: uint
  }
)

(define-map compliance-inspections
  uint
  {
    sign-id: uint,
    inspector: principal,
    inspection-date: uint,
    compliance-score: uint,
    notes: (string-ascii 300),
    passed: bool
  }
)

(define-map authorized-inspectors
  principal
  bool
)

;; Authorization Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-authorized-inspector)
  (default-to false (map-get? authorized-inspectors tx-sender))
)

;; Public Functions
(define-public (add-inspector (inspector principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-inspectors inspector true))
  )
)

(define-public (register-building (name (string-ascii 100)) (address (string-ascii 200)) (building-type (string-ascii 50)) (required-signs uint))
  (let
    (
      (building-id (var-get next-building-id))
    )
    (asserts! (or (is-contract-owner) (is-authorized-inspector)) ERR-NOT-AUTHORIZED)

    (map-set buildings building-id {
      name: name,
      address: address,
      building-type: building-type,
      required-signs: required-signs,
      compliant-signs: u0,
      compliance-certificate: none,
      last-audit: u0
    })

    (var-set next-building-id (+ building-id u1))
    (ok building-id)
  )
)

(define-public (register-braille-sign (building-id uint) (location {x: uint, y: uint}) (text-content (string-ascii 200)) (braille-content (string-ascii 400)))
  (let
    (
      (sign-id (var-get next-sign-id))
      (building-data (unwrap! (map-get? buildings building-id) ERR-BUILDING-NOT-FOUND))
    )
    (asserts! (or (is-contract-owner) (is-authorized-inspector)) ERR-NOT-AUTHORIZED)
    (asserts! (and (> (get x location) u0) (> (get y location) u0)) ERR-INVALID-COORDINATES)
    (asserts! (> (len text-content) u0) ERR-INVALID-TEXT)

    (map-set braille-signs sign-id {
      building-id: building-id,
      location: location,
      text-content: text-content,
      braille-content: braille-content,
      installation-date: block-height,
      last-inspection: u0,
      compliance-status: "pending",
      inspector: none
    })

    (var-set next-sign-id (+ sign-id u1))
    (ok sign-id)
  )
)

(define-public (conduct-inspection (sign-id uint) (compliance-score uint) (notes (string-ascii 300)))
  (let
    (
      (inspection-id (var-get next-inspection-id))
      (sign-data (unwrap! (map-get? braille-signs sign-id) ERR-SIGN-NOT-FOUND))
      (building-data (unwrap! (map-get? buildings (get building-id sign-data)) ERR-BUILDING-NOT-FOUND))
      (passed (>= compliance-score u80))
    )
    (asserts! (is-authorized-inspector) ERR-NOT-AUTHORIZED)
    (asserts! (<= compliance-score u100) ERR-INVALID-TEXT)

    (map-set compliance-inspections inspection-id {
      sign-id: sign-id,
      inspector: tx-sender,
      inspection-date: block-height,
      compliance-score: compliance-score,
      notes: notes,
      passed: passed
    })

    (map-set braille-signs sign-id (merge sign-data {
      last-inspection: block-height,
      compliance-status: (if passed "compliant" "non-compliant"),
      inspector: (some tx-sender)
    }))

    (if passed
      (map-set buildings (get building-id sign-data) (merge building-data {
        compliant-signs: (+ (get compliant-signs building-data) u1)
      }))
      true
    )

    (var-set next-inspection-id (+ inspection-id u1))
    (ok inspection-id)
  )
)

(define-public (issue-compliance-certificate (building-id uint))
  (let
    (
      (building-data (unwrap! (map-get? buildings building-id) ERR-BUILDING-NOT-FOUND))
    )
    (asserts! (is-authorized-inspector) ERR-NOT-AUTHORIZED)
    (asserts! (>= (get compliant-signs building-data) (get required-signs building-data)) ERR-NOT-AUTHORIZED)

    (ok (map-set buildings building-id (merge building-data {
      compliance-certificate: (some block-height),
      last-audit: block-height
    })))
  )
)

(define-public (schedule-audit (building-id uint))
  (let
    (
      (building-data (unwrap! (map-get? buildings building-id) ERR-BUILDING-NOT-FOUND))
    )
    (asserts! (is-authorized-inspector) ERR-NOT-AUTHORIZED)

    (ok (map-set buildings building-id (merge building-data {
      last-audit: block-height
    })))
  )
)

;; Read-Only Functions
(define-read-only (get-braille-sign (sign-id uint))
  (map-get? braille-signs sign-id)
)

(define-read-only (get-building (building-id uint))
  (map-get? buildings building-id)
)

(define-read-only (get-inspection (inspection-id uint))
  (map-get? compliance-inspections inspection-id)
)

(define-read-only (is-building-compliant (building-id uint))
  (match (map-get? buildings building-id)
    building-data (>= (get compliant-signs building-data) (get required-signs building-data))
    false
  )
)

(define-read-only (get-compliance-percentage (building-id uint))
  (match (map-get? buildings building-id)
    building-data
      (if (> (get required-signs building-data) u0)
        (/ (* (get compliant-signs building-data) u100) (get required-signs building-data))
        u0
      )
    u0
  )
)

(define-read-only (is-inspector-authorized (inspector principal))
  (default-to false (map-get? authorized-inspectors inspector))
)
