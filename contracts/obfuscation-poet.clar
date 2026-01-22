;; title: obfuscation-poet
;; version: 1.0.0
;; summary: Rewrites unclear documentation to be artfully incomprehensible
;; description: Manages obfuscation levels, stores original and obfuscated text

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-level (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-input (err u105))

;; Maximum obfuscation level allowed
(define-constant max-obfuscation-level u10)

;; data vars
(define-data-var doc-id-nonce uint u0)
(define-data-var total-docs uint u0)
(define-data-var contract-paused bool false)

;; data maps
;; Store documentation entries with original and obfuscated text
(define-map documentation-entries
  { doc-id: uint }
  {
    author: principal,
    original-text: (string-ascii 400),
    obfuscated-text: (string-ascii 500),
    obfuscation-level: uint,
    timestamp: uint,
    active: bool
  }
)

;; Track user's documentation submissions
(define-map user-submissions
  { user: principal }
  { submission-count: uint, last-submission: uint }
)

;; Store obfuscation statistics
(define-map obfuscation-stats
  { level: uint }
  { usage-count: uint }
)

;; Store approved obfuscators who can modify entries
(define-map approved-obfuscators
  { obfuscator: principal }
  { approved: bool, approval-date: uint }
)

;; private functions

;; Generate obfuscated text based on level
(define-private (generate-obfuscation (original (string-ascii 400)) (level uint))
  (if (<= level u3)
    ;; Light obfuscation - add prefix
    (concat "[Slightly unclear] " original)
    (if (<= level u6)
      ;; Medium obfuscation - add philosophical prefix
      (concat "[Philosophically speaking] " original)
      ;; Heavy obfuscation - full philosophical mode
      (concat "[In the grand tapestry of existence] " original)
    )
  )
)

;; Update statistics for obfuscation level
(define-private (update-level-stats (level uint))
  (let
    (
      (current-stats (default-to { usage-count: u0 } (map-get? obfuscation-stats { level: level })))
    )
    (map-set obfuscation-stats
      { level: level }
      { usage-count: (+ (get usage-count current-stats) u1) }
    )
  )
)

;; Check if user is authorized
(define-private (is-authorized (user principal))
  (or
    (is-eq user contract-owner)
    (default-to false (get approved (map-get? approved-obfuscators { obfuscator: user })))
  )
)

;; public functions

;; Submit new documentation for obfuscation
(define-public (submit-documentation (original-text (string-ascii 400)) (obfuscation-level uint))
  (let
    (
      (new-doc-id (+ (var-get doc-id-nonce) u1))
      (obfuscated (generate-obfuscation original-text obfuscation-level))
      (current-stacks-block-height stacks-block-height)
      (user-stats (default-to { submission-count: u0, last-submission: u0 }
                               (map-get? user-submissions { user: tx-sender })))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (<= obfuscation-level max-obfuscation-level) err-invalid-level)
    (asserts! (> (len original-text) u0) err-invalid-input)
    
    ;; Store the documentation entry
    (map-set documentation-entries
      { doc-id: new-doc-id }
      {
        author: tx-sender,
        original-text: original-text,
        obfuscated-text: obfuscated,
        obfuscation-level: obfuscation-level,
        timestamp: current-stacks-block-height,
        active: true
      }
    )
    
    ;; Update user submission stats
    (map-set user-submissions
      { user: tx-sender }
      {
        submission-count: (+ (get submission-count user-stats) u1),
        last-submission: current-stacks-block-height
      }
    )
    
    ;; Update level statistics
    (update-level-stats obfuscation-level)
    
    ;; Increment counters
    (var-set doc-id-nonce new-doc-id)
    (var-set total-docs (+ (var-get total-docs) u1))
    
    (ok new-doc-id)
  )
)

;; Update obfuscation level for existing documentation
(define-public (update-obfuscation-level (doc-id uint) (new-level uint))
  (let
    (
      (doc-entry (unwrap! (map-get? documentation-entries { doc-id: doc-id }) err-not-found))
      (new-obfuscated (generate-obfuscation (get original-text doc-entry) new-level))
    )
    (asserts! (is-authorized tx-sender) err-unauthorized)
    (asserts! (<= new-level max-obfuscation-level) err-invalid-level)
    (asserts! (get active doc-entry) err-not-found)
    
    ;; Update the entry with new obfuscation
    (map-set documentation-entries
      { doc-id: doc-id }
      (merge doc-entry {
        obfuscated-text: new-obfuscated,
        obfuscation-level: new-level
      })
    )
    
    (update-level-stats new-level)
    (ok true)
  )
)

;; Deactivate a documentation entry
(define-public (deactivate-documentation (doc-id uint))
  (let
    (
      (doc-entry (unwrap! (map-get? documentation-entries { doc-id: doc-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get author doc-entry)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (get active doc-entry) err-not-found)
    
    (map-set documentation-entries
      { doc-id: doc-id }
      (merge doc-entry { active: false })
    )
    
    (ok true)
  )
)

;; Approve an obfuscator
(define-public (approve-obfuscator (obfuscator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set approved-obfuscators
      { obfuscator: obfuscator }
      { approved: true, approval-date: stacks-block-height }
    )
    (ok true)
  )
)

;; Revoke obfuscator approval
(define-public (revoke-obfuscator (obfuscator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set approved-obfuscators
      { obfuscator: obfuscator }
      { approved: false, approval-date: stacks-block-height }
    )
    (ok true)
  )
)

;; Pause contract operations
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Resume contract operations
(define-public (resume-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

;; read only functions

;; Get obfuscated documentation by ID
(define-read-only (get-obfuscated-doc (doc-id uint))
  (ok (map-get? documentation-entries { doc-id: doc-id }))
)

;; Get original documentation (only for author or authorized)
(define-read-only (get-original-doc (doc-id uint))
  (let
    (
      (doc-entry (unwrap! (map-get? documentation-entries { doc-id: doc-id }) err-not-found))
    )
    (if (or (is-eq tx-sender (get author doc-entry)) (is-authorized tx-sender))
      (ok (some (get original-text doc-entry)))
      err-unauthorized
    )
  )
)

;; Get user submission statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-submissions { user: user }))
)

;; Get obfuscation level statistics
(define-read-only (get-level-stats (level uint))
  (ok (map-get? obfuscation-stats { level: level }))
)

;; Get total number of documents
(define-read-only (get-total-docs)
  (ok (var-get total-docs))
)

;; Check if obfuscator is approved
(define-read-only (is-obfuscator-approved (obfuscator principal))
  (ok (default-to false (get approved (map-get? approved-obfuscators { obfuscator: obfuscator }))))
)

;; Check if contract is paused
(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)


