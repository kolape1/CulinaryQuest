;; CulinaryQuest
;; A decentralized restaurant concept incubator with course-based launches and foodie consensus

;; Constants
(define-constant HEAD_CHEF tx-sender)
(define-constant MIN_PATRON_PLEDGE u500)
(define-constant TASTING_WINDOW u1440) ;; ~15 days in blocks
(define-constant FOODIE_MAJORITY u750) ;; 75.0% represented as 750/1000
(define-constant MAX_RESTAURANT_CAPITAL u1200000000)
(define-constant MIN_VISION_LENGTH u15)
(define-constant MIN_MENU_LENGTH u40)

;; Error codes
(define-constant ERR_CHEF_ONLY (err u900))
(define-constant ERR_INVALID_RESTAURANT (err u901))
(define-constant ERR_DUPLICATE_PLEDGE (err u902))
(define-constant ERR_INSUFFICIENT_PLEDGE (err u903))
(define-constant ERR_TASTING_EXPIRED (err u904))
(define-constant ERR_COURSE_INVALID (err u905))
(define-constant ERR_RESTAURANT_NOT_LAUNCHED (err u906))
(define-constant ERR_INVALID_CAPITAL (err u907))
(define-constant ERR_INVALID_COURSE_COUNT (err u908))
(define-constant ERR_INVALID_VISION (err u909))
(define-constant ERR_INVALID_MENU (err u910))

;; Data Maps and Variables
(define-map RestaurantConcepts
    { restaurant-id: uint }
    {
        founder-chef: principal,
        vision-statement: (string-ascii 100),
        menu-philosophy: (string-ascii 500),
        total-capital: uint,
        course-count: uint,
        current-course: uint,
        tasting-burn-block: uint,
        tasting-deadline: uint,
        status: (string-ascii 20),
        total-enthusiasts: uint,
        total-skeptics: uint,
        total-patron-influence: uint
    }
)

(define-map MenuCourses
    { restaurant-id: uint, course-id: uint }
    {
        course-budget: uint,
        course-description: (string-ascii 200),
        status: (string-ascii 20),
        tasting-feedback: (optional (string-ascii 200))
    }
)

(define-map PatronPledges
    { restaurant-id: uint, patron: principal }
    {
        pledge-amount: uint,
        endorses-concept: bool,
        reserved-amount: uint
    }
)

(define-map PatronWallets
    { patron: principal }
    { total-reserved: uint }
)

(define-data-var restaurant-counter uint u0)

;; Helper function to get current burn block height
(define-private (current-block)
    burn-block-height
)

;; Private functions
(define-private (is-head-chef)
    (is-eq tx-sender HEAD_CHEF)
)

(define-private (voting-power-from-pledge (pledge-amount uint))
    pledge-amount
)

(define-private (is-valid-restaurant-id (restaurant-id uint))
    (and (> restaurant-id u0) (<= restaurant-id (var-get restaurant-counter)))
)

(define-private (is-valid-course-id (course-id uint) (course-count uint))
    (< course-id course-count)
)

(define-private (is-valid-capital (amount uint))
    (and (> amount u0) (<= amount MAX_RESTAURANT_CAPITAL))
)

(define-private (valid-vision (vision (string-ascii 100)))
    (>= (len vision) MIN_VISION_LENGTH)
)

(define-private (valid-menu (menu (string-ascii 500)))
    (>= (len menu) MIN_MENU_LENGTH)
)

(define-private (validate-endorsement (endorses bool))
    (if endorses true false)
)

(define-private (accumulate-patrons (endorses bool) (power uint) (restaurant-snapshot (tuple (total-enthusiasts uint) (total-skeptics uint) (total-patron-influence uint))))
    (let (
        (safe-endorsement (validate-endorsement endorses))
        (enthusiasts (get total-enthusiasts restaurant-snapshot))
        (skeptics (get total-skeptics restaurant-snapshot))
        (total-power (get total-patron-influence restaurant-snapshot))
    )
        {
            total-enthusiasts: (if safe-endorsement (+ enthusiasts power) enthusiasts),
            total-skeptics: (if safe-endorsement skeptics (+ skeptics power)),
            total-patron-influence: (+ total-power power)
        }
    )
)

