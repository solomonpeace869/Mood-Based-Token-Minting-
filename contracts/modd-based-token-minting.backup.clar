(define-fungible-token mood-token)

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-mood (err u101))
(define-constant err-oracle-not-authorized (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-mint-limit-exceeded (err u104))
(define-constant err-cooldown-active (err u105))
(define-constant err-insufficient-rewards (err u106))
(define-constant err-no-stake (err u107))
(define-constant err-insufficient-stake (err u108))
(define-constant err-invalid-range (err u109))
(define-constant err-lock-not-found (err u110))
(define-constant err-lock-not-expired (err u111))
(define-constant err-invalid-lock-period (err u112))

(define-data-var oracle-address (optional principal) none)
(define-data-var current-mood int 0)
(define-data-var last-mood-update uint u0)
(define-data-var total-minted uint u0)
(define-data-var mint-multiplier uint u100)
(define-data-var max-mint-per-update uint u1000)
(define-data-var cooldown-period uint u144)
(define-data-var total-burned uint u0)
(define-data-var burn-reward-multiplier uint u50)
(define-data-var total-staked uint u0)
(define-data-var staking-reward-rate uint u10)
(define-data-var mood-streak-count uint u0)
(define-data-var mood-streak-direction int 0)
(define-data-var total-mood-updates uint u0)
(define-data-var mood-sum int 0)
(define-data-var total-locked uint u0)
(define-data-var lock-bonus-rate uint u20)
(define-data-var min-lock-period uint u1008)
(define-data-var next-lock-id uint u0)

(define-map user-last-mint principal uint)
(define-map mood-history uint {mood: int, timestamp: uint, minter: principal})
(define-map authorized-oracles principal bool)
(define-map user-stakes principal {amount: uint, start-block: uint, last-claim: uint})
(define-map time-locks {user: principal, lock-id: uint} {amount: uint, unlock-block: uint, created-block: uint})

(define-read-only (get-name)
    (ok "Mood Token"))

(define-read-only (get-symbol)
    (ok "MOOD"))

(define-read-only (get-decimals)
    (ok u6))

(define-read-only (get-balance (who principal))
    (ok (ft-get-balance mood-token who)))

(define-read-only (get-total-supply)
    (ok (ft-get-supply mood-token)))

(define-read-only (get-current-mood)
    (var-get current-mood))

(define-read-only (get-last-mood-update)
    (var-get last-mood-update))

(define-read-only (get-total-minted)
    (var-get total-minted))

(define-read-only (get-oracle-address)
    (var-get oracle-address))

(define-read-only (get-mint-multiplier)
    (var-get mint-multiplier))

(define-read-only (get-max-mint-per-update)
    (var-get max-mint-per-update))

(define-read-only (get-cooldown-period)
    (var-get cooldown-period))

(define-read-only (get-total-burned)
    (var-get total-burned))

(define-read-only (get-burn-reward-multiplier)
    (var-get burn-reward-multiplier))

(define-read-only (get-total-staked)
    (var-get total-staked))

(define-read-only (get-staking-reward-rate)
    (var-get staking-reward-rate))

(define-read-only (get-user-stake (user principal))
    (map-get? user-stakes user))

(define-read-only (get-mood-streak-count)
    (var-get mood-streak-count))

(define-read-only (get-mood-streak-direction)
    (var-get mood-streak-direction))

(define-read-only (get-total-mood-updates)
    (var-get total-mood-updates))

(define-read-only (get-mood-average)
    (if (> (var-get total-mood-updates) u0)
        (/ (var-get mood-sum) (to-int (var-get total-mood-updates)))
        0))

(define-read-only (get-total-locked)
    (var-get total-locked))

(define-read-only (get-lock-bonus-rate)
    (var-get lock-bonus-rate))

(define-read-only (get-min-lock-period)
    (var-get min-lock-period))

(define-read-only (get-time-lock (user principal) (lock-id uint))
    (map-get? time-locks {user: user, lock-id: lock-id}))

(define-read-only (is-oracle-authorized (oracle principal))
    (default-to false (map-get? authorized-oracles oracle)))

(define-read-only (get-user-last-mint (user principal))
    (default-to u0 (map-get? user-last-mint user)))

(define-read-only (get-mood-history (index uint))
    (map-get? mood-history index))

(define-read-only (can-user-mint (user principal))
    (let ((last-mint (get-user-last-mint user))
          (current-block stacks-block-height))
        (>= (- current-block last-mint) (var-get cooldown-period))))

(define-read-only (calculate-mint-amount (mood int))
    (let ((base-amount (var-get mint-multiplier)))
        (if (> mood 0)
            (* base-amount (to-uint mood))
            (/ base-amount (to-uint (- 0 mood))))))

(define-read-only (get-sentiment-category (mood int))
    (if (>= mood 75)
        "euphoric"
        (if (>= mood 25)
            "positive"
            (if (>= mood -25)
                "neutral"
                (if (>= mood -75)
                    "negative"
                    "despair")))))

(define-read-only (calculate-burn-reward (burn-amount uint) (mood int))
    (let ((base-reward (/ (* burn-amount (var-get burn-reward-multiplier)) u100)))
        (if (< mood -50)
            (* base-reward u2)
            (if (< mood 0)
                (* base-reward u3)
                base-reward))))

(define-read-only (calculate-staking-reward (stake-amount uint) (blocks-staked uint) (mood int))
    (let ((base-reward (/ (* (* stake-amount (var-get staking-reward-rate)) blocks-staked) u10000)))
        (if (>= mood 50)
            (* base-reward u2)
            (if (>= mood 0)
                (* base-reward u3)
                base-reward))))

(define-read-only (get-mood-trend-analysis (period-blocks uint))
    (let ((current-block stacks-block-height)
          (start-block (if (>= current-block period-blocks)
                           (- current-block period-blocks)
                           u0)))
        {
            average: (get-mood-average),
            streak: (var-get mood-streak-count),
            direction: (var-get mood-streak-direction),
            updates: (var-get total-mood-updates),
            period-start: start-block,
            current-mood: (var-get current-mood)
        }))

(define-read-only (get-mood-volatility-score)
    (let ((avg (get-mood-average))
          (current (var-get current-mood))
          (streak (var-get mood-streak-count))
          (diff (- current avg)))
        (if (> (var-get total-mood-updates) u5)
            (+ (to-uint (if (>= diff 0) diff (- 0 diff))) streak)
            u0)))

(define-read-only (get-mood-range-count (min-mood int) (max-mood int) (start-block uint) (end-block uint))
    (let ((search-start (if (< start-block end-block) start-block end-block))
          (search-end (if (< start-block end-block) end-block start-block)))
        (asserts! (and (>= min-mood -100) (<= max-mood 100) (< min-mood max-mood)) err-invalid-range)
        (ok (fold count-moods-in-range 
                  (list search-start (+ search-start u1) (+ search-start u2) (+ search-start u3) (+ search-start u4))
                  {min: min-mood, max: max-mood, count: u0}))))

(define-private (count-moods-in-range (block-num uint) (state {min: int, max: int, count: uint}))
    (match (map-get? mood-history block-num)
        mood-entry (if (and (>= (get mood mood-entry) (get min state))
                            (<= (get mood mood-entry) (get max state)))
                       {min: (get min state), max: (get max state), count: (+ (get count state) u1)}
                       state)
        state))

(define-read-only (calculate-lock-bonus (lock-amount uint) (lock-duration uint) (mood int))
    (let ((base-bonus (/ (* (* lock-amount (var-get lock-bonus-rate)) lock-duration) u100000)))
        (if (>= mood 50)
            (* base-bonus u3)
            (if (>= mood 0)
                (* base-bonus u2)
                base-bonus))))

(define-public (set-oracle (new-oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set oracle-address (some new-oracle))
        (map-set authorized-oracles new-oracle true)
        (ok true)))

(define-public (authorize-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-oracles oracle true)
        (ok true)))

