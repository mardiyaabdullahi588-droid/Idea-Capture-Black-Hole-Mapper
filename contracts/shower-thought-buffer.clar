;; shower-thought-buffer
;; Queues insights until hands are dry and phone is unlocked
;; A temporary holding space for brilliant ideas that strike at inconvenient moments

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-processed (err u103))
(define-constant err-invalid-priority (err u104))
(define-constant err-buffer-full (err u105))
(define-constant err-invalid-status (err u106))

;; Maximum buffer size per user
(define-constant max-buffer-size u100)

;; Data Variables
(define-data-var idea-nonce uint u0)
(define-data-var total-ideas-captured uint u0)
(define-data-var total-ideas-processed uint u0)

;; Define idea status options
(define-constant status-captured u1)
(define-constant status-processing u2)
(define-constant status-processed u3)
(define-constant status-archived u4)

;; Data Maps
(define-map ideas
  uint
  {
    content: (string-ascii 500),
    creator: principal,
    timestamp: uint,
    block-height: uint,
    priority: uint,
    status: uint,
    tags: (list 5 (string-ascii 50)),
    processed-at: (optional uint)
  }
)

(define-map user-idea-count principal uint)
(define-map user-ideas
  { user: principal, index: uint }
  uint
)

(define-map idea-metadata
  uint
  {
    word-count: uint,
    has-question: bool,
    urgency-level: uint
  }
)

;; Private Functions
(define-private (is-valid-priority (priority uint))
  (and (>= priority u1) (<= priority u5))
)

(define-private (is-valid-status (status uint))
  (or
    (is-eq status status-captured)
    (is-eq status status-processing)
    (is-eq status status-processed)
    (is-eq status status-archived)
  )
)

(define-private (calculate-urgency (priority uint) (has-question bool))
  (if has-question
    (+ priority u1)
    priority
  )
)

(define-private (increment-user-count (user principal))
  (let
    (
      (current-count (default-to u0 (map-get? user-idea-count user)))
    )
    (map-set user-idea-count user (+ current-count u1))
    (+ current-count u1)
  )
)

(define-private (check-buffer-capacity (user principal))
  (let
    (
      (current-count (default-to u0 (map-get? user-idea-count user)))
    )
    (< current-count max-buffer-size)
  )
)

;; Public Functions

;; Capture a new idea into the buffer
(define-public (capture-idea (content (string-ascii 500)) (priority uint) (tags (list 5 (string-ascii 50))))
  (let
    (
      (idea-id (var-get idea-nonce))
      (user tx-sender)
      (has-question (is-some (index-of? content "?")))
    )
    (asserts! (is-valid-priority priority) err-invalid-priority)
    (asserts! (check-buffer-capacity user) err-buffer-full)
    
    ;; Store the idea
    (map-set ideas idea-id {
      content: content,
      creator: user,
      timestamp: burn-block-height,
      block-height: burn-block-height,
      priority: priority,
      status: status-captured,
      tags: tags,
      processed-at: none
    })
    
    ;; Store metadata
    (map-set idea-metadata idea-id {
      word-count: (len content),
      has-question: has-question,
      urgency-level: (calculate-urgency priority has-question)
    })
    
    ;; Update user mapping
    (let
      (
        (user-count (increment-user-count user))
      )
      (map-set user-ideas { user: user, index: (- user-count u1) } idea-id)
    )
    
    ;; Increment counters
    (var-set idea-nonce (+ idea-id u1))
    (var-set total-ideas-captured (+ (var-get total-ideas-captured) u1))
    
    (ok idea-id)
  )
)

;; Retrieve a specific idea
(define-read-only (get-idea (idea-id uint))
  (ok (map-get? ideas idea-id))
)

;; Get idea metadata
(define-read-only (get-idea-metadata (idea-id uint))
  (ok (map-get? idea-metadata idea-id))
)

;; Update idea status
(define-public (update-status (idea-id uint) (new-status uint))
  (let
    (
      (idea (unwrap! (map-get? ideas idea-id) err-not-found))
    )
    (asserts! (is-eq (get creator idea) tx-sender) err-unauthorized)
    (asserts! (is-valid-status new-status) err-invalid-status)
    
    (map-set ideas idea-id (merge idea {
      status: new-status,
      processed-at: (if (is-eq new-status status-processed) 
                       (some burn-block-height) 
                       (get processed-at idea))
    }))
    
    (if (is-eq new-status status-processed)
      (var-set total-ideas-processed (+ (var-get total-ideas-processed) u1))
      true
    )
    
    (ok true)
  )
)

;; Get all ideas for a user
(define-read-only (get-user-idea-by-index (user principal) (index uint))
  (ok (map-get? user-ideas { user: user, index: index }))
)

;; Get user's total idea count
(define-read-only (get-user-idea-count (user principal))
  (ok (default-to u0 (map-get? user-idea-count user)))
)

;; Get statistics
(define-read-only (get-statistics)
  (ok {
    total-ideas: (var-get idea-nonce),
    total-captured: (var-get total-ideas-captured),
    total-processed: (var-get total-ideas-processed),
    processing-rate: (if (> (var-get total-ideas-captured) u0)
                        (/ (* (var-get total-ideas-processed) u100) (var-get total-ideas-captured))
                        u0)
  })
)

;; Batch process multiple ideas
(define-public (batch-update-status (idea-ids (list 10 uint)) (new-status uint))
  (begin
    (asserts! (is-valid-status new-status) err-invalid-status)
    (ok (map update-status-helper idea-ids))
  )
)

(define-private (update-status-helper (idea-id uint))
  (match (update-status idea-id status-processing)
    success true
    error false
  )
)

;; Archive old ideas
(define-public (archive-idea (idea-id uint))
  (let
    (
      (idea (unwrap! (map-get? ideas idea-id) err-not-found))
    )
    (asserts! (is-eq (get creator idea) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status idea) status-processed) err-invalid-status)
    
    (map-set ideas idea-id (merge idea { status: status-archived }))
    (ok true)
  )
)

;; Get buffer capacity status for user
(define-read-only (get-buffer-status (user principal))
  (let
    (
      (current-count (default-to u0 (map-get? user-idea-count user)))
    )
    (ok {
      used: current-count,
      available: (- max-buffer-size current-count),
      total: max-buffer-size,
      utilization-percent: (/ (* current-count u100) max-buffer-size)
    })
  )
)

;; title: shower-thought-buffer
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

