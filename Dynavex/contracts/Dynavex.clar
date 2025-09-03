;; Dynavex - Decentralized Space Colony Succession Protocol
;; A sophisticated smart contract system for managing succession protocols 
;; and resource allocation in space colony operations on the Stacks blockchain

;; Error codes
(define-constant ERR-ACCESS-DENIED (err u100))
(define-constant ERR-COLONY-ALREADY-ESTABLISHED (err u101))
(define-constant ERR-COLONY-NOT-FOUND (err u102))
(define-constant ERR-INVALID-COLONIST (err u103))
(define-constant ERR-PROTOCOL-EXECUTED (err u104))
(define-constant ERR-INSUFFICIENT-RESOURCES (err u105))
(define-constant ERR-INVALID-CYCLE-DURATION (err u106))
(define-constant ERR-ZERO-ALLOCATION (err u107))
(define-constant ERR-INVALID-DEPUTY (err u108))
(define-constant ERR-INVALID-RESOURCE-TYPE (err u109))
(define-constant ERR-INVALID-MISSION-LOG (err u110))
(define-constant ERR-INVALID-ALLOCATION-RATIO (err u111))

;; Constants for validation
(define-constant VALID-RESOURCE-TYPES (list 
    "OXYGEN"
    "FUEL"
    "MINERALS"
    "TECHNOLOGY"
    "HABITAT-MODULES"
    "RESEARCH-DATA"
))

(define-constant MAX-ALLOCATION-RATIO u100)
(define-constant MIN-ALLOCATION-RATIO u1)
(define-constant MAX-CYCLE-DURATION u31536000) ;; 365 days in seconds
(define-constant MIN-CYCLE-DURATION u2592000) ;; 30 days in seconds

;; Data Maps - Core storage structures for Dynavex operations
(define-map dynavex-colonies
    principal
    {
        operational: bool,
        deputy-commander: principal,
        last-protocol-update: uint,
        protocol-executed: bool,
        total-allocations: uint
    }
)

(define-map dynavex-successors
    { colony-commander: principal, successor: principal }
    {
        resource-allocation: uint,
        resource-type: (string-ascii 14),
        mission-log: (optional (string-utf8 256))
    }
)

(define-map dynavex-commander-vitals
    principal
    {
        last-status-report: uint,
        mission-cycle: uint
    }
)

;; Define data variables
(define-data-var fleet-admiral principal tx-sender)
(define-data-var minimum-mission-cycle uint MIN-CYCLE-DURATION)
(define-data-var maximum-mission-cycle uint MAX-CYCLE-DURATION)

;; Private validation functions
(define-private (validate-mission-log (log (optional (string-utf8 256))))
    (match log
        mission-entry (and 
            (is-some log)
            (< (len mission-entry) u256)
            (> (len mission-entry) u0)
            (not (is-eq mission-entry u""))
        )
        true
    )
)

(define-private (validate-resource-type (resource (string-ascii 14)))
    (and
        (not (is-eq resource ""))
        (is-some (index-of VALID-RESOURCE-TYPES resource))
    )
)

(define-private (validate-allocation-ratio (allocation uint))
    (and 
        (>= allocation MIN-ALLOCATION-RATIO)
        (<= allocation MAX-ALLOCATION-RATIO)
    )
)

(define-private (validate-cycle-duration (cycle uint))
    (and 
        (>= cycle MIN-CYCLE-DURATION)
        (<= cycle MAX-CYCLE-DURATION)
        (> cycle u0)
    )
)

(define-private (sanitize-log (input (string-utf8 256)))
    (let 
        (
            (default-log u"INVALID")
        )
        (if (> (len input) u0)
            input
            default-log
        )
    )
)

(define-private (sanitize-cycle (cycle uint))
    (if (and (>= cycle MIN-CYCLE-DURATION) (<= cycle MAX-CYCLE-DURATION))
        cycle
        MIN-CYCLE-DURATION
    )
)

(define-private (sanitize-allocation (allocation uint))
    (if (and (>= allocation MIN-ALLOCATION-RATIO) (<= allocation MAX-ALLOCATION-RATIO))
        allocation
        MIN-ALLOCATION-RATIO
    )
)

;; Public functions - Core Dynavex functionality

;; Establish new space colony with Dynavex protocol
(define-public (establish-colony (deputy-commander principal))
    (let
        (
            (commander tx-sender)
        )
        (asserts! (not (is-eq deputy-commander commander)) ERR-INVALID-DEPUTY)
        (asserts! (is-none (map-get? dynavex-colonies commander)) ERR-COLONY-ALREADY-ESTABLISHED)
        (ok (map-set dynavex-colonies
            commander
            {
                operational: true,
                deputy-commander: deputy-commander,
                last-protocol-update: stacks-block-height,
                protocol-executed: false,
                total-allocations: u0
            }
        ))
    )
)

