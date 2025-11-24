(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_CREDIT_NOT_FOUND (err u101))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u102))
(define-constant ERR_CREDIT_NOT_FOR_SALE (err u103))
(define-constant ERR_INVALID_AMOUNT (err u104))
(define-constant ERR_ALREADY_VERIFIED (err u105))
(define-constant ERR_NOT_VERIFIER (err u106))
(define-constant ERR_INSUFFICIENT_BALANCE (err u107))
(define-constant ERR_NOT_RATING_PROVIDER (err u108))
(define-constant ERR_ALREADY_RATED (err u109))
(define-constant ERR_INVALID_SCORE (err u110))
(define-constant ERR_ALLOWANCE_EXCEEDED (err u111))

(define-data-var credit-id-counter uint u1)
(define-data-var platform-fee-percentage uint u250)

(define-map carbon-credits
    { credit-id: uint }
    {
        owner: principal,
        project-name: (string-ascii 100),
        credit-type: (string-ascii 50),
        amount: uint,
        price-per-credit: uint,
        is-verified: bool,
        is-for-sale: bool,
        vintage-year: uint,
        created-at: uint,
        verifier: (optional principal),
    }
)

(define-map user-balances
    {
        user: principal,
        credit-id: uint,
    }
    { balance: uint }
)

(define-map verifiers
    { verifier: principal }
    { is-active: bool }
)

(define-map platform-revenue
    { block-height-key: uint }
    { amount: uint }
)

(define-map rating-providers
    { provider: principal }
    { is-active: bool }
)

(define-map credit-ratings
    {
        credit-id: uint,
        provider: principal,
    }
    {
        additionality-score: uint,
        permanence-score: uint,
        measurability-score: uint,
        co-benefits-score: uint,
        composite-score: uint,
        rated-at: uint,
    }
)

(define-map allowances
    {
        owner: principal,
        spender: principal,
        credit-id: uint,
    }
    { amount: uint }
)

(define-public (create-carbon-credit
        (project-name (string-ascii 100))
        (credit-type (string-ascii 50))
        (amount uint)
        (price-per-credit uint)
        (vintage-year uint)
    )
    (let (
            (credit-id (var-get credit-id-counter))
            (current-block stacks-block-height)
        )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (> price-per-credit u0) ERR_INVALID_AMOUNT)
        (map-set carbon-credits { credit-id: credit-id } {
            owner: tx-sender,
            project-name: project-name,
            credit-type: credit-type,
            amount: amount,
            price-per-credit: price-per-credit,
            is-verified: false,
            is-for-sale: false,
            vintage-year: vintage-year,
            created-at: current-block,
            verifier: none,
        })
        (map-set user-balances {
            user: tx-sender,
            credit-id: credit-id,
        } { balance: amount }
        )
        (var-set credit-id-counter (+ credit-id u1))
        (ok credit-id)
    )
)

(define-public (list-credit-for-sale
        (credit-id uint)
        (price-per-credit uint)
    )
    (let (
            (credit (unwrap! (map-get? carbon-credits { credit-id: credit-id })
                ERR_CREDIT_NOT_FOUND
            ))
            (user-balance (default-to u0
                (get balance
                    (map-get? user-balances {
                        user: tx-sender,
                        credit-id: credit-id,
                    })
                )))
        )
        (asserts! (is-eq (get owner credit) tx-sender) ERR_NOT_AUTHORIZED)
        (asserts! (> user-balance u0) ERR_INSUFFICIENT_BALANCE)
        (asserts! (> price-per-credit u0) ERR_INVALID_AMOUNT)
        (map-set carbon-credits { credit-id: credit-id }
            (merge credit {
                price-per-credit: price-per-credit,
                is-for-sale: true,
            })
        )
        (ok true)
    )
)

(define-public (remove-from-sale (credit-id uint))
    (let ((credit (unwrap! (map-get? carbon-credits { credit-id: credit-id })
            ERR_CREDIT_NOT_FOUND
        )))
        (asserts! (is-eq (get owner credit) tx-sender) ERR_NOT_AUTHORIZED)
        (map-set carbon-credits { credit-id: credit-id }
            (merge credit { is-for-sale: false })
        )
        (ok true)
    )
)

