;; Title: BitForge Cards
;; 
;; Summary: A decentralized NFT trading card system built on Bitcoin Layer 2
;;
;; Description: BitForge Cards enables collectors to mint, trade, and upgrade 
;; digital trading cards with proven scarcity on the Stacks blockchain. Each card
;; features immutable rarity tiers, progressive leveling mechanics, and verifiable
;; ownership backed by Bitcoin's security. The integrated marketplace facilitates
;; peer-to-peer trading with transparent fee structures while comprehensive analytics
;; track collector achievements and portfolio performance across the ecosystem.

;; ========================================
;; CONSTANTS - Contract Configuration
;; ========================================

(define-constant contract-owner tx-sender)

;; Error Codes
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-not-authorized (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-card-locked (err u105))
(define-constant err-invalid-rarity (err u106))
(define-constant err-upgrade-requirements (err u107))
(define-constant err-cooldown-active (err u108))
(define-constant err-marketplace-disabled (err u109))
(define-constant err-invalid-input (err u110))
(define-constant err-invalid-price (err u111))
(define-constant err-invalid-recipient (err u112))

;; Rarity Tier System
(define-constant rarity-common u1)
(define-constant rarity-uncommon u2)
(define-constant rarity-rare u3)
(define-constant rarity-epic u4)
(define-constant rarity-legendary u5)
(define-constant rarity-mythic u6)

;; ========================================
;; DATA STRUCTURES
;; ========================================

(define-non-fungible-token crypto-card uint)

;; Card Metadata Storage
(define-map card-details uint 
  {
    name: (string-ascii 64),
    description: (string-ascii 256),
    image-uri: (string-utf8 256),
    rarity: uint,
    attributes: (list 10 {trait: (string-ascii 32), value: (string-ascii 32)}),
    created-at: uint,
    level: uint,
    experience: uint,
    edition: uint,
    series: (string-ascii 32)
  }
)

;; Ownership Registry
(define-map card-ownership uint principal)

;; Card State Management
(define-map card-status uint 
  {
    locked: bool,
    cooldown-until: uint,
    last-action: uint,
    upgrade-count: uint
  }
)

;; Marketplace Listings
(define-map marketplace-listings uint 
  {
    seller: principal,
    price: uint,
    listed-at: uint,
    expires-at: uint
  }
)

;; User Analytics
(define-map user-stats principal 
  {
    cards-owned: uint,
    cards-created: uint,
    cards-sold: uint,
    cards-purchased: uint,
    total-spent: uint,
    total-earned: uint
  }
)

;; Rarity Economics
(define-map rarity-requirements uint 
  {
    base-price: uint,
    max-supply: uint,
    current-supply: uint
  }
)

;; Series Collections
(define-map series-info (string-ascii 32) 
  {
    name: (string-ascii 64),
    description: (string-ascii 256),
    creator: principal,
    created-at: uint,
    card-count: uint,
    is-limited: bool,
    max-cards: uint
  }
)

;; ========================================
;; STATE VARIABLES
;; ========================================

(define-data-var last-card-id uint u0)
(define-data-var marketplace-fee uint u25) ;; 2.5% fee (250 basis points)
(define-data-var marketplace-enabled bool true)
(define-data-var total-cards-created uint u0)
(define-data-var total-cards-traded uint u0)
(define-data-var total-marketplace-volume uint u0)

;; ========================================
;; PRIVATE HELPER FUNCTIONS
;; ========================================

(define-private (is-owner (card-id uint))
  (let ((owner (unwrap! (map-get? card-ownership card-id) false)))
    (is-eq tx-sender owner)
  )
)