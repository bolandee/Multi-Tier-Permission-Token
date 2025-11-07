;; Multi-Tier Permission Token (MTPT)
;; A fungible token with role-based access control

;; Define the token
(define-fungible-token mtpt-token)

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-tier (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-tier-required (err u105))
(define-constant err-invalid-principal (err u106))

;; Permission tiers
(define-constant tier-none u0)
(define-constant tier-basic u1)
(define-constant tier-premium u2)
(define-constant tier-admin u3)

;; Data variables
(define-data-var token-name (string-ascii 32) "Multi-Tier Permission Token")
(define-data-var token-symbol (string-ascii 10) "MTPT")
(define-data-var token-decimals uint u6)
(define-data-var token-uri (optional (string-utf8 256)) none)

;; Data maps
(define-map user-tiers principal uint)
(define-map tier-transfer-limits uint uint)
(define-map frozen-accounts principal bool)

;; Initialize tier limits
(map-set tier-transfer-limits tier-basic u1000000)
(map-set tier-transfer-limits tier-premium u10000000)
(map-set tier-transfer-limits tier-admin u100000000)

;; Read-only functions

(define-read-only (get-name)
  (ok (var-get token-name))
)

(define-read-only (get-symbol)
  (ok (var-get token-symbol))
)

(define-read-only (get-decimals)
  (ok (var-get token-decimals))
)

(define-read-only (get-balance (account principal))
  (ok (ft-get-balance mtpt-token account))
)

(define-read-only (get-total-supply)
  (ok (ft-get-supply mtpt-token))
)

(define-read-only (get-token-uri)
  (ok (var-get token-uri))
)

(define-read-only (get-user-tier (user principal))
  (ok (default-to tier-none (map-get? user-tiers user)))
)

(define-read-only (get-tier-limit (tier uint))
  (ok (default-to u0 (map-get? tier-transfer-limits tier)))
)

(define-read-only (is-account-frozen (account principal))
  (ok (default-to false (map-get? frozen-accounts account)))
)

;; Private functions

(define-private (check-tier-requirement (user principal) (required-tier uint))
  (let ((user-tier (default-to tier-none (map-get? user-tiers user))))
    (>= user-tier required-tier)
  )
)

(define-private (check-transfer-limit (sender principal) (amount uint))
  (let (
    (sender-tier (default-to tier-none (map-get? user-tiers sender)))
    (tier-limit (default-to u0 (map-get? tier-transfer-limits sender-tier)))
  )
    (or (is-eq sender contract-owner) (<= amount tier-limit))
  )
)

(define-private (is-frozen (account principal))
  (default-to false (map-get? frozen-accounts account))
)

(define-private (is-valid-principal (principal-to-check principal))
  (not (is-eq principal-to-check contract-owner))
)

(define-private (set-tier-helper (entry {user: principal, tier: uint}))
  (begin
    (if (<= (get tier entry) tier-admin)
      (begin
        (map-set user-tiers (get user entry) (get tier entry))
        true
      )
      false
    )
  )
)

;; Public functions

(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-eq tx-sender sender) err-not-authorized)
    (asserts! (not (is-frozen sender)) err-not-authorized)
    (asserts! (not (is-frozen recipient)) err-not-authorized)
    (asserts! (check-transfer-limit sender amount) err-tier-required)
    (try! (ft-transfer? mtpt-token amount sender recipient))
    (match memo to-print (print to-print) 0x)
    (ok true)
  )
)

(define-public (mint (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    ;; Validate recipient is a valid principal
    (asserts! (is-standard recipient) err-invalid-principal)
    (try! (ft-mint? mtpt-token amount recipient))
    (ok true)
  )
)

(define-public (burn (amount uint) (sender principal))
  (begin
    (asserts! (or (is-eq tx-sender sender) (is-eq tx-sender contract-owner)) err-not-authorized)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (ft-burn? mtpt-token amount sender))
    (ok true)
  )
)

(define-public (set-user-tier (user principal) (tier uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= tier tier-admin) err-invalid-tier)
    ;; Validate user is a valid principal
    (asserts! (is-standard user) err-invalid-principal)
    (ok (map-set user-tiers user tier))
  )
)

(define-public (update-tier-limit (tier uint) (new-limit uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= tier tier-admin) err-invalid-tier)
    (asserts! (> tier tier-none) err-invalid-tier)
    ;; Validate new-limit is reasonable (not zero)
    (asserts! (> new-limit u0) err-invalid-amount)
    (ok (map-set tier-transfer-limits tier new-limit))
  )
)

(define-public (freeze-account (account principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    ;; Validate account is a valid principal and not the owner
    (asserts! (is-standard account) err-invalid-principal)
    (asserts! (not (is-eq account contract-owner)) err-not-authorized)
    (ok (map-set frozen-accounts account true))
  )
)

(define-public (unfreeze-account (account principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    ;; Validate account is a valid principal
    (asserts! (is-standard account) err-invalid-principal)
    (ok (map-set frozen-accounts account false))
  )
)

(define-public (set-token-uri (new-uri (optional (string-utf8 256))))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    ;; Match on the optional to validate before setting
    (match new-uri
      uri-value (begin (var-set token-uri (some uri-value)) (ok true))
      (begin (var-set token-uri none) (ok true))
    )
  )
)

(define-public (batch-set-tiers (users (list 50 {user: principal, tier: uint})))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map set-tier-helper users))
  )
)

;; Administrative transfer (bypasses tier limits)
(define-public (admin-transfer (amount uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (not (is-frozen sender)) err-not-authorized)
    (asserts! (not (is-frozen recipient)) err-not-authorized)
    (try! (ft-transfer? mtpt-token amount sender recipient))
    (ok true)
  )
)