(define-public (purchase-credits
        (credit-id uint)
        (amount uint)
    )
    (let (
            (credit (unwrap! (map-get? carbon-credits { credit-id: credit-id })
                ERR_CREDIT_NOT_FOUND
            ))
            (seller (get owner credit))
            (price-per-credit (get price-per-credit credit))
            (total-cost (* amount price-per-credit))
            (platform-fee (/ (* total-cost (var-get platform-fee-percentage)) u10000))
            (seller-amount (- total-cost platform-fee))
            (seller-balance (default-to u0
                (get balance
                    (map-get? user-balances {
                        user: seller,
                        credit-id: credit-id,
                    })
                )))
            (buyer-balance (default-to u0
                (get balance
                    (map-get? user-balances {
                        user: tx-sender,
                        credit-id: credit-id,
                    })
                )))
            (current-block stacks-block-height)
        )
        (asserts! (get is-for-sale credit) ERR_CREDIT_NOT_FOR_SALE)
        (asserts! (>= seller-balance amount) ERR_INSUFFICIENT_BALANCE)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)

        (try! (stx-transfer? total-cost tx-sender (as-contract tx-sender)))
        (try! (as-contract (stx-transfer? seller-amount tx-sender seller)))

        (map-set user-balances {
            user: seller,
            credit-id: credit-id,
        } { balance: (- seller-balance amount) }
        )
        (map-set user-balances {
            user: tx-sender,
            credit-id: credit-id,
        } { balance: (+ buyer-balance amount) }
        )
        (map-set platform-revenue { block-height-key: current-block } { amount: (+ platform-fee
            (default-to u0
                (get amount
                    (map-get? platform-revenue { block-height-key: current-block })
                ))
        ) }
        )
        (ok true)
    )
)

(define-public (transfer-credits
        (credit-id uint)
        (amount uint)
        (recipient principal)
    )
    (let (
            (sender-balance (default-to u0
                (get balance
                    (map-get? user-balances {
                        user: tx-sender,
                        credit-id: credit-id,
                    })
                )))
            (recipient-balance (default-to u0
                (get balance
                    (map-get? user-balances {
                        user: recipient,
                        credit-id: credit-id,
                    })
                )))
        )
        (asserts! (>= sender-balance amount) ERR_INSUFFICIENT_BALANCE)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)

        (map-set user-balances {
            user: tx-sender,
            credit-id: credit-id,
        } { balance: (- sender-balance amount) }
        )
        (map-set user-balances {
            user: recipient,
            credit-id: credit-id,
        } { balance: (+ recipient-balance amount) }
        )
        (ok true)
    )
)

(define-public (set-allowance
        (spender principal)
        (credit-id uint)
        (amount uint)
    )
    (begin
        (map-set allowances {
            owner: tx-sender,
            spender: spender,
            credit-id: credit-id,
        } { amount: amount }
        )
        (ok true)
    )
)

(define-public (transfer-from
        (owner principal)
        (credit-id uint)
        (amount uint)
        (recipient principal)
    )
    (let (
            (allowed (default-to u0
                (get amount
                    (map-get? allowances {
                        owner: owner,
                        spender: tx-sender,
                        credit-id: credit-id,
                    })
                )))
            (owner-balance (default-to u0
                (get balance
                    (map-get? user-balances {
                        user: owner,
                        credit-id: credit-id,
                    })
                )))
            (recipient-balance (default-to u0
                (get balance
                    (map-get? user-balances {
                        user: recipient,
                        credit-id: credit-id,
                    })
                )))
        )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (>= allowed amount) ERR_ALLOWANCE_EXCEEDED)
        (asserts! (>= owner-balance amount) ERR_INSUFFICIENT_BALANCE)

        (map-set user-balances {
            user: owner,
            credit-id: credit-id,
        } { balance: (- owner-balance amount) }
        )
        (map-set user-balances {
            user: recipient,
            credit-id: credit-id,
        } { balance: (+ recipient-balance amount) }
        )
        (map-set allowances {
            owner: owner,
            spender: tx-sender,
            credit-id: credit-id,
        } { amount: (- allowed amount) }
        )
        (ok true)
    )
)

