;; Temporal Snooze Engine Contract
;; Delays messages to the timeline where you actually have time

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-time (err u203))
(define-constant err-not-ready (err u204))
(define-constant err-unauthorized (err u205))
(define-constant err-already-delivered (err u206))

;; Timeline constants
(define-constant timeline-immediate u0)
(define-constant timeline-soon u1)
(define-constant timeline-later u2)
(define-constant timeline-eventually u3)
(define-constant timeline-someday u4)

;; Snooze duration multipliers (in blocks)
(define-constant duration-short u10)
(define-constant duration-medium u50)
(define-constant duration-long u100)
(define-constant duration-very-long u500)
(define-constant duration-extreme u1000)

;; Data Variables
(define-data-var total-messages uint u0)
(define-data-var total-snoozed uint u0)
(define-data-var total-delivered uint u0)
(define-data-var temporal-offset uint u0)

;; Data Maps
(define-map messages
  { message-id: uint }
  {
    owner: principal,
    content-hash: (buff 32),
    timeline: uint,
    snooze-until: uint,
    created-at: uint,
    delivered-at: (optional uint),
    is-locked: bool,
    lock-reason: (optional (string-ascii 50)),
    priority-boost: uint
  }
)

(define-map user-message-count
  { user: principal }
  { count: uint, active: uint }
)

(define-map timeline-statistics
  { timeline: uint }
  { count: uint }
)

(define-map temporal-windows
  { window-id: uint }
  {
    start-block: uint,
    end-block: uint,
    capacity: uint,
    used: uint,
    owner: principal
  }
)

;; Private Functions

(define-private (calculate-snooze-duration (timeline uint) (priority-boost uint))
  (let
    (
      (base-duration
        (if (is-eq timeline timeline-immediate)
          duration-short
          (if (is-eq timeline timeline-soon)
            duration-medium
            (if (is-eq timeline timeline-later)
              duration-long
              (if (is-eq timeline timeline-eventually)
                duration-very-long
                duration-extreme
              )
            )
          )
        )
      )
      (adjusted-duration (/ (* base-duration (- u100 priority-boost)) u100))
    )
    (if (> adjusted-duration u0)
      adjusted-duration
      u1
    )
  )
)

(define-private (calculate-unlock-block (duration uint))
  (+ stacks-block-height duration (var-get temporal-offset))
)

(define-private (update-timeline-stats (timeline uint))
  (let
    (
      (current-count (default-to u0 (get count (map-get? timeline-statistics { timeline: timeline }))))
    )
    (map-set timeline-statistics
      { timeline: timeline }
      { count: (+ current-count u1) }
    )
  )
)

(define-private (increment-user-message-count (user principal))
  (let
    (
      (user-data (default-to { count: u0, active: u0 } (map-get? user-message-count { user: user })))
    )
    (map-set user-message-count
      { user: user }
      { count: (+ (get count user-data) u1), active: (+ (get active user-data) u1) }
    )
  )
)

(define-private (decrement-user-active-count (user principal))
  (let
    (
      (user-data (default-to { count: u0, active: u0 } (map-get? user-message-count { user: user })))
      (current-active (get active user-data))
    )
    (map-set user-message-count
      { user: user }
      { count: (get count user-data), active: (if (> current-active u0) (- current-active u1) u0) }
    )
  )
)

;; Public Functions

(define-public (create-message (content-hash (buff 32)) (timeline uint) (priority-boost uint))
  (let
    (
      (message-id (+ (var-get total-messages) u1))
      (duration (calculate-snooze-duration timeline priority-boost))
      (unlock-block (calculate-unlock-block duration))
    )
    (asserts! (<= timeline timeline-someday) err-invalid-time)
    (asserts! (<= priority-boost u100) err-invalid-time)
    (asserts! (is-none (map-get? messages { message-id: message-id })) err-already-exists)
    
    (map-set messages
      { message-id: message-id }
      {
        owner: tx-sender,
        content-hash: content-hash,
        timeline: timeline,
        snooze-until: unlock-block,
        created-at: stacks-block-height,
        delivered-at: none,
        is-locked: true,
        lock-reason: (some "Temporal lock active"),
        priority-boost: priority-boost
      }
    )
    
    (var-set total-messages message-id)
    (var-set total-snoozed (+ (var-get total-snoozed) u1))
    (update-timeline-stats timeline)
    (increment-user-message-count tx-sender)
    
    (ok message-id)
  )
)

