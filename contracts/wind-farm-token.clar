;; Wind Farm Token Contract
;; Handles fractional ownership tokenization of wind farms
;; Enables investors to purchase, trade, and receive dividends from wind energy assets

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-FARM-NOT-FOUND (err u103))
(define-constant ERR-ALREADY-EXISTS (err u104))
(define-constant ERR-INVALID-RECIPIENT (err u105))
(define-constant ERR-ZERO-AMOUNT (err u106))
(define-constant ERR-FARM-INACTIVE (err u107))
(define-constant ERR-INSUFFICIENT-TOKENS (err u108))
(define-constant ERR-DIVIDEND-ALREADY-CLAIMED (err u109))
(define-constant ERR-NO-DIVIDEND-AVAILABLE (err u110))

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Farm counter for unique IDs
(define-data-var next-farm-id uint u1)

;; Total platform revenue
(define-data-var total-platform-revenue uint u0)

;; Platform fee percentage (basis points, e.g., 250 = 2.5%)
(define-data-var platform-fee uint u250)

;; Token balances: (farm-id, holder) -> balance
(define-map token-balances
  {farm-id: uint, holder: principal}
  uint
)

;; Total tokens issued per farm
(define-map farm-total-tokens uint uint)

;; Farm revenue tracking
(define-map farm-revenue
  uint
  {total-revenue: uint, distributed-revenue: uint, last-distribution: uint}
)

;; Individual dividend tracking: (farm-id, holder) -> last-claimed-block
(define-map dividend-claims
  {farm-id: uint, holder: principal}
  uint
)

;; Approved transfers: (owner, spender) -> amount
(define-map token-approvals
  {owner: principal, spender: principal, farm-id: uint}
  uint
)

;; Token metadata per farm
(define-map token-metadata
  uint
  {
    name: (string-ascii 50),
    symbol: (string-ascii 10),
    decimals: uint,
    total-supply: uint
  }
)

;; Read-only functions

;; Get token balance for a specific farm
(define-read-only (get-balance (farm-id uint) (holder principal))
  (default-to u0 (map-get? token-balances {farm-id: farm-id, holder: holder}))
)

;; Get total tokens for a farm
(define-read-only (get-total-supply (farm-id uint))
  (default-to u0 (map-get? farm-total-tokens farm-id))
)

;; Get token metadata
(define-read-only (get-token-metadata (farm-id uint))
  (map-get? token-metadata farm-id)
)

;; Get farm revenue info
(define-read-only (get-farm-revenue (farm-id uint))
  (map-get? farm-revenue farm-id)
)

;; Calculate available dividend for a holder
(define-read-only (get-available-dividend (farm-id uint) (holder principal))
  (let (
    (balance (get-balance farm-id holder))
    (total-supply (get-total-supply farm-id))
    (revenue-info (unwrap! (map-get? farm-revenue farm-id) (err ERR-FARM-NOT-FOUND)))
    (total-revenue (get total-revenue revenue-info))
    (distributed-revenue (get distributed-revenue revenue-info))
    (available-revenue (- total-revenue distributed-revenue))
  )
    (if (> total-supply u0)
      (ok (/ (* available-revenue balance) total-supply))
      (ok u0)
    )
  )
)

;; Get approval amount
(define-read-only (get-allowance (owner principal) (spender principal) (farm-id uint))
  (default-to u0 (map-get? token-approvals {owner: owner, spender: spender, farm-id: farm-id}))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (var-get contract-owner)
)

;; Get platform fee
(define-read-only (get-platform-fee)
  (var-get platform-fee)
)

;; Private functions

;; Transfer tokens between accounts
(define-private (transfer-tokens (farm-id uint) (sender principal) (recipient principal) (amount uint))
  (let (
    (sender-balance (get-balance farm-id sender))
    (recipient-balance (get-balance farm-id recipient))
  )
    (asserts! (>= sender-balance amount) ERR-INSUFFICIENT-BALANCE)
    (asserts! (> amount u0) ERR-ZERO-AMOUNT)
    (asserts! (not (is-eq sender recipient)) ERR-INVALID-RECIPIENT)
    
    ;; Update balances
    (map-set token-balances {farm-id: farm-id, holder: sender} (- sender-balance amount))
    (map-set token-balances {farm-id: farm-id, holder: recipient} (+ recipient-balance amount))
    (ok true)
  )
)

;; Public functions

;; Create a new tokenized wind farm
(define-public (create-farm (name (string-ascii 50)) (symbol (string-ascii 10)) (total-tokens uint))
  (let (
    (farm-id (var-get next-farm-id))
  )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (> total-tokens u0) ERR-INVALID-AMOUNT)
    
    ;; Create token metadata
    (map-set token-metadata farm-id {
      name: name,
      symbol: symbol,
      decimals: u6,
      total-supply: total-tokens
    })
    
    ;; Set total tokens for farm
    (map-set farm-total-tokens farm-id total-tokens)
    
    ;; Initialize revenue tracking
    (map-set farm-revenue farm-id {
      total-revenue: u0,
      distributed-revenue: u0,
      last-distribution: stacks-block-height
    })
    
    ;; Increment farm ID counter
    (var-set next-farm-id (+ farm-id u1))
    
    (ok farm-id)
  )
)

