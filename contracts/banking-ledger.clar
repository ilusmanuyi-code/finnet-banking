;; FinNet Banking Ledger Contract
;; A comprehensive on-chain banking system for transparent financial operations

;; Error codes
(define-constant ERR-ACCOUNT-EXISTS (err u100))
(define-constant ERR-ACCOUNT-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-ACCOUNT-INACTIVE (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-UNAUTHORIZED (err u105))
(define-constant ERR-SAME-ACCOUNT (err u106))
(define-constant ERR-MIN-BALANCE-VIOLATION (err u107))

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-BALANCE u100000) ;; Minimum balance requirement (1000 STX)
(define-constant TRANSACTION-FEE u1000) ;; Transaction fee (10 STX)
(define-constant MAX-WITHDRAWAL-DAILY u10000000) ;; Daily withdrawal limit (100,000 STX)

;; Data variables
(define-data-var total-accounts uint u0)
(define-data-var total-transactions uint u0)
(define-data-var total-deposits uint u0)
(define-data-var total-withdrawals uint u0)
(define-data-var contract-paused bool false)

;; Account data structure
(define-map accounts
    { account-id: (string-ascii 64) }
    {
        balance: uint,
        owner: principal,
        active: bool,
        created-at: uint,
        last-transaction: uint,
        total-deposits: uint,
        total-withdrawals: uint,
        transaction-count: uint,
        daily-withdrawal: uint,
        last-withdrawal-day: uint
    }
)

;; Transaction history
(define-map transactions
    { tx-id: uint }
    {
        transaction-type: (string-ascii 20),
        from-account: (optional (string-ascii 64)),
        to-account: (optional (string-ascii 64)),
        amount: uint,
        timestamp: uint,
        block-height: uint,
        fee: uint
    }
)

;; Interest tracking
(define-map interest-tracking
    { account-id: (string-ascii 64) }
    {
        last-calculation: uint,
        total-earned: uint,
        current-rate: uint
    }
)

;; Daily withdrawal tracking
(define-map daily-withdrawals
    { account-id: (string-ascii 64), day: uint }
    { amount: uint }
)

;; Private helper functions

;; Get current day (simplified block-based day calculation)
(define-private (get-current-day)
    (/ stacks-block-height u144) ;; Approximate blocks per day
)

;; Check if account exists
(define-private (account-exists (account-id (string-ascii 64)))
    (is-some (map-get? accounts { account-id: account-id }))
)

;; Get account data
(define-private (get-account-data (account-id (string-ascii 64)))
    (map-get? accounts { account-id: account-id })
)

;; Update transaction counter and create transaction record
(define-private (record-transaction (tx-type (string-ascii 20)) (from-account (optional (string-ascii 64))) (to-account (optional (string-ascii 64))) (amount uint) (fee uint))
    (let
        (
            (tx-id (+ (var-get total-transactions) u1))
        )
        (var-set total-transactions tx-id)
        (map-set transactions
            { tx-id: tx-id }
            {
                transaction-type: tx-type,
                from-account: from-account,
                to-account: to-account,
                amount: amount,
                timestamp: stacks-block-height,
                block-height: stacks-block-height,
                fee: fee
            }
        )
        (ok tx-id)
    )
)

;; Update daily withdrawal tracking
(define-private (update-daily-withdrawal (account-id (string-ascii 64)) (amount uint))
    (let
        (
            (current-day (get-current-day))
            (existing-withdrawal (default-to u0 (get amount (map-get? daily-withdrawals { account-id: account-id, day: current-day }))))
        )
        (map-set daily-withdrawals
            { account-id: account-id, day: current-day }
            { amount: (+ existing-withdrawal amount) }
        )
        (ok true)
    )
)

;; Check daily withdrawal limit
(define-private (check-daily-withdrawal-limit (account-id (string-ascii 64)) (amount uint))
    (let
        (
            (current-day (get-current-day))
            (current-daily-withdrawal (default-to u0 (get amount (map-get? daily-withdrawals { account-id: account-id, day: current-day }))))
        )
        (<= (+ current-daily-withdrawal amount) MAX-WITHDRAWAL-DAILY)
    )
)

