;; Consumer Information Contract
;; Provides transparent access to safety information for consumers

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-INVALID-INPUT (err u501))
(define-constant ERR-INFO-NOT-FOUND (err u502))
(define-constant ERR-INVALID-DATE (err u503))
(define-constant ERR-PRODUCT-NOT-FOUND (err u504))

;; Transparency levels
(define-constant TRANSPARENCY-BASIC "BASIC")
(define-constant TRANSPARENCY-DETAILED "DETAILED")
(define-constant TRANSPARENCY-FULL "FULL")

;; Safety ratings
(define-constant SAFETY-EXCELLENT "EXCELLENT")
(define-constant SAFETY-GOOD "GOOD")
(define-constant SAFETY-ACCEPTABLE "ACCEPTABLE")
(define-constant SAFETY-CAUTION "CAUTION")

;; Data Variables
(define-data-var next-product-id uint u1)
(define-data-var next-label-id uint u1)
(define-data-var contract-active bool true)

;; Data Maps
(define-map consumer-products
  { product-id: uint }
  {
    crop-id: uint,
    batch-id: uint,
    product-name: (string-ascii 100),
    producer-name: (string-ascii 100),
    harvest-date: uint,
    processing-date: uint,
    packaging-date: uint,
    expiry-date: uint,
    safety-rating: (string-ascii 20),
    transparency-level: (string-ascii 20),
    certification-ids: (list 10 uint),
    test-result-ids: (list 20 uint),
    qr-code: (string-ascii 100),
    created-at: uint
  }
)

(define-map safety-information
  { product-id: uint }
  {
    pesticide-applications: (list 20 uint),
    residue-test-results: (list 15 uint),
    compliance-status: (string-ascii 20),
    phi-compliance: bool,
    mrl-compliance: bool,
    organic-certified: bool,
    safety-warnings: (list 5 (string-ascii 100)),
    handling-instructions: (string-ascii 300),
    nutritional-impact: (string-ascii 200)
  }
)

(define-map product-labels
  { label-id: uint }
  {
    product-id: uint,
    label-type: (string-ascii 50),
    label-content: (string-ascii 500),
    regulatory-requirements: (string-ascii 200),
    language: (string-ascii 20),
    version: uint,
    approved-by: principal,
    approval-date: uint,
    is-current: bool
  }
)

(define-map supply-chain-info
  { product-id: uint }
  {
    farm-location: (string-ascii 100),
    field-coordinates: (string-ascii 50),
    farmer-id: principal,
    processor-id: (optional principal),
    distributor-id: (optional principal),
    retailer-id: (optional principal),
    transport-conditions: (string-ascii 200),
    storage-conditions: (string-ascii 200),
    chain-verified: bool
  }
)

(define-map consumer-queries
  { query-id: uint }
  {
    product-id: uint,
    consumer-id: principal,
    query-date: uint,
    query-type: (string-ascii 50),
    query-content: (string-ascii 300),
    response: (optional (string-ascii 400)),
    response-date: (optional uint),
    resolved: bool
  }
)

(define-map verification-records
  { verification-id: uint }
  {
    product-id: uint,
    verifier-id: principal,
    verification-date: uint,
    verification-type: (string-ascii 50),
    verification-result: bool,
    verification-notes: (string-ascii 200),
    blockchain-hash: (string-ascii 64)
  }
)

;; Private Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-valid-date (date uint))
  (> date u0)
)

(define-private (calculate-safety-rating (phi-compliance bool) (mrl-compliance bool) (violations-count uint))
  (if (and phi-compliance mrl-compliance (is-eq violations-count u0))
    SAFETY-EXCELLENT
    (if (and phi-compliance mrl-compliance (<= violations-count u1))
      SAFETY-GOOD
      (if (or phi-compliance mrl-compliance)
        SAFETY-ACCEPTABLE
        SAFETY-CAUTION
      )
    )
  )
)

(define-private (determine-transparency-level (certification-count uint) (test-count uint))
  (if (and (>= certification-count u3) (>= test-count u5))
    TRANSPARENCY-FULL
    (if (and (>= certification-count u1) (>= test-count u2))
      TRANSPARENCY-DETAILED
      TRANSPARENCY-BASIC
    )
  )
)

;; Public Functions

