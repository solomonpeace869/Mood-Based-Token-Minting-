(define-fungible-token mood-token)

(define-constant owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-mood (err u101))
(define-constant err-oracle-not-authorized (err u102))
(define-constant err-cooldown-active (err u103))
(define-constant err-minting-paused (err u104))
(define-constant err-mint-limit-exceeded (err u105))

(define-data-var oracle-address (optional principal) none)
(define-map authorized-oracles principal bool)
(define-data-var current-mood int 0)
(define-data-var last-mood-update uint u0)
(define-data-var mint-multiplier uint u100)
(define-data-var max-mint-per-update uint u1000)
(define-data-var cooldown-period uint u100)
(define-data-var minting-paused bool false)
(define-map user-last-mint principal uint)

(define-read-only (get-balance (who principal))
  (ok (ft-get-balance mood-token who)))

(define-read-only (get-total-supply)
  (ok (ft-get-supply mood-token)))

(define-read-only (get-current-mood)
  (var-get current-mood))

(define-read-only (get-last-mood-update)
  (var-get last-mood-update))

(define-read-only (get-mint-multiplier)
  (var-get mint-multiplier))

(define-read-only (get-max-mint-per-update)
  (var-get max-mint-per-update))

(define-read-only (get-cooldown-period)
  (var-get cooldown-period))

(define-read-only (get-minting-paused)
  (var-get minting-paused))

(define-read-only (get-oracle-address)
  (var-get oracle-address))

(define-read-only (is-oracle-authorized (oracle principal))
  (default-to false (map-get? authorized-oracles oracle)))

(define-read-only (get-user-last-mint (user principal))
  (default-to u0 (map-get? user-last-mint user)))

(define-read-only (can-user-mint (user principal))
  (let ((last (get-user-last-mint user))
        (current stacks-block-height))
    (>= (- current last) (var-get cooldown-period))))

(define-read-only (calculate-mint-amount (mood int))
  (if (> mood 0)
      (* (to-uint mood) (var-get mint-multiplier))
      (if (< mood 0)
          (/ (var-get mint-multiplier) (to-uint (- 0 mood)))
          u0)))

(define-public (set-oracle (new-oracle principal))
  (begin
    (asserts! (is-eq tx-sender owner) err-owner-only)
    (var-set oracle-address (some new-oracle))
    (map-set authorized-oracles new-oracle true)
    (ok true)))

(define-public (authorize-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender owner) err-owner-only)
    (map-set authorized-oracles oracle true)
    (ok true)))

(define-public (revoke-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender owner) err-owner-only)
    (map-delete authorized-oracles oracle)
    (ok true)))

(define-public (set-mint-multiplier (new-multiplier uint))
  (begin
    (asserts! (is-eq tx-sender owner) err-owner-only)
    (var-set mint-multiplier new-multiplier)
    (ok true)))

(define-public (set-max-mint-per-update (new-max uint))
  (begin
    (asserts! (is-eq tx-sender owner) err-owner-only)
    (var-set max-mint-per-update new-max)
    (ok true)))

(define-public (set-cooldown-period (new-cooldown uint))
  (begin
    (asserts! (is-eq tx-sender owner) err-owner-only)
    (var-set cooldown-period new-cooldown)
    (ok true)))

(define-public (set-minting-paused (paused bool))
  (begin
    (asserts! (is-eq tx-sender owner) err-owner-only)
    (var-set minting-paused paused)
    (ok true)))

(define-public (update-mood (new-mood int))
  (begin
    (asserts! (is-oracle-authorized tx-sender) err-oracle-not-authorized)
    (asserts! (and (>= new-mood -100) (<= new-mood 100)) err-invalid-mood)
    (var-set current-mood new-mood)
    (var-set last-mood-update stacks-block-height)
    (ok true)))

(define-public (mint-based-on-mood)
  (let ((paused (var-get minting-paused))
        (can-mint (can-user-mint tx-sender))
        (mood (var-get current-mood))
        (amount (calculate-mint-amount mood))
        (capped (if (> amount (var-get max-mint-per-update)) (var-get max-mint-per-update) amount)))
    (asserts! (not paused) err-minting-paused)
    (asserts! can-mint err-cooldown-active)
    (try! (ft-mint? mood-token capped tx-sender))
    (map-set user-last-mint tx-sender stacks-block-height)
    (ok capped)))

(define-public (mint-tokens-for-mood (recipient principal) (mood int))
  (let ((paused (var-get minting-paused))
        (amount (calculate-mint-amount mood))
        (capped (if (> amount (var-get max-mint-per-update)) (var-get max-mint-per-update) amount)))
    (asserts! (not paused) err-minting-paused)
    (asserts! (is-oracle-authorized tx-sender) err-oracle-not-authorized)
    (asserts! (and (>= mood -100) (<= mood 100)) err-invalid-mood)
    (asserts! (<= capped (var-get max-mint-per-update)) err-mint-limit-exceeded)
    (try! (ft-mint? mood-token capped recipient))
    (var-set current-mood mood)
    (var-set last-mood-update stacks-block-height)
    (ok capped)))
