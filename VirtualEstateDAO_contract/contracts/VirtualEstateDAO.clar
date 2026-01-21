;; title: VirtualEstateDAO
;; version: 1.0.0
;; summary: Immersive property protocol for tradeable synthetic instruments
;; description: Creates tradeable synthetic instruments pegged to digital land valuation,
;;              virtual environment economy growth, and metaverse real estate indices.

;; ============================================
;; TRAITS
;; ============================================

;; ============================================
;; TOKEN DEFINITIONS
;; ============================================

;; Fungible token for synthetic estate shares
(define-fungible-token virtual-estate-token)

;; NFT for unique virtual property deeds
(define-non-fungible-token property-deed uint)

;; ============================================
;; CONSTANTS
;; ============================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-PROPERTY-NOT-FOUND (err u103))
(define-constant ERR-PROPERTY-ALREADY-EXISTS (err u104))
(define-constant ERR-INDEX-NOT-FOUND (err u105))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u106))
(define-constant ERR-ALREADY-VOTED (err u107))
(define-constant ERR-VOTING-CLOSED (err u108))
(define-constant ERR-INVALID-PRICE (err u109))
(define-constant ERR-TRANSFER-FAILED (err u110))
(define-constant ERR-MINTING-FAILED (err u111))
(define-constant ERR-BURNING-FAILED (err u112))

;; Protocol constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant PRECISION u1000000)
(define-constant MIN-STAKE-AMOUNT u100000000) ;; 100 tokens minimum
(define-constant VOTING-PERIOD u1440) ;; ~10 days in blocks
(define-constant QUORUM-THRESHOLD u500000) ;; 50% in precision units

;; ============================================
;; DATA VARIABLES
;; ============================================

;; Property counter for NFT IDs
(define-data-var property-counter uint u0)

;; Proposal counter for governance
(define-data-var proposal-counter uint u0)

;; Protocol treasury balance
(define-data-var treasury-balance uint u0)

;; Protocol fee (in basis points, 100 = 1%)
(define-data-var protocol-fee uint u250)

;; Global index representing overall metaverse real estate market
(define-data-var global-estate-index uint u1000000)

;; Protocol paused state
(define-data-var protocol-paused bool false)

;; ============================================
;; DATA MAPS
;; ============================================

;; Virtual property registry
(define-map properties
    uint
    {
        name: (string-ascii 64),
        metaverse: (string-ascii 32),
        coordinates: (string-ascii 64),
        base-valuation: uint,
        current-valuation: uint,
        owner: principal,
        created-at: uint,
        last-updated: uint,
        is-listed: bool,
        listing-price: uint
    }
)

;; Metaverse index tracking
(define-map metaverse-indices
    (string-ascii 32)
    {
        index-value: uint,
        total-properties: uint,
        total-valuation: uint,
        last-updated: uint
    }
)

;; User portfolio tracking
(define-map user-portfolios
    principal
    {
        total-value: uint,
        property-count: uint,
        synthetic-balance: uint,
        staked-amount: uint,
        rewards-earned: uint
    }
)

;; Synthetic instrument positions
(define-map synthetic-positions
    { user: principal, index-type: (string-ascii 32) }
    {
        position-size: uint,
        entry-price: uint,
        is-long: bool,
        opened-at: uint,
        collateral: uint
    }
)

;; Governance proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 128),
        description: (string-ascii 256),
        proposal-type: (string-ascii 32),
        value: uint,
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        executed: bool,
        passed: bool
    }
)

;; Vote tracking
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote-amount: uint, vote-for: bool }
)

;; Price oracle feeds
(define-map price-feeds
    (string-ascii 32)
    { price: uint, last-updated: uint, oracle: principal }
)

;; Authorized oracles
(define-map authorized-oracles principal bool)

;; ============================================
;; PRIVATE FUNCTIONS
;; ============================================

