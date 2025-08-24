;; Regulatory Reporting Contract
;; Generates standardized reports and manages regulatory compliance

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-INVALID-INPUT (err u401))
(define-constant ERR-REPORT-NOT-FOUND (err u402))
(define-constant ERR-INVALID-DATE (err u403))
(define-constant ERR-INSPECTION-NOT-FOUND (err u404))
(define-constant ERR-AUTHORITY-NOT-REGISTERED (err u405))

;; Report types
(define-constant REPORT-PESTICIDE-USAGE "PESTICIDE_USAGE")
(define-constant REPORT-COMPLIANCE-STATUS "COMPLIANCE_STATUS")
(define-constant REPORT-RESIDUE-TESTING "RESIDUE_TESTING")
(define-constant REPORT-VIOLATION-SUMMARY "VIOLATION_SUMMARY")
(define-constant REPORT-INSPECTION "INSPECTION")

;; Compliance statuses
(define-constant STATUS-COMPLIANT "COMPLIANT")
(define-constant STATUS-NON-COMPLIANT "NON_COMPLIANT")
(define-constant STATUS-UNDER-REVIEW "UNDER_REVIEW")
(define-constant STATUS-REMEDIATED "REMEDIATED")

;; Data Variables
(define-data-var next-report-id uint u1)
(define-data-var next-inspection-id uint u1)
(define-data-var next-authority-id uint u1)
(define-data-var contract-active bool true)

;; Data Maps
(define-map regulatory-reports
  { report-id: uint }
  {
    report-type: (string-ascii 50),
    reporting-period-start: uint,
    reporting-period-end: uint,
    generated-by: principal,
    generated-date: uint,
    regulatory-authority-id: uint,
    crop-ids: (list 20 uint),
    field-ids: (list 20 uint),
    application-ids: (list 50 uint),
    test-ids: (list 30 uint),
    compliance-ids: (list 30 uint),
    summary-data: (string-ascii 500),
    report-status: (string-ascii 20),
    submitted-date: (optional uint),
    acknowledgment-received: bool
  }
)

(define-map inspection-records
  { inspection-id: uint }
  {
    inspector-id: principal,
    regulatory-authority-id: uint,
    inspection-date: uint,
    inspection-type: (string-ascii 50),
    crop-ids: (list 10 uint),
    field-ids: (list 10 uint),
    findings: (string-ascii 500),
    violations-found: (list 10 (string-ascii 100)),
    compliance-rating: uint,
    follow-up-required: bool,
    follow-up-date: (optional uint),
    inspection-status: (string-ascii 20),
    remediation-plan: (optional (string-ascii 300))
  }
)

(define-map regulatory-authorities
  { authority-id: uint }
  {
    authority-name: (string-ascii 100),
    authority-type: (string-ascii 50),
    jurisdiction: (string-ascii 100),
    contact-info: (string-ascii 200),
    reporting-requirements: (string-ascii 300),
    inspection-frequency: uint,
    is-active: bool,
    last-report-date: (optional uint)
  }
)

(define-map compliance-tracking
  { crop-id: uint, authority-id: uint }
  {
    compliance-status: (string-ascii 20),
    last-inspection-date: (optional uint),
    last-report-date: (optional uint),
    violations-count: uint,
    remediation-status: (string-ascii 20),
    next-inspection-due: (optional uint),
    compliance-score: uint
  }
)

(define-map violation-reports
  { violation-id: uint }
  {
    crop-id: uint,
    field-id: uint,
    violation-type: (string-ascii 100),
    violation-date: uint,
    severity-level: uint,
    description: (string-ascii 300),
    regulatory-authority-id: uint,
    reported-by: principal,
    reported-date: uint,
    investigation-status: (string-ascii 20),
    resolution-status: (string-ascii 20),
    penalty-amount: (optional uint),
    remediation-deadline: (optional uint)
  }
)

