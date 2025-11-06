;; title: receipt-red-flag-minifier
;; version: 1.0.0
;; summary: Downplays 'express shipping' and 'limited edition' line items
;; description: Analyzes receipt line items for potential overspending indicators and tracks impulse purchases

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-invalid-item (err u103))
(define-constant err-already-exists (err u104))

;; Risk level constants
(define-constant risk-level-low u1)
(define-constant risk-level-medium u2)
(define-constant risk-level-high u3)
(define-constant risk-level-critical u4)

;; Red flag keywords for impulse purchases
(define-constant keyword-express-shipping "e")
(define-constant keyword-limited-edition "l")
(define-constant keyword-premium "p")
(define-constant keyword-exclusive "x")

;; data vars
(define-data-var receipt-counter uint u0)
(define-data-var total-receipts-analyzed uint u0)
(define-data-var total-red-flags-found uint u0)
(define-data-var total-amount-tracked uint u0)

;; data maps
;; Store receipt information
(define-map receipts
  { receipt-id: uint }
  {
    user: principal,
    total-amount: uint,
    item-count: uint,
    red-flag-count: uint,
    risk-level: uint,
    timestamp: uint,
    is-flagged: bool
  }
)

;; Store individual line items
(define-map line-items
  { receipt-id: uint, item-id: uint }
  {
    description: (string-ascii 100),
    amount: uint,
    is-red-flag: bool,
    red-flag-type: (string-ascii 50),
    timestamp: uint
  }
)

;; Track user statistics
(define-map user-stats
  { user: principal }
  {
    total-receipts: uint,
    total-spent: uint,
    total-red-flags: uint,
    impulse-purchase-ratio: uint,
    last-receipt-timestamp: uint
  }
)

;; Store red flag patterns
(define-map red-flag-patterns
  { pattern-id: uint }
  {
    keyword: (string-ascii 50),
    severity: uint,
    count: uint
  }
)

;; Item counter for each receipt
(define-map receipt-item-counter
  { receipt-id: uint }
  { count: uint }
)

;; public functions

;; Add a new receipt
(define-public (add-receipt (total-amount uint) (item-count uint))
  (let
    (
      (receipt-id (+ (var-get receipt-counter) u1))
      (caller tx-sender)
    )
    (asserts! (> total-amount u0) err-invalid-amount)
    (asserts! (> item-count u0) err-invalid-item)
    
    ;; Create receipt entry
    (map-set receipts
      { receipt-id: receipt-id }
      {
        user: caller,
        total-amount: total-amount,
        item-count: item-count,
        red-flag-count: u0,
        risk-level: risk-level-low,
        timestamp: stacks-block-height,
        is-flagged: false
      }
    )
    
    ;; Initialize item counter for this receipt
    (map-set receipt-item-counter
      { receipt-id: receipt-id }
      { count: u0 }
    )
    
    ;; Update counters
    (var-set receipt-counter receipt-id)
    (var-set total-receipts-analyzed (+ (var-get total-receipts-analyzed) u1))
    (var-set total-amount-tracked (+ (var-get total-amount-tracked) total-amount))
    
    ;; Update user stats
    (update-user-receipt-stats caller total-amount)
    
    (ok receipt-id)
  )
)

;; Add line item to receipt
(define-public (add-line-item (receipt-id uint) (description (string-ascii 100)) (amount uint))
  (let
    (
      (receipt-data (unwrap! (map-get? receipts { receipt-id: receipt-id }) err-not-found))
      (item-counter (unwrap! (map-get? receipt-item-counter { receipt-id: receipt-id }) err-not-found))
      (item-id (+ (get count item-counter) u1))
      (is-red-flag (check-red-flag description))
      (red-flag-type (get-red-flag-type description))
    )
    ;; Verify receipt belongs to caller
    (asserts! (is-eq (get user receipt-data) tx-sender) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Add line item
    (map-set line-items
      { receipt-id: receipt-id, item-id: item-id }
      {
        description: description,
        amount: amount,
        is-red-flag: is-red-flag,
        red-flag-type: red-flag-type,
        timestamp: stacks-block-height
      }
    )
    
    ;; Update item counter
    (map-set receipt-item-counter
      { receipt-id: receipt-id }
      { count: item-id }
    )
    
    ;; Update receipt if red flag found
    (if is-red-flag
      (begin
        (update-receipt-red-flags receipt-id)
        (var-set total-red-flags-found (+ (var-get total-red-flags-found) u1))
      )
      true
    )
    
    (ok item-id)
  )
)

;; Flag a receipt as high risk
(define-public (flag-receipt (receipt-id uint) (risk-level uint))
  (let
    (
      (receipt-data (unwrap! (map-get? receipts { receipt-id: receipt-id }) err-not-found))
    )
    (asserts! (is-eq (get user receipt-data) tx-sender) err-owner-only)
    (asserts! (<= risk-level risk-level-critical) err-invalid-item)
    
    (map-set receipts
      { receipt-id: receipt-id }
      (merge receipt-data {
        is-flagged: true,
        risk-level: risk-level
      })
    )
    (ok true)
  )
)

;; read only functions

;; Get receipt details
(define-read-only (get-receipt (receipt-id uint))
  (ok (map-get? receipts { receipt-id: receipt-id }))
)

;; Get line item details
(define-read-only (get-line-item (receipt-id uint) (item-id uint))
  (ok (map-get? line-items { receipt-id: receipt-id, item-id: item-id }))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats { user: user }))
)

