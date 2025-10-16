;; Wind Farm Registry Contract
;; Manages wind farm assets, their properties, and performance data
;; Provides comprehensive tracking of wind energy infrastructure

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-FARM-NOT-FOUND (err u201))
(define-constant ERR-FARM-EXISTS (err u202))
(define-constant ERR-INVALID-PARAMS (err u203))
(define-constant ERR-FARM-INACTIVE (err u204))
(define-constant ERR-INVALID-STATUS (err u205))
(define-constant ERR-ZERO-VALUE (err u206))
(define-constant ERR-INSUFFICIENT-CAPACITY (err u207))
(define-constant ERR-MAINTENANCE-OVERDUE (err u208))
(define-constant ERR-PERFORMANCE-THRESHOLD (err u209))
(define-constant ERR-INVALID-DATE (err u210))

;; Contract owner (can register farms and update data)
(define-data-var contract-owner principal tx-sender)

;; Farm ID counter
(define-data-var next-farm-id uint u1)

;; Total number of active farms
(define-data-var total-active-farms uint u0)

;; Total installed capacity across all farms (in MW)
(define-data-var total-installed-capacity uint u0)

;; Total energy produced across all farms (in MWh)
(define-data-var total-energy-produced uint u0)

;; Farm status constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-MAINTENANCE u2)
(define-constant STATUS-INACTIVE u3)
(define-constant STATUS-DECOMMISSIONED u4)

;; Main farm registry
(define-map wind-farms
  uint
  {
    name: (string-ascii 50),
    location: (string-ascii 100),
    latitude: int,           ;; Stored as integer (multiply by 1000000 for precision)
    longitude: int,          ;; Stored as integer (multiply by 1000000 for precision)
    capacity: uint,          ;; Capacity in MW
    turbine-count: uint,
    turbine-model: (string-ascii 30),
    installation-date: uint, ;; Block height when installed
    owner: principal,
    operator: principal,
    status: uint,            ;; 1=Active, 2=Maintenance, 3=Inactive, 4=Decommissioned
    commissioning-cost: uint,
    annual-maintenance-cost: uint,
    insurance-cost: uint,
    land-lease-cost: uint
  }
)

;; Farm performance tracking
(define-map farm-performance
  uint
  {
    total-energy-produced: uint,     ;; Total MWh produced
    current-year-production: uint,   ;; Current year MWh
    capacity-factor: uint,           ;; Percentage (multiply by 100)
    availability: uint,              ;; Percentage uptime (multiply by 100)
    last-maintenance: uint,          ;; Block height of last maintenance
    maintenance-due: uint,           ;; Block height when maintenance is due
    performance-rating: uint,        ;; 1-5 rating
    downtime-hours: uint,           ;; Total hours of downtime
    efficiency-rating: uint         ;; Percentage efficiency (multiply by 100)
  }
)

;; Farm financial data
(define-map farm-financials
  uint
  {
    total-revenue: uint,
    total-expenses: uint,
    net-profit: uint,
    electricity-price: uint,         ;; Price per MWh in micros
    green-certificate-revenue: uint,
    tax-credits: uint,
    government-subsidies: uint,
    operational-expenses: uint,
    debt-service: uint,
    depreciation: uint
  }
)

;; Monthly production records
(define-map monthly-production
  {farm-id: uint, year: uint, month: uint}
  {
    energy-produced: uint,   ;; MWh produced in the month
    average-wind-speed: uint,;; m/s * 100 for precision
    turbines-operational: uint,
    downtime-hours: uint,
    maintenance-events: uint,
    revenue-generated: uint
  }
)

;; Farm certifications and compliance
(define-map farm-certifications
  uint
  {
    environmental-permit: bool,
    grid-connection-permit: bool,
    renewable-certificate: bool,
    safety-compliance: bool,
    iso-certification: bool,
    last-inspection-date: uint,
    next-inspection-due: uint,
    compliance-rating: uint    ;; 1-5 rating
  }
)

