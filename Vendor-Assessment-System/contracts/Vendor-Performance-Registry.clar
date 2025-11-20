;; Supply Chain Quality Assurance and Supplier Verification System
;; A comprehensive smart contract for managing supplier lifecycle, conducting quality assessments,
;; issuing certifications, and maintaining supplier performance records with verification workflows

(define-constant contract-owner tx-sender)
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-SUPPLIER-NOT-FOUND (err u101))
(define-constant ERR-SUPPLIER-ALREADY-REGISTERED (err u102))
(define-constant ERR-INVALID-QUALITY-SCORE (err u103))
(define-constant ERR-ASSESSMENT-NOT-FOUND (err u104))
(define-constant ERR-SUPPLIER-SUSPENDED-STATUS (err u105))
(define-constant ERR-INVALID-STATUS-VALUE (err u106))
(define-constant ERR-INSUFFICIENT-ASSESSMENT-COUNT (err u107))
(define-constant ERR-CERTIFICATION-EXPIRED (err u108))
(define-constant ERR-INVALID-INPUT-DATA (err u109))
(define-constant ERR-INVALID-PRINCIPAL-ADDRESS (err u110))

(define-data-var supplier-id-counter uint u1)
(define-data-var assessment-id-counter uint u1)
(define-data-var min-certification-score-threshold uint u80)
(define-data-var certification-validity-duration uint u8760)

(define-map supplier-registry 
    { supplier-id: uint }
    {
        company-name: (string-ascii 100),
        contact-details: (string-ascii 200),
        registration-block-height: uint,
        operational-status: (string-ascii 20),
        completed-assessment-count: uint,
        cumulative-average-score: uint,
        most-recent-assessment-block: uint,
        active-certifications: (list 10 (string-ascii 50))
    }
)

(define-map company-name-to-id-lookup 
    { company-name: (string-ascii 100) }
    { supplier-id: uint }
)

(define-map assessment-records 
    { assessment-id: uint }
    {
        supplier-id: uint,
        evaluator-principal: principal,
        evaluation-block-height: uint,
        product-quality-score: uint,
        regulatory-compliance-score: uint,
        delivery-performance-score: uint,
        composite-overall-score: uint,
        assessor-notes: (string-ascii 500),
        verification-status: bool
    }
)

(define-map supplier-assessment-history 
    { supplier-id: uint }
    { assessment-id-list: (list 50 uint) }
)

(define-map authorized-evaluator-registry 
    { evaluator-principal: principal }
    { authorization-status: bool, authorized-by-principal: principal, authorization-block-height: uint }
)

(define-map certification-registry 
    { supplier-id: uint, certification-name: (string-ascii 50) }
    {
        issuance-block-height: uint,
        expiration-block-height: uint,
        issuing-authority-principal: principal,
        certification-status: (string-ascii 20)
    }
)

(define-private (verify-contract-ownership)
    (is-eq tx-sender contract-owner)
)

(define-private (check-evaluator-authorization (evaluator-address principal))
    (default-to false (get authorization-status (map-get? authorized-evaluator-registry { evaluator-principal: evaluator-address })))
)

(define-private (compute-composite-score (quality-metric uint) (compliance-metric uint) (delivery-metric uint))
    (/ (+ quality-metric compliance-metric delivery-metric) u3)
)

(define-private (validate-score-range (score-value uint))
    (and (<= score-value u100) (>= score-value u0))
)

(define-private (get-blockchain-height)
    burn-block-height
)

