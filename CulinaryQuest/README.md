# CulinaryQuest 🍽️

A decentralized restaurant concept incubator built on the Stacks blockchain, enabling collaborative culinary ventures through course-based launches and foodie community consensus.

## Overview

CulinaryQuest is a smart contract system that facilitates the proposal, community review, and launch of innovative restaurant concepts through decentralized governance. Founder chefs present their culinary visions, foodie patrons pledge financial support while reviewing concepts, and restaurants launch course-by-course with verifiable execution and feedback documentation.

## Key Features

- **Decentralized Restaurant Incubation**: Chefs can propose restaurant concepts with detailed visions and menu philosophies
- **Community-Backed Funding**: Foodies pledge STX tokens while reviewing and endorsing restaurant concepts
- **Course-Based Launches**: Restaurants open progressively through sequential menu courses
- **Head Chef Oversight**: A designated authority finalizes payments upon course completion
- **On-Chain Culinary Innovation**: All concepts, reviews, and feedback are transparently recorded

## Core Concepts

### Restaurant Concepts

A restaurant concept represents a complete culinary vision with the following properties:

- **Vision Statement**: Core concept and identity (min 15 characters)
- **Menu Philosophy**: Detailed culinary approach and offerings (min 40 characters)
- **Total Capital**: Maximum 1,200,000,000 microSTX
- **Course Count**: 1-8 menu courses for the launch
- **Status Lifecycle**: CONCEPT_PHASE → LAUNCHING → ESTABLISHED (or CANCELLED)

### Menu Courses

Each restaurant concept consists of individual courses that are:

- Crafted with specific budgets and detailed descriptions
- Launched sequentially from course 0 to n-1
- Documented with tasting feedback submissions
- Funded only after head chef finalization

### Patron Review Process

1. **Tasting Window**: 1,440 blocks (~15 days) for patrons to submit reviews
2. **Minimum Pledge**: 500 microSTX per review contribution
3. **Voting Power**: 1:1 ratio with pledge amount
4. **Majority Requirement**: 75% endorsement rate from participating patrons
5. **Pledge Reservation**: Tokens are locked in the contract during review

## Contract Functions

### Public Functions

#### `present-concept`
```clarity
(present-concept 
  (vision-statement (string-ascii 100))
  (menu-philosophy (string-ascii 500))
  (total-capital uint)
  (course-count uint))
```
Create a new restaurant concept proposal. Returns the restaurant ID.

**Requirements:**
- Vision statement ≥ 15 characters
- Menu philosophy ≥ 40 characters
- Total capital between 1 and 1,200,000,000 microSTX
- Course count between 1 and 8

**Example:**
```clarity
(present-concept
  "Farm-to-Table Nordic Fusion"
  "Seasonal menu celebrating Scandinavian culinary traditions reimagined through local ingredients. Focus on fermentation, preservation, and minimal waste practices."
  u80000000
  u5)
```

#### `craft-course`
```clarity
(craft-course
  (restaurant-id uint)
  (course-id uint)
  (course-budget uint)
  (course-description (string-ascii 200)))
```
Define specifications for a specific menu course. Only the founder chef can craft courses.

**Requirements:**
- Valid restaurant ID
- Course ID within restaurant's course count
- Course description ≥ 40 characters
- Called by founder chef

**Example:**
```clarity
(craft-course
  u1
  u0
  u15000000
  "Opening course: Smoked Arctic char with pickled root vegetables, rye crumble, and dill oil. Paired with house-fermented birch sap tonic.")
```

#### `submit-patron-review`
```clarity
(submit-patron-review
  (restaurant-id uint)
  (endorse bool)
  (pledge-amount uint))
```
Review a restaurant concept with STX pledge. Tokens are locked in the contract.

**Requirements:**
- Pledge amount ≥ 500 microSTX
- Tasting window still open
- Patron hasn't already reviewed this concept
- Valid restaurant ID

**Example:**
```clarity
(submit-patron-review
  u1      ;; restaurant-id
  true    ;; endorse
  u5000)  ;; pledge amount in microSTX
```

#### `share-tasting-feedback`
```clarity
(share-tasting-feedback
  (restaurant-id uint)
  (course-id uint)
  (feedback (string-ascii 200)))
```
Submit culinary feedback and course execution notes. Only founder chefs can share feedback for their restaurants.

**Requirements:**
- Valid restaurant and course IDs
- Course matches current launch phase
- Called by founder chef

**Example:**
```clarity
(share-tasting-feedback
  u1
  u0
  "Course debuted to 42 covers. Outstanding reception. Featured in Local Eats Magazine. Minor tweak: reduced salt in rye crumble based on patron feedback.")
```

#### `finalize-course-payment`
```clarity
(finalize-course-payment
  (restaurant-id uint)
  (course-id uint))
```
Release funding to founder chef upon course completion. Only the Head Chef can finalize payments.

**Requirements:**
- Valid restaurant and course IDs
- Called by Head Chef
- Transfers course budget from contract to founder chef
- Advances to next course or marks restaurant as ESTABLISHED

### Read-Only Functions

#### `get-restaurant`
Returns complete restaurant information including patron review tallies and current status.

#### `get-course`
Returns course details including budget, description, status, and tasting feedback.

#### `get-patron-pledge`
Returns a patron's review and pledge for a specific restaurant concept.

#### `get-restaurant-verdict`
Calculates the current verdict for a restaurant concept:
- **TASTING_ACTIVE**: Review period still in progress
- **LAUNCHED**: Passed majority with ≥75% endorsement
- **CANCELLED**: Failed to meet endorsement threshold

#### `get-restaurant-counter`
Returns the total number of restaurant concepts proposed.

#### `get-patron-wallet`
Returns patron's wallet information including total reserved pledges.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 900 | ERR_CHEF_ONLY | Action requires Head Chef or Founder Chef privileges |
| 901 | ERR_INVALID_RESTAURANT | Restaurant ID doesn't exist |
| 902 | ERR_DUPLICATE_PLEDGE | Patron already reviewed this concept |
| 903 | ERR_INSUFFICIENT_PLEDGE | Pledge below minimum requirement |
| 904 | ERR_TASTING_EXPIRED | Review window has closed |
| 905 | ERR_COURSE_INVALID | Course ID invalid or out of sequence |
| 906 | ERR_RESTAURANT_NOT_LAUNCHED | Restaurant not launched by community |
| 907 | ERR_INVALID_CAPITAL | Capital exceeds maximum or is zero |
| 908 | ERR_INVALID_COURSE_COUNT | Course count outside 1-8 range |
| 909 | ERR_INVALID_VISION | Vision statement too short |
| 910 | ERR_INVALID_MENU | Menu philosophy too short |