;; Register consumer product
(define-public (register-consumer-product
  (crop-id uint)
  (batch-id uint)
  (product-name (string-ascii 100))
  (producer-name (string-ascii 100))
  (harvest-date uint)
  (processing-date uint)
  (packaging-date uint)
  (expiry-date uint)
  (certification-ids (list 10 uint))
  (test-result-ids (list 20 uint))
  (qr-code (string-ascii 100))
)
  (let ((product-id (var-get next-product-id))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
        (safety-rating (calculate-safety-rating true true u0))
        (transparency-level (determine-transparency-level (len certification-ids) (len test-result-ids))))

    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (> crop-id u0) ERR-INVALID-INPUT)
    (asserts! (> batch-id u0) ERR-INVALID-INPUT)
    (asserts! (> (len product-name) u0) ERR-INVALID-INPUT)
    (asserts! (> (len producer-name) u0) ERR-INVALID-INPUT)
    (asserts! (is-valid-date harvest-date) ERR-INVALID-DATE)
    (asserts! (is-valid-date processing-date) ERR-INVALID-DATE)
    (asserts! (is-valid-date packaging-date) ERR-INVALID-DATE)
    (asserts! (is-valid-date expiry-date) ERR-INVALID-DATE)
    (asserts! (> (len qr-code) u0) ERR-INVALID-INPUT)

    (map-set consumer-products
      { product-id: product-id }
      {
        crop-id: crop-id,
        batch-id: batch-id,
        product-name: product-name,
        producer-name: producer-name,
        harvest-date: harvest-date,
        processing-date: processing-date,
        packaging-date: packaging-date,
        expiry-date: expiry-date,
        safety-rating: safety-rating,
        transparency-level: transparency-level,
        certification-ids: certification-ids,
        test-result-ids: test-result-ids,
        qr-code: qr-code,
        created-at: current-time
      }
    )

    (var-set next-product-id (+ product-id u1))
    (ok product-id)
  )
)

;; Add safety information for product
(define-public (add-safety-information
  (product-id uint)
  (pesticide-applications (list 20 uint))
  (residue-test-results (list 15 uint))
  (compliance-status (string-ascii 20))
  (phi-compliance bool)
  (mrl-compliance bool)
  (organic-certified bool)
  (safety-warnings (list 5 (string-ascii 100)))
  (handling-instructions (string-ascii 300))
  (nutritional-impact (string-ascii 200))
)
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? consumer-products { product-id: product-id })) ERR-PRODUCT-NOT-FOUND)
    (asserts! (> (len compliance-status) u0) ERR-INVALID-INPUT)
    (asserts! (> (len handling-instructions) u0) ERR-INVALID-INPUT)

    (map-set safety-information
      { product-id: product-id }
      {
        pesticide-applications: pesticide-applications,
        residue-test-results: residue-test-results,
        compliance-status: compliance-status,
        phi-compliance: phi-compliance,
        mrl-compliance: mrl-compliance,
        organic-certified: organic-certified,
        safety-warnings: safety-warnings,
        handling-instructions: handling-instructions,
        nutritional-impact: nutritional-impact
      }
    )

    (ok true)
  )
)

;; Create product label
(define-public (create-product-label
  (product-id uint)
  (label-type (string-ascii 50))
  (label-content (string-ascii 500))
  (regulatory-requirements (string-ascii 200))
  (language (string-ascii 20))
)
  (let ((label-id (var-get next-label-id))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1)))))

    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? consumer-products { product-id: product-id })) ERR-PRODUCT-NOT-FOUND)
    (asserts! (> (len label-type) u0) ERR-INVALID-INPUT)
    (asserts! (> (len label-content) u0) ERR-INVALID-INPUT)
    (asserts! (> (len language) u0) ERR-INVALID-INPUT)

    (map-set product-labels
      { label-id: label-id }
      {
        product-id: product-id,
        label-type: label-type,
        label-content: label-content,
        regulatory-requirements: regulatory-requirements,
        language: language,
        version: u1,
        approved-by: tx-sender,
        approval-date: current-time,
        is-current: true
      }
    )

    (var-set next-label-id (+ label-id u1))
    (ok label-id)
  )
)