;; Calculate interest for an account
(define-private (calculate-interest (account-id (string-ascii 64)))
    (match (get-account-data account-id)
        account-data
        (let
            (
                (balance (get balance account-data))
                (interest-data (map-get? interest-tracking { account-id: account-id }))
                (last-calc (default-to (get created-at account-data) (get last-calculation interest-data)))
                (time-diff (- stacks-block-height last-calc))
                (interest-rate u2) ;; 2% annual rate simplified
                (interest-amount (/ (* balance interest-rate time-diff) u52560000)) ;; Approximate blocks per year
            )
            interest-amount
        )
        u0
    )
)

;; Public read-only functions

;; Get account balance
(define-read-only (get-balance (account-id (string-ascii 64)))
    (match (get-account-data account-id)
        account-data (ok (get balance account-data))
        ERR-ACCOUNT-NOT-FOUND
    )
)

;; Get complete account information
(define-read-only (get-account-info (account-id (string-ascii 64)))
    (match (get-account-data account-id)
        account-data (ok account-data)
        ERR-ACCOUNT-NOT-FOUND
    )
)

;; Check if account is active
(define-read-only (is-account-active (account-id (string-ascii 64)))
    (match (get-account-data account-id)
        account-data (ok (get active account-data))
        ERR-ACCOUNT-NOT-FOUND
    )
)

;; Get total number of accounts
(define-read-only (get-total-accounts)
    (ok (var-get total-accounts))
)

;; Get total number of transactions
(define-read-only (get-total-transactions)
    (ok (var-get total-transactions))
)

;; Get transaction details
(define-read-only (get-transaction (tx-id uint))
    (match (map-get? transactions { tx-id: tx-id })
        transaction-data (ok transaction-data)
        (err u404)
    )
)

;; Get system statistics
(define-read-only (get-system-stats)
    (ok {
        total-accounts: (var-get total-accounts),
        total-transactions: (var-get total-transactions),
        total-deposits: (var-get total-deposits),
        total-withdrawals: (var-get total-withdrawals),
        contract-paused: (var-get contract-paused)
    })
)

;; Get daily withdrawal for account
(define-read-only (get-daily-withdrawal (account-id (string-ascii 64)))
    (let
        (
            (current-day (get-current-day))
        )
        (ok (default-to u0 (get amount (map-get? daily-withdrawals { account-id: account-id, day: current-day }))))
    )
)

;; Get interest information
(define-read-only (get-interest-info (account-id (string-ascii 64)))
    (match (map-get? interest-tracking { account-id: account-id })
        interest-data (ok interest-data)
        (err u404)
    )
)

;; Public state-changing functions

;; Create a new account
(define-public (create-account (account-id (string-ascii 64)) (initial-deposit uint))
    (begin
        ;; Validate inputs
        (asserts! (not (var-get contract-paused)) (err u500))
        (asserts! (> initial-deposit u0) ERR-INVALID-AMOUNT)
        (asserts! (>= initial-deposit MIN-BALANCE) ERR-MIN-BALANCE-VIOLATION)
        (asserts! (not (account-exists account-id)) ERR-ACCOUNT-EXISTS)
        
        ;; Create account
        (map-set accounts
            { account-id: account-id }
            {
                balance: initial-deposit,
                owner: tx-sender,
                active: true,
                created-at: stacks-block-height,
                last-transaction: stacks-block-height,
                total-deposits: initial-deposit,
                total-withdrawals: u0,
                transaction-count: u1,
                daily-withdrawal: u0,
                last-withdrawal-day: (get-current-day)
            }
        )
        
        ;; Initialize interest tracking
        (map-set interest-tracking
            { account-id: account-id }
            {
                last-calculation: stacks-block-height,
                total-earned: u0,
                current-rate: u2
            }
        )
        
        ;; Update counters
        (var-set total-accounts (+ (var-get total-accounts) u1))
        (var-set total-deposits (+ (var-get total-deposits) initial-deposit))
        
        ;; Record transaction
        (unwrap-panic (record-transaction "create-account" none (some account-id) initial-deposit u0))
        
        (print { event: "account-created", account-id: account-id, initial-deposit: initial-deposit })
        (ok account-id)
    )
)

