;; title: subscription-amnesia-simulator
;; version: 1.0.0
;; summary: Predicts which trials you'll heroically forget to cancel
;; description: Tracks subscriptions and calculates cancellation probability based on user behavior patterns

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-data (err u202))
(define-constant err-already-active (err u203))
(define-constant err-already-cancelled (err u204))
(define-constant err-trial-expired (err u205))

;; Subscription status constants
(define-constant status-trial u1)
(define-constant status-active u2)
(define-constant status-cancelled u3)
(define-constant status-expired u4)

;; Probability thresholds
(define-constant probability-very-low u20)
(define-constant probability-low u40)
(define-constant probability-medium u60)
(define-constant probability-high u80)
(define-constant probability-very-high u95)

;; data vars
(define-data-var subscription-counter uint u0)
(define-data-var total-subscriptions uint u0)
(define-data-var total-trials uint u0)
(define-data-var total-forgotten-cancellations uint u0)
(define-data-var total-savings-calculated uint u0)

;; data maps
;; Store subscription information
(define-map subscriptions
  { subscription-id: uint }
  {
    user: principal,
    service-name: (string-ascii 100),
    monthly-cost: uint,
    trial-duration: uint,
    start-block: uint,
    end-block: uint,
    status: uint,
    is-trial: bool,
    cancellation-probability: uint,
    reminder-sent: bool
  }
)

;; Track user subscription behavior
(define-map user-behavior
  { user: principal }
  {
    total-subscriptions: uint,
    active-subscriptions: uint,
    cancelled-on-time: uint,
    forgotten-cancellations: uint,
    total-spent: uint,
    potential-savings: uint,
    behavior-score: uint
  }
)

;; Track individual reminders
(define-map reminders
  { subscription-id: uint, reminder-id: uint }
  {
    sent-at-block: uint,
    days-before-expiry: uint,
    is-acknowledged: bool
  }
)

;; Track service statistics
(define-map service-stats
  { service-name: (string-ascii 100) }
  {
    total-subscriptions: uint,
    average-monthly-cost: uint,
    cancellation-rate: uint,
    forgotten-rate: uint
  }
)

;; Reminder counter per subscription
(define-map reminder-counter
  { subscription-id: uint }
  { count: uint }
)

;; public functions

;; Register a new subscription
(define-public (register-subscription 
    (service-name (string-ascii 100)) 
    (monthly-cost uint) 
    (trial-duration uint)
    (is-trial bool))
  (let
    (
      (subscription-id (+ (var-get subscription-counter) u1))
      (caller tx-sender)
      (end-block (+ stacks-block-height trial-duration))
      (initial-probability (calculate-initial-probability caller))
    )
    (asserts! (> monthly-cost u0) err-invalid-data)
    (asserts! (> (len service-name) u0) err-invalid-data)
    
    ;; Create subscription entry
    (map-set subscriptions
      { subscription-id: subscription-id }
      {
        user: caller,
        service-name: service-name,
        monthly-cost: monthly-cost,
        trial-duration: trial-duration,
        start-block: stacks-block-height,
        end-block: end-block,
        status: (if is-trial status-trial status-active),
        is-trial: is-trial,
        cancellation-probability: initial-probability,
        reminder-sent: false
      }
    )
    
    ;; Initialize reminder counter
    (map-set reminder-counter
      { subscription-id: subscription-id }
      { count: u0 }
    )
    
    ;; Update counters
    (var-set subscription-counter subscription-id)
    (var-set total-subscriptions (+ (var-get total-subscriptions) u1))
    (if is-trial
      (var-set total-trials (+ (var-get total-trials) u1))
      true
    )
    
    ;; Update user behavior
    (update-user-subscription-count caller true)
    
    ;; Update service stats
    (update-service-stats service-name monthly-cost)
    
    (ok subscription-id)
  )
)

;; Cancel subscription
(define-public (cancel-subscription (subscription-id uint) (on-time bool))
  (let
    (
      (sub-data (unwrap! (map-get? subscriptions { subscription-id: subscription-id }) err-not-found))
    )
    (asserts! (is-eq (get user sub-data) tx-sender) err-owner-only)
    (asserts! (not (is-eq (get status sub-data) status-cancelled)) err-already-cancelled)
    
    ;; Update subscription status
    (map-set subscriptions
      { subscription-id: subscription-id }
      (merge sub-data {
        status: status-cancelled
      })
    )
    
    ;; Update user behavior based on timing
    (update-user-cancellation-behavior tx-sender on-time)
    
    ;; Update active subscription count
    (update-user-subscription-count tx-sender false)
    
    (ok true)
  )
)

