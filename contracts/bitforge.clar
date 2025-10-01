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

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (calculate-fee (amount uint))
  (/ (* amount (var-get marketplace-fee)) u1000)
)

(define-private (update-user-stat (user principal) (stat-key (string-ascii 20)) (value uint))
  (let (
    (current-stats (default-to 
      {
        cards-owned: u0,
        cards-created: u0,
        cards-sold: u0,
        cards-purchased: u0,
        total-spent: u0,
        total-earned: u0
      } 
      (map-get? user-stats user)))
    (updated-stats 
      (if (is-eq stat-key "cards-owned")
        (merge current-stats {cards-owned: value})
        (if (is-eq stat-key "cards-created")
          (merge current-stats {cards-created: value})
          (if (is-eq stat-key "cards-sold")
            (merge current-stats {cards-sold: value})
            (if (is-eq stat-key "cards-purchased")
              (merge current-stats {cards-purchased: value})
              (if (is-eq stat-key "total-spent")
                (merge current-stats {total-spent: value})
                (if (is-eq stat-key "total-earned")
                  (merge current-stats {total-earned: value})
                  current-stats
                )
              )
            )
          )
        )
      )
    )
  )
    (map-set user-stats user updated-stats)
  )
)

(define-private (increment-user-stat (user principal) (stat-key (string-ascii 20)))
  (let (
    (current-stats (default-to 
      {
        cards-owned: u0,
        cards-created: u0,
        cards-sold: u0,
        cards-purchased: u0,
        total-spent: u0,
        total-earned: u0
      } 
      (map-get? user-stats user)))
    (updated-stats 
      (if (is-eq stat-key "cards-owned")
        (merge current-stats {cards-owned: (+ (get cards-owned current-stats) u1)})
        (if (is-eq stat-key "cards-created")
          (merge current-stats {cards-created: (+ (get cards-created current-stats) u1)})
          (if (is-eq stat-key "cards-sold")
            (merge current-stats {cards-sold: (+ (get cards-sold current-stats) u1)})
            (if (is-eq stat-key "cards-purchased")
              (merge current-stats {cards-purchased: (+ (get cards-purchased current-stats) u1)})
              current-stats
            )
          )
        )
      )
    )
  )
    (map-set user-stats user updated-stats)
  )
)

(define-private (is-valid-rarity (rarity uint))
  (and (>= rarity rarity-common) (<= rarity rarity-mythic))
)

(define-private (check-card-not-locked (card-id uint))
  (let (
    (status (default-to {locked: false, cooldown-until: u0, last-action: u0, upgrade-count: u0} 
             (map-get? card-status card-id)))
  )
    (not (get locked status))
  )
)

(define-private (is-valid-string (str (string-ascii 64)))
  (> (len str) u0)
)

(define-private (is-valid-utf8-string (str (string-utf8 256)))
  (> (len str) u0)
)

(define-private (is-valid-price (price uint))
  (> price u0)
)

(define-private (is-valid-principal (address principal))
  (not (is-eq address contract-owner))
)

;; ========================================
;; PUBLIC FUNCTIONS - Core Operations
;; ========================================

;; Create New Card
(define-public (create-card (name (string-ascii 64)) 
                           (description (string-ascii 256)) 
                           (image-uri (string-utf8 256))
                           (rarity uint)
                           (attributes (list 10 {trait: (string-ascii 32), value: (string-ascii 32)}))
                           (series (string-ascii 32)))
  (let
    (
      (new-id (+ (var-get last-card-id) u1))
    )
    ;; Input validation
    (asserts! (is-valid-string name) err-invalid-input)
    (asserts! (is-valid-utf8-string image-uri) err-invalid-input)
    (asserts! (is-valid-rarity rarity) err-invalid-rarity)
    
    (try! (nft-mint? crypto-card new-id tx-sender))
    
    (map-set card-details new-id 
      {
        name: name,
        description: description,
        image-uri: image-uri,
        rarity: rarity,
        attributes: attributes,
        created-at: stacks-block-height,
        level: u1,
        experience: u0,
        edition: u1,
        series: series
      }
    )
    
    (map-set card-ownership new-id tx-sender)
    (map-set card-status new-id 
      {
        locked: false,
        cooldown-until: u0,
        last-action: stacks-block-height,
        upgrade-count: u0
      }
    )
    
    (var-set last-card-id new-id)
    (var-set total-cards-created (+ (var-get total-cards-created) u1))
    
    (increment-user-stat tx-sender "cards-owned")
    (increment-user-stat tx-sender "cards-created")
    
    (ok new-id)
  )
)

;; Transfer Card Ownership
(define-public (transfer-card (card-id uint) (recipient principal))
  (begin
    (asserts! (is-owner card-id) err-not-authorized)
    (asserts! (check-card-not-locked card-id) err-card-locked)
    
    (try! (nft-transfer? crypto-card card-id tx-sender recipient))
    (map-set card-ownership card-id recipient)
    
    (increment-user-stat recipient "cards-owned")
    
    (ok true)
  )
)

;; ========================================
;; PUBLIC FUNCTIONS - Marketplace
;; ========================================

;; List Card for Sale
(define-public (list-card-for-sale (card-id uint) (price uint) (expires-in uint))
  (let (
    (expires-at (+ stacks-block-height expires-in))
  )
    (asserts! (var-get marketplace-enabled) err-marketplace-disabled)
    (asserts! (is-owner card-id) err-not-authorized)
    (asserts! (check-card-not-locked card-id) err-card-locked)
    
    (map-set marketplace-listings card-id 
      {
        seller: tx-sender,
        price: price,
        listed-at: stacks-block-height,
        expires-at: expires-at
      }
    )
    
    (map-set card-status card-id 
      (merge 
        (default-to 
          {locked: false, cooldown-until: u0, last-action: stacks-block-height, upgrade-count: u0} 
          (map-get? card-status card-id)
        )
        {locked: true}
      )
    )
    
    (ok true)
  )
)

