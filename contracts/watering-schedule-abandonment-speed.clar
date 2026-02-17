;; Watering Schedule Abandonment Speed Tracker
;; Logs time until app reminders become background noise and tracks watering discipline decline

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-schedule-inactive (err u205))

;; Data Variables
(define-data-var schedule-id-nonce uint u0)
(define-data-var total-schedules-created uint u0)
(define-data-var total-schedules-abandoned uint u0)
(define-data-var total-waterings-logged uint u0)

;; Data Maps
(define-map watering-schedules
  { schedule-id: uint }
  {
    owner: principal,
    plant-name: (string-ascii 50),
    intended-frequency-days: uint,
    creation-block: uint,
    is-active: bool,
    total-waterings: uint,
    total-reminders-dismissed: uint,
    last-watering-block: (optional uint),
    abandonment-block: (optional uint),
    abandonment-reason: (optional (string-ascii 100)),
    consecutive-missed-waterings: uint,
    longest-streak: uint,
    current-streak: uint
  }
)

(define-map watering-events
  { schedule-id: uint, event-number: uint }
  {
    block-height: uint,
    days-since-last: uint,
    on-schedule: bool,
    notes: (string-ascii 200)
  }
)

(define-map reminder-dismissals
  { schedule-id: uint, dismissal-number: uint }
  {
    block-height: uint,
    days-overdue: uint,
    excuse: (string-ascii 150)
  }
)

(define-map user-statistics
  { owner: principal }
  {
    total-schedules: uint,
    active-schedules: uint,
    abandoned-schedules: uint,
    total-waterings: uint,
    average-adherence-rate: uint
  }
)

(define-map plant-type-abandonment
  { plant-name: (string-ascii 50) }
  {
    total-schedules: uint,
    total-abandoned: uint,
    average-days-until-abandonment: uint,
    fastest-abandonment: uint
  }
)

;; Private Functions
(define-private (get-next-schedule-id)
  (let ((current-id (var-get schedule-id-nonce)))
    (var-set schedule-id-nonce (+ current-id u1))
    current-id
  )
)

(define-private (calculate-days-between (block1 uint) (block2 uint))
  (/ (if (>= block2 block1) (- block2 block1) (- block1 block2)) u144)
)

(define-private (update-user-stats-on-create (owner principal))
  (let (
    (current-stats (default-to
      { total-schedules: u0, active-schedules: u0, abandoned-schedules: u0, 
        total-waterings: u0, average-adherence-rate: u0 }
      (map-get? user-statistics { owner: owner })
    ))
  )
    (map-set user-statistics
      { owner: owner }
      {
        total-schedules: (+ (get total-schedules current-stats) u1),
        active-schedules: (+ (get active-schedules current-stats) u1),
        abandoned-schedules: (get abandoned-schedules current-stats),
        total-waterings: (get total-waterings current-stats),
        average-adherence-rate: (get average-adherence-rate current-stats)
      }
    )
  )
)

(define-private (update-user-stats-on-abandon (owner principal))
  (let (
    (current-stats (unwrap-panic (map-get? user-statistics { owner: owner })))
  )
    (map-set user-statistics
      { owner: owner }
      {
        total-schedules: (get total-schedules current-stats),
        active-schedules: (- (get active-schedules current-stats) u1),
        abandoned-schedules: (+ (get abandoned-schedules current-stats) u1),
        total-waterings: (get total-waterings current-stats),
        average-adherence-rate: (get average-adherence-rate current-stats)
      }
    )
  )
)

(define-private (update-plant-abandonment-stats
  (plant-name (string-ascii 50))
  (days-until-abandonment uint))
  (let (
    (current-stats (default-to
      { total-schedules: u0, total-abandoned: u0, 
        average-days-until-abandonment: u0, fastest-abandonment: u999999 }
      (map-get? plant-type-abandonment { plant-name: plant-name })
    ))
    (new-fastest (if (< days-until-abandonment (get fastest-abandonment current-stats))
                   days-until-abandonment
                   (get fastest-abandonment current-stats)))
  )
    (map-set plant-type-abandonment
      { plant-name: plant-name }
      {
        total-schedules: (+ (get total-schedules current-stats) u1),
        total-abandoned: (+ (get total-abandoned current-stats) u1),
        average-days-until-abandonment: days-until-abandonment,
        fastest-abandonment: new-fastest
      }
    )
  )
)

;; Public Functions
(define-public (create-schedule
  (plant-name (string-ascii 50))
  (intended-frequency-days uint))
  (let (
    (schedule-id (get-next-schedule-id))
    (current-block stacks-block-height)
  )
    (asserts! (> (len plant-name) u0) err-invalid-input)
    (asserts! (> intended-frequency-days u0) err-invalid-input)
    (asserts! (<= intended-frequency-days u365) err-invalid-input)
    
    (map-set watering-schedules
      { schedule-id: schedule-id }
      {
        owner: tx-sender,
        plant-name: plant-name,
        intended-frequency-days: intended-frequency-days,
        creation-block: current-block,
        is-active: true,
        total-waterings: u0,
        total-reminders-dismissed: u0,
        last-watering-block: none,
        abandonment-block: none,
        abandonment-reason: none,
        consecutive-missed-waterings: u0,
        longest-streak: u0,
        current-streak: u0
      }
    )
    
    (var-set total-schedules-created (+ (var-get total-schedules-created) u1))
    (update-user-stats-on-create tx-sender)
    
    (ok schedule-id)
  )
)

