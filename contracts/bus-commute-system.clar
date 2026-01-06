;; Tokenized School Bus Commute System
;; A comprehensive smart contract for managing school bus transportation with tokenized payments

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-not-registered (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-invalid-route (err u106))
(define-constant err-trip-not-found (err u107))
(define-constant err-contract-paused (err u108))
(define-constant err-refund-not-approved (err u109))
(define-constant err-invalid-capacity (err u110))
(define-constant err-student-not-registered (err u111))
(define-constant err-duplicate-trip (err u112))

;; Data Variables
(define-data-var token-price uint u100000) ;; Price in micro-STX per token
(define-data-var contract-paused bool false)
(define-data-var total-trips-completed uint u0)
(define-data-var total-tokens-sold uint u0)
(define-data-var total-revenue uint u0)
(define-data-var next-trip-id uint u1)
(define-data-var next-route-id uint u1)

;; Data Maps

;; Parent account information
(define-map parent-accounts
  principal
  {
    token-balance: uint,
    total-purchased: uint,
    total-spent: uint,
    registered-at: uint,
    active: bool
  }
)

;; Student information linked to parents
(define-map students
  uint ;; student-id
  {
    parent: principal,
    name: (string-ascii 50),
    grade: uint,
    registered-at: uint,
    total-trips: uint
  }
)

;; Map parent to list of student IDs
(define-map parent-students
  principal
  (list 10 uint)
)

(define-data-var next-student-id uint u1)

;; Bus operator information
(define-map operators
  principal
  {
    name: (string-ascii 100),
    approved: bool,
    total-trips: uint,
    total-earned: uint,
    registered-at: uint,
    active: bool
  }
)

;; Route information
(define-map routes
  uint ;; route-id
  {
    operator: principal,
    route-name: (string-ascii 100),
    capacity: uint,
    token-cost-per-trip: uint,
    origin: (string-ascii 100),
    destination: (string-ascii 100),
    active: bool,
    created-at: uint
  }
)

;; Trip records
(define-map trips
  uint ;; trip-id
  {
    route-id: uint,
    operator: principal,
    student-ids: (list 50 uint),
    passenger-count: uint,
    timestamp: uint,
    total-tokens-collected: uint,
    completed: bool
  }
)

;; Refund requests
(define-map refund-requests
  { parent: principal, request-id: uint }
  {
    amount: uint,
    reason: (string-ascii 200),
    requested-at: uint,
    approved: bool,
    processed: bool
  }
)

(define-data-var next-refund-id uint u1)

;; Administrator access control
(define-map administrators principal bool)

;; Read-only functions

(define-read-only (get-token-price)
  (ok (var-get token-price))
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-parent-account (parent principal))
  (ok (map-get? parent-accounts parent))
)

(define-read-only (get-parent-balance (parent principal))
  (ok (get token-balance (default-to 
    { token-balance: u0, total-purchased: u0, total-spent: u0, registered-at: u0, active: false }
    (map-get? parent-accounts parent))))
)

(define-read-only (get-operator (operator principal))
  (ok (map-get? operators operator))
)

(define-read-only (get-route (route-id uint))
  (ok (map-get? routes route-id))
)

(define-read-only (get-trip (trip-id uint))
  (ok (map-get? trips trip-id))
)

(define-read-only (get-student (student-id uint))
  (ok (map-get? students student-id))
)

(define-read-only (get-parent-students (parent principal))
  (ok (default-to (list) (map-get? parent-students parent)))
)

(define-read-only (get-system-stats)
  (ok {
    total-trips: (var-get total-trips-completed),
    total-tokens-sold: (var-get total-tokens-sold),
    total-revenue: (var-get total-revenue),
    token-price: (var-get token-price),
    paused: (var-get contract-paused)
  })
)

(define-read-only (is-operator-approved (operator principal))
  (ok (get approved (default-to 
    { name: "", approved: false, total-trips: u0, total-earned: u0, registered-at: u0, active: false }
    (map-get? operators operator))))
)

(define-read-only (is-administrator (user principal))
  (ok (default-to false (map-get? administrators user)))
)

;; Private functions

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (check-administrator)
  (or (is-contract-owner) (default-to false (map-get? administrators tx-sender)))
)

;; Public functions

;; Administrative functions

(define-public (add-administrator (admin principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set administrators admin true))
  )
)

(define-public (remove-administrator (admin principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-delete administrators admin))
  )
)

(define-public (set-token-price (new-price uint))
  (begin
    (asserts! (check-administrator) err-not-authorized)
    (asserts! (> new-price u0) err-invalid-amount)
    (var-set token-price new-price)
    (ok true)
  )
)

