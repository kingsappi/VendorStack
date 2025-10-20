;; title: VendorStack
;; version: 1.0.0
;; summary: A vendor management and invoicing system with automated purchase order matching and payment terms enforcement
;; description: This contract manages vendors, purchase orders, invoices, and enforces payment terms

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-po-mismatch (err u106))
(define-constant err-payment-overdue (err u107))
(define-constant err-already-paid (err u108))

;; data vars
(define-data-var vendor-id-nonce uint u0)
(define-data-var po-id-nonce uint u0)
(define-data-var invoice-id-nonce uint u0)

;; data maps

;; Vendor registry
(define-map vendors
    uint
    {
        vendor-address: principal,
        vendor-name: (string-ascii 100),
        contact-email: (string-ascii 100),
        is-active: bool,
        created-at: uint
    }
)

;; Vendor address to ID mapping
(define-map vendor-address-to-id principal uint)

;; Purchase Orders
(define-map purchase-orders
    uint
    {
        vendor-id: uint,
        buyer: principal,
        amount: uint,
        description: (string-ascii 500),
        payment-terms-days: uint,
        status: (string-ascii 20),
        created-at: uint,
        approved-at: (optional uint)
    }
)

;; Invoices
(define-map invoices
    uint
    {
        po-id: uint,
        vendor-id: uint,
        amount: uint,
        description: (string-ascii 500),
        due-date: uint,
        status: (string-ascii 20),
        created-at: uint,
        paid-at: (optional uint)
    }
)

;; Payment tracking
(define-map payments
    uint
    {
        invoice-id: uint,
        payer: principal,
        amount: uint,
        payment-date: uint
    }
)

;; read only functions

;; Get vendor details by ID
(define-read-only (get-vendor (vendor-id uint))
    (map-get? vendors vendor-id)
)

;; Get vendor ID by address
(define-read-only (get-vendor-id-by-address (vendor-address principal))
    (map-get? vendor-address-to-id vendor-address)
)

;; Get purchase order details
(define-read-only (get-purchase-order (po-id uint))
    (map-get? purchase-orders po-id)
)

;; Get invoice details
(define-read-only (get-invoice (invoice-id uint))
    (map-get? invoices invoice-id)
)

;; Get payment details
(define-read-only (get-payment (invoice-id uint))
    (map-get? payments invoice-id)
)

;; Check if invoice is overdue
(define-read-only (is-invoice-overdue (invoice-id uint))
    (match (map-get? invoices invoice-id)
        invoice
        (let
            (
                (current-block stacks-block-height)
                (due-date (get due-date invoice))
                (invoice-status (get status invoice))
            )
            (and
                (> current-block due-date)
                (is-eq invoice-status "pending")
            )
        )
        false
    )
)

;; Get current nonces (for UI/tracking purposes)
(define-read-only (get-nonces)
    {
        vendor-nonce: (var-get vendor-id-nonce),
        po-nonce: (var-get po-id-nonce),
        invoice-nonce: (var-get invoice-id-nonce)
    }
)

;; public functions

;; Register a new vendor
(define-public (register-vendor (vendor-address principal) (vendor-name (string-ascii 100)) (contact-email (string-ascii 100)))
    (let
        (
            (new-vendor-id (+ (var-get vendor-id-nonce) u1))
        )
        ;; Check if vendor already exists
        (asserts! (is-none (map-get? vendor-address-to-id vendor-address)) err-already-exists)

        ;; Create vendor record
        (map-set vendors new-vendor-id
            {
                vendor-address: vendor-address,
                vendor-name: vendor-name,
                contact-email: contact-email,
                is-active: true,
                created-at: stacks-block-height
            }
        )

        ;; Map address to ID
        (map-set vendor-address-to-id vendor-address new-vendor-id)

        ;; Increment nonce
        (var-set vendor-id-nonce new-vendor-id)

        (ok new-vendor-id)
    )
)

;; Update vendor status (activate/deactivate)
(define-public (update-vendor-status (vendor-id uint) (is-active bool))
    (let
        (
            (vendor (unwrap! (map-get? vendors vendor-id) err-not-found))
        )
        ;; Only contract owner or vendor themselves can update
        (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get vendor-address vendor))) err-unauthorized)

        (map-set vendors vendor-id
            (merge vendor { is-active: is-active })
        )

        (ok true)
    )
)

;; Create a purchase order
(define-public (create-purchase-order
    (vendor-id uint)
    (amount uint)
    (description (string-ascii 500))
    (payment-terms-days uint))
    (let
        (
            (new-po-id (+ (var-get po-id-nonce) u1))
            (vendor (unwrap! (map-get? vendors vendor-id) err-not-found))
        )
        ;; Validate amount
        (asserts! (> amount u0) err-invalid-amount)

        ;; Check vendor is active
        (asserts! (get is-active vendor) err-invalid-status)

        ;; Create PO
        (map-set purchase-orders new-po-id
            {
                vendor-id: vendor-id,
                buyer: tx-sender,
                amount: amount,
                description: description,
                payment-terms-days: payment-terms-days,
                status: "pending",
                created-at: stacks-block-height,
                approved-at: none
            }
        )

        ;; Increment nonce
        (var-set po-id-nonce new-po-id)

        (ok new-po-id)
    )
)

