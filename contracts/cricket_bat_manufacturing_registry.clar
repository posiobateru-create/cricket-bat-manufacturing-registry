;; title: cricket_bat_manufacturing_registry
;; version: 1.0.0
;; summary: Smart contract for Cricket Bat Manufacturing Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-DATA u400)

(define-data-var next-bat-id uint u1)
(define-data-var contract-owner principal tx-sender)

(define-map bats
  { bat-id: uint }
  {
    manufacturer: principal,
    model-name: (string-ascii 50),
    wood-type: (string-ascii 30),
    weight-grams: uint,
    length-mm: uint,
    created-block: uint,
    status: (string-ascii 20)
  }
)

(define-map manufacturer-registry
  { manufacturer: principal }
  {
    company-name: (string-ascii 100),
    license-number: (string-ascii 50),
    registration-block: uint,
    total-bats-produced: uint,
    is-active: bool
  }
)

(define-map bat-certifications
  { bat-id: uint }
  {
    certified: bool,
    certification-body: (string-ascii 50),
    certification-date: uint
  }
)

(define-public (register-manufacturer (company-name (string-ascii 100)) (license-number (string-ascii 50)))
  (let ((caller tx-sender))
    (if (is-some (map-get? manufacturer-registry { manufacturer: caller }))
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set manufacturer-registry
          { manufacturer: caller }
          {
            company-name: company-name,
            license-number: license-number,
            registration-block: burn-block-height,
            total-bats-produced: u0,
            is-active: true
          }
        )
        (ok true)
      )
    )
  )
)

(define-public (register-bat (model-name (string-ascii 50)) (wood-type (string-ascii 30)) (weight-grams uint) (length-mm uint))
  (let (
    (caller tx-sender)
    (bat-id (var-get next-bat-id))
    (manufacturer-data (map-get? manufacturer-registry { manufacturer: caller }))
  )
    (if (is-none manufacturer-data)
      (err ERR-UNAUTHORIZED)
      (begin
        (map-set bats
          { bat-id: bat-id }
          {
            manufacturer: caller,
            model-name: model-name,
            wood-type: wood-type,
            weight-grams: weight-grams,
            length-mm: length-mm,
            created-block: burn-block-height,
            status: "active"
          }
        )
        (var-set next-bat-id (+ bat-id u1))
        (ok bat-id)
      )
    )
  )
)

(define-public (certify-bat (bat-id uint) (certification-body (string-ascii 50)))
  (let ((bat-data (map-get? bats { bat-id: bat-id })))
    (if (is-none bat-data)
      (err ERR-NOT-FOUND)
      (begin
        (map-set bat-certifications
          { bat-id: bat-id }
          {
            certified: true,
            certification-body: certification-body,
            certification-date: burn-block-height
          }
        )
        (ok true)
      )
    )
  )
)

(define-public (retire-bat (bat-id uint))
  (let (
    (bat-data (map-get? bats { bat-id: bat-id }))
    (caller tx-sender)
  )
    (if (is-none bat-data)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get manufacturer (unwrap-panic bat-data)) caller))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set bats
            { bat-id: bat-id }
            (merge (unwrap-panic bat-data) { status: "retired" })
          )
          (ok true)
        )
      )
    )
  )
)

(define-read-only (get-bat-info (bat-id uint))
  (map-get? bats { bat-id: bat-id })
)

(define-read-only (get-manufacturer-info (manufacturer principal))
  (map-get? manufacturer-registry { manufacturer: manufacturer })
)

(define-read-only (get-bat-certification (bat-id uint))
  (map-get? bat-certifications { bat-id: bat-id })
)