;; Check if caller is contract owner
(define-private (is-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

;; Check if caller is authorized oracle
(define-private (is-authorized-oracle (caller principal))
    (default-to false (map-get? authorized-oracles caller))
)

;; Calculate fee amount
(define-private (calculate-fee (amount uint))
    (/ (* amount (var-get protocol-fee)) u10000)
)

;; Update user portfolio
(define-private (update-portfolio-value (user principal) (value-change int) (is-increase bool))
    (let (
        (portfolio (default-to
            { total-value: u0, property-count: u0, synthetic-balance: u0, staked-amount: u0, rewards-earned: u0 }
            (map-get? user-portfolios user)))
        (current-value (get total-value portfolio))
        (abs-change (to-uint (if (< value-change 0) (* value-change -1) value-change)))
        (new-value (if is-increase
            (+ current-value abs-change)
            (if (>= current-value abs-change) (- current-value abs-change) u0)))
    )
        (map-set user-portfolios user (merge portfolio { total-value: new-value }))
        new-value
    )
)

;; ============================================
;; PUBLIC FUNCTIONS
;; ============================================

;; Mint virtual property NFT
(define-public (mint-property
    (name (string-ascii 64))
    (metaverse (string-ascii 32))
    (coordinates (string-ascii 64))
    (initial-valuation uint))
    (let (
        (property-id (+ (var-get property-counter) u1))
        (fee (calculate-fee initial-valuation))
    )
        ;; Validations
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (> initial-valuation u0) ERR-INVALID-AMOUNT)

        ;; Mint NFT
        (try! (nft-mint? property-deed property-id tx-sender))

        ;; Store property data
        (map-set properties property-id {
            name: name,
            metaverse: metaverse,
            coordinates: coordinates,
            base-valuation: initial-valuation,
            current-valuation: initial-valuation,
            owner: tx-sender,
            created-at: stacks-block-height,
            last-updated: stacks-block-height,
            is-listed: false,
            listing-price: u0
        })

        ;; Update metaverse index
        (let (
            (current-index (default-to
                { index-value: u1000000, total-properties: u0, total-valuation: u0, last-updated: u0 }
                (map-get? metaverse-indices metaverse)))
        )
            (map-set metaverse-indices metaverse {
                index-value: (get index-value current-index),
                total-properties: (+ (get total-properties current-index) u1),
                total-valuation: (+ (get total-valuation current-index) initial-valuation),
                last-updated: stacks-block-height
            })
        )

        ;; Update user portfolio
        (let (
            (portfolio (default-to
                { total-value: u0, property-count: u0, synthetic-balance: u0, staked-amount: u0, rewards-earned: u0 }
                (map-get? user-portfolios tx-sender)))
        )
            (map-set user-portfolios tx-sender {
                total-value: (+ (get total-value portfolio) initial-valuation),
                property-count: (+ (get property-count portfolio) u1),
                synthetic-balance: (get synthetic-balance portfolio),
                staked-amount: (get staked-amount portfolio),
                rewards-earned: (get rewards-earned portfolio)
            })
        )

        ;; Update counter
        (var-set property-counter property-id)

        ;; Add fee to treasury
        (var-set treasury-balance (+ (var-get treasury-balance) fee))

        (ok property-id)
    )
)

;; List property for sale
(define-public (list-property (property-id uint) (price uint))
    (let (
        (property (unwrap! (map-get? properties property-id) ERR-PROPERTY-NOT-FOUND))
    )
        (asserts! (is-eq (get owner property) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (> price u0) ERR-INVALID-PRICE)

        (map-set properties property-id (merge property {
            is-listed: true,
            listing-price: price
        }))

        (ok true)
    )
)

;; Delist property
(define-public (delist-property (property-id uint))
    (let (
        (property (unwrap! (map-get? properties property-id) ERR-PROPERTY-NOT-FOUND))
    )
        (asserts! (is-eq (get owner property) tx-sender) ERR-NOT-AUTHORIZED)

        (map-set properties property-id (merge property {
            is-listed: false,
            listing-price: u0
        }))

        (ok true)
    )
)

;; Purchase listed property
(define-public (purchase-property (property-id uint))
    (let (
        (property (unwrap! (map-get? properties property-id) ERR-PROPERTY-NOT-FOUND))
        (price (get listing-price property))
        (fee (calculate-fee price))
        (seller (get owner property))
    )
        (asserts! (get is-listed property) ERR-PROPERTY-NOT-FOUND)
        (asserts! (not (is-eq tx-sender seller)) ERR-NOT-AUTHORIZED)

        ;; Transfer NFT
        (try! (nft-transfer? property-deed property-id seller tx-sender))

        ;; Update property data
        (map-set properties property-id (merge property {
            owner: tx-sender,
            current-valuation: price,
            is-listed: false,
            listing-price: u0,
            last-updated: stacks-block-height
        }))

        ;; Update portfolios
        (let (
            (seller-portfolio (default-to
                { total-value: u0, property-count: u0, synthetic-balance: u0, staked-amount: u0, rewards-earned: u0 }
                (map-get? user-portfolios seller)))
            (buyer-portfolio (default-to
                { total-value: u0, property-count: u0, synthetic-balance: u0, staked-amount: u0, rewards-earned: u0 }
                (map-get? user-portfolios tx-sender)))
        )
            (map-set user-portfolios seller {
                total-value: (if (>= (get total-value seller-portfolio) price)
                    (- (get total-value seller-portfolio) price) u0),
                property-count: (if (> (get property-count seller-portfolio) u0)
                    (- (get property-count seller-portfolio) u1) u0),
                synthetic-balance: (get synthetic-balance seller-portfolio),
                staked-amount: (get staked-amount seller-portfolio),
                rewards-earned: (get rewards-earned seller-portfolio)
            })
            (map-set user-portfolios tx-sender {
                total-value: (+ (get total-value buyer-portfolio) price),
                property-count: (+ (get property-count buyer-portfolio) u1),
                synthetic-balance: (get synthetic-balance buyer-portfolio),
                staked-amount: (get staked-amount buyer-portfolio),
                rewards-earned: (get rewards-earned buyer-portfolio)
            })
        )

        ;; Add fee to treasury
        (var-set treasury-balance (+ (var-get treasury-balance) fee))

        (ok true)
    )
)

;; Mint synthetic estate tokens
(define-public (mint-synthetic-tokens (amount uint))
    (begin
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)

        (let (
            (fee (calculate-fee amount))
            (portfolio (default-to
                { total-value: u0, property-count: u0, synthetic-balance: u0, staked-amount: u0, rewards-earned: u0 }
                (map-get? user-portfolios tx-sender)))
        )
            ;; Mint tokens
            (try! (ft-mint? virtual-estate-token amount tx-sender))

            ;; Update portfolio
            (map-set user-portfolios tx-sender (merge portfolio {
                synthetic-balance: (+ (get synthetic-balance portfolio) amount)
            }))

            ;; Add fee to treasury
            (var-set treasury-balance (+ (var-get treasury-balance) fee))

            (ok amount)
        )
    )
)

;; Burn synthetic tokens
(define-public (burn-synthetic-tokens (amount uint))
    (begin
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (>= (ft-get-balance virtual-estate-token tx-sender) amount) ERR-INSUFFICIENT-BALANCE)

        (let (
            (portfolio (default-to
                { total-value: u0, property-count: u0, synthetic-balance: u0, staked-amount: u0, rewards-earned: u0 }
                (map-get? user-portfolios tx-sender)))
        )
            ;; Burn tokens
            (try! (ft-burn? virtual-estate-token amount tx-sender))

            ;; Update portfolio
            (map-set user-portfolios tx-sender (merge portfolio {
                synthetic-balance: (if (>= (get synthetic-balance portfolio) amount)
                    (- (get synthetic-balance portfolio) amount) u0)
            }))

            (ok amount)
        )
    )
)

