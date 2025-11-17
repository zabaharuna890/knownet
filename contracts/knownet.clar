;; KnowNet - Decentralized Knowledge Graph Smart Contract
;; A blockchain-based system for open-sourced academic mapping and knowledge sharing

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-node-not-found (err u101))
(define-constant err-invalid-relationship (err u102))
(define-constant err-node-not-active (err u103))
(define-constant err-already-endorsed (err u104))
(define-constant err-cannot-endorse-own (err u105))
(define-constant err-relationship-not-found (err u106))
(define-constant err-invalid-input (err u107))

;; Data Variables
(define-data-var node-counter uint u0)
(define-data-var relationship-counter uint u0)

;; Data Maps

;; Knowledge Node Structure
(define-map knowledge-nodes
  uint
  {
    title: (string-ascii 200),
    description: (string-utf8 1000),
    category: (string-ascii 50),
    contributor: principal,
    created-at: uint,
    endorsements: uint,
    is-active: bool
  }
)

;; Relationship Structure between nodes
(define-map relationships
  uint
  {
    source-node: uint,
    target-node: uint,
    relationship-type: (string-ascii 50),
    created-at: uint,
    created-by: principal
  }
)

;; Contributor reputation tracking
(define-map contributor-reputation
  principal
  {
    nodes-created: uint,
    endorsements-received: uint,
    reputation-score: uint
  }
)

;; Track endorsements to prevent duplicates
(define-map node-endorsers
  { node-id: uint, endorser: principal }
  bool
)

;; Track node relationships for efficient querying
(define-map node-relationship-count
  uint
  {
    outgoing: uint,
    incoming: uint
  }
)

;; Helper Functions

;; Calculate reputation score based on contributions
(define-private (calculate-reputation (nodes uint) (endorsements uint))
  (+ (* nodes u10) (* endorsements u5))
)

;; Update contributor reputation
(define-private (update-contributor-rep (contributor principal) (nodes-delta uint) (endorsements-delta uint))
  (let
    (
      (current-rep (default-to
        { nodes-created: u0, endorsements-received: u0, reputation-score: u0 }
        (map-get? contributor-reputation contributor)
      ))
      (new-nodes (+ (get nodes-created current-rep) nodes-delta))
      (new-endorsements (+ (get endorsements-received current-rep) endorsements-delta))
    )
    (map-set contributor-reputation contributor {
      nodes-created: new-nodes,
      endorsements-received: new-endorsements,
      reputation-score: (calculate-reputation new-nodes new-endorsements)
    })
  )
)

;; Validate string is not empty
(define-private (is-valid-string (str (string-ascii 200)))
  (> (len str) u0)
)

;; Validate node exists and is active
(define-private (validate-node-active (node-id uint))
  (match (map-get? knowledge-nodes node-id)
    node (ok (get is-active node))
    err-node-not-found
  )
)

;; Public Functions

;; Create a new knowledge node
(define-public (create-knowledge-node (title (string-ascii 200)) (description (string-utf8 1000)) (category (string-ascii 50)))
  (let
    (
      (node-id (+ (var-get node-counter) u1))
      (current-block stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> (len description) u0) err-invalid-input)
    (asserts! (> (len category) u0) err-invalid-input)
    
    ;; Create the node
    (map-set knowledge-nodes node-id {
      title: title,
      description: description,
      category: category,
      contributor: tx-sender,
      created-at: current-block,
      endorsements: u0,
      is-active: true
    })
    
    ;; Initialize relationship count
    (map-set node-relationship-count node-id {
      outgoing: u0,
      incoming: u0
    })
    
    ;; Update contributor reputation
    (update-contributor-rep tx-sender u1 u0)
    
    ;; Update counter
    (var-set node-counter node-id)
    
    (ok node-id)
  )
)

;; Create a relationship between two knowledge nodes
(define-public (create-relationship (source-node-id uint) (target-node-id uint) (rel-type (string-ascii 50)))
  (let
    (
      (relationship-id (+ (var-get relationship-counter) u1))
      (current-block stacks-block-height)
      (source-active (try! (validate-node-active source-node-id)))
      (target-active (try! (validate-node-active target-node-id)))
    )
    ;; Validate inputs
    (asserts! (not (is-eq source-node-id target-node-id)) err-invalid-relationship)
    (asserts! (> (len rel-type) u0) err-invalid-input)
    (asserts! source-active err-node-not-active)
    (asserts! target-active err-node-not-active)
    
    ;; Create the relationship
    (map-set relationships relationship-id {
      source-node: source-node-id,
      target-node: target-node-id,
      relationship-type: rel-type,
      created-at: current-block,
      created-by: tx-sender
    })
    
    ;; Update relationship counts
    (let
      (
        (source-counts (default-to { outgoing: u0, incoming: u0 } (map-get? node-relationship-count source-node-id)))
        (target-counts (default-to { outgoing: u0, incoming: u0 } (map-get? node-relationship-count target-node-id)))
      )
      (map-set node-relationship-count source-node-id {
        outgoing: (+ (get outgoing source-counts) u1),
        incoming: (get incoming source-counts)
      })
      (map-set node-relationship-count target-node-id {
        outgoing: (get outgoing target-counts),
        incoming: (+ (get incoming target-counts) u1)
      })
    )
    
    ;; Update counter
    (var-set relationship-counter relationship-id)
    
    (ok relationship-id)
  )
)

