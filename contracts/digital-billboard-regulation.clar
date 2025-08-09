;; Digital Billboard Regulation Contract
;; Issues permits and monitors content on electronic advertising displays

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-PERMIT-EXISTS (err u300))
(define-constant ERR-PERMIT-NOT-FOUND (err u301))
(define-constant ERR-PERMIT-EXPIRED (err u302))
(define-constant ERR-INVALID-COORDINATES (err u100))
(define-constant ERR-INVALID-DURATION (err u101))
(define-constant ERR-INVALID-FEE (err u102))
(define-constant ERR-CONTENT-REJECTED (err u400))

;; Data Variables
(define-data-var next-permit-id uint u1)
(define-data-var base-permit-fee uint u1000)

;; Data Maps
(define-map billboard-permits
  uint
  {
    owner: principal,
    location: {x: uint, y: uint},
    permit-duration: uint,
    issued-at: uint,
    expires-at: uint,
    fee-paid: uint,
    status: (string-ascii 20),
    content-approved: bool
  }
)

(define-map billboard-content
  uint
  {
    content-hash: (buff 32),
    content-type: (string-ascii 50),
    submitted-at: uint,
    approved-at: uint,
    reviewer: (optional principal)
  }
)

(define-map location-permits
  {x: uint, y: uint}
  uint
)

(define-map authorized-reviewers
  principal
  bool
)

;; Authorization Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-authorized-reviewer)
  (default-to false (map-get? authorized-reviewers tx-sender))
)

;; Public Functions
(define-public (add-reviewer (reviewer principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-reviewers reviewer true))
  )
)

(define-public (set-base-permit-fee (new-fee uint))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (> new-fee u0) ERR-INVALID-FEE)
    (ok (var-set base-permit-fee new-fee))
  )
)

(define-public (issue-permit (owner principal) (location {x: uint, y: uint}) (duration uint) (fee uint))
  (let
    (
      (permit-id (var-get next-permit-id))
      (current-fee (var-get base-permit-fee))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (and (> (get x location) u0) (> (get y location) u0)) ERR-INVALID-COORDINATES)
    (asserts! (> duration u0) ERR-INVALID-DURATION)
    (asserts! (>= fee current-fee) ERR-INVALID-FEE)
    (asserts! (is-none (map-get? location-permits location)) ERR-PERMIT-EXISTS)

    (map-set billboard-permits permit-id {
      owner: owner,
      location: location,
      permit-duration: duration,
      issued-at: block-height,
      expires-at: (+ block-height duration),
      fee-paid: fee,
      status: "active",
      content-approved: false
    })

    (map-set location-permits location permit-id)
    (var-set next-permit-id (+ permit-id u1))
    (ok permit-id)
  )
)

(define-public (renew-permit (permit-id uint) (additional-duration uint) (fee uint))
  (let
    (
      (permit-data (unwrap! (map-get? billboard-permits permit-id) ERR-PERMIT-NOT-FOUND))
      (current-fee (var-get base-permit-fee))
    )
    (asserts! (or (is-contract-owner) (is-eq tx-sender (get owner permit-data))) ERR-NOT-AUTHORIZED)
    (asserts! (> additional-duration u0) ERR-INVALID-DURATION)
    (asserts! (>= fee current-fee) ERR-INVALID-FEE)

    (ok (map-set billboard-permits permit-id (merge permit-data {
      permit-duration: (+ (get permit-duration permit-data) additional-duration),
      expires-at: (+ (get expires-at permit-data) additional-duration),
      fee-paid: (+ (get fee-paid permit-data) fee)
    })))
  )
)

(define-public (submit-content (permit-id uint) (content-hash (buff 32)) (content-type (string-ascii 50)))
  (let
    (
      (permit-data (unwrap! (map-get? billboard-permits permit-id) ERR-PERMIT-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get owner permit-data)) ERR-NOT-AUTHORIZED)
    (asserts! (< block-height (get expires-at permit-data)) ERR-PERMIT-EXPIRED)

    (map-set billboard-content permit-id {
      content-hash: content-hash,
      content-type: content-type,
      submitted-at: block-height,
      approved-at: u0,
      reviewer: none
    })

    (ok (map-set billboard-permits permit-id (merge permit-data {
      content-approved: false
    })))
  )
)

(define-public (approve-content (permit-id uint))
  (let
    (
      (permit-data (unwrap! (map-get? billboard-permits permit-id) ERR-PERMIT-NOT-FOUND))
      (content-data (unwrap! (map-get? billboard-content permit-id) ERR-PERMIT-NOT-FOUND))
    )
    (asserts! (is-authorized-reviewer) ERR-NOT-AUTHORIZED)

    (map-set billboard-content permit-id (merge content-data {
      approved-at: block-height,
      reviewer: (some tx-sender)
    }))

    (ok (map-set billboard-permits permit-id (merge permit-data {
      content-approved: true
    })))
  )
)

(define-public (reject-content (permit-id uint))
  (let
    (
      (permit-data (unwrap! (map-get? billboard-permits permit-id) ERR-PERMIT-NOT-FOUND))
    )
    (asserts! (is-authorized-reviewer) ERR-NOT-AUTHORIZED)

    (ok (map-set billboard-permits permit-id (merge permit-data {
      content-approved: false
    })))
  )
)

(define-public (revoke-permit (permit-id uint))
  (let
    (
      (permit-data (unwrap! (map-get? billboard-permits permit-id) ERR-PERMIT-NOT-FOUND))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)

    (map-delete location-permits (get location permit-data))
    (ok (map-set billboard-permits permit-id (merge permit-data {
      status: "revoked"
    })))
  )
)

;; Read-Only Functions
(define-read-only (get-permit (permit-id uint))
  (map-get? billboard-permits permit-id)
)

(define-read-only (get-permit-content (permit-id uint))
  (map-get? billboard-content permit-id)
)

(define-read-only (get-permit-at-location (location {x: uint, y: uint}))
  (match (map-get? location-permits location)
    permit-id (map-get? billboard-permits permit-id)
    none
  )
)

(define-read-only (get-base-permit-fee)
  (var-get base-permit-fee)
)

(define-read-only (is-permit-active (permit-id uint))
  (match (map-get? billboard-permits permit-id)
    permit-data (and
      (is-eq (get status permit-data) "active")
      (< block-height (get expires-at permit-data))
    )
    false
  )
)

(define-read-only (is-reviewer-authorized (reviewer principal))
  (default-to false (map-get? authorized-reviewers reviewer))
)
