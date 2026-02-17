;; IKEA Plant Survival Rate Tracker
;; Tracks actual survival days of plants vs. their promised "easy care" label claims

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-plant-already-dead (err u104))
(define-constant err-unauthorized (err u105))

;; Data Variables
(define-data-var plant-id-nonce uint u0)
(define-data-var total-plants-registered uint u0)
(define-data-var total-plants-deceased uint u0)

;; Data Maps
(define-map plants
  { plant-id: uint }
  {
    owner: principal,
    species: (string-ascii 50),
    source: (string-ascii 50),
    promised-care-level: uint,
    care-description: (string-ascii 100),
    registration-block: uint,
    is-alive: bool,
    days-survived: uint,
    death-block: (optional uint),
    death-reason: (optional (string-ascii 100)),
    last-check-in-block: uint,
    total-check-ins: uint
  }
)

(define-map plant-daily-status
  { plant-id: uint, day: uint }
  {
    status-healthy: bool,
    notes: (string-ascii 200),
    block-height: uint
  }
)

(define-map user-plant-count
  { owner: principal }
  { total: uint, alive: uint, deceased: uint }
)

(define-map species-statistics
  { species: (string-ascii 50) }
  { 
    total-count: uint, 
    total-deceased: uint, 
    average-survival-days: uint,
    longest-survival: uint
  }
)

;; Private Functions
(define-private (get-next-plant-id)
  (let ((current-id (var-get plant-id-nonce)))
    (var-set plant-id-nonce (+ current-id u1))
    current-id
  )
)

(define-private (update-user-stats (owner principal) (alive-delta int) (deceased-delta int))
  (let (
    (current-stats (default-to 
      { total: u0, alive: u0, deceased: u0 }
      (map-get? user-plant-count { owner: owner })
    ))
  )
    (map-set user-plant-count
      { owner: owner }
      {
        total: (+ (get total current-stats) u1),
        alive: (if (> alive-delta 0) 
                 (+ (get alive current-stats) u1) 
                 (if (< alive-delta 0)
                   (- (get alive current-stats) u1)
                   (get alive current-stats))),
        deceased: (if (> deceased-delta 0)
                    (+ (get deceased current-stats) u1)
                    (get deceased current-stats))
      }
    )
  )
)

(define-private (update-species-stats 
  (species (string-ascii 50)) 
  (deceased bool) 
  (survival-days uint))
  (let (
    (current-stats (default-to
      { total-count: u0, total-deceased: u0, average-survival-days: u0, longest-survival: u0 }
      (map-get? species-statistics { species: species })
    ))
    (new-total (+ (get total-count current-stats) u1))
    (new-deceased (if deceased (+ (get total-deceased current-stats) u1) (get total-deceased current-stats)))
    (new-longest (if (> survival-days (get longest-survival current-stats)) 
                   survival-days 
                   (get longest-survival current-stats)))
  )
    (map-set species-statistics
      { species: species }
      {
        total-count: new-total,
        total-deceased: new-deceased,
        average-survival-days: survival-days,
        longest-survival: new-longest
      }
    )
  )
)

;; Public Functions
(define-public (register-plant 
  (species (string-ascii 50))
  (source (string-ascii 50))
  (promised-care-level uint)
  (care-description (string-ascii 100)))
  (let (
    (plant-id (get-next-plant-id))
    (current-block stacks-block-height)
  )
    (asserts! (> (len species) u0) err-invalid-input)
    (asserts! (> (len source) u0) err-invalid-input)
    (asserts! (<= promised-care-level u10) err-invalid-input)
    
    (map-set plants
      { plant-id: plant-id }
      {
        owner: tx-sender,
        species: species,
        source: source,
        promised-care-level: promised-care-level,
        care-description: care-description,
        registration-block: current-block,
        is-alive: true,
        days-survived: u0,
        death-block: none,
        death-reason: none,
        last-check-in-block: current-block,
        total-check-ins: u0
      }
    )
    
    (var-set total-plants-registered (+ (var-get total-plants-registered) u1))
    (update-user-stats tx-sender 1 0)
    (update-species-stats species false u0)
    
    (ok plant-id)
  )
)

(define-public (log-daily-status 
  (plant-id uint) 
  (status-healthy bool)
  (notes (string-ascii 200)))
  (let (
    (plant (unwrap! (map-get? plants { plant-id: plant-id }) err-not-found))
    (current-block stacks-block-height)
    (days-elapsed (/ (- current-block (get last-check-in-block plant)) u144))
  )
    (asserts! (is-eq (get owner plant) tx-sender) err-unauthorized)
    (asserts! (get is-alive plant) err-plant-already-dead)
    
    (map-set plant-daily-status
      { plant-id: plant-id, day: (get total-check-ins plant) }
      {
        status-healthy: status-healthy,
        notes: notes,
        block-height: current-block
      }
    )
    
    (map-set plants
      { plant-id: plant-id }
      (merge plant {
        last-check-in-block: current-block,
        total-check-ins: (+ (get total-check-ins plant) u1),
        days-survived: (+ (get days-survived plant) days-elapsed)
      })
    )
    
    (ok true)
  )
)

(define-public (record-plant-death
  (plant-id uint)
  (death-reason (string-ascii 100)))
  (let (
    (plant (unwrap! (map-get? plants { plant-id: plant-id }) err-not-found))
    (current-block stacks-block-height)
    (final-days (+ (get days-survived plant) 
                   (/ (- current-block (get last-check-in-block plant)) u144)))
  )
    (asserts! (is-eq (get owner plant) tx-sender) err-unauthorized)
    (asserts! (get is-alive plant) err-plant-already-dead)
    
    (map-set plants
      { plant-id: plant-id }
      (merge plant {
        is-alive: false,
        days-survived: final-days,
        death-block: (some current-block),
        death-reason: (some death-reason)
      })
    )
    
    (var-set total-plants-deceased (+ (var-get total-plants-deceased) u1))
    (update-user-stats tx-sender -1 1)
    (update-species-stats (get species plant) true final-days)
    
    (ok final-days)
  )
)

;; Read-only Functions
(define-read-only (get-plant-info (plant-id uint))
  (map-get? plants { plant-id: plant-id })
)

(define-read-only (get-plant-daily-status (plant-id uint) (day uint))
  (map-get? plant-daily-status { plant-id: plant-id, day: day })
)

(define-read-only (get-user-statistics (owner principal))
  (map-get? user-plant-count { owner: owner })
)

(define-read-only (get-species-statistics (species (string-ascii 50)))
  (map-get? species-statistics { species: species })
)

(define-read-only (get-global-statistics)
  (ok {
    total-registered: (var-get total-plants-registered),
    total-deceased: (var-get total-plants-deceased),
    survival-rate: (if (> (var-get total-plants-registered) u0)
                     (/ (* (- (var-get total-plants-registered) (var-get total-plants-deceased)) u100)
                        (var-get total-plants-registered))
                     u0)
  })
)

(define-read-only (calculate-survival-vs-promise (plant-id uint))
  (let (
    (plant-data (map-get? plants { plant-id: plant-id }))
  )
    (match plant-data
      plant (let (
        (expected-days (* (get promised-care-level plant) u30))
        (actual-days (get days-survived plant))
      )
        (ok {
          expected: expected-days,
          actual: actual-days,
          percentage: (if (> expected-days u0)
                       (/ (* actual-days u100) expected-days)
                       u0)
        })
      )
      err-not-found
    )
  )
)

(define-read-only (get-current-plant-id)
  (ok (var-get plant-id-nonce))
)