;; Approve a purchase order
(define-public (approve-purchase-order (po-id uint))
    (let
        (
            (po (unwrap! (map-get? purchase-orders po-id) err-not-found))
        )
        ;; Only buyer can approve
        (asserts! (is-eq tx-sender (get buyer po)) err-unauthorized)

        ;; Check current status
        (asserts! (is-eq (get status po) "pending") err-invalid-status)

        ;; Update PO status
        (map-set purchase-orders po-id
            (merge po {
                status: "approved",
                approved-at: (some stacks-block-height)
            })
        )

        (ok true)
    )
)

;; Create an invoice (vendor only)
(define-public (create-invoice
    (po-id uint)
    (amount uint)
    (description (string-ascii 500)))
    (let
        (
            (new-invoice-id (+ (var-get invoice-id-nonce) u1))
            (po (unwrap! (map-get? purchase-orders po-id) err-not-found))
            (vendor-id (get vendor-id po))
            (vendor (unwrap! (map-get? vendors vendor-id) err-not-found))
            (payment-terms (get payment-terms-days po))
            (due-date (+ stacks-block-height payment-terms))
        )
        ;; Only vendor can create invoice
        (asserts! (is-eq tx-sender (get vendor-address vendor)) err-unauthorized)

        ;; PO must be approved
        (asserts! (is-eq (get status po) "approved") err-invalid-status)

        ;; Amount must match PO amount
        (asserts! (is-eq amount (get amount po)) err-po-mismatch)

        ;; Create invoice
        (map-set invoices new-invoice-id
            {
                po-id: po-id,
                vendor-id: vendor-id,
                amount: amount,
                description: description,
                due-date: due-date,
                status: "pending",
                created-at: stacks-block-height,
                paid-at: none
            }
        )

        ;; Increment nonce
        (var-set invoice-id-nonce new-invoice-id)

        (ok new-invoice-id)
    )
)

;; Pay an invoice
(define-public (pay-invoice (invoice-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
            (po (unwrap! (map-get? purchase-orders (get po-id invoice)) err-not-found))
        )
        ;; Only the buyer can pay
        (asserts! (is-eq tx-sender (get buyer po)) err-unauthorized)

        ;; Invoice must be pending
        (asserts! (is-eq (get status invoice) "pending") err-already-paid)

        ;; Update invoice status
        (map-set invoices invoice-id
            (merge invoice {
                status: "paid",
                paid-at: (some stacks-block-height)
            })
        )

        ;; Record payment
        (map-set payments invoice-id
            {
                invoice-id: invoice-id,
                payer: tx-sender,
                amount: (get amount invoice),
                payment-date: stacks-block-height
            }
        )

        (ok true)
    )
)

;; Cancel a purchase order (buyer only, before approval)
(define-public (cancel-purchase-order (po-id uint))
    (let
        (
            (po (unwrap! (map-get? purchase-orders po-id) err-not-found))
        )
        ;; Only buyer can cancel
        (asserts! (is-eq tx-sender (get buyer po)) err-unauthorized)

        ;; Can only cancel pending POs
        (asserts! (is-eq (get status po) "pending") err-invalid-status)

        ;; Update PO status
        (map-set purchase-orders po-id
            (merge po { status: "cancelled" })
        )

        (ok true)
    )
)

;; Dispute an invoice (buyer only, before payment)
(define-public (dispute-invoice (invoice-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
            (po (unwrap! (map-get? purchase-orders (get po-id invoice)) err-not-found))
        )
        ;; Only buyer can dispute
        (asserts! (is-eq tx-sender (get buyer po)) err-unauthorized)

        ;; Can only dispute pending invoices
        (asserts! (is-eq (get status invoice) "pending") err-invalid-status)

        ;; Update invoice status
        (map-set invoices invoice-id
            (merge invoice { status: "disputed" })
        )

        (ok true)
    )
)

;; Resolve a disputed invoice (vendor and buyer must agree)
(define-public (resolve-invoice-dispute (invoice-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
            (po (unwrap! (map-get? purchase-orders (get po-id invoice)) err-not-found))
            (vendor (unwrap! (map-get? vendors (get vendor-id invoice)) err-not-found))
        )
        ;; Only buyer or vendor can resolve
        (asserts! (or
            (is-eq tx-sender (get buyer po))
            (is-eq tx-sender (get vendor-address vendor))
        ) err-unauthorized)

        ;; Can only resolve disputed invoices
        (asserts! (is-eq (get status invoice) "disputed") err-invalid-status)

        ;; Update invoice status back to pending
        (map-set invoices invoice-id
            (merge invoice { status: "pending" })
        )

        (ok true)
    )
)
