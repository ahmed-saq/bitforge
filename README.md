# 🧱 BitForge Cards

### A Decentralized NFT Trading Card System on Bitcoin Layer 2

BitForge Cards is a smart contract system deployed on the **Stacks blockchain**, leveraging Bitcoin’s security and finality to power a next-generation digital trading card platform. It allows users to **mint, trade, upgrade, and analyze NFT cards** in a fully decentralized and trustless environment.

---

## 🔍 Overview

* **Layer 2 Foundation:** Built on Stacks, secured by Bitcoin.
* **True Ownership:** Immutable NFTs with verified scarcity and transparent ownership.
* **Game Mechanics:** Upgradeable cards, rarity tiers, leveling, and experience.
* **Decentralized Marketplace:** P2P trading with configurable fees.
* **Analytics Layer:** On-chain tracking of user activity and card performance.

---

## 🏗️ System Architecture

### Key Components

```
User Interface (DApp)
     ↓
Clarity Smart Contracts (BitForge)
     ↓
Stacks Blockchain
     ↓
Bitcoin Finality (via Proof-of-Transfer)
```

1. **Frontend/DApp:** Interacts with contract functions using Clarity calls via wallet.
2. **Smart Contract:** Core logic resides in `bitforge-cards.clar`, managing minting, ownership, upgrading, and marketplace logic.
3. **Stacks Layer:** Executes and persists contract calls with full visibility.
4. **Bitcoin Layer:** Provides final settlement and chain security through Stacks PoX.

---

## 📜 Contract Architecture

The Clarity smart contract is modular and organized into the following domains:

### 1. **Constants & Configuration**

* `contract-owner`: Set at deployment.
* Error codes (e.g., `err-not-authorized`, `err-card-locked`).
* Rarity tiers from `common` to `mythic`.
* Marketplace fee configuration (`marketplace-fee`).

### 2. **Core Data Structures**

* `crypto-card`: NFT token standard.
* `card-details`: Metadata for each card (name, image, attributes, etc.).
* `card-ownership`: Maps card IDs to owners.
* `card-status`: Tracks locking, cooldowns, upgrades.
* `marketplace-listings`: P2P sale system.
* `user-stats`: Tracks user performance.
* `rarity-requirements`: Supply economics by rarity.
* `series-info`: Grouping system for card series and editions.

### 3. **State Variables**

* Tracks total supply, traded volume, marketplace state, and last card ID.

---

## 🔁 Core Flows

### 🪙 Minting Cards

```clojure
(create-card name description image-uri rarity attributes series)
```

* Only validated inputs allowed.
* Enforces rarity limits and uniqueness.
* Tracks series, edition, and owner stats.

### 🔁 Transferring Cards

```clojure
(transfer-card card-id recipient)
```

* Only the owner can transfer.
* Card must be unlocked.

### 🏪 Marketplace Listing

```clojure
(list-card-for-sale card-id price expires-in)
(cancel-listing card-id)
(buy-card card-id)
```

* Cards get locked when listed.
* Transparent fee deducted from seller's payout.
* On-chain accounting updates for both parties.

### ⬆️ Leveling & Progression

```clojure
(add-card-experience card-id amount)
(upgrade-card-level card-id)
```

* Cards earn experience.
* Upgrades require minimum experience based on current level.
* Upgrade tracking included in card state.

---

## 🧾 Read-Only Functions

These allow seamless frontend integration:

* `get-card-details`: View full metadata.
* `get-card-owner`: View current owner.
* `get-card-status`: Check lock, cooldown, upgrade info.
* `get-user-stats`: Full analytics for a player.
* `get-last-card-id`: For pagination or indexing.

---

## ⚙️ Marketplace Fee Calculation

Fee is calculated in basis points:

```clojure
(calculate-fee amount)
;; 2.5% by default, modifiable via `marketplace-fee` state variable
```

---

## 🔒 Access Control

| Functionality         | Access                |
| --------------------- | --------------------- |
| Minting Cards         | Any user              |
| Transferring Cards    | Card owner only       |
| Listing / Canceling   | Card owner only       |
| Buying                | Any user (with funds) |
| Upgrading / Adding XP | Card owner only       |

---

## 🧠 Upgrade Strategy & Extensibility

While this is a self-contained contract, future extensions may include:

* Off-chain metadata indexing.
* In-game mechanics for PvP or card battles.
* Enhanced rarity economics via DAO proposals.
* Integration with wallets like Hiro & Xverse.
* Event hooks for token-level achievements.

---

## ✅ Deployment Checklist

* [x] Contract audited for overflows and reentrancy.
* [x] Adheres to Clarity NFT standards.
* [x] Storage-efficient structure.
* [x] Gas-optimized calculations.
* [x] Role-separated access control.

---

## 📚 Developer Resources

* **Clarity Reference:** [docs.stacks.co](https://docs.stacks.co)
* **Stacks Explorer:** [explorer.stacks.co](https://explorer.stacks.co)
* **Stacks.js SDK:** For frontend integrations
* **Clarity Tools:** Clarinet, Hiro IDE

---

## 🏁 Final Notes

BitForge Cards is designed to be a scalable and composable protocol for NFT-based collectibles. With Bitcoin-backed settlement and Layer 2 programmability, it creates an entirely new paradigm for provably rare, interactive digital assets.

For contribution guidelines or to propose changes, see `CONTRIBUTING.md`.