(define-public (revoke-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-delete authorized-oracles oracle)
        (ok true)))

(define-public (set-mint-multiplier (new-multiplier uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set mint-multiplier new-multiplier)
        (ok true)))

(define-public (set-max-mint-per-update (new-max uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set max-mint-per-update new-max)
        (ok true)))

(define-public (set-cooldown-period (new-cooldown uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set cooldown-period new-cooldown)
        (ok true)))

(define-public (set-burn-reward-multiplier (new-multiplier uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set burn-reward-multiplier new-multiplier)
        (ok true)))

(define-public (set-staking-reward-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set staking-reward-rate new-rate)
        (ok true)))

(define-public (set-lock-bonus-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set lock-bonus-rate new-rate)
        (ok true)))

(define-public (set-min-lock-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set min-lock-period new-period)
        (ok true)))

(define-public (update-mood (new-mood int))
    (let ((prev-mood (var-get current-mood))
          (current-direction (var-get mood-streak-direction))
          (current-streak (var-get mood-streak-count)))
        (asserts! (is-oracle-authorized tx-sender) err-oracle-not-authorized)
        (asserts! (and (>= new-mood -100) (<= new-mood 100)) err-invalid-mood)
        (var-set current-mood new-mood)
        (var-set last-mood-update stacks-block-height)
        (var-set total-mood-updates (+ (var-get total-mood-updates) u1))
        (var-set mood-sum (+ (var-get mood-sum) new-mood))
        (let ((mood-change (- new-mood prev-mood)))
            (if (> mood-change 0)
                (if (> current-direction 0)
                    (var-set mood-streak-count (+ current-streak u1))
                    (begin
                        (var-set mood-streak-direction 1)
                        (var-set mood-streak-count u1)))
                (if (< mood-change 0)
                    (if (< current-direction 0)
                        (var-set mood-streak-count (+ current-streak u1))
                        (begin
                            (var-set mood-streak-direction -1)
                            (var-set mood-streak-count u1)))
                    (begin
                        (var-set mood-streak-direction 0)
                        (var-set mood-streak-count u0)))))
        (map-set mood-history stacks-block-height {
            mood: new-mood,
            timestamp: stacks-block-height,
            minter: tx-sender
        })
        (ok true)))

