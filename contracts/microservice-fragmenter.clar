;; title: microservice-fragmenter
;; version: 1.0.0
;; summary: Analyzes monolithic applications and generates microservice architectures
;; description: A smart contract that decomposes working monoliths into numerous
;;              microservices for maximum resume and LinkedIn optimization

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-already-fragmented (err u203))
(define-constant err-insufficient-codebase (err u204))
(define-constant err-max-services-exceeded (err u205))

;; Minimum lines of code to justify fragmentation
(define-constant min-codebase-size u1000)

;; Maximum number of microservices to generate
(define-constant max-microservices u100)

;; Optimal service count for LinkedIn visibility
(define-constant optimal-service-count u47)

;; data vars
(define-data-var total-monoliths uint u0)
(define-data-var total-services-generated uint u0)
(define-data-var global-fragmentation-multiplier uint u150)
(define-data-var service-naming-nonce uint u0)

;; data maps
;; Maps monolith ID to monolith metadata
(define-map monoliths
  { monolith-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    codebase-size: uint,
    complexity-score: uint,
    current-services: uint,
    is-fragmented: bool,
    created-at: uint
  }
)

;; Maps monolith ID to fragmentation plan
(define-map fragmentation-plans
  { monolith-id: uint }
  {
    recommended-services: uint,
    buzzword-density: uint,
    architecture-complexity: uint,
    linkedin-score: uint,
    deployment-overhead: uint,
    generated-at: uint
  }
)

;; Maps service ID to service metadata
(define-map services
  { service-id: uint }
  {
    monolith-id: uint,
    service-name: (string-ascii 60),
    purpose: (string-ascii 100),
    lines-of-code: uint,
    dependencies: uint,
    created-at: uint
  }
)

;; Maps developer addresses to fragmentation stats
(define-map developer-profiles
  { developer: principal }
  {
    total-monoliths: uint,
    total-services-created: uint,
    fragmentation-score: uint,
    architecture-karma: uint
  }
)

;; Maps buzzword to popularity multiplier
(define-map buzzword-registry
  { buzzword: (string-ascii 30) }
  { multiplier: uint, trending: bool }
)

;; Maps architecture pattern to service count recommendation
(define-map architecture-patterns
  { pattern-name: (string-ascii 40) }
  { min-services: uint, max-services: uint, complexity-boost: uint }
)

;; public functions

;; Register a new monolith for fragmentation analysis
(define-public (register-monolith (name (string-ascii 50)) (codebase-size uint))
  (let
    (
      (monolith-id (+ (var-get total-monoliths) u1))
      (complexity (calculate-monolith-complexity codebase-size))
    )
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (>= codebase-size min-codebase-size) err-insufficient-codebase)
    (asserts! (is-none (map-get? monoliths { monolith-id: monolith-id })) err-already-fragmented)
    
    (map-set monoliths
      { monolith-id: monolith-id }
      {
        owner: tx-sender,
        name: name,
        codebase-size: codebase-size,
        complexity-score: complexity,
        current-services: u1,
        is-fragmented: false,
        created-at: stacks-block-height
      }
    )
    
    (var-set total-monoliths monolith-id)
    (update-developer-profile-monoliths tx-sender)
    (ok monolith-id)
  )
)

;; Generate microservice fragmentation plan
(define-public (fragment-monolith (monolith-id uint))
  (let
    (
      (monolith (unwrap! (map-get? monoliths { monolith-id: monolith-id }) err-not-found))
      (codebase-size (get codebase-size monolith))
      (complexity (get complexity-score monolith))
      (recommended (calculate-service-count codebase-size complexity))
      (buzzword-density (calculate-buzzword-density recommended))
      (arch-complexity (calculate-architecture-complexity recommended))
      (linkedin-score (calculate-linkedin-score recommended buzzword-density))
      (deployment-overhead (calculate-deployment-overhead recommended))
    )
    (asserts! (is-eq tx-sender (get owner monolith)) err-owner-only)
    (asserts! (<= recommended max-microservices) err-max-services-exceeded)
    
    (map-set fragmentation-plans
      { monolith-id: monolith-id }
      {
        recommended-services: recommended,
        buzzword-density: buzzword-density,
        architecture-complexity: arch-complexity,
        linkedin-score: linkedin-score,
        deployment-overhead: deployment-overhead,
        generated-at: stacks-block-height
      }
    )
    
    (map-set monoliths
      { monolith-id: monolith-id }
      (merge monolith { is-fragmented: true, current-services: recommended })
    )
    
    (var-set total-services-generated (+ (var-get total-services-generated) recommended))
    (update-developer-profile-services tx-sender recommended)
    (ok linkedin-score)
  )
)