(define-public (log-watering
  (schedule-id uint)
  (notes (string-ascii 200)))
  (let (
    (schedule (unwrap! (map-get? watering-schedules { schedule-id: schedule-id }) err-not-found))
    (current-block stacks-block-height)
    (days-since-last (match (get last-watering-block schedule)
      last-block (calculate-days-between last-block current-block)
      (calculate-days-between (get creation-block schedule) current-block)
    ))
    (on-schedule (<= days-since-last (+ (get intended-frequency-days schedule) u2)))
    (new-streak (if on-schedule (+ (get current-streak schedule) u1) u0))
  )
    (asserts! (is-eq (get owner schedule) tx-sender) err-unauthorized)
    (asserts! (get is-active schedule) err-schedule-inactive)
    
    (map-set watering-events
      { schedule-id: schedule-id, event-number: (get total-waterings schedule) }
      {
        block-height: current-block,
        days-since-last: days-since-last,
        on-schedule: on-schedule,
        notes: notes
      }
    )
    
    (map-set watering-schedules
      { schedule-id: schedule-id }
      (merge schedule {
        total-waterings: (+ (get total-waterings schedule) u1),
        last-watering-block: (some current-block),
        consecutive-missed-waterings: (if on-schedule u0 (get consecutive-missed-waterings schedule)),
        current-streak: new-streak,
        longest-streak: (if (> new-streak (get longest-streak schedule))
                          new-streak
                          (get longest-streak schedule))
      })
    )
    
    (var-set total-waterings-logged (+ (var-get total-waterings-logged) u1))
    
    (ok true)
  )
)

(define-public (dismiss-reminder
  (schedule-id uint)
  (excuse (string-ascii 150)))
  (let (
    (schedule (unwrap! (map-get? watering-schedules { schedule-id: schedule-id }) err-not-found))
    (current-block stacks-block-height)
    (days-overdue (match (get last-watering-block schedule)
      last-block (- (calculate-days-between last-block current-block) 
                   (get intended-frequency-days schedule))
      u0
    ))
  )
    (asserts! (is-eq (get owner schedule) tx-sender) err-unauthorized)
    (asserts! (get is-active schedule) err-schedule-inactive)
    
    (map-set reminder-dismissals
      { schedule-id: schedule-id, dismissal-number: (get total-reminders-dismissed schedule) }
      {
        block-height: current-block,
        days-overdue: days-overdue,
        excuse: excuse
      }
    )
    
    (map-set watering-schedules
      { schedule-id: schedule-id }
      (merge schedule {
        total-reminders-dismissed: (+ (get total-reminders-dismissed schedule) u1),
        consecutive-missed-waterings: (+ (get consecutive-missed-waterings schedule) u1)
      })
    )
    
    (ok true)
  )
)

(define-public (abandon-schedule
  (schedule-id uint)
  (reason (string-ascii 100)))
  (let (
    (schedule (unwrap! (map-get? watering-schedules { schedule-id: schedule-id }) err-not-found))
    (current-block stacks-block-height)
    (days-active (calculate-days-between (get creation-block schedule) current-block))
  )
    (asserts! (is-eq (get owner schedule) tx-sender) err-unauthorized)
    (asserts! (get is-active schedule) err-schedule-inactive)
    
    (map-set watering-schedules
      { schedule-id: schedule-id }
      (merge schedule {
        is-active: false,
        abandonment-block: (some current-block),
        abandonment-reason: (some reason)
      })
    )
    
    (var-set total-schedules-abandoned (+ (var-get total-schedules-abandoned) u1))
    (update-user-stats-on-abandon tx-sender)
    (update-plant-abandonment-stats (get plant-name schedule) days-active)
    
    (ok days-active)
  )
)

;; Read-only Functions
(define-read-only (get-schedule-info (schedule-id uint))
  (map-get? watering-schedules { schedule-id: schedule-id })
)

(define-read-only (get-watering-event (schedule-id uint) (event-number uint))
  (map-get? watering-events { schedule-id: schedule-id, event-number: event-number })
)

(define-read-only (get-reminder-dismissal (schedule-id uint) (dismissal-number uint))
  (map-get? reminder-dismissals { schedule-id: schedule-id, dismissal-number: dismissal-number })
)

(define-read-only (get-user-stats (owner principal))
  (map-get? user-statistics { owner: owner })
)

(define-read-only (get-plant-abandonment-stats (plant-name (string-ascii 50)))
  (map-get? plant-type-abandonment { plant-name: plant-name })
)

(define-read-only (calculate-adherence-rate (schedule-id uint))
  (let (
    (schedule-data (map-get? watering-schedules { schedule-id: schedule-id }))
  )
    (match schedule-data
      schedule (let (
        (total-expected (/ (calculate-days-between 
                            (get creation-block schedule) 
                            stacks-block-height)
                          (get intended-frequency-days schedule)))
        (actual-waterings (get total-waterings schedule))
      )
        (ok {
          expected: total-expected,
          actual: actual-waterings,
          adherence-percentage: (if (> total-expected u0)
                                 (/ (* actual-waterings u100) total-expected)
                                 u0)
        })
      )
      err-not-found
    )
  )
)

(define-read-only (get-global-statistics)
  (ok {
    total-schedules: (var-get total-schedules-created),
    total-abandoned: (var-get total-schedules-abandoned),
    total-waterings: (var-get total-waterings-logged),
    abandonment-rate: (if (> (var-get total-schedules-created) u0)
                       (/ (* (var-get total-schedules-abandoned) u100)
                          (var-get total-schedules-created))
                       u0)
  })
)

(define-read-only (get-current-schedule-id)
  (ok (var-get schedule-id-nonce))
)

;; title: watering-schedule-abandonment-speed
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