;; Open synthetic position (long or short on metaverse index)
(define-public (open-synthetic-position
    (index-type (string-ascii 32))
    (position-size uint)
    (collateral uint)
    (is-long bool))
    (let (
        (index-data (unwrap! (map-get? metaverse-indices index-type) ERR-INDEX-NOT-FOUND))
        (entry-price (get index-value index-data))
    )
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (> position-size u0) ERR-INVALID-AMOUNT)
        (asserts! (>= collateral (/ position-size u2)) ERR-INVALID-AMOUNT) ;; 50% minimum collateral
        (asserts! (>= (ft-get-balance virtual-estate-token tx-sender) collateral) ERR-INSUFFICIENT-BALANCE)

        ;; Lock collateral (burn from user)
        (try! (ft-burn? virtual-estate-token collateral tx-sender))

        ;; Store position
        (map-set synthetic-positions { user: tx-sender, index-type: index-type } {
            position-size: position-size,
            entry-price: entry-price,
            is-long: is-long,
            opened-at: stacks-block-height,
            collateral: collateral
        })

        (ok true)
    )
)

;; Close synthetic position
(define-public (close-synthetic-position (index-type (string-ascii 32)))
    (let (
        (position (unwrap! (map-get? synthetic-positions { user: tx-sender, index-type: index-type }) ERR-PROPERTY-NOT-FOUND))
        (index-data (unwrap! (map-get? metaverse-indices index-type) ERR-INDEX-NOT-FOUND))
        (current-price (get index-value index-data))
        (entry-price (get entry-price position))
        (position-size (get position-size position))
        (collateral (get collateral position))
        (is-long (get is-long position))
        ;; Calculate PnL
        (price-diff (if (> current-price entry-price)
            (- current-price entry-price)
            (- entry-price current-price)))
        (pnl-amount (/ (* position-size price-diff) entry-price))
        (is-profit (if is-long (> current-price entry-price) (< current-price entry-price)))
        (payout (if is-profit
            (+ collateral pnl-amount)
            (if (>= collateral pnl-amount) (- collateral pnl-amount) u0)))
    )
        ;; Return payout if positive
        (if (> payout u0)
            (try! (ft-mint? virtual-estate-token payout tx-sender))
            true
        )

        ;; Delete position
        (map-delete synthetic-positions { user: tx-sender, index-type: index-type })

        (ok payout)
    )
)

