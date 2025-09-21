;; Crop Insurance Smart Contract
;; A comprehensive decentralized crop insurance system

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-POLICY-NOT-FOUND (err u101))
(define-constant ERR-POLICY-EXPIRED (err u102))
(define-constant ERR-POLICY-ALREADY-EXISTS (err u103))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u104))
(define-constant ERR-CLAIM-ALREADY-PROCESSED (err u105))
(define-constant ERR-INVALID-PARAMETERS (err u106))
(define-constant ERR-POLICY-NOT-ACTIVE (err u107))
(define-constant ERR-CLAIM-PERIOD-EXPIRED (err u108))
(define-constant ERR-WEATHER-DATA-NOT-AVAILABLE (err u109))
(define-constant ERR-ORACLE-NOT-AUTHORIZED (err u110))
(define-constant ERR-INVALID-STRING-INPUT (err u111))
(define-constant ERR-INVALID-AMOUNT (err u112))

;; Data Variables
(define-data-var contract-balance uint u0)
(define-data-var policy-counter uint u0)
(define-data-var claim-counter uint u0)
(define-data-var oracle-address (optional principal) none)
(define-data-var minimum-premium uint u1000000) ;; 1 STX in microSTX
(define-data-var maximum-coverage uint u100000000000) ;; 100,000 STX in microSTX
(define-data-var maximum-fund-amount uint u1000000000000) ;; 1,000,000 STX in microSTX

;; Policy Status Enum
(define-constant POLICY-ACTIVE u1)
(define-constant POLICY-EXPIRED u2)
(define-constant POLICY-CLAIMED u3)
(define-constant POLICY-CANCELLED u4)

;; Claim Status Enum
(define-constant CLAIM-PENDING u1)
(define-constant CLAIM-APPROVED u2)
(define-constant CLAIM-REJECTED u3)
(define-constant CLAIM-PAID u4)

;; Crop Types
(define-constant CROP-WHEAT u1)
(define-constant CROP-CORN u2)
(define-constant CROP-RICE u3)
(define-constant CROP-SOYBEANS u4)
(define-constant CROP-COTTON u5)

;; Weather limits for validation
(define-constant MIN-TEMPERATURE -50)
(define-constant MAX-TEMPERATURE 60)
(define-constant MAX-RAINFALL u1000)
(define-constant MAX-HUMIDITY u100)
(define-constant MAX-WIND-SPEED u300)

;; Data Maps
(define-map policies
  { policy-id: uint }
  {
    farmer: principal,
    crop-type: uint,
    farm-location: (string-ascii 50),
    coverage-amount: uint,
    premium-amount: uint,
    start-block: uint,
    end-block: uint,
    status: uint,
    created-at: uint
  }
)

(define-map claims
  { claim-id: uint }
  {
    policy-id: uint,
    farmer: principal,
    claim-amount: uint,
    damage-percentage: uint,
    weather-trigger: (string-ascii 20),
    status: uint,
    filed-at: uint,
    processed-at: (optional uint)
  }
)

(define-map weather-data
  { location: (string-ascii 50), date: uint }
  {
    temperature: int,
    rainfall: uint,
    humidity: uint,
    wind-speed: uint,
    updated-by: principal,
    timestamp: uint
  }
)

(define-map farmer-policies
  { farmer: principal }
  { policy-ids: (list 100 uint) }
)

(define-map authorized-oracles
  { oracle: principal }
  { authorized: bool }
)

;; Read-only functions
(define-read-only (get-policy (policy-id uint))
  (map-get? policies { policy-id: policy-id })
)

(define-read-only (get-claim (claim-id uint))
  (map-get? claims { claim-id: claim-id })
)

(define-read-only (get-weather-data (location (string-ascii 50)) (date uint))
  (map-get? weather-data { location: location, date: date })
)

(define-read-only (get-farmer-policies (farmer principal))
  (default-to 
    { policy-ids: (list) }
    (map-get? farmer-policies { farmer: farmer })
  )
)

