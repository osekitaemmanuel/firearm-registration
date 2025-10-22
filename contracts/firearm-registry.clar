;; Firearm Registry Smart Contract
;; Manages firearm registration with ownership tracking and background check integration

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-background-check-failed (err u105))
(define-constant err-invalid-transfer (err u106))
(define-constant err-firearm-not-active (err u107))

;; Data Variables
(define-data-var firearm-id-nonce uint u0)
(define-data-var transfer-id-nonce uint u0)

;; Firearm status constants
(define-constant status-active "active")
(define-constant status-transferred "transferred")
(define-constant status-stolen "stolen")
(define-constant status-seized "seized")
(define-constant status-destroyed "destroyed")

;; Data Maps

;; Main firearm registry
(define-map firearms
  { firearm-id: uint }
  {
    serial-number: (string-ascii 64),
    manufacturer: (string-utf8 100),
    model: (string-utf8 100),
    caliber: (string-ascii 20),
    firearm-type: (string-utf8 50),
    current-owner: principal,
    original-owner: principal,
    registration-date: uint,
    last-transfer-date: uint,
    status: (string-ascii 20),
    background-check-id: (string-ascii 64)
  }
)

;; Serial number to firearm ID mapping
(define-map serial-to-id
  { serial-number: (string-ascii 64) }
  { firearm-id: uint }
)

;; Background check records
(define-map background-checks
  { check-id: (string-ascii 64) }
  {
    subject: principal,
    check-date: uint,
    status: (string-ascii 20),
    expiry-date: uint
  }
)

;; Transfer history
(define-map transfer-history
  { transfer-id: uint }
  {
    firearm-id: uint,
    from-owner: principal,
    to-owner: principal,
    transfer-date: uint,
    background-check-id: (string-ascii 64),
    notes: (string-utf8 256)
  }
)

;; Owner's firearms index
(define-map owner-firearms
  { owner: principal, firearm-id: uint }
  { registered: bool }
)

;; Firearm transfer count
(define-map firearm-transfer-count
  { firearm-id: uint }
  { count: uint }
)

;; Read-only functions

;; Get firearm details by ID
(define-read-only (get-firearm (firearm-id uint))
  (map-get? firearms { firearm-id: firearm-id })
)

;; Get firearm by serial number
(define-read-only (get-firearm-by-serial (serial-number (string-ascii 64)))
  (match (map-get? serial-to-id { serial-number: serial-number })
    entry (map-get? firearms { firearm-id: (get firearm-id entry) })
    none
  )
)

;; Get background check details
(define-read-only (get-background-check (check-id (string-ascii 64)))
  (map-get? background-checks { check-id: check-id })
)

;; Get transfer details
(define-read-only (get-transfer (transfer-id uint))
  (map-get? transfer-history { transfer-id: transfer-id })
)

;; Check if owner has a specific firearm
(define-read-only (is-owner-of-firearm (owner principal) (firearm-id uint))
  (default-to false
    (get registered (map-get? owner-firearms { owner: owner, firearm-id: firearm-id }))
  )
)

;; Get total transfer count for a firearm
(define-read-only (get-transfer-count (firearm-id uint))
  (default-to u0
    (get count (map-get? firearm-transfer-count { firearm-id: firearm-id }))
  )
)

;; Get current firearm ID nonce
(define-read-only (get-firearm-nonce)
  (var-get firearm-id-nonce)
)

;; Get current transfer ID nonce
(define-read-only (get-transfer-nonce)
  (var-get transfer-id-nonce)
)

;; Public functions

;; Record a background check
(define-public (record-background-check
    (check-id (string-ascii 64))
    (subject principal)
    (status (string-ascii 20))
    (expiry-date uint)
  )
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? background-checks { check-id: check-id })) err-already-exists)
    (ok (map-set background-checks
      { check-id: check-id }
      {
        subject: subject,
        check-date: stacks-block-height,
        status: status,
        expiry-date: expiry-date
      }
    ))
  )
)

;; Register a new firearm
(define-public (register-firearm
    (serial-number (string-ascii 64))
    (manufacturer (string-utf8 100))
    (model (string-utf8 100))
    (caliber (string-ascii 20))
    (firearm-type (string-utf8 50))
    (background-check-id (string-ascii 64))
  )
  (let
    (
      (new-id (+ (var-get firearm-id-nonce) u1))
      (bg-check (unwrap! (map-get? background-checks { check-id: background-check-id }) err-background-check-failed))
    )
    ;; Verify background check is valid and for the caller
    (asserts! (is-eq (get subject bg-check) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status bg-check) "cleared") err-background-check-failed)
    (asserts! (> (get expiry-date bg-check) stacks-block-height) err-background-check-failed)
    
    ;; Check serial number doesn't exist
    (asserts! (is-none (map-get? serial-to-id { serial-number: serial-number })) err-already-exists)
    
    ;; Create firearm record
    (map-set firearms
      { firearm-id: new-id }
      {
        serial-number: serial-number,
        manufacturer: manufacturer,
        model: model,
        caliber: caliber,
        firearm-type: firearm-type,
        current-owner: tx-sender,
        original-owner: tx-sender,
        registration-date: stacks-block-height,
        last-transfer-date: stacks-block-height,
        status: status-active,
        background-check-id: background-check-id
      }
    )
    
    ;; Map serial number to ID
    (map-set serial-to-id
      { serial-number: serial-number }
      { firearm-id: new-id }
    )
    
    ;; Add to owner's inventory
    (map-set owner-firearms
      { owner: tx-sender, firearm-id: new-id }
      { registered: true }
    )
    
    ;; Initialize transfer count
    (map-set firearm-transfer-count
      { firearm-id: new-id }
      { count: u0 }
    )
    
    ;; Increment nonce
    (var-set firearm-id-nonce new-id)
    
    (ok new-id)
  )
)

