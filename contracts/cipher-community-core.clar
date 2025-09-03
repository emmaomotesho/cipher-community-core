;; cipher-community-core
;; Handles secure creation and management of participant personas within quantum networks

;; ====================================
;; System Error Definitions
;; ====================================

;; Registry operational error codes
(define-constant ERR-DATA-FORMAT-INVALID (err u503))
(define-constant ERR-OPERATION-NOT-PERMITTED (err u504))
(define-constant ERR-ACCESS-RESTRICTED (err u500))
(define-constant ERR-PARTICIPANT-MISSING (err u501))
(define-constant ERR-RESOURCE-EXISTS (err u502))

;; ====================================
;; Core Registry Authority
;; ====================================

;; Primary system administrator principal
(define-constant NEXUS-CONTROLLER tx-sender)

;; ====================================
;; Participant Information Storage
;; ====================================

;; Registry for comprehensive participant persona data
(define-map quantum-participant-records
  { participant-id: uint }
  {
    display-handle: (string-ascii 50),
    controller-principal: principal,
    registration-block: uint,
    description-text: (string-ascii 160),
    interest-tags: (list 5 (string-ascii 30))
  }
)

;; System tracking for total registered participants
(define-data-var total-nexus-participants uint u0)

;; Participant behavioral analytics and engagement tracking
(define-map nexus-interaction-stats
  { participant-id: uint }
  {
    last-interaction-block: uint,
    total-interactions: uint,
    recent-action-type: (string-ascii 50)
  }
)

;; Access control matrix for participant data visibility
(define-map data-access-permissions
  { participant-id: uint, accessor-principal: principal }
  { access-authorized: bool }
)

;; ====================================
;; Internal Validation Functions
;; ====================================

;; Verify participant record exists in registry
(define-private (participant-exists-check (participant-id uint))
  (is-some (map-get? quantum-participant-records { participant-id: participant-id }))
)

;; Validate individual interest tag format and constraints
(define-private (interest-tag-valid (tag (string-ascii 30)))
  (and
    (> (len tag) u0)
    (< (len tag) u31)
  )
)

;; Comprehensive validation for interest tag collection
(define-private (validate-interest-tag-set (tag-collection (list 5 (string-ascii 30))))
  (and
    (> (len tag-collection) u0)
    (<= (len tag-collection) u5)
    (is-eq (len (filter interest-tag-valid tag-collection)) (len tag-collection))
  )
)

;; Confirm transaction sender owns specified participant record
(define-private (confirm-participant-authority (participant-id uint) (sender-principal principal))
  (match (map-get? quantum-participant-records { participant-id: participant-id })
    record-data (is-eq (get controller-principal record-data) sender-principal)
    false
  )
)

;; Enhanced validation for comprehensive data integrity
(define-private (execute-comprehensive-validation (participant-id uint))
  (and
    (participant-exists-check participant-id)
    (< participant-id (+ (var-get total-nexus-participants) u1))
  )
)

;; ====================================
;; Primary Registration Functions
;; ====================================

;; Initialize new participant within quantum nexus ecosystem
(define-public (initialize-nexus-participant
    (display-handle (string-ascii 50)) 
    (description-text (string-ascii 160)) 
    (interest-tags (list 5 (string-ascii 30))))
  (let
    (
      (next-participant-id (+ (var-get total-nexus-participants) u1))
    )
    ;; Input parameter validation protocols
    (asserts! (and (> (len display-handle) u0) (< (len display-handle) u51)) ERR-DATA-FORMAT-INVALID)
    (asserts! (and (> (len description-text) u0) (< (len description-text) u161)) ERR-DATA-FORMAT-INVALID)
    (asserts! (validate-interest-tag-set interest-tags) ERR-DATA-FORMAT-INVALID)

    ;; Insert new participant record into quantum registry
    (map-insert quantum-participant-records
      { participant-id: next-participant-id }
      {
        display-handle: display-handle,
        controller-principal: tx-sender,
        registration-block: block-height,
        description-text: description-text,
        interest-tags: interest-tags
      }
    )

    ;; Establish initial access permissions for participant
    (map-insert data-access-permissions
      { participant-id: next-participant-id, accessor-principal: tx-sender }
      { access-authorized: true }
    )

    ;; Update system participant counter
    (var-set total-nexus-participants next-participant-id)
    (ok next-participant-id)
  )
)

