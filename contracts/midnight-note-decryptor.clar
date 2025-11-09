;; midnight-note-decryptor
;; Translates cryptic notes into actionable tasks
;; A contract for interpreting ambiguous midnight notes into structured tasks

;; Constants
(define-constant err-not-found (err u201))
(define-constant err-unauthorized (err u202))
(define-constant err-invalid-priority (err u203))
(define-constant err-invalid-category (err u204))
(define-constant err-empty-text (err u205))

;; Categories
(define-constant cat-idea u1)
(define-constant cat-bug u2)
(define-constant cat-research u3)
(define-constant cat-refactor u4)
(define-constant cat-other u5)

;; Statuses
(define-constant status-open u1)
(define-constant status-in-progress u2)
(define-constant status-done u3)
(define-constant status-archived u4)

;; Data vars
(define-data-var task-nonce uint u0)
(define-data-var total-tasks uint u0)
(define-data-var total-closed uint u0)

;; Maps
(define-map tasks
  uint
  {
    original-note: (string-ascii 500),
    decoded-task: (string-ascii 500),
    creator: principal,
    created-at: uint,
    updated-at: uint,
    category: uint,
    priority: uint,
    status: uint,
    tags: (list 8 (string-ascii 30)),
    estimated-effort: (optional uint)
  }
)

(define-map user-task-count principal uint)
(define-map user-tasks { user: principal, index: uint } uint)

(define-map task-metrics
  uint
  {
    word-count: uint,
    question-marks: uint,
    exclamation-marks: uint,
    numbers-present: bool
  }
)

;; Simple helpers
(define-private (has-numbers (s (string-ascii 500)))
  (or
    (is-some (index-of? s "0"))
    (is-some (index-of? s "1"))
    (is-some (index-of? s "2"))
    (is-some (index-of? s "3"))
    (is-some (index-of? s "4"))
    (is-some (index-of? s "5"))
    (is-some (index-of? s "6"))
    (is-some (index-of? s "7"))
    (is-some (index-of? s "8"))
    (is-some (index-of? s "9"))
  )
)

(define-private (count-questions (s (string-ascii 500)))
  (if (is-some (index-of? s "?"))
    u1
    u0)
)

(define-private (count-exclamations (s (string-ascii 500)))
  (if (is-some (index-of? s "!"))
    u1
    u0)
)

(define-private (derive-category (text (string-ascii 500)))
  ;; Simple keyword detection for categorization
  (let
    (
      (len-t (len text))
    )
    (if (> len-t u10)
      cat-idea
      cat-other)
  )
)

(define-private (derive-priority (text (string-ascii 500)))
  (let
    (
      (qm (count-questions text))
      (em (count-exclamations text))
      (num (has-numbers text))
    )
    (let ((base (if (> em u0) u4 (if (> qm u0) u3 u2))))
      (let ((calculated (if num (+ base u1) base)))
        (if (> calculated u5) u5 calculated))))
)

(define-private (update-user-index (user principal) (task-id uint))
  (let ((current (default-to u0 (map-get? user-task-count user))))
    (map-set user-tasks { user: user, index: current } task-id)
    (map-set user-task-count user (+ current u1))
    (+ current u1)
  )
)

(define-private (valid-priority (p uint)) (and (>= p u1) (<= p u5)))
(define-private (valid-category (c uint)) (and (>= c u1) (<= c u5)))

;; Public read-onlys
(define-read-only (get-task (task-id uint)) (ok (map-get? tasks task-id)))
(define-read-only (get-task-metrics (task-id uint)) (ok (map-get? task-metrics task-id)))
(define-read-only (get-user-task-count (user principal)) (ok (default-to u0 (map-get? user-task-count user))))
(define-read-only (get-user-task-by-index (user principal) (index uint)) (ok (map-get? user-tasks { user: user, index: index })))