;; Update cancellation probability for a subscription
(define-public (update-probability (subscription-id uint))
  (let
    (
      (sub-data (unwrap! (map-get? subscriptions { subscription-id: subscription-id }) err-not-found))
      (new-probability (calculate-updated-probability subscription-id))
    )
    (asserts! (is-eq (get user sub-data) tx-sender) err-owner-only)
    
    (map-set subscriptions
      { subscription-id: subscription-id }
      (merge sub-data {
        cancellation-probability: new-probability
      })
    )
    (ok new-probability)
  )
)

;; Send reminder for subscription
(define-public (send-reminder (subscription-id uint) (days-before uint))
  (let
    (
      (sub-data (unwrap! (map-get? subscriptions { subscription-id: subscription-id }) err-not-found))
      (reminder-count-data (unwrap! (map-get? reminder-counter { subscription-id: subscription-id }) err-not-found))
      (reminder-id (+ (get count reminder-count-data) u1))
    )
    (asserts! (is-eq (get user sub-data) tx-sender) err-owner-only)
    
    ;; Create reminder
    (map-set reminders
      { subscription-id: subscription-id, reminder-id: reminder-id }
      {
        sent-at-block: stacks-block-height,
        days-before-expiry: days-before,
        is-acknowledged: false
      }
    )
    
    ;; Update reminder counter
    (map-set reminder-counter
      { subscription-id: subscription-id }
      { count: reminder-id }
    )
    
    ;; Mark reminder as sent in subscription
    (map-set subscriptions
      { subscription-id: subscription-id }
      (merge sub-data { reminder-sent: true })
    )
    
    (ok reminder-id)
  )
)

;; Acknowledge reminder
(define-public (acknowledge-reminder (subscription-id uint) (reminder-id uint))
  (let
    (
      (sub-data (unwrap! (map-get? subscriptions { subscription-id: subscription-id }) err-not-found))
      (reminder-data (unwrap! (map-get? reminders { subscription-id: subscription-id, reminder-id: reminder-id }) err-not-found))
    )
    (asserts! (is-eq (get user sub-data) tx-sender) err-owner-only)
    
    (map-set reminders
      { subscription-id: subscription-id, reminder-id: reminder-id }
      (merge reminder-data { is-acknowledged: true })
    )
    (ok true)
  )
)

;; read only functions

;; Get subscription details
(define-read-only (get-subscription (subscription-id uint))
  (ok (map-get? subscriptions { subscription-id: subscription-id }))
)

;; Get user behavior data
(define-read-only (get-user-behavior (user principal))
  (ok (map-get? user-behavior { user: user }))
)

;; Get reminder details
(define-read-only (get-reminder (subscription-id uint) (reminder-id uint))
  (ok (map-get? reminders { subscription-id: subscription-id, reminder-id: reminder-id }))
)

;; Get service statistics
(define-read-only (get-service-stats (service-name (string-ascii 100)))
  (ok (map-get? service-stats { service-name: service-name }))
)

;; Calculate potential savings for user
(define-read-only (calculate-potential-savings (user principal))
  (match (map-get? user-behavior { user: user })
    behavior-data
      (ok (get potential-savings behavior-data))
    (ok u0)
  )
)

;; Get total subscriptions
(define-read-only (get-total-subscriptions)
  (ok (var-get total-subscriptions))
)

;; Get total trials
(define-read-only (get-total-trials)
  (ok (var-get total-trials))
)

;; Get total forgotten cancellations
(define-read-only (get-total-forgotten)
  (ok (var-get total-forgotten-cancellations))
)

;; Check if subscription needs reminder
(define-read-only (needs-reminder (subscription-id uint) (threshold-blocks uint))
  (match (map-get? subscriptions { subscription-id: subscription-id })
    sub-data
      (let
        (
          (blocks-until-expiry (- (get end-block sub-data) stacks-block-height))
          (high-probability (>= (get cancellation-probability sub-data) probability-high))
          (is-active (or (is-eq (get status sub-data) status-trial) 
                        (is-eq (get status sub-data) status-active)))
        )
        (ok (and
          is-active
          high-probability
          (<= blocks-until-expiry threshold-blocks)
          (not (get reminder-sent sub-data))
        ))
      )
    (ok false)
  )
)