;; Stake tokens for governance power
(define-public (stake-tokens (amount uint))
    (begin
        (asserts! (>= amount MIN-STAKE-AMOUNT) ERR-INVALID-AMOUNT)
        (asserts! (>= (ft-get-balance virtual-estate-token tx-sender) amount) ERR-INSUFFICIENT-BALANCE)

        (let (
            (portfolio (default-to
                { total-value: u0, property-count: u0, synthetic-balance: u0, staked-amount: u0, rewards-earned: u0 }
                (map-get? user-portfolios tx-sender)))
        )
            ;; Transfer tokens to contract (burn for staking)
            (try! (ft-burn? virtual-estate-token amount tx-sender))

            ;; Update portfolio
            (map-set user-portfolios tx-sender (merge portfolio {
                staked-amount: (+ (get staked-amount portfolio) amount)
            }))

            (ok amount)
        )
    )
)

;; Unstake tokens
(define-public (unstake-tokens (amount uint))
    (let (
        (portfolio (unwrap! (map-get? user-portfolios tx-sender) ERR-PROPERTY-NOT-FOUND))
    )
        (asserts! (>= (get staked-amount portfolio) amount) ERR-INSUFFICIENT-BALANCE)

        ;; Mint tokens back to user
        (try! (ft-mint? virtual-estate-token amount tx-sender))

        ;; Update portfolio
        (map-set user-portfolios tx-sender (merge portfolio {
            staked-amount: (- (get staked-amount portfolio) amount)
        }))

        (ok amount)
    )
)

;; Create governance proposal
(define-public (create-proposal
    (title (string-ascii 128))
    (description (string-ascii 256))
    (proposal-type (string-ascii 32))
    (value uint))
    (let (
        (portfolio (default-to
            { total-value: u0, property-count: u0, synthetic-balance: u0, staked-amount: u0, rewards-earned: u0 }
            (map-get? user-portfolios tx-sender)))
        (proposal-id (+ (var-get proposal-counter) u1))
    )
        ;; Must have staked tokens to propose
        (asserts! (>= (get staked-amount portfolio) MIN-STAKE-AMOUNT) ERR-NOT-AUTHORIZED)

        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            proposal-type: proposal-type,
            value: value,
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height VOTING-PERIOD),
            votes-for: u0,
            votes-against: u0,
            executed: false,
            passed: false
        })

        (var-set proposal-counter proposal-id)

        (ok proposal-id)
    )
)

;; Vote on proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (portfolio (unwrap! (map-get? user-portfolios tx-sender) ERR-NOT-AUTHORIZED))
        (voting-power (get staked-amount portfolio))
    )
        ;; Validations
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-VOTING-CLOSED)
        (asserts! (> voting-power u0) ERR-NOT-AUTHORIZED)

        ;; Record vote
        (map-set votes { proposal-id: proposal-id, voter: tx-sender } {
            vote-amount: voting-power,
            vote-for: vote-for
        })

        ;; Update proposal
        (if vote-for
            (map-set proposals proposal-id (merge proposal {
                votes-for: (+ (get votes-for proposal) voting-power)
            }))
            (map-set proposals proposal-id (merge proposal {
                votes-against: (+ (get votes-against proposal) voting-power)
            }))
        )

        (ok true)
    )
)