(define-map report-submissions
  { report-id: uint, authority-id: uint }
  {
    submission-date: uint,
    submission-method: (string-ascii 50),
    confirmation-number: (string-ascii 100),
    acknowledgment-date: (optional uint),
    feedback: (optional (string-ascii 200)),
    status: (string-ascii 20)
  }
)

;; Private Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-valid-date (date uint))
  (> date u0)
)

(define-private (is-authority-registered (authority-id uint))
  (match (map-get? regulatory-authorities { authority-id: authority-id })
    authority-info (get is-active authority-info)
    false
  )
)

(define-private (calculate-compliance-score (violations-count uint) (total-inspections uint))
  (if (is-eq total-inspections u0)
    u100
    (let ((violation-rate (/ (* violations-count u100) total-inspections)))
      (if (>= violation-rate u100) u0 (- u100 violation-rate))
    )
  )
)

(define-private (determine-compliance-status (violations-count uint) (compliance-score uint))
  (if (is-eq violations-count u0)
    STATUS-COMPLIANT
    (if (>= compliance-score u80)
      STATUS-UNDER-REVIEW
      STATUS-NON-COMPLIANT
    )
  )
)

;; Public Functions

;; Register regulatory authority
(define-public (register-regulatory-authority
  (authority-name (string-ascii 100))
  (authority-type (string-ascii 50))
  (jurisdiction (string-ascii 100))
  (contact-info (string-ascii 200))
  (reporting-requirements (string-ascii 300))
  (inspection-frequency uint)
)
  (let ((authority-id (var-get next-authority-id)))

    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (> (len authority-name) u0) ERR-INVALID-INPUT)
    (asserts! (> (len authority-type) u0) ERR-INVALID-INPUT)
    (asserts! (> (len jurisdiction) u0) ERR-INVALID-INPUT)
    (asserts! (> (len contact-info) u0) ERR-INVALID-INPUT)
    (asserts! (> inspection-frequency u0) ERR-INVALID-INPUT)

    (map-set regulatory-authorities
      { authority-id: authority-id }
      {
        authority-name: authority-name,
        authority-type: authority-type,
        jurisdiction: jurisdiction,
        contact-info: contact-info,
        reporting-requirements: reporting-requirements,
        inspection-frequency: inspection-frequency,
        is-active: true,
        last-report-date: none
      }
    )

    (var-set next-authority-id (+ authority-id u1))
    (ok authority-id)
  )
)

;; Generate regulatory report
(define-public (generate-report
  (report-type (string-ascii 50))
  (period-start uint)
  (period-end uint)
  (authority-id uint)
  (crop-ids (list 20 uint))
  (field-ids (list 20 uint))
  (application-ids (list 50 uint))
  (test-ids (list 30 uint))
  (compliance-ids (list 30 uint))
  (summary-data (string-ascii 500))
)
  (let ((report-id (var-get next-report-id))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1)))))

    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (> (len report-type) u0) ERR-INVALID-INPUT)
    (asserts! (is-valid-date period-start) ERR-INVALID-DATE)
    (asserts! (is-valid-date period-end) ERR-INVALID-DATE)
    (asserts! (< period-start period-end) ERR-INVALID-DATE)
    (asserts! (is-authority-registered authority-id) ERR-AUTHORITY-NOT-REGISTERED)
    (asserts! (> (len summary-data) u0) ERR-INVALID-INPUT)

    (map-set regulatory-reports
      { report-id: report-id }
      {
        report-type: report-type,
        reporting-period-start: period-start,
        reporting-period-end: period-end,
        generated-by: tx-sender,
        generated-date: current-time,
        regulatory-authority-id: authority-id,
        crop-ids: crop-ids,
        field-ids: field-ids,
        application-ids: application-ids,
        test-ids: test-ids,
        compliance-ids: compliance-ids,
        summary-data: summary-data,
        report-status: "GENERATED",
        submitted-date: none,
        acknowledgment-received: false
      }
    )

    (var-set next-report-id (+ report-id u1))
    (ok report-id)
  )
)