(define-private (process-batch-transfer
        (item {
            credit-id: uint,
            amount: uint,
            recipient: principal,
        })
        (acc (response bool uint))
    )
    (match acc
        okv (let (
                (cid (get credit-id item))
                (amt (get amount item))
                (rcp (get recipient item))
                (sender-bal (default-to u0
                    (get balance
                        (map-get? user-balances {
                            user: tx-sender,
                            credit-id: cid,
                        })
                    )))
                (rcp-bal (default-to u0
                    (get balance
                        (map-get? user-balances {
                            user: rcp,
                            credit-id: cid,
                        })
                    )))
            )
            (asserts! (> amt u0) ERR_INVALID_AMOUNT)
            (asserts! (>= sender-bal amt) ERR_INSUFFICIENT_BALANCE)
            (map-set user-balances {
                user: tx-sender,
                credit-id: cid,
            } { balance: (- sender-bal amt) }
            )
            (map-set user-balances {
                user: rcp,
                credit-id: cid,
            } { balance: (+ rcp-bal amt) }
            )
            (ok true)
        )
        errv
        acc
    )
)

(define-public (batch-transfer-credits (items (list 50 {
    credit-id: uint,
    amount: uint,
    recipient: principal,
})))
    (match (fold process-batch-transfer items (ok true))
        result (ok true)
        error (err error)
    )
)

(define-public (add-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (map-set verifiers { verifier: verifier } { is-active: true })
        (ok true)
    )
)

(define-public (remove-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (map-set verifiers { verifier: verifier } { is-active: false })
        (ok true)
    )
)

(define-public (verify-credit (credit-id uint))
    (let (
            (credit (unwrap! (map-get? carbon-credits { credit-id: credit-id })
                ERR_CREDIT_NOT_FOUND
            ))
            (verifier-status (map-get? verifiers { verifier: tx-sender }))
        )
        (asserts! (is-some verifier-status) ERR_NOT_VERIFIER)
        (asserts! (get is-active (unwrap-panic verifier-status)) ERR_NOT_VERIFIER)
        (asserts! (not (get is-verified credit)) ERR_ALREADY_VERIFIED)

        (map-set carbon-credits { credit-id: credit-id }
            (merge credit {
                is-verified: true,
                verifier: (some tx-sender),
            })
        )
        (ok true)
    )
)

(define-public (retire-credits
        (credit-id uint)
        (amount uint)
    )
    (let ((user-balance (default-to u0
            (get balance
                (map-get? user-balances {
                    user: tx-sender,
                    credit-id: credit-id,
                })
            ))))
        (asserts! (>= user-balance amount) ERR_INSUFFICIENT_BALANCE)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)

        (map-set user-balances {
            user: tx-sender,
            credit-id: credit-id,
        } { balance: (- user-balance amount) }
        )
        (ok true)
    )
)

(define-public (update-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (asserts! (<= new-fee u1000) ERR_INVALID_AMOUNT)
        (var-set platform-fee-percentage new-fee)
        (ok true)
    )
)