;; private functions

;; Calculate initial cancellation probability based on user history
(define-private (calculate-initial-probability (user principal))
  (match (map-get? user-behavior { user: user })
    behavior-data
      (let
        (
          (total-subs (get total-subscriptions behavior-data))
          (forgotten (get forgotten-cancellations behavior-data))
        )
        (if (> total-subs u0)
          (/ (* forgotten u100) total-subs)
          probability-medium
        )
      )
    probability-medium
  )
)

;; Calculate updated probability based on current behavior
(define-private (calculate-updated-probability (subscription-id uint))
  (match (map-get? subscriptions { subscription-id: subscription-id })
    sub-data
      (let
        (
          (user (get user sub-data))
          (blocks-until-expiry (- (get end-block sub-data) stacks-block-height))
          (base-probability (calculate-initial-probability user))
        )
        ;; Increase probability as expiry approaches
        (if (<= blocks-until-expiry u100)
          (min u100 (+ base-probability u20))
          (if (<= blocks-until-expiry u500)
            (min u100 (+ base-probability u10))
            base-probability
          )
        )
      )
    probability-medium
  )
)

;; Update user subscription count
(define-private (update-user-subscription-count (user principal) (is-adding bool))
  (begin
    (match (map-get? user-behavior { user: user })
      existing-behavior
        (map-set user-behavior
          { user: user }
          (merge existing-behavior {
            total-subscriptions: (if is-adding 
                                   (+ (get total-subscriptions existing-behavior) u1)
                                   (get total-subscriptions existing-behavior)),
            active-subscriptions: (if is-adding
                                    (+ (get active-subscriptions existing-behavior) u1)
                                    (if (> (get active-subscriptions existing-behavior) u0)
                                      (- (get active-subscriptions existing-behavior) u1)
                                      u0))
          })
        )
      (map-set user-behavior
        { user: user }
        {
          total-subscriptions: u1,
          active-subscriptions: (if is-adding u1 u0),
          cancelled-on-time: u0,
          forgotten-cancellations: u0,
          total-spent: u0,
          potential-savings: u0,
          behavior-score: u50
        }
      )
    )
    true
  )
)

;; Update user cancellation behavior
(define-private (update-user-cancellation-behavior (user principal) (on-time bool))
  (begin
    (match (map-get? user-behavior { user: user })
      existing-behavior
        (map-set user-behavior
          { user: user }
          (merge existing-behavior {
            cancelled-on-time: (if on-time 
                                 (+ (get cancelled-on-time existing-behavior) u1)
                                 (get cancelled-on-time existing-behavior)),
            forgotten-cancellations: (if (not on-time)
                                       (+ (get forgotten-cancellations existing-behavior) u1)
                                       (get forgotten-cancellations existing-behavior))
          })
        )
      true
    )
    (if (not on-time)
      (var-set total-forgotten-cancellations (+ (var-get total-forgotten-cancellations) u1))
      true
    )
    true
  )
)

;; Update service statistics
(define-private (update-service-stats (service-name (string-ascii 100)) (monthly-cost uint))
  (begin
    (match (map-get? service-stats { service-name: service-name })
      existing-stats
        (let
          (
            (total-subs (get total-subscriptions existing-stats))
            (current-avg (get average-monthly-cost existing-stats))
            (new-total (+ total-subs u1))
            (new-avg (/ (+ (* current-avg total-subs) monthly-cost) new-total))
          )
          (map-set service-stats
            { service-name: service-name }
            (merge existing-stats {
              total-subscriptions: new-total,
              average-monthly-cost: new-avg
            })
          )
        )
      (map-set service-stats
        { service-name: service-name }
        {
          total-subscriptions: u1,
          average-monthly-cost: monthly-cost,
          cancellation-rate: u0,
          forgotten-rate: u0
        }
      )
    )
    true
  )
)

;; Helper function to get minimum of two values
(define-private (min (a uint) (b uint))
  (if (< a b) a b)
)