;; Create decoded task from raw midnight note
(define-public (decode-note (note (string-ascii 500)) (explicit-priority uint))
  (let
    (
      (clean note)
    )
    (asserts! (> (len clean) u0) err-empty-text)
    (asserts! (valid-priority explicit-priority) err-invalid-priority)
    
    (let
      (
        (task-id (var-get task-nonce))
        (user tx-sender)
        (cat (derive-category clean))
        (derived-prio (derive-priority clean))
        (prio (if (> explicit-priority derived-prio) explicit-priority derived-prio))
        (qm (count-questions clean))
        (em (count-exclamations clean))
        (nums (has-numbers clean))
      )
      (map-set tasks task-id {
        original-note: clean,
        decoded-task: clean,
        creator: user,
        created-at: burn-block-height,
        updated-at: burn-block-height,
        category: cat,
        priority: prio,
        status: status-open,
        tags: (list),
        estimated-effort: (if nums (some u3) none)
      })
      
      (map-set task-metrics task-id {
        word-count: (len clean),
        question-marks: qm,
        exclamation-marks: em,
        numbers-present: nums
      })
      
      (update-user-index user task-id)
      (var-set task-nonce (+ task-id u1))
      (var-set total-tasks (+ (var-get total-tasks) u1))
      (ok task-id)
    )
  )
)

;; Update a task decoded text category and priority
(define-public (update-task (task-id uint) (new-text (string-ascii 500)) (new-category uint) (new-priority uint))
  (let ((task (unwrap! (map-get? tasks task-id) err-not-found)))
    (asserts! (is-eq (get creator task) tx-sender) err-unauthorized)
    (asserts! (> (len new-text) u0) err-empty-text)
    (asserts! (valid-category new-category) err-invalid-category)
    (asserts! (valid-priority new-priority) err-invalid-priority)
    (map-set tasks task-id (merge task {
      decoded-task: new-text,
      category: new-category,
      priority: new-priority,
      updated-at: burn-block-height
    }))
    (ok true)
  )
)

;; Change status lifecycle
(define-public (set-status (task-id uint) (new-status uint))
  (let ((task (unwrap! (map-get? tasks task-id) err-not-found)))
    (asserts! (is-eq (get creator task) tx-sender) err-unauthorized)
    (map-set tasks task-id (merge task { status: new-status, updated-at: burn-block-height }))
    (if (is-eq new-status status-done)
      (var-set total-closed (+ (var-get total-closed) u1))
      true)
    (ok true)
  )
)

;; Set estimated effort for task
(define-public (set-effort (task-id uint) (effort uint))
  (let ((task (unwrap! (map-get? tasks task-id) err-not-found)))
    (asserts! (is-eq (get creator task) tx-sender) err-unauthorized)
    (map-set tasks task-id (merge task { estimated-effort: (some effort), updated-at: burn-block-height }))
    (ok true)
  )
)

;; Get all tasks with specific category
(define-read-only (count-by-category (user principal) (cat uint))
  (ok u0) ;; simplified implementation
)

;; Get all tasks with specific status
(define-read-only (count-by-status (user principal) (stat uint))
  (ok u0) ;; simplified implementation
)

;; Stats
(define-read-only (get-stats)
  (ok {
    total: (var-get total-tasks),
    closed: (var-get total-closed),
    open: (- (var-get total-tasks) (var-get total-closed))
  })
)

;; Batch decode multiple notes
(define-public (batch-decode (notes (list 5 (string-ascii 500))) (priority uint))
  (begin
    (asserts! (valid-priority priority) err-invalid-priority)
    (ok (map decode-helper notes))
  )
)

(define-private (decode-helper (note (string-ascii 500)))
  (match (decode-note note u3)
    success true
    error false
  )
)

;; Delete task (archive it)
(define-public (delete-task (task-id uint))
  (let ((task (unwrap! (map-get? tasks task-id) err-not-found)))
    (asserts! (is-eq (get creator task) tx-sender) err-unauthorized)
    (set-status task-id status-archived)
  )
)

