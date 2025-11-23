# ERP DATABASE - COMPLETE IMPLEMENTATION PLAN

**Version:** 1.0
**Date:** November 22, 2025
**Database:** PostgreSQL 14+ (Supabase)
**Purpose:** Master execution plan for deploying all database changes
**Scope:** P0 Critical Fixes + P1 Core Features + P2 Enhancements + P3 Future Features

---

## 1. EXECUTIVE SUMMARY

### Project Overview

This implementation plan provides a comprehensive, step-by-step deployment strategy for completing the ERP database system for a coffee machine service and rental business. The plan addresses:

- **2 critical typos** blocking deployment (P0)
- **7 missing critical tables** blocking core features (P1)
- **4 missing triggers** for business logic automation (P1)
- **1 table modification** for Business Partner commission extension (P1)
- **6 missing views** for reporting and analytics (P2)
- **Enhancement features** for better cost tracking and valuation (P2)
- **Future production modules** for growth (P3)

### Total Scope

| Priority  | Category            | Count  | Estimated Hours         |
| --------- | ------------------- | ------ | ----------------------- |
| **P0**    | Critical Typos      | 2      | 0.01 hours (30 seconds) |
| **P1**    | Missing Tables      | 4      | 20 hours                |
| **P1**    | Table Modifications | 1      | 1 hour                  |
| **P1**    | Missing Triggers    | 4      | 4.75 hours              |
| **P1**    | Constraint Updates  | 1      | 0.25 hours              |
| **P1**    | View Updates        | 1      | 0.5 hours               |
| **P1**    | Missing Functions   | 2      | 1.5 hours               |
| **P1**    | Missing Views       | 2      | 1 hour                  |
| **P2**    | Enhancement Tables  | 1      | 6 hours                 |
| **P2**    | Table Enhancements  | 1      | 2 hours                 |
| **P2**    | Reporting Views     | 4      | 2 hours                 |
| **P3**    | Future Features     | 4      | 16 hours                |
| **TOTAL** | **All Items**       | **27** | **56.26 hours**         |

**Core Implementation (P0 + P1):** 30.25 hours
**With Enhancements (P0 + P1 + P2):** 40.25 hours
**Complete Implementation (P0 + P1 + P2 + P3):** 56.26 hours

### Critical Path Items

**DEPLOYMENT BLOCKERS (Must fix before ANY deployment):**

1. Fix typo in `01_erp_database_schema.sql` line 300: `REATE TABLE` → `CREATE TABLE`
2. Fix typo in `02_erp_database_schema.sql` line 571: `invoice_ststus` → `invoice_status`

**CORE FEATURE REQUIREMENTS (Must implement for MVP):**

1. `customer_payments` table - Track ALL customer payments across all transaction types
2. `stock_reservations` table - Prevent overselling inventory
3. `journal_entries` + `chart_of_accounts` - Accounting integration
4. BP Commission Extension - Enable commission for service orders and rental transactions
5. `purchase_order_discounts` table - Track supplier discounts

### Risk Assessment

| Risk                        | Probability | Impact | Mitigation                                            |
| --------------------------- | ----------- | ------ | ----------------------------------------------------- |
| **Data loss during ALTER**  | Low         | High   | Full database backup before deployment + staging test |
| **Performance degradation** | Medium      | Medium | Comprehensive indexing strategy + query optimization  |
| **Business logic bugs**     | Medium      | High   | Thorough trigger testing + edge case validation       |
| **Deployment downtime**     | Low         | Medium | Phased rollout + rollback scripts ready               |
| **Integration conflicts**   | Low         | High   | Dependency mapping + sequential deployment            |

---

## 2. BUSINESS DECISIONS RECORDED

### Decision 1: Commission Calculation Model

**User Decision:** Net sales with tiered rates (configurable, not hardcoded)

**Details:**

- **Base Calculation:** Commission calculated on **net sales amount** (after discounts, before tax)
- **Tiered Rates:** Commission percentage increases based on monthly sales volume:
  - Tier 1: Rp 0 - Rp 10,000,000 = 5%
  - Tier 2: Rp 10,000,001 - Rp 50,000,000 = 7%
  - Tier 3: Rp 50,000,001+ = 10%