;; Get total receipts analyzed
(define-read-only (get-total-receipts)
  (ok (var-get total-receipts-analyzed))
)

;; Get total red flags found
(define-read-only (get-total-red-flags)
  (ok (var-get total-red-flags-found))
)

;; Get total amount tracked
(define-read-only (get-total-amount-tracked)
  (ok (var-get total-amount-tracked))
)

;; Calculate impulse purchase ratio for user
(define-read-only (calculate-impulse-ratio (user principal))
  (match (map-get? user-stats { user: user })
    user-data
      (let
        (
          (total-receipts (get total-receipts user-data))
          (total-red-flags (get total-red-flags user-data))
        )
        (if (> total-receipts u0)
          (ok (/ (* total-red-flags u100) total-receipts))
          (ok u0)
        )
      )
    (ok u0)
  )
)

;; Get receipt item count
(define-read-only (get-receipt-item-count (receipt-id uint))
  (ok (map-get? receipt-item-counter { receipt-id: receipt-id }))
)

;; private functions

;; Check if description contains red flag keywords
(define-private (check-red-flag (description (string-ascii 100)))
  (or
    (is-some (index-of description keyword-express-shipping))
    (or
      (is-some (index-of description keyword-limited-edition))
      (or
        (is-some (index-of description keyword-premium))
        (is-some (index-of description keyword-exclusive))
      )
    )
  )
)

;; Get red flag type from description
(define-private (get-red-flag-type (description (string-ascii 100)))
  (if (is-some (index-of description keyword-express-shipping))
    keyword-express-shipping
    (if (is-some (index-of description keyword-limited-edition))
      keyword-limited-edition
      (if (is-some (index-of description keyword-premium))
        keyword-premium
        (if (is-some (index-of description keyword-exclusive))
          keyword-exclusive
          "none"
        )
      )
    )
  )
)

;; Update receipt red flag count
(define-private (update-receipt-red-flags (receipt-id uint))
  (match (map-get? receipts { receipt-id: receipt-id })
    receipt-data
      (let
        (
          (new-red-flag-count (+ (get red-flag-count receipt-data) u1))
          (new-risk-level (calculate-risk-level new-red-flag-count))
        )
        (map-set receipts
          { receipt-id: receipt-id }
          (merge receipt-data {
            red-flag-count: new-red-flag-count,
            risk-level: new-risk-level,
            is-flagged: (>= new-risk-level risk-level-medium)
          })
        )
        true
      )
    false
  )
)

;; Calculate risk level based on red flag count
(define-private (calculate-risk-level (red-flag-count uint))
  (if (>= red-flag-count u5)
    risk-level-critical
    (if (>= red-flag-count u3)
      risk-level-high
      (if (>= red-flag-count u1)
        risk-level-medium
        risk-level-low
      )
    )
  )
)

;; Update user statistics after adding receipt
(define-private (update-user-receipt-stats (user principal) (amount uint))
  (begin
    (match (map-get? user-stats { user: user })
      existing-stats
        (map-set user-stats
          { user: user }
          {
            total-receipts: (+ (get total-receipts existing-stats) u1),
            total-spent: (+ (get total-spent existing-stats) amount),
            total-red-flags: (get total-red-flags existing-stats),
            impulse-purchase-ratio: (get impulse-purchase-ratio existing-stats),
            last-receipt-timestamp: stacks-block-height
          }
        )
      (map-set user-stats
        { user: user }
        {
          total-receipts: u1,
          total-spent: amount,
          total-red-flags: u0,
          impulse-purchase-ratio: u0,
          last-receipt-timestamp: stacks-block-height
        }
      )
    )
    true
  )
)