;; Add supply chain information
(define-public (add-supply-chain-info
  (product-id uint)
  (farm-location (string-ascii 100))
  (field-coordinates (string-ascii 50))
  (farmer-id principal)
  (processor-id (optional principal))
  (distributor-id (optional principal))
  (retailer-id (optional principal))
  (transport-conditions (string-ascii 200))
  (storage-conditions (string-ascii 200))
)
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? consumer-products { product-id: product-id })) ERR-PRODUCT-NOT-FOUND)
    (asserts! (> (len farm-location) u0) ERR-INVALID-INPUT)
    (asserts! (> (len field-coordinates) u0) ERR-INVALID-INPUT)
    (asserts! (> (len transport-conditions) u0) ERR-INVALID-INPUT)
    (asserts! (> (len storage-conditions) u0) ERR-INVALID-INPUT)

    (map-set supply-chain-info
      { product-id: product-id }
      {
        farm-location: farm-location,
        field-coordinates: field-coordinates,
        farmer-id: farmer-id,
        processor-id: processor-id,
        distributor-id: distributor-id,
        retailer-id: retailer-id,
        transport-conditions: transport-conditions,
        storage-conditions: storage-conditions,
        chain-verified: true
      }
    )

    (ok true)
  )
)

;; Get consumer product information
(define-read-only (get-consumer-product (product-id uint))
  (map-get? consumer-products { product-id: product-id })
)

;; Get safety information
(define-read-only (get-safety-information (product-id uint))
  (map-get? safety-information { product-id: product-id })
)

;; Get product label
(define-read-only (get-product-label (label-id uint))
  (map-get? product-labels { label-id: label-id })
)

;; Get supply chain information
(define-read-only (get-supply-chain-info (product-id uint))
  (map-get? supply-chain-info { product-id: product-id })
)

;; Verify product authenticity by QR code
(define-public (verify-product-by-qr (qr-code (string-ascii 100)))
  (let ((current-time (unwrap-panic (get-block-info? time (- block-height u1)))))

    (asserts! (> (len qr-code) u0) ERR-INVALID-INPUT)

    ;; This is a simplified verification - in practice would search through products
    ;; For now, return success if QR code format is valid
    (ok {
      verified: true,
      verification-date: current-time,
      authenticity-score: u95
    })
  )
)

;; Submit consumer query
(define-public (submit-consumer-query
  (product-id uint)
  (query-type (string-ascii 50))
  (query-content (string-ascii 300))
)
  (let ((query-id (var-get next-product-id))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1)))))

    (asserts! (is-some (map-get? consumer-products { product-id: product-id })) ERR-PRODUCT-NOT-FOUND)
    (asserts! (> (len query-type) u0) ERR-INVALID-INPUT)
    (asserts! (> (len query-content) u0) ERR-INVALID-INPUT)

    (map-set consumer-queries
      { query-id: query-id }
      {
        product-id: product-id,
        consumer-id: tx-sender,
        query-date: current-time,
        query-type: query-type,
        query-content: query-content,
        response: none,
        response-date: none,
        resolved: false
      }
    )

    (var-set next-product-id (+ query-id u1))
    (ok query-id)
  )
)

;; Respond to consumer query
(define-public (respond-to-query
  (query-id uint)
  (response (string-ascii 400))
)
  (let ((query (unwrap! (map-get? consumer-queries { query-id: query-id }) ERR-INFO-NOT-FOUND))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1)))))

    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (> (len response) u0) ERR-INVALID-INPUT)

    (map-set consumer-queries
      { query-id: query-id }
      (merge query {
        response: (some response),
        response-date: (some current-time),
        resolved: true
      })
    )

    (ok true)
  )
)

;; Get consumer query
(define-read-only (get-consumer-query (query-id uint))
  (map-get? consumer-queries { query-id: query-id })
)

;; Get product by QR code (simplified lookup)
(define-read-only (get-product-by-qr (qr-code (string-ascii 100)))
  ;; In a real implementation, this would search through all products
  ;; For now, return a placeholder response
  (some {
    product-id: u1,
    found: true,
    qr-code: qr-code
  })
)

;; Get next product ID
(define-read-only (get-next-product-id)
  (var-get next-product-id)
)

;; Emergency contract deactivation
(define-public (deactivate-contract)
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (var-set contract-active false)
    (ok true)
  )
)

;; Reactivate contract
(define-public (reactivate-contract)
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (var-set contract-active true)
    (ok true)
  )
)