- **Configurability:** Tiers stored in `commission_tiers` configuration table, not hardcoded
- **Application:** All 4 transaction types (sales_order, pos_transaction, service_order, rental_transaction)

**Impact on Implementation:**

- Create `commission_tiers` table for configurable rates
- Modify commission calculation triggers to lookup tier based on monthly sales
- Add cumulative sales tracking function for tier determination
- All commission triggers must use dynamic tier lookup, not static percentages

### Decision 2: Stock Reservation Expiry

**User Decision:** Variable expiry by transaction type (configurable) + manual release option

**Details:**

- **Variable Expiry:** Different transaction types have different reservation durations:
  - Sales Orders: 48 hours (B2C customers need quick turnaround)
  - Service Orders: 24 hours (parts needed same-day)
  - Rental Transactions: 72 hours (equipment booking window)
  - Production Orders: 168 hours (7 days for assembly)
- **Configurability:** Expiry durations stored in `reservation_config` table
- **Auto-Expire:** Scheduled job runs hourly to expire stale reservations
- **Manual Release:** Staff can manually release reservations before expiry
- **Notification:** Warning notification 6 hours before expiry

**Impact on Implementation:**

- Create `reservation_config` table for per-transaction-type expiry rules
- Add `expires_at` calculated field to `stock_reservations` (reserved_at + config duration)
- Create scheduled function `expire_stock_reservations()` for auto-expiry
- Add manual release API endpoint
- Create notification trigger 6 hours before expiry

### Decision 3: Invoice Workflow

**User Decision:** Hybrid approach (auto for POS/sales, manual for service orders)

**Details:**

- **Auto-Generate:**
  - POS Transactions: Auto-generate invoice on transaction completion (instant payment)
  - Sales Orders: Auto-generate on status = 'confirmed' (B2C walk-in customers)
- **Manual Generate:**
  - Service Orders: Manual trigger (need technician sign-off + customer approval)
  - Rental Transactions: Manual trigger (deposit + final billing workflow)
- **Override:** Admin can manually generate invoice for any transaction type
- **Numbering:** Auto-increment per day: `INV-20251122-0001`

**Impact on Implementation:**

- Add `auto_invoice_enabled` flag to transaction type configuration
- Create conditional invoice generation trigger (check config before auto-create)
- Create manual invoice generation function for service/rental
- Add admin override capability in UI layer
- Ensure invoice number sequence is atomic (prevent duplicates)

### Business Decisions Summary Impact

**New Tables Required:**

1. `commission_tiers` (configurable commission rates)
2. `reservation_config` (configurable expiry rules)
3. `transaction_type_config` (invoice automation settings)

**New Functions Required:**

1. `get_applicable_commission_tier(partner_id, sales_amount, period)` → Returns tier rate
2. `calculate_reservation_expiry(transaction_type, reserved_at)` → Returns expiry timestamp
3. `should_auto_generate_invoice(transaction_type)` → Returns boolean

**Trigger Modifications:**

- Commission triggers must call `get_applicable_commission_tier()` instead of using static rate
- Stock reservation triggers must call `calculate_reservation_expiry()` for `expires_at` field
- Invoice generation triggers must check `should_auto_generate_invoice()` before creating

---

## 3. IMPLEMENTATION STRATEGY - RECOMMENDED: PHASED ROLLOUT

**Approach:**

1. **Phase 0 (P0):** Fix typos → Deploy base schema → Verify (30 seconds)
2. **Phase 1 (P1):** Deploy critical features in sub-phases (30.25 hours)
   - 1A: Adjustments (rental BP fields, constraints) - 4 hours
   - 1B: Customer Payments - 4 hours
   - 1C: Stock Reservations - 6 hours
   - 1D: BP Commission Extension - 4.75 hours
   - 1E: Purchase Order Discounts - 2 hours
   - 1F: Accounting Integration - 8 hours
3. **Phase 2 (P2):** Deploy enhancements (10 hours)
4. **Phase 3 (P3):** Deploy future features (16 hours)

**Execution Timeline (assuming 8-hour workdays):**

