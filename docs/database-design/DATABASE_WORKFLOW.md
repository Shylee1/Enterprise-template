# ERP DATABASE IMPLEMENTATION - WORKFLOW TRACKING

**Project Name:** ERP Database Integration for Coffee Machine Service Business
**Start Date:** November 22, 2025
**Current Phase:** Integration Planning Complete → Ready for Phase 1 Implementation
**Database:** PostgreSQL 14+ (Supabase)
**Total Duration:** ~7-8 weeks (phased integration)
**Strategy:** Feature Addition (not replacement)

---

## 1. PROJECT OVERVIEW

### Business Context

**Business Model:** Coffee machine service & rental business (B2B/B2C hybrid)
**Core Operations:** Service orders, parts sales, equipment rental, POS transactions
**Unique Features:** Business Partner payment collection with monthly settlement workflow
**Integration Strategy:** ERP features added to existing Next.js app foundation

### Technical Stack

- **Database:** PostgreSQL 14+ with Supabase
- **Frontend:** Next.js + React
- **Current State:** 8 app tables (foundation) + 70 adapted ERP tables (to be integrated)
- **Deployment Target:** Current Supabase database (development/testing)

### Project Scope

| Component                   | Count | Status                                   |
| --------------------------- | ----- | ---------------------------------------- |
| **Current App Tables**      | 8     | ✅ In Use (Foundation)                   |
| **ERP Tables to Add**       | 70    | 📋 To Be Integrated                      |
| **ERP Tables to Skip**      | 3     | ❌ Duplicates (use app tables)           |
| **Tables to Extend**        | 8     | 📋 Add audit trails + warehouse features |
| **Critical Typos**          | 2     | ✅ Fixed (commit: 1cd032a)               |
| **Total After Integration** | 78    | 📋 Planned (8 current + 70 new)          |

**Total Integration Effort:** ~80 hours (7-8 weeks, phased rollout)
**Phase 1 (Foundation):** 10 hours
**Phases 2-6 (ERP Modules):** 60 hours
**Phase 7 (Testing):** 10 hours

---

## 2. CURRENT STATUS SUMMARY

### Overall Progress Dashboard

**Status:** 🟡 Integration Planning Complete → Ready for Phase 1

| Phase                      | Status         | Progress | Start Date   | Target Completion | GitHub Issue |
| -------------------------- | -------------- | -------- | ------------ | ----------------- | ------------ |
| **Planning**               | ✅ Complete    | 100%     | Nov 22, 2025 | Nov 22, 2025      | -            |
| **Phase 1 (Foundation)**   | 🟡 Ready       | 0%       | TBD          | TBD               | #23          |
| **Phase 2 (Master Data)**  | 🔴 Not Started | 0%       | TBD          | TBD               | #24          |
| **Phase 3 (Inventory)**    | 🔴 Not Started | 0%       | TBD          | TBD               | #25          |
| **Phase 4 (Stock Mgmt)**   | 🔴 Not Started | 0%       | TBD          | TBD               | #26          |
| **Phase 5 (Transactions)** | 🔴 Not Started | 0%       | TBD          | TBD               | #27          |
| **Phase 6 (BP & Rental)**  | 🔴 Not Started | 0%       | TBD          | TBD               | #28          |
| **Phase 7 (Testing)**      | 🔴 Not Started | 0%       | TBD          | TBD               | #29          |

**Overall Completion:** 0% (Integration planning done, implementation pending)

### Key Metrics

**Development Metrics:**

- Total Estimated Hours: ~80 hours
- Hours Completed: 0 hours
- Hours Remaining: ~80 hours
- Completion: 0%

**Timeline Metrics:**

- Planned Duration: 7-8 weeks (phased rollout)
- Current Sprint: Phase 1 - Foundation (ready to start)

---

## 3. COMPLETED TASKS LOG

### Integration Planning Phase - Completed November 22, 2025

**Date:** November 22, 2025
**Phase:** Integration Planning & Documentation
**Completed By:** AI Assistant + User

**Tasks Completed:**