;; Deposit funds to an account
(define-public (deposit (account-id (string-ascii 64)) (amount uint))
    (let
        (
            (account-data (unwrap! (get-account-data account-id) ERR-ACCOUNT-NOT-FOUND))
        )
        ;; Validate inputs
        (asserts! (not (var-get contract-paused)) (err u500))
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (get active account-data) ERR-ACCOUNT-INACTIVE)
        
        ;; Update account balance
        (map-set accounts
            { account-id: account-id }
            (merge account-data
                {
                    balance: (+ (get balance account-data) amount),
                    last-transaction: stacks-block-height,
                    total-deposits: (+ (get total-deposits account-data) amount),
                    transaction-count: (+ (get transaction-count account-data) u1)
                }
            )
        )
        
        ;; Update global counters
        (var-set total-deposits (+ (var-get total-deposits) amount))
        
        ;; Record transaction
        (unwrap-panic (record-transaction "deposit" none (some account-id) amount u0))
        
        (print { event: "deposit", account-id: account-id, amount: amount })
        (ok (+ (get balance account-data) amount))
    )
)

;; Withdraw funds from an account
(define-public (withdraw (account-id (string-ascii 64)) (amount uint))
    (let
        (
            (account-data (unwrap! (get-account-data account-id) ERR-ACCOUNT-NOT-FOUND))
            (current-balance (get balance account-data))
            (total-amount (+ amount TRANSACTION-FEE))
        )
        ;; Validate inputs and permissions
        (asserts! (not (var-get contract-paused)) (err u500))
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (get active account-data) ERR-ACCOUNT-INACTIVE)
        (asserts! (is-eq tx-sender (get owner account-data)) ERR-UNAUTHORIZED)
        (asserts! (>= current-balance total-amount) ERR-INSUFFICIENT-BALANCE)
        (asserts! (>= (- current-balance total-amount) MIN-BALANCE) ERR-MIN-BALANCE-VIOLATION)
        (asserts! (check-daily-withdrawal-limit account-id amount) (err u108))
        
        ;; Update daily withdrawal tracking
        (unwrap-panic (update-daily-withdrawal account-id amount))
        
        ;; Update account balance
        (map-set accounts
            { account-id: account-id }
            (merge account-data
                {
                    balance: (- current-balance total-amount),
                    last-transaction: stacks-block-height,
                    total-withdrawals: (+ (get total-withdrawals account-data) amount),
                    transaction-count: (+ (get transaction-count account-data) u1)
                }
            )
        )
        
        ;; Update global counters
        (var-set total-withdrawals (+ (var-get total-withdrawals) amount))
        
        ;; Record transaction
        (unwrap-panic (record-transaction "withdrawal" (some account-id) none amount TRANSACTION-FEE))
        
        (print { event: "withdrawal", account-id: account-id, amount: amount, fee: TRANSACTION-FEE })
        (ok (- current-balance total-amount))
    )
)