;; Create individual microservice entry
(define-public (create-service (monolith-id uint) (service-name (string-ascii 60)) (purpose (string-ascii 100)) (loc uint))
  (let
    (
      (monolith (unwrap! (map-get? monoliths { monolith-id: monolith-id }) err-not-found))
      (service-id (+ (var-get service-naming-nonce) u1))
    )
    (asserts! (is-eq tx-sender (get owner monolith)) err-owner-only)
    (asserts! (> (len service-name) u0) err-invalid-input)
    (asserts! (> loc u0) err-invalid-input)
    
    (map-set services
      { service-id: service-id }
      {
        monolith-id: monolith-id,
        service-name: service-name,
        purpose: purpose,
        lines-of-code: loc,
        dependencies: u0,
        created-at: stacks-block-height
      }
    )
    
    (var-set service-naming-nonce service-id)
    (ok service-id)
  )
)

;; Register buzzword with multiplier
(define-public (register-buzzword (buzzword (string-ascii 30)) (multiplier uint) (trending bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> (len buzzword) u0) err-invalid-input)
    (asserts! (and (>= multiplier u50) (<= multiplier u500)) err-invalid-input)
    
    (map-set buzzword-registry
      { buzzword: buzzword }
      { multiplier: multiplier, trending: trending }
    )
    (ok true)
  )
)

;; Register architecture pattern
(define-public (register-architecture-pattern 
  (pattern-name (string-ascii 40)) 
  (min-services uint) 
  (max-services uint) 
  (complexity-boost uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> (len pattern-name) u0) err-invalid-input)
    (asserts! (< min-services max-services) err-invalid-input)
    
    (map-set architecture-patterns
      { pattern-name: pattern-name }
      { min-services: min-services, max-services: max-services, complexity-boost: complexity-boost }
    )
    (ok true)
  )
)

;; Calculate fragmentation score for developer
(define-public (calculate-fragmentation-score (developer principal))
  (let
    (
      (profile (default-to 
        { total-monoliths: u0, total-services-created: u0, fragmentation-score: u0, architecture-karma: u0 }
        (map-get? developer-profiles { developer: developer })
      ))
      (monoliths-count (get total-monoliths profile))
      (services-count (get total-services-created profile))
      (base-score (* services-count u5))
      (monolith-penalty (* monoliths-count u10))
      (multiplier (var-get global-fragmentation-multiplier))
      (final-score (/ (* (- base-score monolith-penalty) multiplier) u100))
    )
    (map-set developer-profiles
      { developer: developer }
      (merge profile { fragmentation-score: final-score })
    )
    (ok final-score)
  )
)

;; Set global fragmentation multiplier (admin only)
(define-public (set-fragmentation-multiplier (new-multiplier uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= new-multiplier u100) (<= new-multiplier u1000)) err-invalid-input)
    (var-set global-fragmentation-multiplier new-multiplier)
    (ok true)
  )
)

;; read only functions

;; Get monolith details
(define-read-only (get-monolith (monolith-id uint))
  (ok (map-get? monoliths { monolith-id: monolith-id }))
)

;; Get fragmentation plan
(define-read-only (get-fragmentation-plan (monolith-id uint))
  (ok (map-get? fragmentation-plans { monolith-id: monolith-id }))
)

;; Get service details
(define-read-only (get-service (service-id uint))
  (ok (map-get? services { service-id: service-id }))
)

;; Get developer profile
(define-read-only (get-developer-profile (developer principal))
  (ok (map-get? developer-profiles { developer: developer }))
)