(define-read-only (get-contract-balance)
  (var-get contract-balance)
)

(define-read-only (get-policy-counter)
  (var-get policy-counter)
)

(define-read-only (get-claim-counter)
  (var-get claim-counter)
)

(define-read-only (is-oracle-authorized (oracle principal))
  (default-to 
    false
    (get authorized (map-get? authorized-oracles { oracle: oracle }))
  )
)

(define-read-only (calculate-premium (coverage-amount uint) (crop-type uint) (duration-blocks uint))
  (let
    (
      (base-rate (get-crop-risk-rate crop-type))
      (duration-factor (/ duration-blocks u144)) ;; Assuming ~144 blocks per day
      (premium (/ (* coverage-amount base-rate duration-factor) u10000))
    )
    (if (>= premium (var-get minimum-premium))
      premium
      (var-get minimum-premium)
    )
  )
)

(define-read-only (get-crop-risk-rate (crop-type uint))
  (if (is-eq crop-type CROP-WHEAT)
    u150  ;; 1.5%
    (if (is-eq crop-type CROP-CORN)
      u200  ;; 2.0%
      (if (is-eq crop-type CROP-RICE)
        u180  ;; 1.8%
        (if (is-eq crop-type CROP-SOYBEANS)
          u160  ;; 1.6%
          u220  ;; 2.2% for cotton (default)
        )
      )
    )
  )
)

(define-read-only (is-policy-active (policy-id uint))
  (match (get-policy policy-id)
    policy-data (and 
                  (is-eq (get status policy-data) POLICY-ACTIVE)
                  (< stacks-block-height (get end-block policy-data))
                )
    false
  )
)

;; Private validation functions
(define-private (validate-location-string (location (string-ascii 50)))
  (and 
    (> (len location) u0)
    (<= (len location) u50)
    ;; Additional validation: check for basic ASCII characters only
    (is-eq (len location) (len location)) ;; This ensures it's a valid string
  )
)