(define-public (toggle-contract-pause)
  (begin
    (asserts! (check-administrator) err-not-authorized)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

;; Operator management

(define-public (register-operator (name (string-ascii 100)))
  (let
    ((existing-operator (map-get? operators tx-sender)))
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-none existing-operator) err-already-registered)
    (ok (map-set operators tx-sender {
      name: name,
      approved: false,
      total-trips: u0,
      total-earned: u0,
      registered-at: stacks-block-height,
      active: true
    }))
  )
)

(define-public (approve-operator (operator principal))
  (let
    ((operator-data (unwrap! (map-get? operators operator) err-not-registered)))
    (asserts! (check-administrator) err-not-authorized)
    (ok (map-set operators operator (merge operator-data { approved: true })))
  )
)

(define-public (create-route 
  (route-name (string-ascii 100))
  (capacity uint)
  (token-cost uint)
  (origin (string-ascii 100))
  (destination (string-ascii 100)))
  (let
    (
      (operator-data (unwrap! (map-get? operators tx-sender) err-not-registered))
      (route-id (var-get next-route-id))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get approved operator-data) err-not-authorized)
    (asserts! (> capacity u0) err-invalid-capacity)
    (asserts! (> token-cost u0) err-invalid-amount)
    (map-set routes route-id {
      operator: tx-sender,
      route-name: route-name,
      capacity: capacity,
      token-cost-per-trip: token-cost,
      origin: origin,
      destination: destination,
      active: true,
      created-at: stacks-block-height
    })
    (var-set next-route-id (+ route-id u1))
    (ok route-id)
  )
)

(define-public (update-route-capacity (route-id uint) (new-capacity uint))
  (let
    ((route-data (unwrap! (map-get? routes route-id) err-invalid-route)))
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq tx-sender (get operator route-data)) err-not-authorized)
    (asserts! (> new-capacity u0) err-invalid-capacity)
    (ok (map-set routes route-id (merge route-data { capacity: new-capacity })))
  )
)

(define-public (deactivate-route (route-id uint))
  (let
    ((route-data (unwrap! (map-get? routes route-id) err-invalid-route)))
    (asserts! (is-eq tx-sender (get operator route-data)) err-not-authorized)
    (ok (map-set routes route-id (merge route-data { active: false })))
  )
)

;; Parent and student management

(define-public (register-parent)
  (let
    ((existing-parent (map-get? parent-accounts tx-sender)))
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-none existing-parent) err-already-registered)
    (ok (map-set parent-accounts tx-sender {
      token-balance: u0,
      total-purchased: u0,
      total-spent: u0,
      registered-at: stacks-block-height,
      active: true
    }))
  )
)

(define-public (register-student (name (string-ascii 50)) (grade uint))
  (let
    (
      (parent-data (unwrap! (map-get? parent-accounts tx-sender) err-not-registered))
      (student-id (var-get next-student-id))
      (current-students (default-to (list) (map-get? parent-students tx-sender)))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get active parent-data) err-not-authorized)
    (map-set students student-id {
      parent: tx-sender,
      name: name,
      grade: grade,
      registered-at: stacks-block-height,
      total-trips: u0
    })
    (map-set parent-students tx-sender (unwrap-panic (as-max-len? (append current-students student-id) u10)))
    (var-set next-student-id (+ student-id u1))
    (ok student-id)
  )
)

;; Token purchase and management

(define-public (purchase-tokens (token-amount uint))
  (let
    (
      (parent-data (unwrap! (map-get? parent-accounts tx-sender) err-not-registered))
      (price (var-get token-price))
      (total-cost (* token-amount price))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> token-amount u0) err-invalid-amount)
    (asserts! (get active parent-data) err-not-authorized)
    (try! (stx-transfer? total-cost tx-sender (as-contract tx-sender)))
    (map-set parent-accounts tx-sender (merge parent-data {
      token-balance: (+ (get token-balance parent-data) token-amount),
      total-purchased: (+ (get total-purchased parent-data) token-amount)
    }))
    (var-set total-tokens-sold (+ (var-get total-tokens-sold) token-amount))
    (var-set total-revenue (+ (var-get total-revenue) total-cost))
    (ok token-amount)
  )
)