;; Weather and environmental data
(define-map environmental-data
  uint
  {
    average-wind-speed: uint,        ;; Annual average m/s * 100
    wind-direction-frequency: uint,  ;; Primary direction as degrees
    temperature-range-min: int,      ;; Celsius * 100
    temperature-range-max: int,      ;; Celsius * 100
    humidity-average: uint,          ;; Percentage * 100
    weather-related-downtime: uint,  ;; Hours per year
    storm-damage-incidents: uint,
    lightning-strikes: uint
  }
)

;; Read-only functions

;; Get farm details
(define-read-only (get-farm-details (farm-id uint))
  (map-get? wind-farms farm-id)
)

;; Get farm performance data
(define-read-only (get-farm-performance (farm-id uint))
  (map-get? farm-performance farm-id)
)

;; Get farm financial data
(define-read-only (get-farm-financials (farm-id uint))
  (map-get? farm-financials farm-id)
)

;; Get monthly production data
(define-read-only (get-monthly-production (farm-id uint) (year uint) (month uint))
  (map-get? monthly-production {farm-id: farm-id, year: year, month: month})
)

;; Get farm certifications
(define-read-only (get-farm-certifications (farm-id uint))
  (map-get? farm-certifications farm-id)
)

;; Get environmental data
(define-read-only (get-environmental-data (farm-id uint))
  (map-get? environmental-data farm-id)
)

;; Get total platform statistics
(define-read-only (get-platform-stats)
  {
    total-farms: (- (var-get next-farm-id) u1),
    active-farms: (var-get total-active-farms),
    total-capacity: (var-get total-installed-capacity),
    total-production: (var-get total-energy-produced)
  }
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (var-get contract-owner)
)

;; Calculate farm efficiency
(define-read-only (calculate-farm-efficiency (farm-id uint))
  (let (
    (farm-details (unwrap! (map-get? wind-farms farm-id) (err ERR-FARM-NOT-FOUND)))
    (performance (unwrap! (map-get? farm-performance farm-id) (err ERR-FARM-NOT-FOUND)))
    (capacity (get capacity farm-details))
    (production (get current-year-production performance))
    ;; Calculate theoretical maximum production (8760 hours per year)
    (theoretical-max (* capacity u8760))
  )
    (if (> theoretical-max u0)
      (ok (/ (* production u10000) theoretical-max))  ;; Return as basis points
      (ok u0)
    )
  )
)

;; Check if maintenance is due
(define-read-only (is-maintenance-due (farm-id uint))
  (let (
    (performance (unwrap! (map-get? farm-performance farm-id) (err ERR-FARM-NOT-FOUND)))
    (maintenance-due (get maintenance-due performance))
  )
    (ok (<= maintenance-due stacks-block-height))
  )
)

;; Private functions

;; Update platform totals when farm status changes
(define-private (update-platform-totals (farm-id uint) (old-status uint) (new-status uint))
  (let (
    (farm-details (unwrap! (map-get? wind-farms farm-id) (err ERR-FARM-NOT-FOUND)))
    (capacity (get capacity farm-details))
  )
    ;; Update active farm count
    (if (and (is-eq old-status STATUS-ACTIVE) (not (is-eq new-status STATUS-ACTIVE)))
      (var-set total-active-farms (- (var-get total-active-farms) u1))
      (if (and (not (is-eq old-status STATUS-ACTIVE)) (is-eq new-status STATUS-ACTIVE))
        (var-set total-active-farms (+ (var-get total-active-farms) u1))
        true
      )
    )
    
    ;; Update total capacity for active farms
    (if (and (is-eq old-status STATUS-ACTIVE) (not (is-eq new-status STATUS-ACTIVE)))
      (var-set total-installed-capacity (- (var-get total-installed-capacity) capacity))
      (if (and (not (is-eq old-status STATUS-ACTIVE)) (is-eq new-status STATUS-ACTIVE))
        (var-set total-installed-capacity (+ (var-get total-installed-capacity) capacity))
        true
      )
    )
    (ok true)
  )
)

;; Public functions