(define-private (merge-restaurant-tallies (restaurant {
        founder-chef: principal,
        vision-statement: (string-ascii 100),
        menu-philosophy: (string-ascii 500),
        total-capital: uint,
        course-count: uint,
        current-course: uint,
        tasting-burn-block: uint,
        tasting-deadline: uint,
        status: (string-ascii 20),
        total-enthusiasts: uint,
        total-skeptics: uint,
        total-patron-influence: uint
    })
    (updates {
        total-enthusiasts: uint,
        total-skeptics: uint,
        total-patron-influence: uint
    }))
    (merge restaurant
        {
            total-enthusiasts: (get total-enthusiasts updates),
            total-skeptics: (get total-skeptics updates),
            total-patron-influence: (get total-patron-influence updates)
        }
    )
)

;; Public entrypoints

(define-public (present-concept (vision-statement (string-ascii 100))
                                (menu-philosophy (string-ascii 500))
                                (total-capital uint)
                                (course-count uint))
    (begin
        (asserts! (valid-vision vision-statement) ERR_INVALID_VISION)
        (asserts! (valid-menu menu-philosophy) ERR_INVALID_MENU)
        (asserts! (is-valid-capital total-capital) ERR_INVALID_CAPITAL)
        (asserts! (and (> course-count u0) (<= course-count u8)) ERR_INVALID_COURSE_COUNT)

        (let (
              (new-id (+ (var-get restaurant-counter) u1))
              (current-height (current-block))
        )
            (map-set RestaurantConcepts
                { restaurant-id: new-id }
                {
                    founder-chef: tx-sender,
                    vision-statement: vision-statement,
                    menu-philosophy: menu-philosophy,
                    total-capital: total-capital,
                    course-count: course-count,
                    current-course: u0,
                    tasting-burn-block: current-height,
                    tasting-deadline: (+ current-height TASTING_WINDOW),
                    status: "CONCEPT_PHASE",
                    total-enthusiasts: u0,
                    total-skeptics: u0,
                    total-patron-influence: u0
                }
            )
            (var-set restaurant-counter new-id)
            (ok new-id)
        )
    )
)

(define-public (craft-course (restaurant-id uint)
                             (course-id uint)
                             (course-budget uint)
                             (course-description (string-ascii 200)))
    (begin
        (asserts! (>= (len course-description) MIN_MENU_LENGTH) ERR_INVALID_MENU)
        (let ((restaurant (unwrap! (map-get? RestaurantConcepts {restaurant-id: restaurant-id}) ERR_INVALID_RESTAURANT)))
            (asserts! (is-valid-restaurant-id restaurant-id) ERR_INVALID_RESTAURANT)
            (asserts! (is-valid-capital course-budget) ERR_INVALID_CAPITAL)
            (asserts! (is-valid-course-id course-id (get course-count restaurant)) ERR_COURSE_INVALID)
            (asserts! (is-eq (get founder-chef restaurant) tx-sender) ERR_CHEF_ONLY)

            (map-set MenuCourses
                { restaurant-id: restaurant-id, course-id: course-id }
                {
                    course-budget: course-budget,
                    course-description: course-description,
                    status: "PREP_PHASE",
                    tasting-feedback: none
                }
            )
            (ok true)
        )
    )
)

(define-public (submit-patron-review (restaurant-id uint) (endorse bool) (pledge-amount uint))
    (let (
        (restaurant (unwrap! (map-get? RestaurantConcepts {restaurant-id: restaurant-id}) ERR_INVALID_RESTAURANT))
        (current-height (current-block))
        (power (voting-power-from-pledge pledge-amount))
        (review (validate-endorsement endorse))
    )
        (asserts! (is-valid-restaurant-id restaurant-id) ERR_INVALID_RESTAURANT)
        (asserts! (>= pledge-amount MIN_PATRON_PLEDGE) ERR_INSUFFICIENT_PLEDGE)
        (asserts! (<= current-height (get tasting-deadline restaurant)) ERR_TASTING_EXPIRED)
        (asserts! (is-none (map-get? PatronPledges {restaurant-id: restaurant-id, patron: tx-sender})) ERR_DUPLICATE_PLEDGE)

        (try! (stx-transfer? pledge-amount tx-sender (as-contract tx-sender)))

        (map-set PatronPledges
            {restaurant-id: restaurant-id, patron: tx-sender}
            {
                pledge-amount: pledge-amount,
                endorses-concept: review,
                reserved-amount: pledge-amount
            }
        )

        (let (
            (tallies (accumulate-patrons
                review
                power
                {
                    total-enthusiasts: (get total-enthusiasts restaurant),
                    total-skeptics: (get total-skeptics restaurant),
                    total-patron-influence: (get total-patron-influence restaurant)
                }
            ))
        )
            (map-set RestaurantConcepts
                {restaurant-id: restaurant-id}
                (merge-restaurant-tallies restaurant tallies)
            )
            (ok true)
        )
    )
)