(define-public (deliver-message (message-id uint))
  (let
    (
      (message-data (unwrap! (map-get? messages { message-id: message-id }) err-not-found))
    )
    (asserts! (is-eq (get owner message-data) tx-sender) err-unauthorized)
    (asserts! (>= stacks-block-height (get snooze-until message-data)) err-not-ready)
    (asserts! (is-none (get delivered-at message-data)) err-already-delivered)
    
    (map-set messages
      { message-id: message-id }
      (merge message-data {
        delivered-at: (some stacks-block-height),
        is-locked: false,
        lock-reason: none
      })
    )
    
    (var-set total-delivered (+ (var-get total-delivered) u1))
    (decrement-user-active-count tx-sender)
    
    (ok true)
  )
)

(define-public (extend-snooze (message-id uint) (additional-blocks uint))
  (let
    (
      (message-data (unwrap! (map-get? messages { message-id: message-id }) err-not-found))
      (new-unlock (+ (get snooze-until message-data) additional-blocks))
    )
    (asserts! (is-eq (get owner message-data) tx-sender) err-unauthorized)
    (asserts! (is-none (get delivered-at message-data)) err-already-delivered)
    (asserts! (> additional-blocks u0) err-invalid-time)
    
    (map-set messages
      { message-id: message-id }
      (merge message-data {
        snooze-until: new-unlock
      })
    )
    
    (ok new-unlock)
  )
)

(define-public (cancel-snooze (message-id uint))
  (let
    (
      (message-data (unwrap! (map-get? messages { message-id: message-id }) err-not-found))
    )
    (asserts! (is-eq (get owner message-data) tx-sender) err-unauthorized)
    (asserts! (is-none (get delivered-at message-data)) err-already-delivered)
    
    (map-set messages
      { message-id: message-id }
      (merge message-data {
        snooze-until: stacks-block-height,
        is-locked: false,
        lock-reason: (some "Snooze cancelled")
      })
    )
    
    (ok true)
  )
)

(define-public (batch-deliver (message-ids (list 20 uint)))
  (ok (map deliver-message-helper message-ids))
)

(define-private (deliver-message-helper (message-id uint))
  (match (deliver-message message-id)
    success true
    error false
  )
)

(define-public (create-temporal-window (start-offset uint) (duration uint) (capacity uint))
  (let
    (
      (window-id (+ (var-get total-messages) u1))
      (start-block (+ stacks-block-height start-offset))
      (end-block (+ start-block duration))
    )
    (asserts! (> duration u0) err-invalid-time)
    (asserts! (> capacity u0) err-invalid-time)
    
    (map-set temporal-windows
      { window-id: window-id }
      {
        start-block: start-block,
        end-block: end-block,
        capacity: capacity,
        used: u0,
        owner: tx-sender
      }
    )
    
    (ok window-id)
  )
)

;; Read-only Functions

(define-read-only (get-message-info (message-id uint))
  (ok (unwrap! (map-get? messages { message-id: message-id }) err-not-found))
)

(define-read-only (is-message-ready (message-id uint))
  (let
    (
      (message-data (unwrap! (map-get? messages { message-id: message-id }) err-not-found))
    )
    (ok (>= stacks-block-height (get snooze-until message-data)))
  )
)

(define-read-only (get-time-remaining (message-id uint))
  (let
    (
      (message-data (unwrap! (map-get? messages { message-id: message-id }) err-not-found))
      (unlock-block (get snooze-until message-data))
    )
    (if (>= stacks-block-height unlock-block)
      (ok u0)
      (ok (- unlock-block stacks-block-height))
    )
  )
)

(define-read-only (get-total-messages)
  (ok (var-get total-messages))
)

(define-read-only (get-total-snoozed)
  (ok (var-get total-snoozed))
)

(define-read-only (get-total-delivered)
  (ok (var-get total-delivered))
)

(define-read-only (get-delivery-rate)
  (let
    (
      (total (var-get total-snoozed))
      (delivered (var-get total-delivered))
    )
    (if (> total u0)
      (ok (/ (* delivered u100) total))
      (ok u0)
    )
  )
)

(define-read-only (get-user-message-stats (user principal))
  (ok (default-to { count: u0, active: u0 } (map-get? user-message-count { user: user })))
)

(define-read-only (get-timeline-count (timeline uint))
  (ok (default-to u0 (get count (map-get? timeline-statistics { timeline: timeline }))))
)

(define-read-only (get-temporal-window (window-id uint))
  (ok (unwrap! (map-get? temporal-windows { window-id: window-id }) err-not-found))
)

(define-read-only (is-window-active (window-id uint))
  (let
    (
      (window-data (unwrap! (map-get? temporal-windows { window-id: window-id }) err-not-found))
    )
    (ok (and
      (>= stacks-block-height (get start-block window-data))
      (<= stacks-block-height (get end-block window-data))
    ))
  )
)

(define-read-only (get-current-block)
  (ok stacks-block-height)
)

(define-read-only (get-temporal-offset)
  (ok (var-get temporal-offset))
)

;; title: temporal-snooze-engine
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