(define-public (request-refund (amount uint) (reason (string-ascii 200)))
  (let
    (
      (parent-data (unwrap! (map-get? parent-accounts tx-sender) err-not-registered))
      (request-id (var-get next-refund-id))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (>= (get token-balance parent-data) amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)
    (map-set refund-requests { parent: tx-sender, request-id: request-id } {
      amount: amount,
      reason: reason,
      requested-at: stacks-block-height,
      approved: false,
      processed: false
    })
    (var-set next-refund-id (+ request-id u1))
    (ok request-id)
  )
)

(define-public (approve-refund (parent principal) (request-id uint))
  (let
    ((refund-data (unwrap! (map-get? refund-requests { parent: parent, request-id: request-id }) err-not-registered)))
    (asserts! (check-administrator) err-not-authorized)
    (asserts! (not (get processed refund-data)) err-refund-not-approved)
    (ok (map-set refund-requests { parent: parent, request-id: request-id } (merge refund-data { approved: true })))
  )
)

(define-public (process-refund (request-id uint))
  (let
    (
      (parent-data (unwrap! (map-get? parent-accounts tx-sender) err-not-registered))
      (refund-data (unwrap! (map-get? refund-requests { parent: tx-sender, request-id: request-id }) err-not-registered))
      (refund-amount (get amount refund-data))
      (stx-refund (* refund-amount (var-get token-price)))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get approved refund-data) err-refund-not-approved)
    (asserts! (not (get processed refund-data)) err-refund-not-approved)
    (asserts! (>= (get token-balance parent-data) refund-amount) err-insufficient-balance)
    (try! (as-contract (stx-transfer? stx-refund tx-sender tx-sender)))
    (map-set parent-accounts tx-sender (merge parent-data {
      token-balance: (- (get token-balance parent-data) refund-amount)
    }))
    (map-set refund-requests { parent: tx-sender, request-id: request-id } (merge refund-data { processed: true }))
    (ok true)
  )
)

;; Trip recording and payment

(define-public (record-trip (route-id uint) (student-ids (list 50 uint)))
  (let
    (
      (route-data (unwrap! (map-get? routes route-id) err-invalid-route))
      (operator-data (unwrap! (map-get? operators tx-sender) err-not-registered))
      (trip-id (var-get next-trip-id))
      (passenger-count (len student-ids))
      (token-cost (get token-cost-per-trip route-data))
      (total-tokens (* token-cost passenger-count))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq tx-sender (get operator route-data)) err-not-authorized)
    (asserts! (get active route-data) err-invalid-route)
    (asserts! (get approved operator-data) err-not-authorized)
    (asserts! (<= passenger-count (get capacity route-data)) err-invalid-capacity)
    (try! (process-trip-payments student-ids token-cost))
    (map-set trips trip-id {
      route-id: route-id,
      operator: tx-sender,
      student-ids: student-ids,
      passenger-count: passenger-count,
      timestamp: stacks-block-height,
      total-tokens-collected: total-tokens,
      completed: true
    })
    (update-student-trip-counts student-ids)
    (map-set operators tx-sender (merge operator-data {
      total-trips: (+ (get total-trips operator-data) u1),
      total-earned: (+ (get total-earned operator-data) total-tokens)
    }))
    (var-set next-trip-id (+ trip-id u1))
    (var-set total-trips-completed (+ (var-get total-trips-completed) u1))
    (ok trip-id)
  )
)

(define-private (process-trip-payments (student-ids (list 50 uint)) (token-cost uint))
  (let
    ((result-data (fold process-single-payment student-ids { cost: token-cost, result: (ok true) })))
    (get result result-data)
  )
)

(define-private (process-single-payment (student-id uint) (acc { cost: uint, result: (response bool uint) }))
  (let
    (
      (token-cost (get cost acc))
      (previous-result (get result acc))
    )
    (match previous-result
      success
        (match (map-get? students student-id)
          student-data
            (match (map-get? parent-accounts (get parent student-data))
              parent-data
                (if (>= (get token-balance parent-data) token-cost)
                  (begin
                    (map-set parent-accounts (get parent student-data) (merge parent-data {
                      token-balance: (- (get token-balance parent-data) token-cost),
                      total-spent: (+ (get total-spent parent-data) token-cost)
                    }))
                    { cost: token-cost, result: (ok true) }
                  )
                  { cost: token-cost, result: err-insufficient-balance }
                )
              { cost: token-cost, result: err-not-registered }
            )
          { cost: token-cost, result: err-student-not-registered }
        )
      error
        { cost: token-cost, result: (err error) }
    )
  )
)

(define-private (update-student-trip-counts (student-ids (list 50 uint)))
  (map update-single-student-count student-ids)
)

(define-private (update-single-student-count (student-id uint))
  (match (map-get? students student-id)
    student-data
      (map-set students student-id (merge student-data {
        total-trips: (+ (get total-trips student-data) u1)
      }))
    false
  )
)

;; Initialize contract owner as administrator
(map-set administrators contract-owner true)

;; title: bus-commute-system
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