;; Register a new wind farm
(define-public (register-farm
  (name (string-ascii 50))
  (location (string-ascii 100))
  (latitude int)
  (longitude int)
  (capacity uint)
  (turbine-count uint)
  (turbine-model (string-ascii 30))
  (owner principal)
  (operator principal)
  (commissioning-cost uint)
  (annual-maintenance-cost uint)
)
  (let (
    (farm-id (var-get next-farm-id))
  )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (> capacity u0) ERR-ZERO-VALUE)
    (asserts! (> turbine-count u0) ERR-ZERO-VALUE)
    (asserts! (> commissioning-cost u0) ERR-ZERO-VALUE)
    
    ;; Register farm
    (map-set wind-farms farm-id {
      name: name,
      location: location,
      latitude: latitude,
      longitude: longitude,
      capacity: capacity,
      turbine-count: turbine-count,
      turbine-model: turbine-model,
      installation-date: stacks-block-height,
      owner: owner,
      operator: operator,
      status: STATUS-ACTIVE,
      commissioning-cost: commissioning-cost,
      annual-maintenance-cost: annual-maintenance-cost,
      insurance-cost: u0,
      land-lease-cost: u0
    })
    
    ;; Initialize performance tracking
    (map-set farm-performance farm-id {
      total-energy-produced: u0,
      current-year-production: u0,
      capacity-factor: u0,
      availability: u10000,  ;; Start at 100%
      last-maintenance: stacks-block-height,
      maintenance-due: (+ stacks-block-height u8760), ;; Due in ~1 year
      performance-rating: u5,
      downtime-hours: u0,
      efficiency-rating: u10000
    })
    
    ;; Initialize financials
    (map-set farm-financials farm-id {
      total-revenue: u0,
      total-expenses: commissioning-cost,
      net-profit: u0,
      electricity-price: u50000, ;; $50 per MWh in micros
      green-certificate-revenue: u0,
      tax-credits: u0,
      government-subsidies: u0,
      operational-expenses: u0,
      debt-service: u0,
      depreciation: u0
    })
    
    ;; Initialize certifications
    (map-set farm-certifications farm-id {
      environmental-permit: true,
      grid-connection-permit: true,
      renewable-certificate: true,
      safety-compliance: true,
      iso-certification: false,
      last-inspection-date: stacks-block-height,
      next-inspection-due: (+ stacks-block-height u4380), ;; 6 months
      compliance-rating: u4
    })
    
    ;; Update platform totals
    (var-set total-active-farms (+ (var-get total-active-farms) u1))
    (var-set total-installed-capacity (+ (var-get total-installed-capacity) capacity))
    
    ;; Increment farm ID counter
    (var-set next-farm-id (+ farm-id u1))
    
    (ok farm-id)
  )
)

;; Update farm production data
(define-public (update-production 
  (farm-id uint) 
  (year uint) 
  (month uint) 
  (energy-produced uint) 
  (average-wind-speed uint)
  (downtime-hours uint)
)
  (let (
    (farm-details (unwrap! (map-get? wind-farms farm-id) ERR-FARM-NOT-FOUND))
    (current-performance (unwrap! (map-get? farm-performance farm-id) ERR-FARM-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status farm-details) STATUS-ACTIVE) ERR-FARM-INACTIVE)
    (asserts! (> energy-produced u0) ERR-ZERO-VALUE)
    (asserts! (<= month u12) ERR-INVALID-PARAMS)
    
    ;; Record monthly production
    (map-set monthly-production {farm-id: farm-id, year: year, month: month} {
      energy-produced: energy-produced,
      average-wind-speed: average-wind-speed,
      turbines-operational: (get turbine-count farm-details),
      downtime-hours: downtime-hours,
      maintenance-events: u0,
      revenue-generated: (* energy-produced (/ (get electricity-price (unwrap! (map-get? farm-financials farm-id) ERR-FARM-NOT-FOUND)) u1000000))
    })
    
    ;; Update farm performance
    (map-set farm-performance farm-id {
      total-energy-produced: (+ (get total-energy-produced current-performance) energy-produced),
      current-year-production: (+ (get current-year-production current-performance) energy-produced),
      capacity-factor: (/ (* energy-produced u10000) (* (get capacity farm-details) u730)), ;; Approximate hours per month
      availability: (- u10000 (/ (* downtime-hours u10000) u730)),
      last-maintenance: (get last-maintenance current-performance),
      maintenance-due: (get maintenance-due current-performance),
      performance-rating: (get performance-rating current-performance),
      downtime-hours: (+ (get downtime-hours current-performance) downtime-hours),
      efficiency-rating: (get efficiency-rating current-performance)
    })
    
    ;; Update platform total production
    (var-set total-energy-produced (+ (var-get total-energy-produced) energy-produced))
    
    (ok true)
  )
)