;; Execute passed proposal
(define-public (execute-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
    )
        ;; Validations
        (asserts! (> stacks-block-height (get end-block proposal)) ERR-VOTING-CLOSED)
        (asserts! (not (get executed proposal)) ERR-NOT-AUTHORIZED)
        (asserts! (> (get votes-for proposal) (get votes-against proposal)) ERR-NOT-AUTHORIZED)

        ;; Mark as executed
        (map-set proposals proposal-id (merge proposal {
            executed: true,
            passed: true
        }))

        ;; Execute based on proposal type
        (if (is-eq (get proposal-type proposal) "fee-change")
            (var-set protocol-fee (get value proposal))
            (if (is-eq (get proposal-type proposal) "pause")
                (var-set protocol-paused true)
                (if (is-eq (get proposal-type proposal) "unpause")
                    (var-set protocol-paused false)
                    true
                )
            )
        )

        (ok true)
    )
)

;; Update price feed (oracle function)
(define-public (update-price-feed (index-type (string-ascii 32)) (new-price uint))
    (begin
        (asserts! (or (is-owner) (is-authorized-oracle tx-sender)) ERR-NOT-AUTHORIZED)
        (asserts! (> new-price u0) ERR-INVALID-PRICE)

        (map-set price-feeds index-type {
            price: new-price,
            last-updated: stacks-block-height,
            oracle: tx-sender
        })

        ;; Update metaverse index if it exists
        (match (map-get? metaverse-indices index-type)
            index-data (begin
                (map-set metaverse-indices index-type (merge index-data {
                    index-value: new-price,
                    last-updated: stacks-block-height
                }))
                (ok true)
            )
            (ok true)
        )
    )
)

;; Admin: Authorize oracle
(define-public (authorize-oracle (oracle principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (map-set authorized-oracles oracle true)
        (ok true)
    )
)

;; Admin: Revoke oracle
(define-public (revoke-oracle (oracle principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (map-delete authorized-oracles oracle)
        (ok true)
    )
)

;; Admin: Update global index
(define-public (update-global-index (new-value uint))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> new-value u0) ERR-INVALID-AMOUNT)
        (var-set global-estate-index new-value)
        (ok true)
    )
)

;; Admin: Initialize metaverse index
(define-public (initialize-metaverse-index (metaverse (string-ascii 32)) (initial-value uint))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (map-set metaverse-indices metaverse {
            index-value: initial-value,
            total-properties: u0,
            total-valuation: u0,
            last-updated: stacks-block-height
        })
        (ok true)
    )
)

;; Transfer tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (ft-transfer? virtual-estate-token amount sender recipient))
        (match memo to-print (print to-print) 0x)
        (ok true)
    )
)

;; ============================================
;; READ-ONLY FUNCTIONS
;; ============================================

;; Get property details
(define-read-only (get-property (property-id uint))
    (map-get? properties property-id)
)

;; Get user portfolio
(define-read-only (get-portfolio (user principal))
    (map-get? user-portfolios user)
)

;; Get metaverse index
(define-read-only (get-metaverse-index (metaverse (string-ascii 32)))
    (map-get? metaverse-indices metaverse)
)

;; Get synthetic position
(define-read-only (get-synthetic-position (user principal) (index-type (string-ascii 32)))
    (map-get? synthetic-positions { user: user, index-type: index-type })
)

;; Get proposal
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get price feed
(define-read-only (get-price-feed (index-type (string-ascii 32)))
    (map-get? price-feeds index-type)
)

;; Get token balance
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance virtual-estate-token account))
)

;; Get total supply
(define-read-only (get-total-supply)
    (ok (ft-get-supply virtual-estate-token))
)

;; Get global index
(define-read-only (get-global-estate-index)
    (var-get global-estate-index)
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
    (var-get treasury-balance)
)

;; Get property count
(define-read-only (get-property-count)
    (var-get property-counter)
)

;; Get proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; Get protocol fee
(define-read-only (get-protocol-fee)
    (var-get protocol-fee)
)

;; Check if protocol is paused
(define-read-only (is-protocol-paused)
    (var-get protocol-paused)
)

;; Get token name
(define-read-only (get-name)
    (ok "Virtual Estate Token")
)

;; Get token symbol
(define-read-only (get-symbol)
    (ok "VEST")
)

;; Get token decimals
(define-read-only (get-decimals)
    (ok u6)
)

;; Get token URI
(define-read-only (get-token-uri)
    (ok (some u"https://virtualestate.dao/token-metadata.json"))
)