;; Endorse a knowledge node
(define-public (endorse-node (node-id uint))
  (let
    (
      (node (unwrap! (map-get? knowledge-nodes node-id) err-node-not-found))
      (endorsement-key { node-id: node-id, endorser: tx-sender })
    )
    ;; Validate endorsement
    (asserts! (get is-active node) err-node-not-active)
    (asserts! (not (is-eq (get contributor node) tx-sender)) err-cannot-endorse-own)
    (asserts! (is-none (map-get? node-endorsers endorsement-key)) err-already-endorsed)
    
    ;; Record endorsement
    (map-set node-endorsers endorsement-key true)
    
    ;; Update node endorsement count
    (map-set knowledge-nodes node-id (merge node {
      endorsements: (+ (get endorsements node) u1)
    }))
    
    ;; Update contributor reputation
    (update-contributor-rep (get contributor node) u0 u1)
    
    (ok true)
  )
)

;; Update node status (owner only)
(define-public (update-node-status (node-id uint) (new-status bool))
  (let
    (
      (node (unwrap! (map-get? knowledge-nodes node-id) err-node-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    
    (map-set knowledge-nodes node-id (merge node {
      is-active: new-status
    }))
    
    (ok true)
  )
)

;; Update node description (creator only)
(define-public (update-node-description (node-id uint) (new-description (string-utf8 1000)))
  (let
    (
      (node (unwrap! (map-get? knowledge-nodes node-id) err-node-not-found))
    )
    (asserts! (is-eq tx-sender (get contributor node)) err-unauthorized)
    (asserts! (get is-active node) err-node-not-active)
    (asserts! (> (len new-description) u0) err-invalid-input)
    
    (map-set knowledge-nodes node-id (merge node {
      description: new-description
    }))
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get knowledge node details
(define-read-only (get-knowledge-node (node-id uint))
  (ok (map-get? knowledge-nodes node-id))
)

;; Get relationship details
(define-read-only (get-relationship (relationship-id uint))
  (ok (map-get? relationships relationship-id))
)

;; Get contributor reputation
(define-read-only (get-contributor-reputation (contributor principal))
  (ok (map-get? contributor-reputation contributor))
)

;; Get node endorsement count
(define-read-only (get-node-endorsements (node-id uint))
  (match (map-get? knowledge-nodes node-id)
    node (ok (get endorsements node))
    err-node-not-found
  )
)

;; Check if a user has endorsed a node
(define-read-only (has-endorsed (node-id uint) (endorser principal))
  (ok (default-to false (map-get? node-endorsers { node-id: node-id, endorser: endorser })))
)

;; Get node relationship counts
(define-read-only (get-node-relationship-count (node-id uint))
  (ok (map-get? node-relationship-count node-id))
)

;; Get total number of knowledge nodes
(define-read-only (get-total-nodes)
  (ok (var-get node-counter))
)

;; Get total number of relationships
(define-read-only (get-total-relationships)
  (ok (var-get relationship-counter))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; Get node creator
(define-read-only (get-node-creator (node-id uint))
  (match (map-get? knowledge-nodes node-id)
    node (ok (get contributor node))
    err-node-not-found
  )
)

;; Get node category
(define-read-only (get-node-category (node-id uint))
  (match (map-get? knowledge-nodes node-id)
    node (ok (get category node))
    err-node-not-found
  )
)

;; Get node status
(define-read-only (get-node-status (node-id uint))
  (match (map-get? knowledge-nodes node-id)
    node (ok (get is-active node))
    err-node-not-found
  )
)

;; Get relationship type
(define-read-only (get-relationship-type (relationship-id uint))
  (match (map-get? relationships relationship-id)
    rel (ok (get relationship-type rel))
    err-relationship-not-found
  )
)

;; Get relationship nodes
(define-read-only (get-relationship-nodes (relationship-id uint))
  (match (map-get? relationships relationship-id)
    rel (ok { source: (get source-node rel), target: (get target-node rel) })
    err-relationship-not-found
  )
)

;; title: knownet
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