(define-public (withdraw-platform-revenue (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (as-contract (stx-transfer? amount tx-sender CONTRACT_OWNER))
    )
)

(define-public (add-rating-provider (provider principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (map-set rating-providers { provider: provider } { is-active: true })
        (ok true)
    )
)

(define-public (remove-rating-provider (provider principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (map-set rating-providers { provider: provider } { is-active: false })
        (ok true)
    )
)

(define-public (rate-credit
        (credit-id uint)
        (additionality-score uint)
        (permanence-score uint)
        (measurability-score uint)
        (co-benefits-score uint)
    )
    (let (
            (credit (unwrap! (map-get? carbon-credits { credit-id: credit-id })
                ERR_CREDIT_NOT_FOUND
            ))
            (provider-status (map-get? rating-providers { provider: tx-sender }))
            (existing-rating (map-get? credit-ratings {
                credit-id: credit-id,
                provider: tx-sender,
            }))
            (composite-score (/
                (+ additionality-score permanence-score measurability-score
                    co-benefits-score
                )
                u4
            ))
            (current-block stacks-block-height)
        )
        (asserts! (is-some provider-status) ERR_NOT_RATING_PROVIDER)
        (asserts! (get is-active (unwrap-panic provider-status))
            ERR_NOT_RATING_PROVIDER
        )
        (asserts! (is-none existing-rating) ERR_ALREADY_RATED)
        (asserts! (and (<= additionality-score u100) (> additionality-score u0))
            ERR_INVALID_SCORE
        )
        (asserts! (and (<= permanence-score u100) (> permanence-score u0))
            ERR_INVALID_SCORE
        )
        (asserts! (and (<= measurability-score u100) (> measurability-score u0))
            ERR_INVALID_SCORE
        )
        (asserts! (and (<= co-benefits-score u100) (> co-benefits-score u0))
            ERR_INVALID_SCORE
        )

        (map-set credit-ratings {
            credit-id: credit-id,
            provider: tx-sender,
        } {
            additionality-score: additionality-score,
            permanence-score: permanence-score,
            measurability-score: measurability-score,
            co-benefits-score: co-benefits-score,
            composite-score: composite-score,
            rated-at: current-block,
        })
        (ok composite-score)
    )
)

(define-read-only (get-credit-info (credit-id uint))
    (map-get? carbon-credits { credit-id: credit-id })
)

(define-read-only (get-user-balance
        (user principal)
        (credit-id uint)
    )
    (default-to u0
        (get balance
            (map-get? user-balances {
                user: user,
                credit-id: credit-id,
            })
        ))
)

(define-read-only (get-credit-counter)
    (var-get credit-id-counter)
)

(define-read-only (get-platform-fee)
    (var-get platform-fee-percentage)
)

(define-read-only (is-verifier (user principal))
    (default-to false (get is-active (map-get? verifiers { verifier: user })))
)

(define-read-only (get-platform-revenue-for-block (block-height-param uint))
    (default-to u0
        (get amount
            (map-get? platform-revenue { block-height-key: block-height-param })
        ))
)

(define-read-only (calculate-purchase-cost
        (credit-id uint)
        (amount uint)
    )
    (let ((credit (map-get? carbon-credits { credit-id: credit-id })))
        (match credit
            credit-data (let (
                    (price-per-credit (get price-per-credit credit-data))
                    (total-cost (* amount price-per-credit))
                    (platform-fee (/ (* total-cost (var-get platform-fee-percentage)) u10000))
                )
                (some {
                    total-cost: total-cost,
                    platform-fee: platform-fee,
                    seller-amount: (- total-cost platform-fee),
                })
            )
            none
        )
    )
)

(define-read-only (is-rating-provider (provider principal))
    (default-to false
        (get is-active (map-get? rating-providers { provider: provider }))
    )
)

(define-read-only (get-credit-rating
        (credit-id uint)
        (provider principal)
    )
    (map-get? credit-ratings {
        credit-id: credit-id,
        provider: provider,
    })
)

(define-read-only (allowance-of
        (owner principal)
        (spender principal)
        (credit-id uint)
    )
    (default-to u0
        (get amount
            (map-get? allowances {
                owner: owner,
                spender: spender,
                credit-id: credit-id,
            })
        ))
)

(define-read-only (calculate-average-rating
        (credit-id uint)
        (providers (list 10 principal))
    )
    (let (
            (rating-sum (fold sum-ratings providers {
                total: u0,
                count: u0,
                credit-id: credit-id,
            }))
            (total (get total rating-sum))
            (count (get count rating-sum))
        )
        (if (> count u0)
            (some (/ total count))
            none
        )
    )
)

(define-private (sum-ratings
        (provider principal)
        (acc {
            total: uint,
            count: uint,
            credit-id: uint,
        })
    )
    (match (map-get? credit-ratings {
        credit-id: (get credit-id acc),
        provider: provider,
    })
        rating
        {
            total: (+ (get total acc) (get composite-score rating)),
            count: (+ (get count acc) u1),
            credit-id: (get credit-id acc),
        }
        acc
    )
)