(define-private (validate-principal-address (principal-to-check principal))
    (not (is-eq principal-to-check 'SP000000000000000000002Q6VF78))
)

(define-private (validate-supplier-identifier (identifier uint))
    (and (> identifier u0) (< identifier (var-get supplier-id-counter)))
)

(define-private (validate-string-input (input-string (string-ascii 500)))
    (and (> (len input-string) u0) (<= (len input-string) u500))
)

(define-private (validate-contact-information (contact-string (string-ascii 200)))
    (and (> (len contact-string) u0) (<= (len contact-string) u200))
)

(define-private (validate-company-name (name-string (string-ascii 100)))
    (and (> (len name-string) u0) (<= (len name-string) u100))
)

(define-private (validate-certification-type (cert-type-string (string-ascii 50)))
    (and (> (len cert-type-string) u0) (<= (len cert-type-string) u50))
)

(define-private (recalculate-supplier-metrics (supplier-identifier uint) (new-assessment-score uint))
    (let (
        (supplier-data (unwrap! (map-get? supplier-registry { supplier-id: supplier-identifier }) (err u0)))
        (existing-assessment-count (get completed-assessment-count supplier-data))
        (existing-average-score (get cumulative-average-score supplier-data))
        (updated-assessment-count (+ existing-assessment-count u1))
        (recalculated-average (/ (+ (* existing-average-score existing-assessment-count) new-assessment-score) updated-assessment-count))
    )
    (map-set supplier-registry 
        { supplier-id: supplier-identifier }
        (merge supplier-data {
            completed-assessment-count: updated-assessment-count,
            cumulative-average-score: recalculated-average,
            most-recent-assessment-block: (get-blockchain-height)
        })
    )
    (ok recalculated-average))
)

(define-private (append-assessment-to-history (supplier-identifier uint) (new-assessment-id uint))
    (let (
        (existing-history (default-to 
            { assessment-id-list: (list) } 
            (map-get? supplier-assessment-history { supplier-id: supplier-identifier })
        ))
        (existing-id-list (get assessment-id-list existing-history))
    )
    (map-set supplier-assessment-history 
        { supplier-id: supplier-identifier }
        { assessment-id-list: (unwrap! (as-max-len? (append existing-id-list new-assessment-id) u50) (err u0)) }
    )
    (ok true))
)

(define-public (grant-assessor-authorization (evaluator-address principal))
    (begin
        (asserts! (verify-contract-ownership) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-principal-address evaluator-address) ERR-INVALID-PRINCIPAL-ADDRESS)
        (map-set authorized-evaluator-registry 
            { evaluator-principal: evaluator-address }
            { authorization-status: true, authorized-by-principal: tx-sender, authorization-block-height: (get-blockchain-height) }
        )
        (ok true)
    )
)

(define-public (revoke-assessor-authorization (evaluator-address principal))
    (begin
        (asserts! (verify-contract-ownership) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-principal-address evaluator-address) ERR-INVALID-PRINCIPAL-ADDRESS)
        (map-delete authorized-evaluator-registry { evaluator-principal: evaluator-address })
        (ok true)
    )
)

(define-public (update-minimum-certification-threshold (new-threshold-score uint))
    (begin
        (asserts! (verify-contract-ownership) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-score-range new-threshold-score) ERR-INVALID-QUALITY-SCORE)
        (var-set min-certification-score-threshold new-threshold-score)
        (ok true)
    )
)

(define-public (onboard-new-supplier (company-name (string-ascii 100)) (contact-details (string-ascii 200)))
    (let (
        (new-supplier-identifier (var-get supplier-id-counter))
    )
    (asserts! (validate-company-name company-name) ERR-INVALID-INPUT-DATA)
    (asserts! (validate-contact-information contact-details) ERR-INVALID-INPUT-DATA)
    (asserts! (is-none (map-get? company-name-to-id-lookup { company-name: company-name })) ERR-SUPPLIER-ALREADY-REGISTERED)
    (map-set supplier-registry 
        { supplier-id: new-supplier-identifier }
        {
            company-name: company-name,
            contact-details: contact-details,
            registration-block-height: (get-blockchain-height),
            operational-status: "active",
            completed-assessment-count: u0,
            cumulative-average-score: u0,
            most-recent-assessment-block: u0,
            active-certifications: (list)
        }
    )
    (map-set company-name-to-id-lookup 
        { company-name: company-name }
        { supplier-id: new-supplier-identifier }
    )
    (var-set supplier-id-counter (+ new-supplier-identifier u1))
    (ok new-supplier-identifier))
)

(define-public (modify-supplier-operational-status (supplier-identifier uint) (updated-status (string-ascii 20)))
    (let (
        (supplier-data (unwrap! (map-get? supplier-registry { supplier-id: supplier-identifier }) ERR-SUPPLIER-NOT-FOUND))
    )
    (asserts! (verify-contract-ownership) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-supplier-identifier supplier-identifier) ERR-INVALID-INPUT-DATA)
    (asserts! (or (is-eq updated-status "active") 
                  (is-eq updated-status "suspended") 
                  (is-eq updated-status "inactive")) ERR-INVALID-STATUS-VALUE)
    (map-set supplier-registry 
        { supplier-id: supplier-identifier }
        (merge supplier-data { operational-status: updated-status })
    )
    (ok true))
)