(define-public (share-tasting-feedback (restaurant-id uint) (course-id uint) (feedback (string-ascii 200)))
    (let (
        (restaurant (unwrap! (map-get? RestaurantConcepts {restaurant-id: restaurant-id}) ERR_INVALID_RESTAURANT))
        (course (unwrap! (map-get? MenuCourses {restaurant-id: restaurant-id, course-id: course-id}) ERR_COURSE_INVALID))
    )
        (asserts! (is-valid-restaurant-id restaurant-id) ERR_INVALID_RESTAURANT)
        (asserts! (is-valid-course-id course-id (get course-count restaurant)) ERR_COURSE_INVALID)
        (asserts! (is-eq (get founder-chef restaurant) tx-sender) ERR_CHEF_ONLY)
        (asserts! (is-eq course-id (get current-course restaurant)) ERR_COURSE_INVALID)

        (map-set MenuCourses
            {restaurant-id: restaurant-id, course-id: course-id}
            (merge course
                {
                    status: "SERVICE_PHASE",
                    tasting-feedback: (some feedback)
                }
            )
        )
        (ok true)
    )
)

(define-public (finalize-course-payment (restaurant-id uint) (course-id uint))
    (let (
        (restaurant (unwrap! (map-get? RestaurantConcepts {restaurant-id: restaurant-id}) ERR_INVALID_RESTAURANT))
        (course (unwrap! (map-get? MenuCourses {restaurant-id: restaurant-id, course-id: course-id}) ERR_COURSE_INVALID))
    )
        (asserts! (is-valid-restaurant-id restaurant-id) ERR_INVALID_RESTAURANT)
        (asserts! (is-valid-course-id course-id (get course-count restaurant)) ERR_COURSE_INVALID)
        (asserts! (is-head-chef) ERR_CHEF_ONLY)

        (try! (as-contract (stx-transfer? (get course-budget course) tx-sender (get founder-chef restaurant))))

        (map-set MenuCourses
            {restaurant-id: restaurant-id, course-id: course-id}
            (merge course {status: "SERVED"})
        )

        (map-set RestaurantConcepts
            {restaurant-id: restaurant-id}
            (merge restaurant
                {
                    current-course: (+ course-id u1),
                    status: (if (>= (+ course-id u1) (get course-count restaurant))
                        "ESTABLISHED"
                        "LAUNCHING"
                    )
                }
            )
        )
        (ok true)
    )
)

;; Read-only view functions
(define-read-only (get-restaurant (restaurant-id uint))
    (map-get? RestaurantConcepts {restaurant-id: restaurant-id})
)

(define-read-only (get-course (restaurant-id uint) (course-id uint))
    (map-get? MenuCourses {restaurant-id: restaurant-id, course-id: course-id})
)

(define-read-only (get-patron-pledge (restaurant-id uint) (patron principal))
    (map-get? PatronPledges {restaurant-id: restaurant-id, patron: patron})
)

(define-read-only (get-restaurant-verdict (restaurant-id uint))
    (let ((restaurant (unwrap! (map-get? RestaurantConcepts {restaurant-id: restaurant-id}) ERR_INVALID_RESTAURANT))
          (current-height (current-block)))
        (asserts! (is-valid-restaurant-id restaurant-id) ERR_INVALID_RESTAURANT)
        (if (>= current-height (get tasting-deadline restaurant))
            (let (
                (total-power (get total-patron-influence restaurant))
                (enthusiasts (get total-enthusiasts restaurant))
            )
                (if (and
                    (> total-power u0)
                    (>= (* enthusiasts u1000) (* total-power FOODIE_MAJORITY))
                )
                    (ok "LAUNCHED")
                    (ok "CANCELLED")
                )
            )
            (ok "TASTING_ACTIVE")
        )
    )
)

(define-read-only (get-restaurant-counter)
    (var-get restaurant-counter)
)

(define-read-only (get-patron-wallet (patron principal))
    (default-to { total-reserved: u0 } (map-get? PatronWallets { patron: patron }))
)