;; Mint tokens to an address (only contract owner)
(define-public (mint-tokens (farm-id uint) (recipient principal) (amount uint))
  (let (
    (current-supply (get-total-supply farm-id))
    (recipient-balance (get-balance farm-id recipient))
  )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-ZERO-AMOUNT)
    (asserts! (> current-supply u0) ERR-FARM-NOT-FOUND)
    
    ;; Update recipient balance
    (map-set token-balances {farm-id: farm-id, holder: recipient} (+ recipient-balance amount))
    
    ;; Update total supply
    (map-set farm-total-tokens farm-id (+ current-supply amount))
    
    ;; Update metadata
    (let ((metadata (unwrap! (map-get? token-metadata farm-id) ERR-FARM-NOT-FOUND)))
      (map-set token-metadata farm-id (merge metadata {total-supply: (+ current-supply amount)}))
    )
    
    (ok true)
  )
)

;; Transfer tokens between accounts
(define-public (transfer (farm-id uint) (recipient principal) (amount uint))
  (transfer-tokens farm-id tx-sender recipient amount)
)

;; Transfer tokens from approved account
(define-public (transfer-from (farm-id uint) (owner principal) (recipient principal) (amount uint))
  (let (
    (allowance (get-allowance owner tx-sender farm-id))
  )
    (asserts! (>= allowance amount) ERR-INSUFFICIENT-BALANCE)
    
    ;; Update allowance
    (map-set token-approvals {owner: owner, spender: tx-sender, farm-id: farm-id} (- allowance amount))
    
    ;; Perform transfer
    (transfer-tokens farm-id owner recipient amount)
  )
)

;; Approve spender to transfer tokens
(define-public (approve (spender principal) (farm-id uint) (amount uint))
  (begin
    (asserts! (not (is-eq tx-sender spender)) ERR-INVALID-RECIPIENT)
    (map-set token-approvals {owner: tx-sender, spender: spender, farm-id: farm-id} amount)
    (ok true)
  )
)

;; Add revenue to a farm (only contract owner)
(define-public (add-farm-revenue (farm-id uint) (revenue-amount uint))
  (let (
    (current-revenue (unwrap! (map-get? farm-revenue farm-id) ERR-FARM-NOT-FOUND))
    (platform-fee-amount (/ (* revenue-amount (var-get platform-fee)) u10000))
    (net-revenue (- revenue-amount platform-fee-amount))
  )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (> revenue-amount u0) ERR-ZERO-AMOUNT)
    
    ;; Update farm revenue
    (map-set farm-revenue farm-id {
      total-revenue: (+ (get total-revenue current-revenue) net-revenue),
      distributed-revenue: (get distributed-revenue current-revenue),
      last-distribution: (get last-distribution current-revenue)
    })
    
    ;; Update platform revenue
    (var-set total-platform-revenue (+ (var-get total-platform-revenue) platform-fee-amount))
    
    (ok true)
  )
)

;; Claim dividend for token holder
(define-public (claim-dividend (farm-id uint))
  (let (
    (holder tx-sender)
    (balance (get-balance farm-id holder))
    (dividend-amount (unwrap! (get-available-dividend farm-id holder) ERR-FARM-NOT-FOUND))
    (current-revenue (unwrap! (map-get? farm-revenue farm-id) ERR-FARM-NOT-FOUND))
  )
    (asserts! (> balance u0) ERR-INSUFFICIENT-TOKENS)
    (asserts! (> dividend-amount u0) ERR-NO-DIVIDEND-AVAILABLE)
    
    ;; Update distributed revenue
    (map-set farm-revenue farm-id {
      total-revenue: (get total-revenue current-revenue),
      distributed-revenue: (+ (get distributed-revenue current-revenue) dividend-amount),
      last-distribution: stacks-block-height
    })
    
    ;; Record dividend claim
    (map-set dividend-claims {farm-id: farm-id, holder: holder} stacks-block-height)
    
    ;; Transfer dividend (in this simplified version, we just return the amount)
    (ok dividend-amount)
  )
)

;; Burn tokens (reduce supply)
(define-public (burn-tokens (farm-id uint) (amount uint))
  (let (
    (holder-balance (get-balance farm-id tx-sender))
    (current-supply (get-total-supply farm-id))
  )
    (asserts! (>= holder-balance amount) ERR-INSUFFICIENT-BALANCE)
    (asserts! (> amount u0) ERR-ZERO-AMOUNT)
    
    ;; Update holder balance
    (map-set token-balances {farm-id: farm-id, holder: tx-sender} (- holder-balance amount))
    
    ;; Update total supply
    (map-set farm-total-tokens farm-id (- current-supply amount))
    
    ;; Update metadata
    (let ((metadata (unwrap! (map-get? token-metadata farm-id) ERR-FARM-NOT-FOUND)))
      (map-set token-metadata farm-id (merge metadata {total-supply: (- current-supply amount)}))
    )
    
    (ok true)
  )
)

;; Update platform fee (only contract owner)
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-fee u1000) ERR-INVALID-AMOUNT)  ;; Max 10%
    (var-set platform-fee new-fee)
    (ok true)
  )
)

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (var-set contract-owner new-owner)
    (ok true)
  )
)

;; title: wind-farm-token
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