;; Get total monoliths registered
(define-read-only (get-total-monoliths)
  (ok (var-get total-monoliths))
)

;; Get total services generated
(define-read-only (get-total-services)
  (ok (var-get total-services-generated))
)

;; Get buzzword info
(define-read-only (get-buzzword (buzzword (string-ascii 30)))
  (ok (map-get? buzzword-registry { buzzword: buzzword }))
)

;; Get architecture pattern
(define-read-only (get-architecture-pattern (pattern-name (string-ascii 40)))
  (ok (map-get? architecture-patterns { pattern-name: pattern-name }))
)

;; Calculate architecture karma for developer
(define-read-only (calculate-architecture-karma (developer principal))
  (let
    (
      (profile (default-to 
        { total-monoliths: u0, total-services-created: u0, fragmentation-score: u0, architecture-karma: u0 }
        (map-get? developer-profiles { developer: developer })
      ))
      (service-count (get total-services-created profile))
      (fragmentation (get fragmentation-score profile))
      (karma (+ (* service-count u3) (* fragmentation u2)))
    )
    (ok karma)
  )
)

;; Check if monolith should be fragmented
(define-read-only (should-fragment (monolith-id uint))
  (match (map-get? monoliths { monolith-id: monolith-id })
    monolith (ok (>= (get codebase-size monolith) min-codebase-size))
    err-not-found
  )
)

;; Get optimal service count for codebase
(define-read-only (get-optimal-service-count (codebase-size uint) (complexity uint))
  (ok (calculate-service-count codebase-size complexity))
)

;; Get global fragmentation multiplier
(define-read-only (get-fragmentation-multiplier)
  (ok (var-get global-fragmentation-multiplier))
)

;; private functions

;; Calculate monolith complexity
(define-private (calculate-monolith-complexity (codebase-size uint))
  (let
    (
      (base-complexity (/ codebase-size u1000))
    )
    (if (> base-complexity u100)
      u100
      base-complexity
    )
  )
)

;; Calculate recommended service count
(define-private (calculate-service-count (codebase-size uint) (complexity uint))
  (let
    (
      (size-factor (/ codebase-size u5000))
      (complexity-factor (/ complexity u2))
      (base-count (+ size-factor complexity-factor))
      (optimized-count (if (< base-count optimal-service-count)
                         optimal-service-count
                         base-count))
    )
    (if (> optimized-count max-microservices)
      max-microservices
      optimized-count
    )
  )
)

;; Calculate buzzword density
(define-private (calculate-buzzword-density (service-count uint))
  (let
    (
      (density (* service-count u8))
    )
    (if (> density u1000)
      u1000
      density
    )
  )
)

;; Calculate architecture complexity score
(define-private (calculate-architecture-complexity (service-count uint))
  (* service-count u12)
)

;; Calculate LinkedIn visibility score
(define-private (calculate-linkedin-score (service-count uint) (buzzword-density uint))
  (+ (* service-count u10) (* buzzword-density u2))
)

;; Calculate deployment overhead
(define-private (calculate-deployment-overhead (service-count uint))
  (let
    (
      (base-overhead (* service-count u15))
    )
    (if (> base-overhead u2000)
      u2000
      base-overhead
    )
  )
)

;; Update developer profile monolith count
(define-private (update-developer-profile-monoliths (developer principal))
  (let
    (
      (profile (default-to 
        { total-monoliths: u0, total-services-created: u0, fragmentation-score: u0, architecture-karma: u0 }
        (map-get? developer-profiles { developer: developer })
      ))
    )
    (map-set developer-profiles
      { developer: developer }
      (merge profile { total-monoliths: (+ (get total-monoliths profile) u1) })
    )
    true
  )
)

;; Update developer profile service count
(define-private (update-developer-profile-services (developer principal) (service-count uint))
  (let
    (
      (profile (default-to 
        { total-monoliths: u0, total-services-created: u0, fragmentation-score: u0, architecture-karma: u0 }
        (map-get? developer-profiles { developer: developer })
      ))
    )
    (map-set developer-profiles
      { developer: developer }
      (merge profile { total-services-created: (+ (get total-services-created profile) service-count) })
    )
    true
  )
)