;; Update farm financial data
(define-public (update-financials 
  (farm-id uint) 
  (revenue uint) 
  (expenses uint) 
  (green-credits uint) 
  (tax-credits uint)
)
  (let (
    (current-financials (unwrap! (map-get? farm-financials farm-id) ERR-FARM-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    
    (map-set farm-financials farm-id {
      total-revenue: (+ (get total-revenue current-financials) revenue),
      total-expenses: (+ (get total-expenses current-financials) expenses),
      net-profit: (+ (get net-profit current-financials) (- (+ revenue green-credits tax-credits) expenses)),
      electricity-price: (get electricity-price current-financials),
      green-certificate-revenue: (+ (get green-certificate-revenue current-financials) green-credits),
      tax-credits: (+ (get tax-credits current-financials) tax-credits),
      government-subsidies: (get government-subsidies current-financials),
      operational-expenses: (+ (get operational-expenses current-financials) expenses),
      debt-service: (get debt-service current-financials),
      depreciation: (get depreciation current-financials)
    })
    
    (ok true)
  )
)

;; Update farm status
(define-public (update-farm-status (farm-id uint) (new-status uint))
  (let (
    (farm-details (unwrap! (map-get? wind-farms farm-id) ERR-FARM-NOT-FOUND))
    (old-status (get status farm-details))
  )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (or (is-eq new-status STATUS-ACTIVE) 
                  (is-eq new-status STATUS-MAINTENANCE)
                  (is-eq new-status STATUS-INACTIVE)
                  (is-eq new-status STATUS-DECOMMISSIONED)) ERR-INVALID-STATUS)
    
    ;; Update farm status
    (map-set wind-farms farm-id (merge farm-details {status: new-status}))
    
    ;; Update platform totals
    (unwrap! (update-platform-totals farm-id old-status new-status) ERR-INVALID-PARAMS)
    
    (ok true)
  )
)

;; Record maintenance event
(define-public (record-maintenance (farm-id uint) (maintenance-cost uint) (next-due-blocks uint))
  (let (
    (current-performance (unwrap! (map-get? farm-performance farm-id) ERR-FARM-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (> maintenance-cost u0) ERR-ZERO-VALUE)
    
    ;; Update performance with maintenance info
    (map-set farm-performance farm-id (merge current-performance {
      last-maintenance: stacks-block-height,
      maintenance-due: (+ stacks-block-height next-due-blocks)
    }))
    
    ;; Update financials with maintenance cost
    (let ((financials (unwrap! (map-get? farm-financials farm-id) ERR-FARM-NOT-FOUND)))
      (map-set farm-financials farm-id (merge financials {
        total-expenses: (+ (get total-expenses financials) maintenance-cost),
        operational-expenses: (+ (get operational-expenses financials) maintenance-cost)
      }))
    )
    
    (ok true)
  )
)

;; Update environmental data
(define-public (update-environmental-data 
  (farm-id uint) 
  (avg-wind-speed uint) 
  (temp-min int) 
  (temp-max int) 
  (storm-incidents uint)
)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? wind-farms farm-id)) ERR-FARM-NOT-FOUND)
    
    (map-set environmental-data farm-id {
      average-wind-speed: avg-wind-speed,
      wind-direction-frequency: u180, ;; Default to south
      temperature-range-min: temp-min,
      temperature-range-max: temp-max,
      humidity-average: u6500,  ;; 65% default
      weather-related-downtime: u0,
      storm-damage-incidents: storm-incidents,
      lightning-strikes: u0
    })
    
    (ok true)
  )
)

;; Transfer ownership of the registry contract
(define-public (transfer-ownership (new-owner principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (var-set contract-owner new-owner)
    (ok true)
  )
)

;; title: wind-farm-registry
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