;; Transfer firearm ownership
(define-public (transfer-firearm
    (firearm-id uint)
    (new-owner principal)
    (background-check-id (string-ascii 64))
  )
  (let
    (
      (firearm (unwrap! (map-get? firearms { firearm-id: firearm-id }) err-not-found))
      (bg-check (unwrap! (map-get? background-checks { check-id: background-check-id }) err-background-check-failed))
      (new-transfer-id (+ (var-get transfer-id-nonce) u1))
      (current-count (get-transfer-count firearm-id))
    )
    ;; Verify caller is current owner
    (asserts! (is-eq (get current-owner firearm) tx-sender) err-unauthorized)
    
    ;; Verify firearm is active
    (asserts! (is-eq (get status firearm) status-active) err-firearm-not-active)
    
    ;; Verify background check is valid for new owner
    (asserts! (is-eq (get subject bg-check) new-owner) err-unauthorized)
    (asserts! (is-eq (get status bg-check) "cleared") err-background-check-failed)
    (asserts! (> (get expiry-date bg-check) stacks-block-height) err-background-check-failed)
    
    ;; Update firearm record
    (map-set firearms
      { firearm-id: firearm-id }
      (merge firearm {
        current-owner: new-owner,
        last-transfer-date: stacks-block-height,
        background-check-id: background-check-id
      })
    )
    
    ;; Remove from old owner's inventory
    (map-delete owner-firearms { owner: tx-sender, firearm-id: firearm-id })
    
    ;; Add to new owner's inventory
    (map-set owner-firearms
      { owner: new-owner, firearm-id: firearm-id }
      { registered: true }
    )
    
    ;; Record transfer in history
    (map-set transfer-history
      { transfer-id: new-transfer-id }
      {
        firearm-id: firearm-id,
        from-owner: tx-sender,
        to-owner: new-owner,
        transfer-date: stacks-block-height,
        background-check-id: background-check-id,
        notes: u"Ownership transfer completed"
      }
    )
    
    ;; Update transfer count
    (map-set firearm-transfer-count
      { firearm-id: firearm-id }
      { count: (+ current-count u1) }
    )
    
    ;; Increment transfer nonce
    (var-set transfer-id-nonce new-transfer-id)
    
    (ok new-transfer-id)
  )
)

;; Update firearm status (law enforcement only)
(define-public (update-firearm-status
    (firearm-id uint)
    (new-status (string-ascii 20))
  )
  (let
    (
      (firearm (unwrap! (map-get? firearms { firearm-id: firearm-id }) err-not-found))
    )
    ;; Only contract owner (law enforcement) can update status
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Update firearm status
    (ok (map-set firearms
      { firearm-id: firearm-id }
      (merge firearm { status: new-status })
    ))
  )
)

;; Report firearm as stolen
(define-public (report-stolen (firearm-id uint))
  (let
    (
      (firearm (unwrap! (map-get? firearms { firearm-id: firearm-id }) err-not-found))
    )
    ;; Verify caller is current owner
    (asserts! (is-eq (get current-owner firearm) tx-sender) err-unauthorized)
    
    ;; Update status to stolen
    (ok (map-set firearms
      { firearm-id: firearm-id }
      (merge firearm { status: status-stolen })
    ))
  )
)

;; Record firearm as seized (law enforcement only)
(define-public (record-seizure (firearm-id uint))
  (let
    (
      (firearm (unwrap! (map-get? firearms { firearm-id: firearm-id }) err-not-found))
    )
    ;; Only contract owner (law enforcement) can record seizure
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Update status to seized
    (ok (map-set firearms
      { firearm-id: firearm-id }
      (merge firearm { status: status-seized })
    ))
  )
)

;; Record firearm as destroyed (law enforcement only)
(define-public (record-destruction (firearm-id uint))
  (let
    (
      (firearm (unwrap! (map-get? firearms { firearm-id: firearm-id }) err-not-found))
    )
    ;; Only contract owner (law enforcement) can record destruction
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Update status to destroyed
    (ok (map-set firearms
      { firearm-id: firearm-id }
      (merge firearm { status: status-destroyed })
    ))
  )
)

;; title: firearm-registry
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