- ✅ Read and analyzed 01_erp_database_schema.sql (4,726 lines, 40 tables)
- ✅ Read and analyzed 02_erp_database_schema.sql (8,932 lines, 33 tables)
- ✅ Read and analyzed current Prisma schema (8 app tables)
- ✅ Created UNDERSTANDING.md (ERP database architecture analysis)
- ✅ Created CURRENT_STATE.md (baseline: 73 ERP tables, 85 functions, 92 triggers, 50 views)
- ✅ Created GAP_ANALYSIS.md (27 gaps identified across P0/P1/P2/P3)
- ✅ Created ADJUSTMENTS_NEEDED.md (original deployment scripts - superseded)
- ✅ Created IMPLEMENTATION_PLAN.md (original plan - superseded)
- ✅ **Created ERP_INTEGRATION_PLAN.md (78-page integration strategy)**
- ✅ Confirmed business decisions with user
- ✅ Fixed 2 critical SQL typos (commit: 1cd032a)
- ✅ Closed old Issue #14 (staging deployment - no longer applicable)
- ✅ Created new Issues #23-#29 (integration-focused)

**Business Decisions Finalized:**

**Decision #1: Commission Calculation Model**

- **Chosen:** Net sales with tiered rates (configurable)
- **Details:**
  - Tier 1: Rp 0 - Rp 10M = 5%
  - Tier 2: Rp 10M - Rp 50M = 7%
  - Tier 3: Rp 50M+ = 10%

**Decision #2: Stock Reservation Expiry**

- **Chosen:** Variable by transaction type (configurable) + manual release
- **Details:**
  - Sales Orders: 48 hours
  - Service Orders: 24 hours
  - Rental Transactions: 72 hours
  - Production Orders: 168 hours

**Decision #3: Invoice Workflow**

- **Chosen:** Hybrid (auto for POS/sales, manual for service/rental)
- **Details:**
  - Auto: POS transactions, confirmed sales orders
  - Manual: Service orders, rental transactions

**Notes:** Planning phase complete. Ready to begin Phase 0 deployment.

---

## 4. DECISIONS LOG

### Decision #1: Commission Calculation Model

- **Date:** November 22, 2025
- **Decision:** Net sales with tiered rates (configurable, not hardcoded)
- **Rationale:** More flexible than flat rate, incentivizes higher sales, configurable for future changes
- **Impact:** Requires commission_tiers table + get_applicable_commission_tier() function
- **Decided By:** User
- **Implementation Status:** 📋 Planned for Phase 1D

### Decision #2: Stock Reservation Expiry

- **Date:** November 22, 2025
- **Decision:** Variable expiry by transaction type (configurable) + manual release option
- **Rationale:** Different transactions have different urgency
- **Impact:** Requires reservation_config table + expire_stock_reservations() function
- **Decided By:** User
- **Implementation Status:** 📋 Planned for Phase 1C

### Decision #3: Invoice Workflow

- **Date:** November 22, 2025
- **Decision:** Hybrid approach (auto for POS/sales, manual for service orders)
- **Rationale:** POS needs instant invoicing, service orders need approval workflow
- **Impact:** Requires transaction_type_config table + conditional triggers
- **Decided By:** User
- **Implementation Status:** 📋 Planned for Phase 1B

---

## 5. INTEGRATION STRATEGY (NEW APPROACH)

### Key Integration Decisions

**User Clarification (November 22, 2025):**

- ✅ Current database is **Development/Testing** (safe to modify)
- ✅ Current app tables are **FOUNDATION** (keep all)
- ✅ ERP schema should **ADAPT** to existing foundation
- ✅ Warehouse → Branch mapping (1:1 with extensions)
- ✅ Add audit trails to ALL tables (ERP standard)

### Tables to KEEP (Current App - 8 tables)

1. `users` - Supabase auth (no changes)
2. `profiles` - User data (**extend:** address, lastLogin, audit columns)
3. `branches` - Org hierarchy (**extend:** warehouseType, hasInventory, audit columns)
4. `roles` - Advanced RBAC (keep as-is, add audit columns)
5. `permissions` - Permission matrix (**extend:** ERP resources, add audit columns)
6. `user_roles` - Junction table (add audit columns)
7. `role_permissions` - Junction table (add audit columns)
8. `audit_logs` - Centralized audit (keep as-is)

### Tables to SKIP (ERP Duplicates - 3 tables)

1. ~~`user_profiles`~~ → Use existing `profiles` instead
2. ~~`warehouses`~~ → Use existing `branches` with warehouseType field
3. ~~`roles`~~ → Current RBAC system is superior

### Tables to ADD (Adapted ERP - 70 tables)

**All with adaptations:**

- All `warehouse_id` FKs → `branchId` (reference branches.id)
- All `user_profile_id` FKs → `profileId` (reference profiles.id)
- All tables include audit trail columns (createdBy, updatedBy, deletedBy, deletedAt)