;; Assign colony successor with comprehensive input validation
(define-public (assign-successor (successor principal) (allocation uint) (resource (string-ascii 14)) (log (optional (string-utf8 256))))
    (let
        (
            (commander tx-sender)
            (colony-data (unwrap! (map-get? dynavex-colonies commander) ERR-COLONY-NOT-FOUND))
            (current-successor-data (map-get? dynavex-successors { colony-commander: commander, successor: successor }))
            (current-allocation (default-to u0 (get resource-allocation current-successor-data)))
            (sanitized-allocation (sanitize-allocation allocation))
            (is-valid-allocation (validate-allocation-ratio sanitized-allocation))
        )
        (asserts! (not (is-eq successor commander)) ERR-INVALID-COLONIST)
        (asserts! (not (get protocol-executed colony-data)) ERR-PROTOCOL-EXECUTED)
        (asserts! is-valid-allocation ERR-ZERO-ALLOCATION)
        (asserts! (validate-resource-type resource) ERR-INVALID-RESOURCE-TYPE)
        (asserts! (validate-mission-log log) ERR-INVALID-MISSION-LOG)
        (asserts! (<= (- (+ (get total-allocations colony-data) sanitized-allocation) current-allocation) MAX-ALLOCATION-RATIO) ERR-INVALID-ALLOCATION-RATIO)
        
        ;; Update total allocations in colony
        (map-set dynavex-colonies
            commander
            (merge colony-data { 
                total-allocations: (- (+ (get total-allocations colony-data) sanitized-allocation) current-allocation), 
                last-protocol-update: stacks-block-height
            })
        )
        
        ;; Set successor data
        (ok (map-set dynavex-successors
            { colony-commander: commander, successor: successor }
            {
                resource-allocation: sanitized-allocation,
                resource-type: resource,
                mission-log: log
            }
        ))
    )
)

;; Submit status report with enhanced cycle validation
(define-public (submit-status-report (optional-cycle (optional uint)))
    (let
        (
            (commander tx-sender)
            (current-time stacks-block-height)
            (raw-cycle (match optional-cycle
                cycle cycle
                (var-get minimum-mission-cycle)
            ))
            (sanitized-cycle (sanitize-cycle raw-cycle))
        )
        (asserts! (validate-cycle-duration sanitized-cycle) ERR-INVALID-CYCLE-DURATION)
        
        (ok (map-set dynavex-commander-vitals
            commander
            {
                last-status-report: current-time,
                mission-cycle: sanitized-cycle
            }
        ))
    )
)

;; Execute Dynavex succession protocol
(define-public (execute-succession-protocol (colony-commander principal))
    (let
        (
            (deputy tx-sender)
            (colony-data (unwrap! (map-get? dynavex-colonies colony-commander) ERR-COLONY-NOT-FOUND))
            (vitals-data (unwrap! (map-get? dynavex-commander-vitals colony-commander) ERR-COLONY-NOT-FOUND))
        )
        (asserts! (is-eq deputy (get deputy-commander colony-data)) ERR-ACCESS-DENIED)
        (asserts! (get operational colony-data) ERR-ACCESS-DENIED)
        (asserts! (not (get protocol-executed colony-data)) ERR-PROTOCOL-EXECUTED)
        (asserts! (> stacks-block-height (+ (get last-status-report vitals-data) (get mission-cycle vitals-data))) ERR-ACCESS-DENIED)
        (asserts! (> (get total-allocations colony-data) u0) ERR-INVALID-COLONIST)
        
        (ok (map-set dynavex-colonies
            colony-commander
            (merge colony-data { 
                protocol-executed: true,
                operational: false,
                last-protocol-update: stacks-block-height
            })
        ))
    )
)

;; Deactivate colony from Dynavex network
(define-public (deactivate-colony)
    (let
        (
            (commander tx-sender)
            (colony-data (unwrap! (map-get? dynavex-colonies commander) ERR-COLONY-NOT-FOUND))
        )
        (asserts! (not (get protocol-executed colony-data)) ERR-PROTOCOL-EXECUTED)
        (ok (map-set dynavex-colonies
            commander
            (merge colony-data { 
                operational: false,
                last-protocol-update: stacks-block-height
            })
        ))
    )
)

;; Update deputy commander in Dynavex system
(define-public (update-deputy-commander (new-deputy principal))
    (let
        (
            (commander tx-sender)
            (colony-data (unwrap! (map-get? dynavex-colonies commander) ERR-COLONY-NOT-FOUND))
        )
        (asserts! (not (is-eq new-deputy commander)) ERR-INVALID-DEPUTY)
        (asserts! (not (get protocol-executed colony-data)) ERR-PROTOCOL-EXECUTED)
        (ok (map-set dynavex-colonies
            commander
            (merge colony-data { 
                deputy-commander: new-deputy,
                last-protocol-update: stacks-block-height
            })
        ))
    )
)

;; Read-only functions - Dynavex data access

;; Get colony details from Dynavex registry
(define-read-only (get-colony (commander principal))
    (map-get? dynavex-colonies commander)
)

;; Get successor details from Dynavex system
(define-read-only (get-successor (colony-commander principal) (successor principal))
    (map-get? dynavex-successors { colony-commander: colony-commander, successor: successor })
)

;; Check if colony is operational in Dynavex network
(define-read-only (is-colony-operational (commander principal))
    (match (map-get? dynavex-colonies commander)
        colony-data (and (get operational colony-data) (not (get protocol-executed colony-data)))
        false
    )
)

;; Get commander vitals status from Dynavex monitoring
(define-read-only (get-commander-vitals (commander principal))
    (map-get? dynavex-commander-vitals commander)
)

;; Get valid resource types supported by Dynavex
(define-read-only (get-valid-resource-types)
    VALID-RESOURCE-TYPES
)

;; Calculate time since last status report
(define-private (time-since-last-report (commander principal))
    (match (map-get? dynavex-commander-vitals commander)
        vitals-data (- stacks-block-height  (get last-status-report vitals-data))
        u0
    )
)