;; title: TimberCert
;; version: 1.0.0
;; summary: NFT certificates for timber batches with on-chain verification
;; description: Mints certificates (NFTs) for timber batches, providing on-chain
;;              verification of origin and sustainable forestry practices.

;; traits
;;

;; token definitions
(define-non-fungible-token timber-certificate uint)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-CERTIFICATE-NOT-FOUND (err u101))
(define-constant ERR-CERTIFICATE-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-BATCH-ID (err u103))
(define-constant ERR-NOT-CERTIFICATE-OWNER (err u104))
(define-constant ERR-CERTIFIER-NOT-REGISTERED (err u105))
(define-constant ERR-CERTIFIER-ALREADY-REGISTERED (err u106))
(define-constant ERR-CERTIFICATE-REVOKED (err u107))

;; data vars
(define-data-var last-certificate-id uint u0)

;; data maps

;; Store certificate metadata
(define-map certificate-data
    uint
    {
        batch-id: (string-ascii 64),
        origin: (string-ascii 128),
        species: (string-ascii 64),
        volume-cubic-meters: uint,
        harvest-date: uint,
        certifier: principal,
        sustainability-score: uint,
        certification-standard: (string-ascii 64),
        is-revoked: bool,
        created-at: uint
    }
)

;; Track registered certifiers
(define-map registered-certifiers
    principal
    {
        name: (string-ascii 64),
        certification-body: (string-ascii 128),
        is-active: bool,
        registered-at: uint
    }
)

;; Map batch IDs to certificate IDs for lookup
(define-map batch-to-certificate
    (string-ascii 64)
    uint
)

;; public functions

;; Register a new certifier (only contract owner)
(define-public (register-certifier
    (certifier principal)
    (name (string-ascii 64))
    (certification-body (string-ascii 128)))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? registered-certifiers certifier)) ERR-CERTIFIER-ALREADY-REGISTERED)
        (ok (map-set registered-certifiers
            certifier
            {
                name: name,
                certification-body: certification-body,
                is-active: true,
                registered-at: stacks-block-height
            }
        ))
    )
)

;; Deactivate a certifier (only contract owner)
(define-public (deactivate-certifier (certifier principal))
    (let ((certifier-info (unwrap! (map-get? registered-certifiers certifier) ERR-CERTIFIER-NOT-REGISTERED)))
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set registered-certifiers
            certifier
            (merge certifier-info { is-active: false })
        ))
    )
)

;; Mint a new timber certificate (only registered certifiers)
(define-public (mint-certificate
    (batch-id (string-ascii 64))
    (origin (string-ascii 128))
    (species (string-ascii 64))
    (volume-cubic-meters uint)
    (harvest-date uint)
    (sustainability-score uint)
    (certification-standard (string-ascii 64))
    (recipient principal))
    (let (
        (certifier-info (unwrap! (map-get? registered-certifiers tx-sender) ERR-CERTIFIER-NOT-REGISTERED))
        (new-id (+ (var-get last-certificate-id) u1))
    )
        ;; Verify certifier is active
        (asserts! (get is-active certifier-info) ERR-NOT-AUTHORIZED)
        ;; Verify batch ID is not empty
        (asserts! (> (len batch-id) u0) ERR-INVALID-BATCH-ID)
        ;; Verify batch doesn't already have a certificate
        (asserts! (is-none (map-get? batch-to-certificate batch-id)) ERR-CERTIFICATE-ALREADY-EXISTS)

        ;; Mint the NFT
        (try! (nft-mint? timber-certificate new-id recipient))

        ;; Store certificate data
        (map-set certificate-data
            new-id
            {
                batch-id: batch-id,
                origin: origin,
                species: species,
                volume-cubic-meters: volume-cubic-meters,
                harvest-date: harvest-date,
                certifier: tx-sender,
                sustainability-score: sustainability-score,
                certification-standard: certification-standard,
                is-revoked: false,
                created-at: stacks-block-height
            }
        )

        ;; Map batch ID to certificate ID
        (map-set batch-to-certificate batch-id new-id)

        ;; Update last certificate ID
        (var-set last-certificate-id new-id)

        (ok new-id)
    )
)

;; Transfer a certificate to a new owner
(define-public (transfer-certificate (certificate-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (let ((cert-data (unwrap! (map-get? certificate-data certificate-id) ERR-CERTIFICATE-NOT-FOUND)))
            (asserts! (not (get is-revoked cert-data)) ERR-CERTIFICATE-REVOKED)
        )
        (nft-transfer? timber-certificate certificate-id sender recipient)
    )
)

;; Revoke a certificate (only original certifier or contract owner)
(define-public (revoke-certificate (certificate-id uint))
    (let ((cert-data (unwrap! (map-get? certificate-data certificate-id) ERR-CERTIFICATE-NOT-FOUND)))
        (asserts! (or
            (is-eq tx-sender CONTRACT-OWNER)
            (is-eq tx-sender (get certifier cert-data))
        ) ERR-NOT-AUTHORIZED)
        (asserts! (not (get is-revoked cert-data)) ERR-CERTIFICATE-REVOKED)
        (ok (map-set certificate-data
            certificate-id
            (merge cert-data { is-revoked: true })
        ))
    )
)

;; read only functions

;; Get certificate data by ID
(define-read-only (get-certificate (certificate-id uint))
    (map-get? certificate-data certificate-id)
)

;; Get certificate ID by batch ID
(define-read-only (get-certificate-by-batch (batch-id (string-ascii 64)))
    (map-get? batch-to-certificate batch-id)
)

;; Get certificate owner
(define-read-only (get-certificate-owner (certificate-id uint))
    (nft-get-owner? timber-certificate certificate-id)
)

;; Check if certificate is valid (exists and not revoked)
(define-read-only (is-certificate-valid (certificate-id uint))
    (match (map-get? certificate-data certificate-id)
        cert-data (not (get is-revoked cert-data))
        false
    )
)

;; Get certifier information
(define-read-only (get-certifier (certifier principal))
    (map-get? registered-certifiers certifier)
)

;; Check if an address is an active certifier
(define-read-only (is-active-certifier (certifier principal))
    (match (map-get? registered-certifiers certifier)
        certifier-info (get is-active certifier-info)
        false
    )
)

;; Get the last certificate ID
(define-read-only (get-last-certificate-id)
    (var-get last-certificate-id)
)

;; Verify certificate authenticity - returns full verification details
(define-read-only (verify-certificate (certificate-id uint))
    (match (map-get? certificate-data certificate-id)
        cert-data
            (ok {
                exists: true,
                is-valid: (not (get is-revoked cert-data)),
                batch-id: (get batch-id cert-data),
                origin: (get origin cert-data),
                certifier: (get certifier cert-data),
                sustainability-score: (get sustainability-score cert-data),
                certification-standard: (get certification-standard cert-data),
                owner: (nft-get-owner? timber-certificate certificate-id)
            })
        (err ERR-CERTIFICATE-NOT-FOUND)
    )
)

;; private functions
;;