**Total After Integration:** 78 tables (8 current + 70 new)

### Audit Trail Pattern (User Requested)

**Add to ALL tables:**

```sql
createdBy UUID REFERENCES profiles(id),
updatedBy UUID REFERENCES profiles(id),
deletedBy UUID REFERENCES profiles(id),
createdAt TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
updatedAt TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
deletedAt TIMESTAMPTZ  -- Soft delete
```

---

## 6. NEXT STEPS

### Immediate Actions (This Week)

**Priority 1 - Begin Phase 1 (Issue #23):**

1. **Extend Prisma Schema:**
   - Add audit trail columns to all existing tables
   - Add address, lastLogin to profiles
   - Add warehouseType, hasInventory to branches
   - Generate migrations

2. **Update Application Code:**
   - Implement soft delete pattern
   - Add createdBy/updatedBy tracking
   - Filter deletedAt in all queries

3. **Extend Permissions:**
   - Add ERP module resources (inventory, sales, service, etc.)

### Upcoming Milestones

**Week 1-2: Phase 1 - Foundation** (Issue #23)

- [ ] Extend existing tables with audit trails
- [ ] Update application code for soft delete
- [ ] Add ERP permissions
- [ ] Test existing features still work

**Week 3: Phase 2 - Master Data** (Issue #24)

- [ ] Add customer, employee, supplier, BP tables
- [ ] Seed master data

**Week 4: Phase 3 - Inventory** (Issue #25)

- [ ] Add inventory module (20 tables)
- [ ] Enable inventory on HQ branch

**Week 5: Phase 4 - Stock Management** (Issue #26)

- [ ] Add stock movement tables
- [ ] Test inter-branch transfers

**Week 6-7: Phase 5 - Transactions** (Issue #27)

- [ ] Add purchase, sales, POS, service modules

**Week 8: Phase 6 - BP & Rental** (Issue #28)

- [ ] Add commission and rental modules
- [ ] **USER CRITICAL:** BP commission for ALL 4 transaction types

**Week 9: Phase 7 - Testing** (Issue #29)

- [ ] Integration testing
- [ ] Performance optimization
- [ ] User acceptance testing

**Production Go-Live:**

- [ ] **Target:** End of Phase 7 (TBD based on start date)

---

## 7. DOCUMENTATION

**Integration Planning Documents:**

- **ERP_INTEGRATION_PLAN.md** - **MASTER DOCUMENT** (78 pages, comprehensive strategy)
- **UNDERSTANDING.md** - ERP database architecture analysis
- **CURRENT_STATE.md** - Baseline inventory (73 ERP tables, 85 functions, 92 triggers, 50 views)
- **GAP_ANALYSIS.md** - Gap identification (27 items across P0-P3)
- **ADJUSTMENTS_NEEDED.md** - Original deployment scripts (superseded by integration plan)
- **IMPLEMENTATION_PLAN.md** - Original execution plan (superseded by integration plan)
- **DATABASE_WORKFLOW.md** - This document (workflow tracking)

**SQL Files:**

- `01_erp_database_schema.sql` - Master data & inventory (4,726 lines, 40 tables)
- `02_erp_database_schema.sql` - Transactions & operations (8,932 lines, 33 tables)

**Location:** `docs/database-design/`

---

## 7. RISK REGISTER

| Risk ID | Risk                    | Probability | Impact | Mitigation                 |
| ------- | ----------------------- | ----------- | ------ | -------------------------- |
| R001    | Data loss during ALTER  | Low         | High   | Full backup + staging test |
| R002    | Performance degradation | Medium      | Medium | Indexing + optimization    |
| R003    | Business logic bugs     | Medium      | High   | Thorough testing           |
| R004    | Deployment downtime     | Low         | Medium | Phased rollout             |

---

**Last Updated:** November 22, 2025
**Document Version:** 2.0 (Updated for Integration Strategy)
**Project Status:** Integration Planning Complete → Phase 1 Ready to Start
**Next Review Date:** After Phase 1 completion

---

**For detailed integration instructions, refer to:**

- **ERP_INTEGRATION_PLAN.md** - **MASTER INTEGRATION PLAN** (78 pages)
- UNDERSTANDING.md - ERP architecture analysis
- GAP_ANALYSIS.md - Gap identification

**GitHub Issues:**

- Issue #23: Phase 1 - Extend Foundation Tables
- Issues #24-#29: Phases 2-7 (ERP modules + testing)