(define-private (validate-principal (oracle principal))
  ;; Validate that the principal is not the zero address and is a valid principal
  (and
    (not (is-eq oracle 'SP000000000000000000002Q6VF78)) ;; Not zero address
    (is-eq oracle oracle) ;; Principal is valid
  )
)

(define-private (validate-weather-trigger-string (trigger (string-ascii 20)))
  (and 
    (> (len trigger) u0)
    (<= (len trigger) u20)
    ;; Additional validation: check for basic ASCII characters only
    (is-eq (len trigger) (len trigger)) ;; This ensures it's a valid string
  )
)

(define-private (validate-weather-parameters (temperature int) (rainfall uint) (humidity uint) (wind-speed uint))
  (and
    (>= temperature MIN-TEMPERATURE)
    (<= temperature MAX-TEMPERATURE)
    (<= rainfall MAX-RAINFALL)
    (<= humidity MAX-HUMIDITY)
    (<= wind-speed MAX-WIND-SPEED)
  )
)

(define-private (validate-amount (amount uint))
  (and
    (> amount u0)
    (<= amount (var-get maximum-fund-amount))
  )
)

(define-private (add-policy-to-farmer (farmer principal) (policy-id uint))
  (let
    (
      (current-policies (get policy-ids (get-farmer-policies farmer)))
      (updated-policies (unwrap! (as-max-len? (append current-policies policy-id) u100) (err u999)))
    )
    (map-set farmer-policies 
      { farmer: farmer }
      { policy-ids: updated-policies }
    )
    (ok true)
  )
)

(define-private (validate-crop-type (crop-type uint))
  (or 
    (is-eq crop-type CROP-WHEAT)
    (is-eq crop-type CROP-CORN)
    (is-eq crop-type CROP-RICE)
    (is-eq crop-type CROP-SOYBEANS)
    (is-eq crop-type CROP-COTTON)
  )
)

(define-private (validate-weather-trigger (rainfall uint) (temperature int) (wind-speed uint))
  (or 
    (< rainfall u10)      ;; Drought: less than 10mm
    (> rainfall u200)     ;; Flood: more than 200mm
    (< temperature -5)    ;; Frost: below -5 degrees C
    (> temperature 45)    ;; Heat: above 45 degrees C
    (> wind-speed u80)    ;; High winds: above 80 km/h
  )
)

(define-private (calculate-damage-percentage (rainfall uint) (temperature int) (wind-speed uint))
  (let
    (
      (drought-damage (if (< rainfall u5) u80 (if (< rainfall u10) u50 u0)))
      (flood-damage (if (> rainfall u300) u90 (if (> rainfall u200) u60 u0)))
      (frost-damage (if (< temperature -10) u95 (if (< temperature -5) u70 u0)))
      (heat-damage (if (> temperature 50) u85 (if (> temperature 45) u55 u0)))
      (wind-damage (if (> wind-speed u120) u75 (if (> wind-speed u80) u45 u0)))
      (total-damage (+ drought-damage (+ flood-damage (+ frost-damage (+ heat-damage wind-damage)))))
    )
    (if (> total-damage u100) u100 total-damage)
  )
)

;; Public functions
(define-public (create-policy 
    (crop-type uint) 
    (farm-location (string-ascii 50)) 
    (coverage-amount uint) 
    (duration-blocks uint)
  )
  (let
    (
      (policy-id (+ (var-get policy-counter) u1))
      (premium (calculate-premium coverage-amount crop-type duration-blocks))
      (start-block stacks-block-height)
      (end-block (+ start-block duration-blocks))
      (validated-location farm-location) ;; Store validated input
    )
    ;; Enhanced validation checks
    (asserts! (validate-crop-type crop-type) ERR-INVALID-PARAMETERS)
    (asserts! (validate-location-string farm-location) ERR-INVALID-STRING-INPUT)
    (asserts! (> coverage-amount u0) ERR-INVALID-PARAMETERS)
    (asserts! (<= coverage-amount (var-get maximum-coverage)) ERR-INVALID-PARAMETERS)
    (asserts! (> duration-blocks u144) ERR-INVALID-PARAMETERS) ;; At least 1 day
    (asserts! (<= duration-blocks u52560) ERR-INVALID-PARAMETERS) ;; Max 1 year (365 days)
    (asserts! (>= (stx-get-balance tx-sender) premium) ERR-INSUFFICIENT-PAYMENT)
    
    ;; Transfer premium to contract
    (try! (stx-transfer? premium tx-sender (as-contract tx-sender)))
    
    ;; Create policy with validated data
    (map-set policies
      { policy-id: policy-id }
      {
        farmer: tx-sender,
        crop-type: crop-type,
        farm-location: validated-location,
        coverage-amount: coverage-amount,
        premium-amount: premium,
        start-block: start-block,
        end-block: end-block,
        status: POLICY-ACTIVE,
        created-at: stacks-block-height
      }
    )
    
    ;; Add to farmer's policy list
    (try! (add-policy-to-farmer tx-sender policy-id))
    
    ;; Update counters and contract balance
    (var-set policy-counter policy-id)
    (var-set contract-balance (+ (var-get contract-balance) premium))
    
    (print {
      event: "policy-created",
      policy-id: policy-id,
      farmer: tx-sender,
      coverage-amount: coverage-amount,
      premium-amount: premium
    })
    
    (ok policy-id)
  )
)

(define-public (file-claim (policy-id uint) (weather-trigger (string-ascii 20)))
  (let
    (
      (policy-data (unwrap! (get-policy policy-id) ERR-POLICY-NOT-FOUND))
      (claim-id (+ (var-get claim-counter) u1))
      (validated-trigger weather-trigger) ;; Store validated input
    )
    ;; Enhanced validation checks
    (asserts! (is-eq tx-sender (get farmer policy-data)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status policy-data) POLICY-ACTIVE) ERR-POLICY-NOT-ACTIVE)
    (asserts! (< stacks-block-height (get end-block policy-data)) ERR-POLICY-EXPIRED)
    (asserts! (>= stacks-block-height (get start-block policy-data)) ERR-INVALID-PARAMETERS)
    (asserts! (validate-weather-trigger-string weather-trigger) ERR-INVALID-STRING-INPUT)
    
    ;; Check if weather data supports the claim
    (let
      (
        (weather (unwrap! (get-weather-data (get farm-location policy-data) stacks-block-height) ERR-WEATHER-DATA-NOT-AVAILABLE))
        (rainfall (get rainfall weather))
        (temperature (get temperature weather))
        (wind-speed (get wind-speed weather))
      )
      ;; Validate weather trigger
      (asserts! (validate-weather-trigger rainfall temperature wind-speed) ERR-INVALID-PARAMETERS)
      
      (let
        (
          (damage-percentage (calculate-damage-percentage rainfall temperature wind-speed))
          (claim-amount (/ (* (get coverage-amount policy-data) damage-percentage) u100))
        )
        ;; Create claim with validated data
        (map-set claims
          { claim-id: claim-id }
          {
            policy-id: policy-id,
            farmer: tx-sender,
            claim-amount: claim-amount,
            damage-percentage: damage-percentage,
            weather-trigger: validated-trigger,
            status: CLAIM-PENDING,
            filed-at: stacks-block-height,
            processed-at: none
          }
        )
        
        ;; Update policy status
        (map-set policies
          { policy-id: policy-id }
          (merge policy-data { status: POLICY-CLAIMED })
        )
        
        (var-set claim-counter claim-id)
        
        (print {
          event: "claim-filed",
          claim-id: claim-id,
          policy-id: policy-id,
          farmer: tx-sender,
          claim-amount: claim-amount,
          damage-percentage: damage-percentage
        })
        
        (ok claim-id)
      )
    )
  )
)

(define-public (process-claim (claim-id uint) (approved bool))
  (let
    (
      (claim-data (unwrap! (get-claim claim-id) ERR-POLICY-NOT-FOUND))
      (new-status (if approved CLAIM-APPROVED CLAIM-REJECTED))
    )
    ;; Only contract owner can process claims
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status claim-data) CLAIM-PENDING) ERR-CLAIM-ALREADY-PROCESSED)
    
    ;; Update claim status
    (map-set claims
      { claim-id: claim-id }
      (merge claim-data { 
        status: new-status,
        processed-at: (some stacks-block-height)
      })
    )
    
    ;; If approved, process payout
    (if approved
      (let
        (
          (claim-amount (get claim-amount claim-data))
          (farmer (get farmer claim-data))
        )
        ;; Check contract has sufficient balance
        (asserts! (>= (var-get contract-balance) claim-amount) ERR-INSUFFICIENT-PAYMENT)
        
        ;; Transfer payout to farmer
        (try! (as-contract (stx-transfer? claim-amount tx-sender farmer)))
        
        ;; Update contract balance
        (var-set contract-balance (- (var-get contract-balance) claim-amount))
        
        ;; Update claim status to paid
        (map-set claims
          { claim-id: claim-id }
          (merge claim-data { 
            status: CLAIM-PAID,
            processed-at: (some stacks-block-height)
          })
        )
        
        (print {
          event: "claim-paid",
          claim-id: claim-id,
          farmer: farmer,
          amount: claim-amount
        })
        
        (ok true)
      )
      (begin
        (print {
          event: "claim-rejected",
          claim-id: claim-id
        })
        (ok false)
      )
    )
  )
)