- Phase 0: Immediate (30 seconds)
- Phase 1A-1F: 4 days (30.25 hours)
- Phase 2: 1.5 days (10 hours)
- Phase 3: 2 days (16 hours)
- **Total Development Time:** ~8 days

**Testing Timeline:**

- Phase 1 Testing: 1 day
- Phase 2 Testing: 0.5 days
- Phase 3 Testing: 0.5 days
- Integration Testing: 1 day
- **Total Testing Time:** 3 days

**Total Project Duration:** ~11 days (development + testing)

---

## 4. PHASE BREAKDOWN

### Phase 0: Critical Fixes (P0) - 30 seconds

**Objective:** Fix deployment-blocking typos and verify base schema deploys successfully.

**Tasks:**

1. Fix typo in `01_erp_database_schema.sql` line 300: `REATE TABLE` → `CREATE TABLE`
2. Fix typo in `02_erp_database_schema.sql` line 571: `invoice_ststus` → `invoice_status`
3. Deploy both schema files to staging database
4. Verify 73 tables created
5. Verify all triggers and views created

**Deliverables:**

- Clean SQL files (no syntax errors)
- 73 tables deployed
- All existing triggers functional

**Success Criteria:**

- All verification queries return expected counts
- No errors in deployment log

---

### Phase 1: Core Features (P1) - 30.25 hours

Detailed breakdown provided in GAP_ANALYSIS.md and ADJUSTMENTS_NEEDED.md.

**Sub-phases:**

- **Phase 1A:** Adjustments (4 hours)
- **Phase 1B:** Customer Payments (4 hours)
- **Phase 1C:** Stock Reservations (6 hours)
- **Phase 1D:** BP Commission Extension (4.75 hours)
- **Phase 1E:** Purchase Order Discounts (2 hours)
- **Phase 1F:** Accounting Integration (8 hours)

Refer to ADJUSTMENTS_NEEDED.md for complete SQL scripts for each phase.

---

### Phase 2: Enhancements (P2) - 10 hours

**Objective:** Add enhanced features for better inventory valuation and operational reporting.

Refer to GAP_ANALYSIS.md section on P2 enhancements.

---

### Phase 3: Future Features (P3) - 16 hours

**Objective:** Add production order management for manufacturing/assembly workflows.

Refer to GAP_ANALYSIS.md section on P3 future features.

---

## 5. CONFIGURABLE FEATURES IMPLEMENTATION

### 5.1. Tiered Commission Rates

**Implementation:**

- Configuration stored in `commission_tiers` table (not hardcoded)
- Function `get_applicable_commission_tier()` looks up correct tier based on monthly sales
- Commission triggers call function instead of using static percentage

**Example Configuration Changes:**

```sql
-- Add new tier
INSERT INTO commission_tiers (tier_name, tier_level, min_amount, max_amount, commission_rate)
VALUES ('Tier 4 - Platinum', 4, 100000001, NULL, 12.00);

-- Update existing tier rate
UPDATE commission_tiers
SET commission_rate = 6.00
WHERE tier_level = 1;
```

---

### 5.2. Variable Stock Reservation Expiry

**Implementation:**

- Configuration stored in `reservation_config` table
- Trigger calculates `expires_at` from config
- Scheduled function `expire_stock_reservations()` auto-expires

**Example Configuration Changes:**

```sql
-- Update expiry for sales orders (48 hours → 72 hours)
UPDATE reservation_config
SET expiry_hours = 72
WHERE transaction_type = 'sales_order';

-- Disable auto-release for specific type
UPDATE reservation_config
SET auto_release_enabled = false
WHERE transaction_type = 'production_order';
```

---

### 5.3. Hybrid Invoice Workflow

**Implementation:**

- Configuration in `transaction_type_config` table
- Trigger checks configuration before auto-generating invoice

**Example Configuration Changes:**

```sql
-- Enable auto-invoice for service orders
UPDATE transaction_type_config
SET auto_invoice_enabled = true, auto_invoice_on_status = 'completed'
WHERE transaction_type = 'service_order';
```

---

## 6. DEPENDENCY MAP

