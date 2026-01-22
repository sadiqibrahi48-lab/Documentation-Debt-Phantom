;; title: deadline-negotiator
;; version: 1.0.0
;; summary: Converts 'doc this by Friday' into open-ended philosophical questions
;; description: Manages deadline submission, philosophical question generation, and deadline status tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-deadline-passed (err u205))
(define-constant err-invalid-status (err u206))

;; Status constants
(define-constant status-pending u1)
(define-constant status-negotiating u2)
(define-constant status-philosophical u3)
(define-constant status-resolved u4)
(define-constant status-abandoned u5)

;; data vars
(define-data-var deadline-id-nonce uint u0)
(define-data-var total-deadlines uint u0)
(define-data-var total-philosophical uint u0)
(define-data-var contract-active bool true)

;; data maps
;; Store deadline entries
(define-map deadline-entries
  { deadline-id: uint }
  {
    submitter: principal,
    original-request: (string-ascii 400),
    philosophical-question: (string-ascii 500),
    original-deadline: uint,
    status: uint,
    submission-block: uint,
    resolution-block: uint
  }
)

;; Track user deadline submissions
(define-map user-deadline-stats
  { user: principal }
  { total-submitted: uint, total-resolved: uint, total-philosophical: uint }
)

;; Store negotiation history
(define-map negotiation-history
  { deadline-id: uint, entry-num: uint }
  { negotiator: principal, comment: (string-ascii 200), stacks-block-height: uint }
)

;; Track negotiation count per deadline
(define-map negotiation-counts
  { deadline-id: uint }
  { count: uint }
)

;; Store approved negotiators
(define-map approved-negotiators
  { negotiator: principal }
  { approved: bool, approval-block: uint }
)

;; private functions

;; Generate philosophical question based on original request
(define-private (generate-philosophical-question (original (string-ascii 400)) (deadline uint))
  (if (< deadline stacks-block-height)
    (concat "What is the nature of time? " original)
    (if (< (- deadline stacks-block-height) u1000)
      (concat "Does urgency exist? " original)
      (concat "Should we contemplate: " original)
    )
  )
)

;; Update user statistics
(define-private (update-user-stats (user principal) (stat-type (string-ascii 20)))
  (let
    (
      (current-stats (default-to
        { total-submitted: u0, total-resolved: u0, total-philosophical: u0 }
        (map-get? user-deadline-stats { user: user })
      ))
    )
    (if (is-eq stat-type "submitted")
      (map-set user-deadline-stats
        { user: user }
        (merge current-stats { total-submitted: (+ (get total-submitted current-stats) u1) })
      )
      (if (is-eq stat-type "resolved")
        (map-set user-deadline-stats
          { user: user }
          (merge current-stats { total-resolved: (+ (get total-resolved current-stats) u1) })
        )
        (if (is-eq stat-type "philosophical")
          (map-set user-deadline-stats
            { user: user }
            (merge current-stats { total-philosophical: (+ (get total-philosophical current-stats) u1) })
          )
          false
        )
      )
    )
  )
)

;; Check if user is authorized negotiator
(define-private (is-authorized-negotiator (user principal))
  (or
    (is-eq user contract-owner)
    (default-to false (get approved (map-get? approved-negotiators { negotiator: user })))
  )
)

;; Validate status transition
(define-private (is-valid-status-transition (current-status uint) (new-status uint))
  (or
    (and (is-eq current-status status-pending) (is-eq new-status status-negotiating))
    (and (is-eq current-status status-negotiating) (is-eq new-status status-philosophical))
    (and (is-eq current-status status-philosophical) (is-eq new-status status-resolved))
    (and (is-eq current-status status-negotiating) (is-eq new-status status-resolved))
    (and (< current-status status-resolved) (is-eq new-status status-abandoned))
  )
)

;; public functions

;; Submit a new deadline for negotiation
(define-public (submit-deadline (request (string-ascii 400)) (deadline-block uint))
  (let
    (
      (new-deadline-id (+ (var-get deadline-id-nonce) u1))
      (philosophical (generate-philosophical-question request deadline-block))
    )
    (asserts! (var-get contract-active) err-unauthorized)
    (asserts! (> (len request) u0) err-invalid-input)
    (asserts! (> deadline-block stacks-block-height) err-deadline-passed)
    
    ;; Store the deadline entry
    (map-set deadline-entries
      { deadline-id: new-deadline-id }
      {
        submitter: tx-sender,
        original-request: request,
        philosophical-question: philosophical,
        original-deadline: deadline-block,
        status: status-pending,
        submission-block: stacks-block-height,
        resolution-block: u0
      }
    )
    
    ;; Initialize negotiation count
    (map-set negotiation-counts
      { deadline-id: new-deadline-id }
      { count: u0 }
    )
    
    ;; Update statistics
    (update-user-stats tx-sender "submitted")
    (var-set deadline-id-nonce new-deadline-id)
    (var-set total-deadlines (+ (var-get total-deadlines) u1))
    
    (ok new-deadline-id)
  )
)