;; Transfer funds between accounts
(define-public (transfer (from-account (string-ascii 64)) (to-account (string-ascii 64)) (amount uint))
    (let
        (
            (from-data (unwrap! (get-account-data from-account) ERR-ACCOUNT-NOT-FOUND))
            (to-data (unwrap! (get-account-data to-account) ERR-ACCOUNT-NOT-FOUND))
            (total-amount (+ amount TRANSACTION-FEE))
        )
        ;; Validate inputs and permissions
        (asserts! (not (var-get contract-paused)) (err u500))
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (not (is-eq from-account to-account)) ERR-SAME-ACCOUNT)
        (asserts! (is-eq tx-sender (get owner from-data)) ERR-UNAUTHORIZED)
        (asserts! (get active from-data) ERR-ACCOUNT-INACTIVE)
        (asserts! (get active to-data) ERR-ACCOUNT-INACTIVE)
        (asserts! (>= (get balance from-data) total-amount) ERR-INSUFFICIENT-BALANCE)
        (asserts! (>= (- (get balance from-data) total-amount) MIN-BALANCE) ERR-MIN-BALANCE-VIOLATION)
        
        ;; Update sender account
        (map-set accounts
            { account-id: from-account }
            (merge from-data
                {
                    balance: (- (get balance from-data) total-amount),
                    last-transaction: stacks-block-height,
                    total-withdrawals: (+ (get total-withdrawals from-data) amount),
                    transaction-count: (+ (get transaction-count from-data) u1)
                }
            )
        )
        
        ;; Update receiver account
        (map-set accounts
            { account-id: to-account }
            (merge to-data
                {
                    balance: (+ (get balance to-data) amount),
                    last-transaction: stacks-block-height,
                    total-deposits: (+ (get total-deposits to-data) amount),
                    transaction-count: (+ (get transaction-count to-data) u1)
                }
            )
        )
        
        ;; Record transaction
        (unwrap-panic (record-transaction "transfer" (some from-account) (some to-account) amount TRANSACTION-FEE))
        
        (print { event: "transfer", from-account: from-account, to-account: to-account, amount: amount, fee: TRANSACTION-FEE })
        (ok amount)
    )
)

;; Freeze account (admin only)
(define-public (freeze-account (account-id (string-ascii 64)))
    (let
        (
            (account-data (unwrap! (get-account-data account-id) ERR-ACCOUNT-NOT-FOUND))
        )
        ;; Only contract owner can freeze accounts
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        
        ;; Update account status
        (map-set accounts
            { account-id: account-id }
            (merge account-data { active: false })
        )
        
        (print { event: "account-frozen", account-id: account-id })
        (ok true)
    )
)

;; Unfreeze account (admin only)
(define-public (unfreeze-account (account-id (string-ascii 64)))
    (let
        (
            (account-data (unwrap! (get-account-data account-id) ERR-ACCOUNT-NOT-FOUND))
        )
        ;; Only contract owner can unfreeze accounts
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        
        ;; Update account status
        (map-set accounts
            { account-id: account-id }
            (merge account-data { active: true })
        )
        
        (print { event: "account-unfrozen", account-id: account-id })
        (ok true)
    )
)

;; Calculate and pay interest to an account
(define-public (pay-interest (account-id (string-ascii 64)))
    (let
        (
            (account-data (unwrap! (get-account-data account-id) ERR-ACCOUNT-NOT-FOUND))
            (interest-amount (calculate-interest account-id))
            (interest-data (map-get? interest-tracking { account-id: account-id }))
        )
        ;; Validate
        (asserts! (not (var-get contract-paused)) (err u500))
        (asserts! (get active account-data) ERR-ACCOUNT-INACTIVE)
        (asserts! (> interest-amount u0) ERR-INVALID-AMOUNT)
        
        ;; Update account balance with interest
        (map-set accounts
            { account-id: account-id }
            (merge account-data
                {
                    balance: (+ (get balance account-data) interest-amount),
                    last-transaction: stacks-block-height,
                    total-deposits: (+ (get total-deposits account-data) interest-amount),
                    transaction-count: (+ (get transaction-count account-data) u1)
                }
            )
        )
        
        ;; Update interest tracking
        (map-set interest-tracking
            { account-id: account-id }
            {
                last-calculation: stacks-block-height,
                total-earned: (+ (default-to u0 (get total-earned interest-data)) interest-amount),
                current-rate: u2
            }
        )
        
        ;; Record transaction
        (unwrap-panic (record-transaction "interest-payment" none (some account-id) interest-amount u0))
        
        (print { event: "interest-paid", account-id: account-id, amount: interest-amount })
        (ok interest-amount)
    )
)

;; Pause contract (admin only)
(define-public (pause-contract)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (var-set contract-paused true)
        (print { event: "contract-paused" })
        (ok true)
    )
)

;; Unpause contract (admin only)
(define-public (unpause-contract)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (var-set contract-paused false)
        (print { event: "contract-unpaused" })
        (ok true)
    )
)

;; title: banking-ledger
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