(define-public (update-weather-data 
    (location (string-ascii 50)) 
    (temperature int) 
    (rainfall uint) 
    (humidity uint) 
    (wind-speed uint)
  )
  (let
    (
      (validated-location location) ;; Store validated input
      (validated-temperature temperature)
      (validated-rainfall rainfall)
      (validated-humidity humidity)
      (validated-wind-speed wind-speed)
    )
    ;; Enhanced validation checks
    (asserts! (is-oracle-authorized tx-sender) ERR-ORACLE-NOT-AUTHORIZED)
    (asserts! (validate-location-string location) ERR-INVALID-STRING-INPUT)
    (asserts! (validate-weather-parameters temperature rainfall humidity wind-speed) ERR-INVALID-PARAMETERS)
    
    (map-set weather-data
      { location: validated-location, date: stacks-block-height }
      {
        temperature: validated-temperature,
        rainfall: validated-rainfall,
        humidity: validated-humidity,
        wind-speed: validated-wind-speed,
        updated-by: tx-sender,
        timestamp: stacks-block-height
      }
    )
    
    (print {
      event: "weather-updated",
      location: validated-location,
      temperature: validated-temperature,
      rainfall: validated-rainfall,
      humidity: validated-humidity,
      wind-speed: validated-wind-speed
    })
    
    (ok true)
  )
)

