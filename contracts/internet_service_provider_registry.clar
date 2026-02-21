;; title: internet_service_provider_registry
;; version: 1.0.0
;; summary: Smart contract for Internet Service Provider Registry

;; Error constants
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

;; Data structures
(define-map isp-registry
  { isp-id: uint }
  {
    name: (string-ascii 100),
    owner: principal,
    coverage-area: (string-ascii 200),
    service-type: (string-ascii 50),
    active: bool,
    created-at: uint,
    verification-status: bool
  }
)

(define-map isp-performance-metrics
  { isp-id: uint }
  {
    uptime-percentage: uint,
    avg-download-speed: uint,
    avg-upload-speed: uint,
    last-updated: uint
  }
)

(define-map customer-complaints
  { complaint-id: uint }
  {
    isp-id: uint,
    complaint-text: (string-ascii 500),
    severity: uint,
    resolved: bool,
    filed-at: uint
  }
)

(define-data-var next-isp-id uint u1)
(define-data-var next-complaint-id uint u1)
(define-data-var contract-admin principal tx-sender)

;; Register a new ISP
(define-public (register-isp (name (string-ascii 100)) (coverage-area (string-ascii 200)) (service-type (string-ascii 50)))
  (let ((isp-id (var-get next-isp-id)))
    (if (is-some (map-get? isp-registry { isp-id: isp-id }))
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set isp-registry
          { isp-id: isp-id }
          {
            name: name,
            owner: tx-sender,
            coverage-area: coverage-area,
            service-type: service-type,
            active: true,
            created-at: burn-block-height,
            verification-status: false
          }
        )
        (var-set next-isp-id (+ isp-id u1))
        (ok isp-id)
      )
    )
  )
)

;; Update ISP performance metrics
(define-public (update-performance-metrics (isp-id uint) (uptime uint) (download-speed uint) (upload-speed uint))
  (let ((isp (map-get? isp-registry { isp-id: isp-id })))
    (if (is-none isp)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap! isp (err ERR-NOT-FOUND))) tx-sender))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set isp-performance-metrics
            { isp-id: isp-id }
            {
              uptime-percentage: uptime,
              avg-download-speed: download-speed,
              avg-upload-speed: upload-speed,
              last-updated: burn-block-height
            }
          )
          (ok true)
        )
      )
    )
  )
)

;; File a customer complaint
(define-public (file-complaint (isp-id uint) (complaint-text (string-ascii 500)) (severity uint))
  (if (> severity u5)
    (err ERR-INVALID-INPUT)
    (let ((complaint-id (var-get next-complaint-id)))
      (map-set customer-complaints
        { complaint-id: complaint-id }
        {
          isp-id: isp-id,
          complaint-text: complaint-text,
          severity: severity,
          resolved: false,
          filed-at: burn-block-height
        }
      )
      (var-set next-complaint-id (+ complaint-id u1))
      (ok complaint-id)
    )
  )
)

;; Verify ISP by admin
(define-public (verify-isp (isp-id uint))
  (if (not (is-eq tx-sender (var-get contract-admin)))
    (err ERR-UNAUTHORIZED)
    (let ((isp (map-get? isp-registry { isp-id: isp-id })))
      (if (is-none isp)
        (err ERR-NOT-FOUND)
        (begin
          (map-set isp-registry
            { isp-id: isp-id }
            (merge (unwrap! isp (err ERR-NOT-FOUND)) { verification-status: true })
          )
          (ok true)
        )
      )
    )
  )
)

;; Deactivate ISP
(define-public (deactivate-isp (isp-id uint))
  (let ((isp (map-get? isp-registry { isp-id: isp-id })))
    (if (is-none isp)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap! isp (err ERR-NOT-FOUND))) tx-sender))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set isp-registry
            { isp-id: isp-id }
            (merge (unwrap! isp (err ERR-NOT-FOUND)) { active: false })
          )
          (ok true)
        )
      )
    )
  )
)

;; Get ISP details
(define-read-only (get-isp-info (isp-id uint))
  (map-get? isp-registry { isp-id: isp-id })
)

;; Get performance metrics
(define-read-only (get-performance-metrics (isp-id uint))
  (map-get? isp-performance-metrics { isp-id: isp-id })
)

;; Get complaint details
(define-read-only (get-complaint (complaint-id uint))
  (map-get? customer-complaints { complaint-id: complaint-id })
)