;; ====================================
;; Participant Data Management
;; ====================================

;; Update participant display handle with authorization check
(define-public (modify-participant-handle (participant-id uint) (updated-handle (string-ascii 50)))
  (let
    (
      (current-record (unwrap! (map-get? quantum-participant-records { participant-id: participant-id }) ERR-PARTICIPANT-MISSING))
    )
    ;; Authorization and validation checks
    (asserts! (participant-exists-check participant-id) ERR-PARTICIPANT-MISSING)
    (asserts! (is-eq (get controller-principal current-record) tx-sender) ERR-OPERATION-NOT-PERMITTED)

    ;; Execute handle update operation
    (map-set quantum-participant-records
      { participant-id: participant-id }
      (merge current-record { display-handle: updated-handle })
    )
    (ok true)
  )
)

;; Comprehensive participant profile update system
(define-public (execute-full-profile-update (participant-id uint) (updated-handle (string-ascii 50)) 
                                          (updated-description (string-ascii 160)) (updated-tags (list 5 (string-ascii 30))))
  (let
    (
      (current-record (unwrap! (map-get? quantum-participant-records { participant-id: participant-id }) ERR-PARTICIPANT-MISSING))
    )
    ;; Complete validation suite for all parameters
    (asserts! (participant-exists-check participant-id) ERR-PARTICIPANT-MISSING)
    (asserts! (is-eq (get controller-principal current-record) tx-sender) ERR-OPERATION-NOT-PERMITTED)
    (asserts! (> (len updated-handle) u0) ERR-DATA-FORMAT-INVALID)
    (asserts! (< (len updated-handle) u51) ERR-DATA-FORMAT-INVALID)
    (asserts! (validate-interest-tag-set updated-tags) ERR-DATA-FORMAT-INVALID)

    ;; Execute comprehensive profile update
    (map-set quantum-participant-records
      { participant-id: participant-id }
      (merge current-record { 
        display-handle: updated-handle, 
        description-text: updated-description, 
        interest-tags: updated-tags 
      })
    )
    (ok true)
  )
)

;; ====================================
;; Engagement Tracking System
;; ====================================

;; Document participant interaction within nexus system
(define-public (register-participant-interaction (participant-id uint))
  (let
    (
      (current-stats (default-to 
        { last-interaction-block: u0, total-interactions: u0, recent-action-type: "None" }
        (map-get? nexus-interaction-stats { participant-id: participant-id })))
    )
    (asserts! (participant-exists-check participant-id) ERR-PARTICIPANT-MISSING)
    (map-set nexus-interaction-stats
      { participant-id: participant-id }
      {
        last-interaction-block: block-height,
        total-interactions: (+ (get total-interactions current-stats) u1),
        recent-action-type: "interaction"
      }
    )
    (ok true)
  )
)

;; Advanced interaction logging with categorization
(define-public (log-categorized-interaction (participant-id uint) (interaction-category (string-ascii 30)))
  (let
    (
      (existing-stats (default-to 
        { last-interaction-block: u0, total-interactions: u0, recent-action-type: "None" }
        (map-get? nexus-interaction-stats { participant-id: participant-id })))
    )
    (asserts! (participant-exists-check participant-id) ERR-PARTICIPANT-MISSING)
    (asserts! (> (len interaction-category) u0) ERR-DATA-FORMAT-INVALID)

    ;; Update interaction statistics with detailed categorization
    (map-set nexus-interaction-stats
      { participant-id: participant-id }
      {
        last-interaction-block: block-height,
        total-interactions: (+ (get total-interactions existing-stats) u1),
        recent-action-type: interaction-category
      }
    )
    (ok true)
  )
)