(define-public (record-quality-assessment 
    (supplier-identifier uint) 
    (product-quality-metric uint) 
    (regulatory-compliance-metric uint) 
    (delivery-performance-metric uint)
    (evaluation-notes (string-ascii 500))
)
    (let (
        (new-assessment-identifier (var-get assessment-id-counter))
        (supplier-data (unwrap! (map-get? supplier-registry { supplier-id: supplier-identifier }) ERR-SUPPLIER-NOT-FOUND))
        (calculated-composite-score (compute-composite-score product-quality-metric regulatory-compliance-metric delivery-performance-metric))
    )
    (asserts! (check-evaluator-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-supplier-identifier supplier-identifier) ERR-INVALID-INPUT-DATA)
    (asserts! (is-eq (get operational-status supplier-data) "active") ERR-SUPPLIER-SUSPENDED-STATUS)
    (asserts! (validate-score-range product-quality-metric) ERR-INVALID-QUALITY-SCORE)
    (asserts! (validate-score-range regulatory-compliance-metric) ERR-INVALID-QUALITY-SCORE)
    (asserts! (validate-score-range delivery-performance-metric) ERR-INVALID-QUALITY-SCORE)
    (asserts! (validate-string-input evaluation-notes) ERR-INVALID-INPUT-DATA)
    (map-set assessment-records 
        { assessment-id: new-assessment-identifier }
        {
            supplier-id: supplier-identifier,
            evaluator-principal: tx-sender,
            evaluation-block-height: (get-blockchain-height),
            product-quality-score: product-quality-metric,
            regulatory-compliance-score: regulatory-compliance-metric,
            delivery-performance-score: delivery-performance-metric,
            composite-overall-score: calculated-composite-score,
            assessor-notes: evaluation-notes,
            verification-status: true
        }
    )
    (try! (append-assessment-to-history supplier-identifier new-assessment-identifier))
    (try! (recalculate-supplier-metrics supplier-identifier calculated-composite-score))
    (var-set assessment-id-counter (+ new-assessment-identifier u1))
    (ok new-assessment-identifier))
)

(define-public (grant-supplier-certification 
    (supplier-identifier uint) 
    (certification-name (string-ascii 50))
)
    (let (
        (supplier-data (unwrap! (map-get? supplier-registry { supplier-id: supplier-identifier }) ERR-SUPPLIER-NOT-FOUND))
        (average-performance-score (get cumulative-average-score supplier-data))
        (total-completed-assessments (get completed-assessment-count supplier-data))
        (current-block-height (get-blockchain-height))
        (calculated-expiration-block (+ current-block-height (var-get certification-validity-duration)))
    )
    (asserts! (verify-contract-ownership) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-supplier-identifier supplier-identifier) ERR-INVALID-INPUT-DATA)
    (asserts! (validate-certification-type certification-name) ERR-INVALID-INPUT-DATA)
    (asserts! (is-eq (get operational-status supplier-data) "active") ERR-SUPPLIER-SUSPENDED-STATUS)
    (asserts! (>= total-completed-assessments u3) ERR-INSUFFICIENT-ASSESSMENT-COUNT)
    (asserts! (>= average-performance-score (var-get min-certification-score-threshold)) ERR-INVALID-QUALITY-SCORE)
    (map-set certification-registry 
        { supplier-id: supplier-identifier, certification-name: certification-name }
        {
            issuance-block-height: current-block-height,
            expiration-block-height: calculated-expiration-block,
            issuing-authority-principal: tx-sender,
            certification-status: "valid"
        }
    )
    (let (
        (existing-certifications (get active-certifications supplier-data))
        (updated-certifications (unwrap! (as-max-len? (append existing-certifications certification-name) u10) (err u0)))
    )
    (map-set supplier-registry 
        { supplier-id: supplier-identifier }
        (merge supplier-data { active-certifications: updated-certifications })
    )
    (ok true)))
)

(define-public (revoke-supplier-certification 
    (supplier-identifier uint) 
    (certification-name (string-ascii 50))
)
    (let (
        (certification-data (unwrap! (map-get? certification-registry 
            { supplier-id: supplier-identifier, certification-name: certification-name }) 
            ERR-ASSESSMENT-NOT-FOUND))
    )
    (asserts! (verify-contract-ownership) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-supplier-identifier supplier-identifier) ERR-INVALID-INPUT-DATA)
    (asserts! (validate-certification-type certification-name) ERR-INVALID-INPUT-DATA)
    (map-set certification-registry 
        { supplier-id: supplier-identifier, certification-name: certification-name }
        (merge certification-data { certification-status: "revoked" })
    )
    (ok true))
)