(define-public (mint-based-on-mood)
    (let ((current-mood-value (var-get current-mood))
          (mint-amount (calculate-mint-amount current-mood-value))
          (capped-amount (if (> mint-amount (var-get max-mint-per-update))
                            (var-get max-mint-per-update)
                            mint-amount)))
        (asserts! (can-user-mint tx-sender) err-cooldown-active)
        (asserts! (<= capped-amount (var-get max-mint-per-update)) err-mint-limit-exceeded)
        (try! (ft-mint? mood-token capped-amount tx-sender))
        (var-set total-minted (+ (var-get total-minted) capped-amount))
        (map-set user-last-mint tx-sender stacks-block-height)
        (ok capped-amount)))

(define-public (mint-tokens-for-mood (recipient principal) (mood int))
    (let ((mint-amount (calculate-mint-amount mood))
          (capped-amount (if (> mint-amount (var-get max-mint-per-update))
                            (var-get max-mint-per-update)
                            mint-amount)))
        (asserts! (is-oracle-authorized tx-sender) err-oracle-not-authorized)
        (asserts! (and (>= mood -100) (<= mood 100)) err-invalid-mood)
        (asserts! (<= capped-amount (var-get max-mint-per-update)) err-mint-limit-exceeded)
        (try! (ft-mint? mood-token capped-amount recipient))
        (var-set total-minted (+ (var-get total-minted) capped-amount))
        (var-set current-mood mood)
        (var-set last-mood-update stacks-block-height)
        (map-set mood-history stacks-block-height {
            mood: mood,
            timestamp: stacks-block-height,
            minter: tx-sender
        })
        (ok capped-amount)))

(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
    (begin
        (asserts! (or (is-eq tx-sender sender) (is-eq contract-caller sender)) err-owner-only)
        (ft-transfer? mood-token amount sender recipient)))

(define-public (burn (amount uint))
    (begin
        (asserts! (>= (ft-get-balance mood-token tx-sender) amount) err-insufficient-balance)
        (ft-burn? mood-token amount tx-sender)))

(define-public (burn-with-mood-reward (amount uint))
    (let ((current-mood-value (var-get current-mood))
          (reward-amount (calculate-burn-reward amount current-mood-value)))
        (asserts! (>= (ft-get-balance mood-token tx-sender) amount) err-insufficient-balance)
        (asserts! (>= (ft-get-balance mood-token contract-owner) reward-amount) err-insufficient-rewards)
        (try! (ft-burn? mood-token amount tx-sender))
        (try! (ft-transfer? mood-token reward-amount contract-owner tx-sender))
        (var-set total-burned (+ (var-get total-burned) amount))
        (ok {burned: amount, reward: reward-amount})))

(define-public (stake-tokens (amount uint))
    (begin
        (asserts! (>= (ft-get-balance mood-token tx-sender) amount) err-insufficient-balance)
        (try! (ft-transfer? mood-token amount tx-sender (as-contract tx-sender)))
        (match (map-get? user-stakes tx-sender)
            existing-stake (map-set user-stakes tx-sender {
                amount: (+ (get amount existing-stake) amount),
                start-block: (get start-block existing-stake),
                last-claim: stacks-block-height
            })
            (map-set user-stakes tx-sender {
                amount: amount,
                start-block: stacks-block-height,
                last-claim: stacks-block-height
            }))
        (var-set total-staked (+ (var-get total-staked) amount))
        (ok amount)))

