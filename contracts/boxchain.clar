;; BoxChain - Smart Container Registry
;; A blockchain-based system for digitally tagging and insuring shipping containers

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-policy-inactive (err u106))
(define-constant err-claim-exists (err u107))
(define-constant err-claim-not-found (err u108))
(define-constant err-already-processed (err u109))
(define-constant err-invalid-amount (err u110))
(define-constant err-not-authority (err u111))

;; Container status codes
(define-constant status-available u1)
(define-constant status-in-transit u2)
(define-constant status-delivered u3)
(define-constant status-damaged u4)
(define-constant status-decommissioned u5)

;; Data Variables
(define-data-var container-nonce uint u0)
(define-data-var registration-fee uint u1000000)
(define-data-var total-fees-collected uint u0)
(define-data-var total-claims-amount uint u0)
(define-data-var active-policies-count uint u0)

;; Data Maps

;; Container registry
(define-map containers
  { container-id: uint }
  {
    owner: principal,
    status: uint,
    container-type: (string-ascii 50),
    capacity: uint,
    manufacturer: (string-ascii 100),
    manufacture-date: uint,
    registration-block: uint,
    insured: bool
  }
)

;; Insurance policies
(define-map insurance-policies
  { container-id: uint }
  {
    policy-holder: principal,
    coverage-amount: uint,
    premium: uint,
    active: bool,
    start-block: uint,
    last-premium-block: uint
  }
)

;; Insurance claims
(define-map insurance-claims
  { container-id: uint }
  {
    policy-holder: principal,
    claim-amount: uint,
    approved: bool,
    processed: bool,
    claim-block: uint
  }
)

;; Authorities map for administrative functions
(define-map authorities
  { user: principal }
  { authorized: bool }
)

;; Private Functions

(define-private (is-valid-status (status uint))
  (or 
    (is-eq status status-available)
    (or
      (is-eq status status-in-transit)
      (or
        (is-eq status status-delivered)
        (or
          (is-eq status status-damaged)
          (is-eq status status-decommissioned)
        )
      )
    )
  )
)

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Read-Only Functions

(define-read-only (get-container (container-id uint))
  (map-get? containers { container-id: container-id })
)

(define-read-only (get-insurance-policy (container-id uint))
  (map-get? insurance-policies { container-id: container-id })
)

(define-read-only (get-insurance-claim (container-id uint))
  (map-get? insurance-claims { container-id: container-id })
)

(define-read-only (get-container-count)
  (ok (var-get container-nonce))
)

(define-read-only (get-registration-fee)
  (ok (var-get registration-fee))
)

(define-read-only (is-authority (user principal))
  (default-to false (get authorized (map-get? authorities { user: user })))
)

(define-read-only (get-total-claims)
  (ok (var-get total-claims-amount))
)

(define-read-only (get-active-policies)
  (ok (var-get active-policies-count))
)

(define-read-only (get-total-fees)
  (ok (var-get total-fees-collected))
)

;; Public Functions

;; Register a new container
(define-public (register-container 
  (container-type (string-ascii 50))
  (capacity uint)
  (manufacturer (string-ascii 100))
  (manufacture-date uint)
)
  (let
    (
      (new-id (+ (var-get container-nonce) u1))
      (fee (var-get registration-fee))
    )
    (try! (stx-transfer? fee tx-sender (as-contract tx-sender)))
    (var-set total-fees-collected (+ (var-get total-fees-collected) fee))
    (map-set containers
      { container-id: new-id }
      {
        owner: tx-sender,
        status: status-available,
        container-type: container-type,
        capacity: capacity,
        manufacturer: manufacturer,
        manufacture-date: manufacture-date,
        registration-block: stacks-block-height,
        insured: false
      }
    )
    (var-set container-nonce new-id)
    (ok new-id)
  )
)

;; Transfer container ownership
(define-public (transfer-container (container-id uint) (new-owner principal))
  (let
    (
      (container (unwrap! (get-container container-id) err-not-found))
    )
    (asserts! (is-eq (get owner container) tx-sender) err-unauthorized)
    (map-set containers
      { container-id: container-id }
      (merge container { owner: new-owner })
    )
    (ok true)
  )
)

;; Update container status (authority only)
(define-public (update-container-status (container-id uint) (new-status uint))
  (let
    (
      (container (unwrap! (get-container container-id) err-not-found))
    )
    (asserts! (or (is-contract-owner) (is-authority tx-sender)) err-not-authority)
    (asserts! (is-valid-status new-status) err-invalid-status)
    (map-set containers
      { container-id: container-id }
      (merge container { status: new-status })
    )
    (ok true)
  )
)