```
Phase 0: Typo Fixes (P0)
  ↓
  Deploy base schema (73 tables)
  ↓
  ├─→ Phase 1A: Adjustments (4h)
  │    ├─ rental_transactions BP fields
  │    ├─ partner_commissions constraint
  │    ├─ v_partner_commission_summary
  │    └─ inventory_items cost tracking
  │
  ├─→ Phase 1B: Customer Payments (4h)
  │    Depends on: Phase 1A (rental BP fields)
  │
  ├─→ Phase 1C: Stock Reservations (6h)
  │    No dependencies
  │
  ├─→ Phase 1D: BP Commission Extension (4.75h)
  │    Depends on: Phase 1A (rental BP fields, constraint)
  │
  ├─→ Phase 1E: Purchase Order Discounts (2h)
  │    No dependencies
  │
  └─→ Phase 1F: Accounting Integration (8h)
       Depends on: Phase 1B (customer_payments)

Phase 2: Enhancements (10h)
  Depends on: Phase 1A (inventory_items cost fields)

Phase 3: Future Features (16h)
  Depends on: Phase 1C (stock_reservations)
```

**Parallel Execution Opportunities:**

- Phase 1B, 1C, 1E can run in parallel (no cross-dependencies)
- Phase 1D must wait for Phase 1A
- Phase 1F must wait for Phase 1B

---

## 7. TESTING STRATEGY

### 7.1. Unit Tests

Test each table, trigger, view individually with sample data.

### 7.2. Integration Tests

Test cross-table workflows:

- Sales Order → Payment → Commission
- Stock Reservation → Fulfillment
- Commission Calculation with Tiers

### 7.3. Performance Tests

- Query performance benchmarks
- Index effectiveness verification
- View materialization considerations

---

## 8. RISK ASSESSMENT

| Risk                    | Probability | Impact | Mitigation                       |
| ----------------------- | ----------- | ------ | -------------------------------- |
| Data loss during ALTER  | Low         | High   | Full backup + staging test       |
| Performance degradation | Medium      | Medium | Indexing strategy + optimization |
| Business logic bugs     | Medium      | High   | Thorough testing + code review   |
| Deployment downtime     | Low         | Medium | Phased rollout + rollback ready  |

---

## 9. GO-LIVE CHECKLIST

### Pre-Deployment

- [ ] Fix TYPO 1 (01_erp_database_schema.sql line 300)
- [ ] Fix TYPO 2 (02_erp_database_schema.sql line 571)
- [ ] All unit tests passing
- [ ] All integration tests passing
- [ ] Full database backup completed
- [ ] Staging deployment successful
- [ ] Rollback scripts prepared
- [ ] Stakeholders notified

### During Deployment

- [ ] Execute Phase 0 (typos)
- [ ] Verify schema loads
- [ ] Execute Phase 1A-1F sequentially
- [ ] Verify each phase before proceeding
- [ ] Monitor for errors

### Post-Deployment

- [ ] Verify all tables created
- [ ] Verify all data intact
- [ ] Run test transactions
- [ ] Monitor performance
- [ ] Document any issues

---

## 10. SUCCESS CRITERIA

- [ ] All 73 existing tables + 7 new tables functioning
- [ ] BP commission works for all 4 transaction types
- [ ] Stock reservations prevent overselling
- [ ] Customer payments tracked across all transactions
- [ ] Accounting integration generates valid journal entries
- [ ] No performance degradation
- [ ] All business rules configurable (not hardcoded)

---

## 11. TIMELINE ESTIMATION

**Development:** 8 days (56 hours / 7 hours per day)
**Testing:** 3 days
**Staging Deployment:** 1 day
**Production Deployment:** 1 day
**Total:** ~2 weeks

---

## 12. RESOURCE REQUIREMENTS

- Database Administrator: 40 hours
- Backend Developer: 30 hours
- QA Tester: 24 hours
- Business Analyst: 10 hours

---

## 13. POST-IMPLEMENTATION TASKS

- Update application code to use new tables
- Train users on new features
- Monitor production for 1 week
- Document lessons learned
- Plan Phase 2 enhancements

---

**END OF IMPLEMENTATION PLAN**

_For detailed SQL scripts, refer to:_

- _ADJUSTMENTS_NEEDED.md - Complete deployment scripts_
- _GAP_ANALYSIS.md - Detailed gap identification_
- _CURRENT_STATE.md - Baseline database state_