(define-public (unstake-tokens (amount uint))
    (let ((stake-info (unwrap! (map-get? user-stakes tx-sender) err-no-stake)))
        (asserts! (>= (get amount stake-info) amount) err-insufficient-stake)
        (try! (as-contract (ft-transfer? mood-token amount tx-sender tx-sender)))
        (if (is-eq (get amount stake-info) amount)
            (map-delete user-stakes tx-sender)
            (map-set user-stakes tx-sender {
                amount: (- (get amount stake-info) amount),
                start-block: (get start-block stake-info),
                last-claim: (get last-claim stake-info)
            }))
        (var-set total-staked (- (var-get total-staked) amount))
        (ok amount)))

(define-public (claim-staking-rewards)
    (let ((stake-info (unwrap! (map-get? user-stakes tx-sender) err-no-stake))
          (blocks-staked (- stacks-block-height (get last-claim stake-info)))
          (current-mood-value (var-get current-mood))
          (reward-amount (calculate-staking-reward (get amount stake-info) blocks-staked current-mood-value)))
        (asserts! (> blocks-staked u0) err-insufficient-balance)
        (try! (as-contract (ft-mint? mood-token reward-amount tx-sender)))
        (map-set user-stakes tx-sender {
            amount: (get amount stake-info),
            start-block: (get start-block stake-info),
            last-claim: stacks-block-height
        })
        (var-set total-minted (+ (var-get total-minted) reward-amount))
        (ok reward-amount)))

(define-public (create-time-lock (amount uint) (lock-period uint))
    (let ((current-lock-id (var-get next-lock-id))
          (unlock-block (+ stacks-block-height lock-period)))
        (asserts! (>= (ft-get-balance mood-token tx-sender) amount) err-insufficient-balance)
        (asserts! (>= lock-period (var-get min-lock-period)) err-invalid-lock-period)
        (try! (ft-transfer? mood-token amount tx-sender (as-contract tx-sender)))
        (map-set time-locks {user: tx-sender, lock-id: current-lock-id} {
            amount: amount,
            unlock-block: unlock-block,
            created-block: stacks-block-height
        })
        (var-set next-lock-id (+ current-lock-id u1))
        (var-set total-locked (+ (var-get total-locked) amount))
        (ok current-lock-id)))

(define-public (unlock-time-lock (lock-id uint))
    (let ((lock-key {user: tx-sender, lock-id: lock-id})
          (lock-info (unwrap! (map-get? time-locks lock-key) err-lock-not-found))
          (current-mood-value (var-get current-mood))
          (lock-duration (- (get unlock-block lock-info) (get created-block lock-info)))
          (bonus-amount (calculate-lock-bonus (get amount lock-info) lock-duration current-mood-value)))
        (asserts! (>= stacks-block-height (get unlock-block lock-info)) err-lock-not-expired)
        (try! (as-contract (ft-transfer? mood-token (get amount lock-info) tx-sender tx-sender)))
        (try! (as-contract (ft-mint? mood-token bonus-amount tx-sender)))
        (map-delete time-locks lock-key)
        (var-set total-locked (- (var-get total-locked) (get amount lock-info)))
        (var-set total-minted (+ (var-get total-minted) bonus-amount))
        (ok {unlocked: (get amount lock-info), bonus: bonus-amount})))

(define-public (emergency-unlock (lock-id uint))
    (let ((lock-key {user: tx-sender, lock-id: lock-id})
          (lock-info (unwrap! (map-get? time-locks lock-key) err-lock-not-found))
          (penalty-amount (/ (get amount lock-info) u10)))
        (try! (as-contract (ft-transfer? mood-token (- (get amount lock-info) penalty-amount) tx-sender tx-sender)))
        (map-delete time-locks lock-key)
        (var-set total-locked (- (var-get total-locked) (get amount lock-info)))
        (var-set total-burned (+ (var-get total-burned) penalty-amount))
        (ok (- (get amount lock-info) penalty-amount))))

(define-public (emergency-mint (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (try! (ft-mint? mood-token amount recipient))
        (var-set total-minted (+ (var-get total-minted) amount))
        (ok amount)))

(map-set authorized-oracles contract-owner true)