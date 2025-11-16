
;; E-commerce Platform Performance Optimization
;; Technical platform for speed improvement, conversion enhancement, UX refinement, and testing

(define-constant ERR-NOT-AUTHORIZED (err u101))
(define-constant ERR-STORE-NOT-FOUND (err u102))
(define-constant ERR-INVALID-METRIC (err u103))
(define-constant ERR-TEST-NOT-FOUND (err u104))

(define-data-var store-counter uint u0)
(define-data-var test-counter uint u0)
(define-data-var platform-admin principal tx-sender)

(define-map stores
  { store-id: uint }
  {
    store-name: (string-ascii 128),
    owner: principal,
    platform-tier: (string-ascii 32)
  }
)

(define-map performance-metrics
  { store-id: uint }
  {
    page-load-time: uint,
    conversion-rate: uint,
    bounce-rate: uint,
    cart-abandonment: uint,
    mobile-performance: uint
  }
)

(define-map ux-improvements
  { store-id: uint, improvement-id: uint }
  {
    category: (string-ascii 64),
    description: (string-ascii 256),
    impact-score: uint,
    implemented: bool
  }
)

(define-map ab-tests
  { test-id: uint }
  {
    store-id: uint,
    variant-a-name: (string-ascii 64),
    variant-b-name: (string-ascii 64),
    variant-a-conversions: uint,
    variant-b-conversions: uint,
    status: (string-ascii 32)
  }
)

(define-public (register-store (name (string-ascii 128)) (tier (string-ascii 32)))
  (let ((new-id (+ (var-get store-counter) u1)))
    (begin
      (map-set stores
        { store-id: new-id }
        {
          store-name: name,
          owner: tx-sender,
          platform-tier: tier
        }
      )
      (var-set store-counter new-id)
      (ok new-id)
    )
  )
)

(define-public (update-performance-metrics (store-id uint) (load-time uint) (conversion uint) (bounce uint) (abandonment uint) (mobile uint))
  (match (map-get? stores { store-id: store-id })
    store
    (if (is-eq (get owner store) tx-sender)
      (begin
        (map-set performance-metrics
          { store-id: store-id }
          {
            page-load-time: load-time,
            conversion-rate: conversion,
            bounce-rate: bounce,
            cart-abandonment: abandonment,
            mobile-performance: mobile
          }
        )
        (ok true)
      )
      ERR-NOT-AUTHORIZED
    )
    ERR-STORE-NOT-FOUND
  )
)

(define-public (suggest-ux-improvement (store-id uint) (improvement-id uint) (category (string-ascii 64)) (description (string-ascii 256)) (impact uint))
  (match (map-get? stores { store-id: store-id })
    store
    (if (is-eq (get owner store) tx-sender)
      (begin
        (map-set ux-improvements
          { store-id: store-id, improvement-id: improvement-id }
          {
            category: category,
            description: description,
            impact-score: impact,
            implemented: false
          }
        )
        (ok true)
      )
      ERR-NOT-AUTHORIZED
    )
    ERR-STORE-NOT-FOUND
  )
)

(define-public (mark-improvement-implemented (store-id uint) (improvement-id uint))
  (match (map-get? ux-improvements { store-id: store-id, improvement-id: improvement-id })
    improvement
    (begin
      (map-set ux-improvements
        { store-id: store-id, improvement-id: improvement-id }
        (merge improvement { implemented: true })
      )
      (ok true)
    )
    ERR-STORE-NOT-FOUND
  )
)

(define-public (create-ab-test (store-id uint) (variant-a (string-ascii 64)) (variant-b (string-ascii 64)))
  (match (map-get? stores { store-id: store-id })
    store
    (if (is-eq (get owner store) tx-sender)
      (let ((new-test-id (+ (var-get test-counter) u1)))
        (begin
          (map-set ab-tests
            { test-id: new-test-id }
            {
              store-id: store-id,
              variant-a-name: variant-a,
              variant-b-name: variant-b,
              variant-a-conversions: u0,
              variant-b-conversions: u0,
              status: "running"
            }
          )
          (var-set test-counter new-test-id)
          (ok new-test-id)
        )
      )
      ERR-NOT-AUTHORIZED
    )
    ERR-STORE-NOT-FOUND
  )
)

(define-public (record-test-result (test-id uint) (variant-a-conversions uint) (variant-b-conversions uint))
  (match (map-get? ab-tests { test-id: test-id })
    test
    (begin
      (map-set ab-tests
        { test-id: test-id }
        (merge test { 
          variant-a-conversions: variant-a-conversions,
          variant-b-conversions: variant-b-conversions,
          status: "completed"
        })
      )
      (ok true)
    )
    ERR-TEST-NOT-FOUND
  )
)

(define-read-only (get-store-info (store-id uint))
  (map-get? stores { store-id: store-id })
)

(define-read-only (get-performance-data (store-id uint))
  (map-get? performance-metrics { store-id: store-id })
)

(define-read-only (get-ux-improvement (store-id uint) (improvement-id uint))
  (map-get? ux-improvements { store-id: store-id, improvement-id: improvement-id })
)

(define-read-only (get-ab-test (test-id uint))
  (map-get? ab-tests { test-id: test-id })
)

(define-read-only (get-total-stores)
  (var-get store-counter)
)

(define-read-only (get-total-tests)
  (var-get test-counter)
)