;; Create insurance policy for a container
(define-public (create-insurance-policy 
  (container-id uint)
  (coverage-amount uint)
  (premium uint)
)
  (let
    (
      (container (unwrap! (get-container container-id) err-not-found))
      (existing-policy (get-insurance-policy container-id))
    )
    (asserts! (is-eq (get owner container) tx-sender) err-unauthorized)
    (asserts! (is-none existing-policy) err-already-exists)
    (asserts! (> coverage-amount u0) err-invalid-amount)
    (asserts! (> premium u0) err-invalid-amount)
    (try! (stx-transfer? premium tx-sender (as-contract tx-sender)))
    (map-set insurance-policies
      { container-id: container-id }
      {
        policy-holder: tx-sender,
        coverage-amount: coverage-amount,
        premium: premium,
        active: true,
        start-block: stacks-block-height,
        last-premium-block: stacks-block-height
      }
    )
    (map-set containers
      { container-id: container-id }
      (merge container { insured: true })
    )
    (var-set active-policies-count (+ (var-get active-policies-count) u1))
    (ok true)
  )
)

;; Pay insurance premium
(define-public (pay-insurance-premium (container-id uint))
  (let
    (
      (policy (unwrap! (get-insurance-policy container-id) err-not-found))
    )
    (asserts! (is-eq (get policy-holder policy) tx-sender) err-unauthorized)
    (asserts! (get active policy) err-policy-inactive)
    (try! (stx-transfer? (get premium policy) tx-sender (as-contract tx-sender)))
    (map-set insurance-policies
      { container-id: container-id }
      (merge policy { last-premium-block: stacks-block-height })
    )
    (ok true)
  )
)

;; File an insurance claim
(define-public (file-claim (container-id uint) (claim-amount uint))
  (let
    (
      (container (unwrap! (get-container container-id) err-not-found))
      (policy (unwrap! (get-insurance-policy container-id) err-not-found))
      (existing-claim (get-insurance-claim container-id))
    )
    (asserts! (is-eq (get owner container) tx-sender) err-unauthorized)
    (asserts! (is-eq (get policy-holder policy) tx-sender) err-unauthorized)
    (asserts! (get active policy) err-policy-inactive)
    (asserts! (is-none existing-claim) err-claim-exists)
    (asserts! (<= claim-amount (get coverage-amount policy)) err-invalid-amount)
    (asserts! (> claim-amount u0) err-invalid-amount)
    (map-set insurance-claims
      { container-id: container-id }
      {
        policy-holder: tx-sender,
        claim-amount: claim-amount,
        approved: false,
        processed: false,
        claim-block: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Approve insurance claim (authority only)
(define-public (approve-claim (container-id uint))
  (let
    (
      (claim (unwrap! (get-insurance-claim container-id) err-claim-not-found))
      (policy (unwrap! (get-insurance-policy container-id) err-not-found))
      (container (unwrap! (get-container container-id) err-not-found))
    )
    (asserts! (or (is-contract-owner) (is-authority tx-sender)) err-not-authority)
    (asserts! (not (get processed claim)) err-already-processed)
    (try! (as-contract (stx-transfer? (get claim-amount claim) tx-sender (get policy-holder claim))))
    (map-set insurance-claims
      { container-id: container-id }
      (merge claim { approved: true, processed: true })
    )
    (map-set insurance-policies
      { container-id: container-id }
      (merge policy { active: false })
    )
    (map-set containers
      { container-id: container-id }
      (merge container { status: status-damaged, insured: false })
    )
    (var-set total-claims-amount (+ (var-get total-claims-amount) (get claim-amount claim)))
    (var-set active-policies-count (- (var-get active-policies-count) u1))
    (ok true)
  )
)

;; Set registration fee (owner only)
(define-public (set-registration-fee (new-fee uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> new-fee u0) err-invalid-amount)
    (var-set registration-fee new-fee)
    (ok true)
  )
)

;; Add authority (owner only)
(define-public (add-authority (user principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (map-set authorities
      { user: user }
      { authorized: true }
    )
    (ok true)
  )
)

;; Revoke authority (owner only)
(define-public (revoke-authority (user principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (map-set authorities
      { user: user }
      { authorized: false }
    )
    (ok true)
  )
)

;; Withdraw collected fees (owner only)
(define-public (withdraw-fees (amount uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (<= amount (var-get total-fees-collected)) err-invalid-amount)
    (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
    (var-set total-fees-collected (- (var-get total-fees-collected) amount))
    (ok true)
  )
)

;; Deactivate insurance policy (owner only)
(define-public (deactivate-policy (container-id uint))
  (let
    (
      (policy (unwrap! (get-insurance-policy container-id) err-not-found))
      (container (unwrap! (get-container container-id) err-not-found))
    )
    (asserts! (is-eq (get policy-holder policy) tx-sender) err-unauthorized)
    (asserts! (get active policy) err-policy-inactive)
    (map-set insurance-policies
      { container-id: container-id }
      (merge policy { active: false })
    )
    (map-set containers
      { container-id: container-id }
      (merge container { insured: false })
    )
    (var-set active-policies-count (- (var-get active-policies-count) u1))
    (ok true)
  )
)

;; title: boxchain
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