;; Submit report to regulatory authority
(define-public (submit-report
  (report-id uint)
  (submission-method (string-ascii 50))
  (confirmation-number (string-ascii 100))
)
  (let ((report (unwrap! (map-get? regulatory-reports { report-id: report-id }) ERR-REPORT-NOT-FOUND))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
        (authority-id (get regulatory-authority-id report)))

    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (> (len submission-method) u0) ERR-INVALID-INPUT)
    (asserts! (> (len confirmation-number) u0) ERR-INVALID-INPUT)

    ;; Update report status
    (map-set regulatory-reports
      { report-id: report-id }
      (merge report {
        report-status: "SUBMITTED",
        submitted-date: (some current-time)
      })
    )

    ;; Record submission details
    (map-set report-submissions
      { report-id: report-id, authority-id: authority-id }
      {
        submission-date: current-time,
        submission-method: submission-method,
        confirmation-number: confirmation-number,
        acknowledgment-date: none,
        feedback: none,
        status: "SUBMITTED"
      }
    )

    (ok true)
  )
)

;; Record inspection
(define-public (record-inspection
  (inspector-id principal)
  (authority-id uint)
  (inspection-type (string-ascii 50))
  (crop-ids (list 10 uint))
  (field-ids (list 10 uint))
  (findings (string-ascii 500))
  (violations-found (list 10 (string-ascii 100)))
  (compliance-rating uint)
  (follow-up-required bool)
)
  (let ((inspection-id (var-get next-inspection-id))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1)))))

    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (is-authority-registered authority-id) ERR-AUTHORITY-NOT-REGISTERED)
    (asserts! (> (len inspection-type) u0) ERR-INVALID-INPUT)
    (asserts! (> (len findings) u0) ERR-INVALID-INPUT)
    (asserts! (<= compliance-rating u100) ERR-INVALID-INPUT)

    (map-set inspection-records
      { inspection-id: inspection-id }
      {
        inspector-id: inspector-id,
        regulatory-authority-id: authority-id,
        inspection-date: current-time,
        inspection-type: inspection-type,
        crop-ids: crop-ids,
        field-ids: field-ids,
        findings: findings,
        violations-found: violations-found,
        compliance-rating: compliance-rating,
        follow-up-required: follow-up-required,
        follow-up-date: (if follow-up-required (some (+ current-time u2592000)) none),
        inspection-status: "COMPLETED",
        remediation-plan: none
      }
    )

    (var-set next-inspection-id (+ inspection-id u1))
    (ok inspection-id)
  )
)

;; Update compliance tracking
(define-public (update-compliance-tracking
  (crop-id uint)
  (authority-id uint)
  (violations-count uint)
  (remediation-status (string-ascii 20))
)
  (let ((current-time (unwrap-panic (get-block-info? time (- block-height u1))))
        (compliance-score (calculate-compliance-score violations-count u10))
        (compliance-status (determine-compliance-status violations-count compliance-score)))

    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (> crop-id u0) ERR-INVALID-INPUT)
    (asserts! (is-authority-registered authority-id) ERR-AUTHORITY-NOT-REGISTERED)
    (asserts! (> (len remediation-status) u0) ERR-INVALID-INPUT)

    (map-set compliance-tracking
      { crop-id: crop-id, authority-id: authority-id }
      {
        compliance-status: compliance-status,
        last-inspection-date: (some current-time),
        last-report-date: (some current-time),
        violations-count: violations-count,
        remediation-status: remediation-status,
        next-inspection-due: (some (+ current-time u7776000)),
        compliance-score: compliance-score
      }
    )

    (ok true)
  )
)

