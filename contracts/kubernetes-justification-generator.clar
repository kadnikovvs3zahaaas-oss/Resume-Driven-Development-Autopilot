;; title: kubernetes-justification-generator
;; version: 1.0.0
;; summary: Generates technical justifications for Kubernetes adoption
;; description: A smart contract that provides decentralized orchestration rationalization
;;              for projects of any scale, generating compelling technical justifications

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-insufficient-complexity (err u104))

;; Minimum complexity score required for k8s justification
(define-constant min-complexity-score u10)

;; Maximum justification length in characters
(define-constant max-justification-length u500)

;; data vars
(define-data-var total-justifications uint u0)
(define-data-var total-projects uint u0)
(define-data-var global-buzzword-multiplier uint u100)
(define-data-var justification-nonce uint u0)

;; data maps
;; Maps project ID to project metadata
(define-map projects
  { project-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    complexity-score: uint,
    user-count: uint,
    data-volume: uint,
    is-justified: bool,
    created-at: uint
  }
)

;; Maps project ID to its justification
(define-map justifications
  { project-id: uint }
  {
    reason-code: uint,
    scalability-factor: uint,
    reliability-score: uint,
    linkedin-optimization: uint,
    generated-at: uint,
    justification-text: (string-ascii 500)
  }
)

;; Maps technology trend names to popularity scores
(define-map tech-trends
  { tech-name: (string-ascii 30) }
  { popularity-score: uint, last-updated: uint }
)

;; Maps user addresses to their career optimization stats
(define-map user-profiles
  { user: principal }
  {
    total-projects: uint,
    total-justifications: uint,
    buzzword-score: uint,
    interview-readiness: uint
  }
)

;; Maps justification nonce to reasoning template ID
(define-map justification-templates
  { template-id: uint }
  { reasoning: (string-ascii 200), min-score: uint }
)

;; public functions

;; Register a new project for k8s justification analysis
(define-public (register-project (name (string-ascii 50)) (user-count uint) (data-volume uint))
  (let
    (
      (project-id (+ (var-get total-projects) u1))
      (complexity (calculate-complexity-internal user-count data-volume))
    )
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (is-none (map-get? projects { project-id: project-id })) err-already-exists)
    
    (map-set projects
      { project-id: project-id }
      {
        owner: tx-sender,
        name: name,
        complexity-score: complexity,
        user-count: user-count,
        data-volume: data-volume,
        is-justified: false,
        created-at: stacks-block-height
      }
    )
    
    (var-set total-projects project-id)
    (update-user-profile-projects tx-sender)
    (ok project-id)
  )
)

;; Generate kubernetes justification for a project
(define-public (justify-kubernetes (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (complexity (get complexity-score project))
      (reason-code (calculate-reason-code complexity))
      (scalability (calculate-scalability-factor (get user-count project)))
      (reliability (calculate-reliability-score (get data-volume project)))
      (linkedin-opt (calculate-linkedin-optimization complexity scalability))
    )
    (asserts! (is-eq tx-sender (get owner project)) err-owner-only)
    (asserts! (>= complexity min-complexity-score) err-insufficient-complexity)
    
    (map-set justifications
      { project-id: project-id }
      {
        reason-code: reason-code,
        scalability-factor: scalability,
        reliability-score: reliability,
        linkedin-optimization: linkedin-opt,
        generated-at: stacks-block-height,
        justification-text: "K8s required for horizontal pod autoscaling and service mesh optimization"
      }
    )
    
    (map-set projects
      { project-id: project-id }
      (merge project { is-justified: true })
    )
    
    (var-set total-justifications (+ (var-get total-justifications) u1))
    (update-user-profile-justifications tx-sender)
    (ok linkedin-opt)
  )
)

;; Update technology trend popularity score
(define-public (update-tech-trend (tech-name (string-ascii 30)) (popularity uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> (len tech-name) u0) err-invalid-input)
    (asserts! (<= popularity u1000) err-invalid-input)
    
    (map-set tech-trends
      { tech-name: tech-name }
      { popularity-score: popularity, last-updated: stacks-block-height }
    )
    (ok true)
  )
)