(define-read-only (retrieve-supplier-information (supplier-identifier uint))
    (map-get? supplier-registry { supplier-id: supplier-identifier })
)

(define-read-only (lookup-supplier-by-company-name (company-name (string-ascii 100)))
    (let (
        (supplier-lookup-result (map-get? company-name-to-id-lookup { company-name: company-name }))
    )
    (if (is-some supplier-lookup-result)
        (map-get? supplier-registry { supplier-id: (get supplier-id (unwrap-panic supplier-lookup-result)) })
        none
    ))
)

(define-read-only (retrieve-assessment-details (assessment-identifier uint))
    (map-get? assessment-records { assessment-id: assessment-identifier })
)

(define-read-only (retrieve-supplier-assessment-list (supplier-identifier uint))
    (map-get? supplier-assessment-history { supplier-id: supplier-identifier })
)

(define-read-only (verify-active-certification 
    (supplier-identifier uint) 
    (certification-name (string-ascii 50))
)
    (let (
        (certification-data (map-get? certification-registry { supplier-id: supplier-identifier, certification-name: certification-name }))
    )
    (if (is-some certification-data)
        (let ((cert-details (unwrap-panic certification-data)))
            (and (is-eq (get certification-status cert-details) "valid") 
                 (> (get expiration-block-height cert-details) (get-blockchain-height))))
        false
    ))
)

(define-read-only (retrieve-certification-details 
    (supplier-identifier uint) 
    (certification-name (string-ascii 50))
)
    (map-get? certification-registry 
        { supplier-id: supplier-identifier, certification-name: certification-name })
)

(define-read-only (check-assessor-authorization-status (evaluator-address principal))
    (check-evaluator-authorization evaluator-address)
)

(define-read-only (retrieve-contract-configuration)
    {
        contract-owner-address: contract-owner,
        next-available-supplier-id: (var-get supplier-id-counter),
        next-available-assessment-id: (var-get assessment-id-counter),
        minimum-score-for-certification: (var-get min-certification-score-threshold),
        certification-duration-blocks: (var-get certification-validity-duration)
    }
)

(define-read-only (generate-supplier-performance-summary (supplier-identifier uint))
    (let (
        (supplier-data (map-get? supplier-registry { supplier-id: supplier-identifier }))
    )
    (if (is-some supplier-data)
        (let ((retrieved-supplier-data (unwrap-panic supplier-data)))
            (some {
                supplier-id: supplier-identifier,
                company-name: (get company-name retrieved-supplier-data),
                operational-status: (get operational-status retrieved-supplier-data),
                average-performance-score: (get cumulative-average-score retrieved-supplier-data),
                total-completed-assessments: (get completed-assessment-count retrieved-supplier-data),
                last-evaluation-block: (get most-recent-assessment-block retrieved-supplier-data),
                current-certifications: (get active-certifications retrieved-supplier-data)
            }))
        none
    ))
)

(define-read-only (validate-supplier-performance-threshold (supplier-identifier uint) (minimum-score-requirement uint))
    (let (
        (supplier-data (map-get? supplier-registry { supplier-id: supplier-identifier }))
    )
    (if (is-some supplier-data)
        (let ((retrieved-supplier-data (unwrap-panic supplier-data)))
            (and 
                (is-eq (get operational-status retrieved-supplier-data) "active")
                (>= (get cumulative-average-score retrieved-supplier-data) minimum-score-requirement)
                (> (get completed-assessment-count retrieved-supplier-data) u0)
            ))
        false
    ))
)

(define-read-only (query-top-performing-suppliers (minimum-assessment-requirement uint))
    (ok "Top suppliers ranking requires off-chain data aggregation and indexing services for optimal performance")
)

(define-public (emergency-supplier-suspension (supplier-identifier uint))
    (let (
        (supplier-data (unwrap! (map-get? supplier-registry { supplier-id: supplier-identifier }) ERR-SUPPLIER-NOT-FOUND))
    )
    (asserts! (verify-contract-ownership) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-supplier-identifier supplier-identifier) ERR-INVALID-INPUT-DATA)
    (map-set supplier-registry 
        { supplier-id: supplier-identifier }
        (merge supplier-data { operational-status: "suspended" })
    )
    (ok true))
)

(begin
    (try! (grant-assessor-authorization contract-owner))
    (print "Supply Chain Quality Assurance and Supplier Verification System initialized successfully")
)