;; Cancel Marketplace Listing
(define-public (cancel-listing (card-id uint))
  (let (
    (listing (unwrap! (map-get? marketplace-listings card-id) err-not-found))
  )
    (asserts! (is-eq (get seller listing) tx-sender) err-not-authorized)
    
    (map-delete marketplace-listings card-id)
    (map-set card-status card-id 
      (merge 
        (default-to 
          {locked: true, cooldown-until: u0, last-action: stacks-block-height, upgrade-count: u0} 
          (map-get? card-status card-id)
        )
        {locked: false}
      )
    )
    
    (ok true)
  )
)

;; Purchase Card from Marketplace
(define-public (buy-card (card-id uint))
  (let (
    (listing (unwrap! (map-get? marketplace-listings card-id) err-not-found))
    (seller (get seller listing))
    (price (get price listing))
    (fee (calculate-fee price))
    (seller-amount (- price fee))
  )
    (asserts! (var-get marketplace-enabled) err-marketplace-disabled)
    (asserts! (<= stacks-block-height (get expires-at listing)) err-not-found)
    
    ;; Transfer STX from buyer to seller and pay fee
    (try! (stx-transfer? price tx-sender seller))
    
    ;; Transfer NFT ownership
    (try! (nft-transfer? crypto-card card-id seller tx-sender))
    (map-set card-ownership card-id tx-sender)
    
    ;; Update card status
    (map-set card-status card-id 
      (merge 
        (default-to 
          {locked: true, cooldown-until: u0, last-action: stacks-block-height, upgrade-count: u0} 
          (map-get? card-status card-id)
        )
        {locked: false, last-action: stacks-block-height}
      )
    )
    
    ;; Remove listing
    (map-delete marketplace-listings card-id)
    
    ;; Update stats
    (increment-user-stat tx-sender "cards-owned")
    (increment-user-stat tx-sender "cards-purchased")
    (increment-user-stat seller "cards-sold")
    (var-set total-cards-traded (+ (var-get total-cards-traded) u1))
    (var-set total-marketplace-volume (+ (var-get total-marketplace-volume) price))
    
    (ok true)
  )
)

;; ========================================
;; PUBLIC FUNCTIONS - Card Progression
;; ========================================

;; Add Experience Points to Card
(define-public (add-card-experience (card-id uint) (amount uint))
  (let (
    (card (unwrap! (map-get? card-details card-id) err-not-found))
    (current-exp (get experience card))
    (new-exp (+ current-exp amount))
  )
    (asserts! (is-owner card-id) err-not-authorized)
    (asserts! (check-card-not-locked card-id) err-card-locked)
    
    (map-set card-details card-id (merge card {experience: new-exp}))
    
    (ok new-exp)
  )
)

;; Upgrade Card Level
(define-public (upgrade-card-level (card-id uint))
  (let (
    (card (unwrap! (map-get? card-details card-id) err-not-found))
    (current-level (get level card))
    (current-exp (get experience card))
    (required-exp (* current-level u100))
    (status (default-to 
              {locked: false, cooldown-until: u0, last-action: u0, upgrade-count: u0} 
              (map-get? card-status card-id)))
  )
    (asserts! (is-owner card-id) err-not-authorized)
    (asserts! (check-card-not-locked card-id) err-card-locked)
    (asserts! (>= current-exp required-exp) err-upgrade-requirements)
    
    (map-set card-details card-id 
      (merge card 
        {
          level: (+ current-level u1),
          experience: (- current-exp required-exp)
        }
      )
    )
    
    (map-set card-status card-id 
      (merge status 
        {
          upgrade-count: (+ (get upgrade-count status) u1),
          last-action: stacks-block-height
        }
      )
    )
    
    (ok (+ current-level u1))
  )
)

;; ========================================
;; READ-ONLY FUNCTIONS - Data Retrieval
;; ========================================

;; Get Card Metadata
(define-read-only (get-card-details (card-id uint))
  (ok (unwrap! (map-get? card-details card-id) err-not-found))
)

;; Get Card Owner
(define-read-only (get-card-owner (card-id uint))
  (ok (unwrap! (map-get? card-ownership card-id) err-not-found))
)

;; Get Card Status
(define-read-only (get-card-status (card-id uint))
  (ok (default-to 
    {locked: false, cooldown-until: u0, last-action: u0, upgrade-count: u0} 
    (map-get? card-status card-id)))
)

;; Get User Statistics
(define-read-only (get-user-stats (user principal))
  (ok (default-to 
    {
      cards-owned: u0,
      cards-created: u0,
      cards-sold: u0,
      cards-purchased: u0,
      total-spent: u0,
      total-earned: u0
    } 
    (map-get? user-stats user)))
)

;; Get Last Minted Card ID
(define-read-only (get-last-card-id)
  (ok (var-get last-card-id))
)

;; Get Active Marketplace Listing
(define-read-only (get-marketplace-listing (card-id uint))
  (ok (unwrap! (map-get? marketplace-listings card-id) err-not-found))
)

;; Get Required Experience for Next Level
(define-read-only (get-required-exp-for-level (level uint))
  (ok (* level u100))
)

;; Get Total System Statistics
(define-read-only (get-system-stats)
  (ok {
    total-cards: (var-get total-cards-created),
    total-trades: (var-get total-cards-traded),
    total-volume: (var-get total-marketplace-volume),
    marketplace-fee: (var-get marketplace-fee)
  })
)