;; Add negotiation comment to deadline
(define-public (add-negotiation-comment (deadline-id uint) (comment (string-ascii 200)))
  (let
    (
      (deadline-entry (unwrap! (map-get? deadline-entries { deadline-id: deadline-id }) err-not-found))
      (neg-count (default-to { count: u0 } (map-get? negotiation-counts { deadline-id: deadline-id })))
      (new-count (+ (get count neg-count) u1))
    )
    (asserts! (is-authorized-negotiator tx-sender) err-unauthorized)
    (asserts! (< (get status deadline-entry) status-resolved) err-invalid-status)
    (asserts! (> (len comment) u0) err-invalid-input)
    
    ;; Store negotiation comment
    (map-set negotiation-history
      { deadline-id: deadline-id, entry-num: new-count }
      { negotiator: tx-sender, comment: comment, stacks-block-height: stacks-block-height }
    )
    
    ;; Update negotiation count
    (map-set negotiation-counts
      { deadline-id: deadline-id }
      { count: new-count }
    )
    
    ;; Update deadline status to negotiating if still pending
    (if (is-eq (get status deadline-entry) status-pending)
      (map-set deadline-entries
        { deadline-id: deadline-id }
        (merge deadline-entry { status: status-negotiating })
      )
      true
    )
    
    (ok new-count)
  )
)

;; Transform deadline into philosophical question
(define-public (transform-to-philosophical (deadline-id uint))
  (let
    (
      (deadline-entry (unwrap! (map-get? deadline-entries { deadline-id: deadline-id }) err-not-found))
    )
    (asserts! (is-authorized-negotiator tx-sender) err-unauthorized)
    (asserts! (is-valid-status-transition (get status deadline-entry) status-philosophical) err-invalid-status)
    
    ;; Update to philosophical status
    (map-set deadline-entries
      { deadline-id: deadline-id }
      (merge deadline-entry { status: status-philosophical })
    )
    
    ;; Update statistics
    (update-user-stats (get submitter deadline-entry) "philosophical")
    (var-set total-philosophical (+ (var-get total-philosophical) u1))
    
    (ok true)
  )
)

;; Resolve a deadline
(define-public (resolve-deadline (deadline-id uint))
  (let
    (
      (deadline-entry (unwrap! (map-get? deadline-entries { deadline-id: deadline-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get submitter deadline-entry)) (is-authorized-negotiator tx-sender)) err-unauthorized)
    (asserts! (< (get status deadline-entry) status-resolved) err-invalid-status)
    
    ;; Mark as resolved
    (map-set deadline-entries
      { deadline-id: deadline-id }
      (merge deadline-entry {
        status: status-resolved,
        resolution-block: stacks-block-height
      })
    )
    
    ;; Update statistics
    (update-user-stats (get submitter deadline-entry) "resolved")
    
    (ok true)
  )
)

;; Abandon a deadline
(define-public (abandon-deadline (deadline-id uint))
  (let
    (
      (deadline-entry (unwrap! (map-get? deadline-entries { deadline-id: deadline-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get submitter deadline-entry)) (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (< (get status deadline-entry) status-resolved) err-invalid-status)
    
    ;; Mark as abandoned
    (map-set deadline-entries
      { deadline-id: deadline-id }
      (merge deadline-entry {
        status: status-abandoned,
        resolution-block: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Approve a negotiator
(define-public (approve-negotiator (negotiator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set approved-negotiators
      { negotiator: negotiator }
      { approved: true, approval-block: stacks-block-height }
    )
    (ok true)
  )
)

;; Revoke negotiator approval
(define-public (revoke-negotiator (negotiator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set approved-negotiators
      { negotiator: negotiator }
      { approved: false, approval-block: stacks-block-height }
    )
    (ok true)
  )
)

;; Deactivate contract
(define-public (deactivate-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active false)
    (ok true)
  )
)

;; Activate contract
(define-public (activate-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active true)
    (ok true)
  )
)

;; read only functions

;; Get deadline entry by ID
(define-read-only (get-deadline (deadline-id uint))
  (ok (map-get? deadline-entries { deadline-id: deadline-id }))
)

;; Get philosophical question for deadline
(define-read-only (get-philosophical-question (deadline-id uint))
  (let
    (
      (deadline-entry (unwrap! (map-get? deadline-entries { deadline-id: deadline-id }) err-not-found))
    )
    (ok (get philosophical-question deadline-entry))
  )
)

;; Get negotiation history entry
(define-read-only (get-negotiation-entry (deadline-id uint) (entry-num uint))
  (ok (map-get? negotiation-history { deadline-id: deadline-id, entry-num: entry-num }))
)

;; Get total negotiation count for deadline
(define-read-only (get-negotiation-count (deadline-id uint))
  (ok (default-to { count: u0 } (map-get? negotiation-counts { deadline-id: deadline-id })))
)

;; Get user statistics
(define-read-only (get-user-deadline-stats (user principal))
  (ok (map-get? user-deadline-stats { user: user }))
)

;; Get total deadlines
(define-read-only (get-total-deadlines)
  (ok (var-get total-deadlines))
)

;; Get total philosophical transformations
(define-read-only (get-total-philosophical)
  (ok (var-get total-philosophical))
)

;; Check if negotiator is approved
(define-read-only (is-negotiator-approved (negotiator principal))
  (ok (default-to false (get approved (map-get? approved-negotiators { negotiator: negotiator }))))
)

;; Check if contract is active
(define-read-only (is-contract-active)
  (ok (var-get contract-active))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)