;; Calculate and update buzzword score for a user
(define-public (calculate-buzzword-score (user principal))
  (let
    (
      (profile (default-to 
        { total-projects: u0, total-justifications: u0, buzzword-score: u0, interview-readiness: u0 }
        (map-get? user-profiles { user: user })
      ))
      (projects-count (get total-projects profile))
      (justifications-count (get total-justifications profile))
      (base-score (* projects-count u10))
      (justification-bonus (* justifications-count u25))
      (multiplier (var-get global-buzzword-multiplier))
      (final-score (/ (* (+ base-score justification-bonus) multiplier) u100))
    )
    (map-set user-profiles
      { user: user }
      (merge profile { buzzword-score: final-score })
    )
    (ok final-score)
  )
)

;; Set global buzzword multiplier (admin only)
(define-public (set-buzzword-multiplier (new-multiplier uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= new-multiplier u50) (<= new-multiplier u500)) err-invalid-input)
    (var-set global-buzzword-multiplier new-multiplier)
    (ok true)
  )
)

;; read only functions

;; Get project details
(define-read-only (get-project (project-id uint))
  (ok (map-get? projects { project-id: project-id }))
)

;; Get justification for a project
(define-read-only (get-justification (project-id uint))
  (ok (map-get? justifications { project-id: project-id }))
)

;; Get project complexity score
(define-read-only (get-project-complexity (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok (get complexity-score project))
    err-not-found
  )
)

;; Get total justifications generated
(define-read-only (get-justification-count)
  (ok (var-get total-justifications))
)

;; Get total projects registered
(define-read-only (get-total-projects)
  (ok (var-get total-projects))
)

;; Get technology trend data
(define-read-only (get-tech-trend (tech-name (string-ascii 30)))
  (ok (map-get? tech-trends { tech-name: tech-name }))
)

;; Get user profile stats
(define-read-only (get-user-profile (user principal))
  (ok (map-get? user-profiles { user: user }))
)

;; Calculate interview readiness score
(define-read-only (calculate-interview-readiness (user principal))
  (let
    (
      (profile (default-to 
        { total-projects: u0, total-justifications: u0, buzzword-score: u0, interview-readiness: u0 }
        (map-get? user-profiles { user: user })
      ))
      (buzzword (get buzzword-score profile))
      (justification-count (get total-justifications profile))
      (readiness-score (+ (* buzzword u2) (* justification-count u50)))
    )
    (ok readiness-score)
  )
)

;; Get global buzzword multiplier
(define-read-only (get-buzzword-multiplier)
  (ok (var-get global-buzzword-multiplier))
)

;; Check if project needs kubernetes
(define-read-only (needs-kubernetes (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok (>= (get complexity-score project) min-complexity-score))
    err-not-found
  )
)

;; private functions

;; Calculate project complexity based on users and data
(define-private (calculate-complexity-internal (users uint) (data uint))
  (let
    (
      (user-factor (* users u2))
      (data-factor (/ data u1000))
      (base-complexity (+ user-factor data-factor))
    )
    (if (> base-complexity u100)
      u100
      base-complexity
    )
  )
)

;; Calculate reason code based on complexity
(define-private (calculate-reason-code (complexity uint))
  (if (>= complexity u80)
    u5  ;; High complexity - all reasons apply
    (if (>= complexity u50)
      u3  ;; Medium complexity - some reasons
      u1  ;; Low complexity - basic justification
    )
  )
)

;; Calculate scalability factor
(define-private (calculate-scalability-factor (users uint))
  (if (>= users u10000)
    u10
    (if (>= users u1000)
      u5
      u2
    )
  )
)

;; Calculate reliability score
(define-private (calculate-reliability-score (data uint))
  (if (>= data u1000000)
    u95
    (if (>= data u100000)
      u75
      u50
    )
  )
)

;; Calculate LinkedIn optimization score
(define-private (calculate-linkedin-optimization (complexity uint) (scalability uint))
  (+ (* complexity u3) (* scalability u5))
)

;; Update user profile project count
(define-private (update-user-profile-projects (user principal))
  (let
    (
      (profile (default-to 
        { total-projects: u0, total-justifications: u0, buzzword-score: u0, interview-readiness: u0 }
        (map-get? user-profiles { user: user })
      ))
    )
    (map-set user-profiles
      { user: user }
      (merge profile { total-projects: (+ (get total-projects profile) u1) })
    )
    true
  )
)

;; Update user profile justification count
(define-private (update-user-profile-justifications (user principal))
  (let
    (
      (profile (default-to 
        { total-projects: u0, total-justifications: u0, buzzword-score: u0, interview-readiness: u0 }
        (map-get? user-profiles { user: user })
      ))
    )
    (map-set user-profiles
      { user: user }
      (merge profile { total-justifications: (+ (get total-justifications profile) u1) })
    )
    true
  )
)