;; ====================================
;; Interest Management System
;; ====================================

;; Update participant interest tags with validation
(define-public (update-interest-configuration (participant-id uint) (new-interest-tags (list 5 (string-ascii 30))))
  (let
    (
      (participant-record (unwrap! (map-get? quantum-participant-records { participant-id: participant-id }) ERR-PARTICIPANT-MISSING))
    )
    ;; Security and data integrity verification
    (asserts! (participant-exists-check participant-id) ERR-PARTICIPANT-MISSING)
    (asserts! (is-eq (get controller-principal participant-record) tx-sender) ERR-OPERATION-NOT-PERMITTED)
    (asserts! (validate-interest-tag-set new-interest-tags) ERR-DATA-FORMAT-INVALID)

    ;; Apply interest tag updates to participant record
    (map-set quantum-participant-records
      { participant-id: participant-id }
      (merge participant-record { interest-tags: new-interest-tags })
    )
    (ok true)
  )
)

;; Rapid interest tag modification system
(define-public (execute-rapid-tag-modification (participant-id uint) (modified-tags (list 5 (string-ascii 30))))
  (begin
    (asserts! (participant-exists-check participant-id) ERR-PARTICIPANT-MISSING)
    (asserts! (validate-interest-tag-set modified-tags) ERR-DATA-FORMAT-INVALID)
    (map-set quantum-participant-records
      { participant-id: participant-id }
      (merge (unwrap! (map-get? quantum-participant-records { participant-id: participant-id }) ERR-PARTICIPANT-MISSING) 
             { interest-tags: modified-tags })
    )
    (ok "Interest tag configuration successfully modified")
  )
)

;; ====================================
;; Access Control Functions
;; ====================================

;; Verify participant record ownership against principal
(define-public (validate-participant-ownership (participant-id uint) (claiming-principal principal))
  (let
    (
      (participant-record (unwrap! (map-get? quantum-participant-records { participant-id: participant-id }) ERR-PARTICIPANT-MISSING))
    )
    (ok (is-eq claiming-principal (get controller-principal participant-record)))
  )
)

;; Control access to participant data based on authorization
(define-public (enforce-access-restrictions (participant-id uint) (requesting-principal principal))
  (let
    (
      (participant-record (unwrap! (map-get? quantum-participant-records { participant-id: participant-id }) ERR-PARTICIPANT-MISSING))
    )
    ;; Verify requesting principal has authorized access
    (asserts! (is-eq (get controller-principal participant-record) requesting-principal) ERR-OPERATION-NOT-PERMITTED)
    (ok true)
  )
)

;; ====================================
;; Alternative Registration Interface
;; ====================================

;; Secondary registration method for nexus ecosystem participation
(define-public (register-ecosystem-participant 
    (display-handle (string-ascii 50)) 
    (description-text (string-ascii 160)) 
    (interest-tags (list 5 (string-ascii 30))))
  (let
    (
      (assigned-id (+ (var-get total-nexus-participants) u1))
    )
    ;; Complete input validation protocol
    (asserts! (and (> (len display-handle) u0) (< (len display-handle) u51)) ERR-DATA-FORMAT-INVALID)
    (asserts! (and (> (len description-text) u0) (< (len description-text) u161)) ERR-DATA-FORMAT-INVALID)
    (asserts! (validate-interest-tag-set interest-tags) ERR-DATA-FORMAT-INVALID)

    ;; Create participant record in quantum registry
    (map-insert quantum-participant-records
      { participant-id: assigned-id }
      {
        display-handle: display-handle,
        controller-principal: tx-sender,
        registration-block: block-height,
        description-text: description-text,
        interest-tags: interest-tags
      }
    )

    ;; Initialize access permission settings
    (map-insert data-access-permissions
      { participant-id: assigned-id, accessor-principal: tx-sender }
      { access-authorized: true }
    )

    ;; Update ecosystem participant count
    (var-set total-nexus-participants assigned-id)
    (ok assigned-id)
  )
)