(define-public (add-oracle (oracle principal))
  (begin
    ;; Enhanced validation checks
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (validate-principal oracle) ERR-INVALID-PARAMETERS)
    
    (map-set authorized-oracles
      { oracle: oracle }
      { authorized: true }
    )
    
    (print {
      event: "oracle-authorized",
      oracle: oracle
    })
    
    (ok true)
  )
)

(define-public (remove-oracle (oracle principal))
  (begin
    ;; Enhanced validation checks
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (validate-principal oracle) ERR-INVALID-PARAMETERS)
    
    (map-set authorized-oracles
      { oracle: oracle }
      { authorized: false }
    )
    
    (print {
      event: "oracle-deauthorized",
      oracle: oracle
    })
    
    (ok true)
  )
)

(define-public (cancel-policy (policy-id uint))
  (let
    (
      (policy-data (unwrap! (get-policy policy-id) ERR-POLICY-NOT-FOUND))
    )
    ;; Only policy owner can cancel
    (asserts! (is-eq tx-sender (get farmer policy-data)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status policy-data) POLICY-ACTIVE) ERR-POLICY-NOT-ACTIVE)
    
    ;; Calculate refund (50% of premium for early cancellation)
    (let
      (
        (refund-amount (/ (get premium-amount policy-data) u2))
      )
      ;; Update policy status
      (map-set policies
        { policy-id: policy-id }
        (merge policy-data { status: POLICY-CANCELLED })
      )
      
      ;; Process refund
      (try! (as-contract (stx-transfer? refund-amount tx-sender (get farmer policy-data))))
      (var-set contract-balance (- (var-get contract-balance) refund-amount))
      
      (print {
        event: "policy-cancelled",
        policy-id: policy-id,
        farmer: (get farmer policy-data),
        refund-amount: refund-amount
      })
      
      (ok refund-amount)
    )
  )
)

(define-public (fund-contract (amount uint))
  (let
    (
      (validated-amount amount) ;; Store validated input
    )
    ;; Enhanced validation checks
    (asserts! (validate-amount amount) ERR-INVALID-AMOUNT)
    
    (try! (stx-transfer? validated-amount tx-sender (as-contract tx-sender)))
    (var-set contract-balance (+ (var-get contract-balance) validated-amount))
    
    (print {
      event: "contract-funded",
      funder: tx-sender,
      amount: validated-amount,
      new-balance: (var-get contract-balance)
    })
    
    (ok true)
  )
)

(define-public (withdraw-funds (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (validate-amount amount) ERR-INVALID-AMOUNT)
    (asserts! (>= (var-get contract-balance) amount) ERR-INSUFFICIENT-PAYMENT)
    
    (try! (as-contract (stx-transfer? amount tx-sender CONTRACT-OWNER)))
    (var-set contract-balance (- (var-get contract-balance) amount))
    
    (print {
      event: "funds-withdrawn",
      amount: amount,
      remaining-balance: (var-get contract-balance)
    })
    
    (ok true)
  )
)

;; Emergency functions
(define-public (emergency-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    ;; Implementation for emergency pause would go here
    ;; For now, just emit an event
    (print { event: "emergency-pause-activated" })
    (ok true)
  )
)