;; Report violation to regulatory authority
(define-public (report-violation
  (crop-id uint)
  (field-id uint)
  (violation-type (string-ascii 100))
  (severity-level uint)
  (description (string-ascii 300))
  (authority-id uint)
)
  (let ((violation-id (var-get next-report-id))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1)))))

    (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
    (asserts! (> crop-id u0) ERR-INVALID-INPUT)
    (asserts! (> field-id u0) ERR-INVALID-INPUT)
    (asserts! (> (len violation-type) u0) ERR-INVALID-INPUT)
    (asserts! (and (>= severity-level u1) (<= severity-level u5)) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    (asserts! (is-authority-registered authority-id) ERR-AUTHORITY-NOT-REGISTERED)

    (map-set violation-reports
      { violation-id: violation-id }
      {
        crop-id: crop-id,
        field-id: field-id,
        violation-type: violation-type,
        violation-date: current-time,
        severity-level: severity-level,
        description: description,
        regulatory-authority-id: authority-id,
        reported-by: tx-sender,
        reported-date: current-time,
        investigation-status: "PENDING",
        resolution-status: "OPEN",
        penalty-amount: none,
        remediation-deadline: none
      }
    )

    (var-set next-report-id (+ violation-id u1))
    (ok violation-id)
  )
)

;; Get regulatory report
(define-read-only (get-regulatory-report (report-id uint))
  (map-get? regulatory-reports { report-id: report-id })
)

;; Get inspection record
(define-read-only (get-inspection-record (inspection-id uint))
  (map-get? inspection-records { inspection-id: inspection-id })
)

;; Get regulatory authority info
(define-read-only (get-regulatory-authority (authority-id uint))
  (map-get? regulatory-authorities { authority-id: authority-id })
)

;; Get compliance tracking
(define-read-only (get-compliance-tracking (crop-id uint) (authority-id uint))
  (map-get? compliance-tracking { crop-id: crop-id, authority-id: authority-id })
)

;; Get violation report
(define-read-only (get-violation-report (violation-id uint))
  (map-get? violation-reports { violation-id: violation-id })
)

;; Get report submission details
(define-read-only (get-report-submission (report-id uint) (authority-id uint))
  (map-get? report-submissions { report-id: report-id, authority-id: authority-id })
)

;; Acknowledge report receipt
(define-public (acknowledge-report-receipt
  (report-id uint)
  (authority-id uint)
  (feedback (string-ascii 200))
)
  (let ((submission (unwrap! (map-get? report-submissions { report-id: report-id, authority-id: authority-id }) ERR-REPORT-NOT-FOUND))
        (report (unwrap! (map-get? regulatory-reports { report-id: report-id }) ERR-REPORT-NOT-FOUND))
        (current-time (unwrap-panic (get-block-info? time (- block-height u1)))))

    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)

    ;; Update submission record
    (map-set report-submissions
      { report-id: report-id, authority-id: authority-id }
      (merge submission {
        acknowledgment-date: (some current-time),
        feedback: (some feedback),
        status: "ACKNOWLEDGED"
      })
    )

    ;; Update report
    (map-set regulatory-reports
      { report-id: report-id }
      (merge report { acknowledgment-received: true })
    )

    (ok true)
  )
)

;; Update violation resolution
(define-public (update-violation-resolution
  (violation-id uint)
  (resolution-status (string-ascii 20))
  (penalty-amount (optional uint))
  (remediation-deadline (optional uint))
)
  (let ((violation (unwrap! (map-get? violation-reports { violation-id: violation-id }) ERR-REPORT-NOT-FOUND)))

    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (> (len resolution-status) u0) ERR-INVALID-INPUT)

    (map-set violation-reports
      { violation-id: violation-id }
      (merge violation {
        resolution-status: resolution-status,
        penalty-amount: penalty-amount,
        remediation-deadline: remediation-deadline
      })
    )

    (ok true)
  )
)

;; Get next report ID
(define-read-only (get-next-report-id)
  (var-get next-report-id)
)

;; Get next inspection ID
(define-read-only (get-next-inspection-id)
  (var-get next-inspection-id)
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
