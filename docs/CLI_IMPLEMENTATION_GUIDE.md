# TRANSFER DOC

## **📦 CLAUDE CLI - IMPLEMENTATION CONTEXT DOCUMENT**

# ERP COFFEE SERVICE - DATABASE IMPLEMENTATION GUIDE

## For Claude CLI Session

---

## 🎯 PROJECT OVERVIEW

**Business:** Coffee machine service & rental business
**Model:** Hybrid B2B/B2C (majority individual customers)
**Payment Flow:** Cash-basis with DP+Pelunasan workflow
**Unique:** Business Partners collect payments, monthly settlement to workshop

**Tech Stack:**

- Database: PostgreSQL + Supabase
- Frontend: Next.js + React (existing: auth + multi-branch only)
- Current State: Database design complete, ready for implementation

---

## 📁 CRITICAL FILES TO READ FIRST

**INSTRUCTION:** Read these files IN ORDER before any discussion:

```bash
# 1. Master Data & Inventory (Foundation)
/docs/database-design/01_erp_database_schema.sql
# Contains: 49 tables, ~4,728 lines
# Key modules: Users, Customers, Suppliers, Inventory, Machines, Stock Management

# 2. Transactions & Operations (Business Logic)
/docs/database-design/02_erp_database_schema.sql
# Contains: 41 tables, ~6,656 lines
# Key modules: Purchase, Sales, POS, Service Orders, Rental, Partners

# 3. Complete Architecture Documentation
/docs/database-design/README_DATABASE_ARCHITECTURE.md
# Contains: Full system overview, workflows, design principles

```

**AFTER READING:** Confirm understanding with summary of:

- Total tables count
- Main modules identified
- Critical business workflows
- Current implementation status

---

## ⚠️ CRITICAL BUSINESS LOGIC

### **SERVICE ORDERS MODULE** ⭐ PRIMARY REFERENCE

**This is the MOST COMPLEX and CRITICAL module - study it deeply**

**Location:** File 02, lines ~700-5900

**Key Components:**

```sql
service_orders (header)
├── service_order_items (spareparts used)
├── service_order_services (labor/services)
├── service_internal_costs (technician work tracking)
├── service_external_costs (vendor services: calibration, testing)
├── warranty_claims (warranty tracking)
├── problem_categories (diagnostic)
├── internal_cost_catalog (technician rates)
└── external_service_catalog (vendor service templates)

```

**Workflow States:**

```
draft → confirmed → assigned → diagnostic → in_progress
    → on_hold (quotation/parts waiting)
    → completed → invoiced → paid
    → cancelled (any point)

```

**Cost Allocation Logic:**

```
Total Service Cost:
├── Parts Cost (inventory items)
│   ├── Purchase cost (from inventory_items.average_cost)
│   ├── Customer charge (markup applied)
│   └── Billing allocation (full/partial/warranty/goodwill)
│
├── Service Cost (labor from catalog)
│   ├── Internal cost (technician compensation)
│   ├── Customer charge (service rate)
│   └── Billing allocation
│
├── Internal Costs (per-service technician work)
│   ├── Employee share (technician gets %)
│   ├── Company retention (company keeps %)
│   └── Billing allocation
│
├── External Costs (vendor services)
│   ├── Vendor invoice amount
│   ├── Markup percentage
│   ├── Customer charge (vendor + markup)
│   └── Vendor payment tracking
│
└── Additional
    ├── Shipping
    ├── Tax
    ├── Discount
    └── Commission (if via partner)

```

**Billing Scenarios:**

1. **Full Billing:** Customer pays 100%
2. **Partial Billing:** Customer pays X%, company absorbs (100-X)%
3. **Warranty:** Company pays 100% (customer free)
4. **Goodwill:** Company pays 100% (customer retention)
5. **Rework:** Company pays 100% (technician error)

**CRITICAL:** All triggers auto-calculate totals, update parent tables

---

### **BUSINESS PARTNER PAYMENT COLLECTION**

**Critical Flow to Understand:**

```
Customer brings machine
    → Business Partner (drop point)
    → Workshop (repair)
    → Back to Business Partner
    → Customer picks up + PAYS Business Partner
    → Monthly settlement: BP pays Workshop

```

**Key Tables:**

```sql
business_partners
├── can_collect_payment: BOOLEAN
├── commission_percentage: NUMERIC

customer_payment_collections (NEW - to be created)
├── collected_by_partner_id
├── customer_id
├── reference: service_order/sales_order
├── collected_amount
├── settlement_status: pending → settled
├── partner_invoice_id (when billed to BP)
└── partner_payment_id (when BP pays workshop)

partner_invoices (existing - needs enhancement)
├── invoice_type: commission | payment_collection | mixed
├── total_collections_amount
└── net_collections_payable (collections - commission)

```

**Settlement Calculation:**

```
Monthly Invoice to BP:
= Total Customer Payments Collected by BP
- BP Commission (% of total)
= Net Payable to BP (workshop owes BP)

```

---

## 📊 CURRENT IMPLEMENTATION STATUS

### ✅ COMPLETED MODULES (90 tables total)

**File 01: Master Data (49 tables)**

- [x] User Management (user_profiles, employees, roles)
- [x] CRM (customers, customer_contacts, customer_machines)
- [x] Suppliers (suppliers, supplier_contacts, supplier_categories)
- [x] Inventory (items, inventory_items, variations, price_levels)
- [x] Warehouses (warehouses, shelf_locations)
- [x] Machine Catalog (machine_categories, machine_catalog)
- [x] Stock Management (stock_movements, stock_adjustments, stock_opname)
- [x] Stock Alerts (automated low stock warnings)
- [x] Units & Categories (master data)
- [x] Assets & Expenses (basic tracking)

**File 02: Transactions (41 tables)**

- [x] Purchase Orders (full workflow with cost allocation)
- [x] Sales Orders (multi-channel with commissions)
- [x] POS (cashier shifts, transactions, payments)
- [x] **Service Orders (COMPLETE - most complex)**
- [x] Rental (4 enhanced tables: schemes, packages, damage charges, items)
- [x] Partner Management (commissions, invoices, payments)
- [x] Production (basic: item_packages, production_batches)

### 🚧 PENDING IMPLEMENTATION

**Phase 1: Payment & Invoicing (Priority)**

- [ ] customer_invoices (separate from transactions)
- [ ] customer_invoice_items
- [ ] payment_methods (master data)
- [ ] bank_accounts (company accounts)
- [ ] payments (universal payment tracking)
- [ ] customer_payment_collections (BP payment flow)
- [ ] stock_reservations (prevent overselling)

**Phase 2: Enhancements**

- [ ] ALTER inventory_items (add average_cost, last_purchase_cost)
- [ ] ALTER partner_invoices (add collection fields)
- [ ] ALTER partner_invoice_items (add collection_id)

**Phase 3: Integration**

- [ ] Invoice generation triggers
- [ ] Payment processing triggers
- [ ] Stock reservation triggers
- [ ] Inventory costing triggers

**Phase 4: Reporting (7 view groups)**

- [ ] Cash flow views (Priority #1)
- [ ] Revenue analysis views (Priority #2)
- [ ] Expense tracking views (Priority #3)
- [ ] Profit margin views (Priority #4)
- [ ] Inventory reports (Priority #5)
- [ ] Operational metrics (Priority #6)
- [ ] Customer analytics (Priority #7)

---

## 🎯 DESIGN DECISIONS (FINALIZED)

### **Invoice Architecture**

✅ Separate invoice table (NOT transaction = invoice)
✅ Invoice numbering: `INV-YYYYMMDD-XXXX`
✅ Generate customer invoice (transparency)
✅ Generate partner invoice (BP billing)
✅ Due date: invoice_date + payment_term_days

### **Payment System**

✅ Universal payments table (polymorphic)
✅ Payment methods: Cash, Transfer (BCA/Mandiri/BRI), EDC, E-wallet (QRIS/GoPay/OVO)
✅ Manual input (no photo upload yet, use JSONB for future)
✅ Auto-verify (no approval workflow initially)

### **Payment Terms**

✅ Majority: Net 0 (COD)
✅ Some: DP + Pelunasan workflow
✅ B2B: Net 7 / Net 30 (minimal usage)
✅ No credit limit enforcement (future expansion)

### **Stock Management**

✅ Reservations: Manual release with warning
✅ Expiry: Configurable via backend (not hardcoded)
✅ Valuation: Moving average cost (not FIFO)

### **Reporting**

✅ Cash-basis accounting (not double-entry)
✅ Export: CSV/Excel (no specific accounting software)
✅ Priority: Cash flow → Revenue → Expense → Profit → Inventory → Ops → Customer

### **Currency & Location**

✅ Rupiah only (no multi-currency)
✅ Single company (multi-branch via warehouses)
✅ Offline only (no e-commerce)

---

## ⚠️ PENDING DECISIONS (MUST DISCUSS FIRST)

### **1. Commission Calculation Model**

**Context:** BP earns commission for referrals + collects payments

**Options:**

```
A. Gross Collection (Simplest)
   Customer pays: Rp 1,000,000
   Commission 5%: Rp 50,000
   BP keeps: Rp 50,000
   BP pays workshop: Rp 950,000

B. Net After Costs
   Customer pays: Rp 1,000,000
   Service cost: Rp 600,000
   Profit: Rp 400,000
   Commission 10% of profit: Rp 40,000
   BP pays workshop: Rp 960,000

C. Tiered (Volume-based)
   < Rp 10M/month: 5%
   Rp 10-50M: 7%
   > Rp 50M: 10%

```

**QUESTION:** Which model? Or combination/other?

---

### **2. Stock Reservation Expiry**

**Context:** When SO/Service confirmed → reserve stock → prevent overselling

**QUESTION:**

- Expiry duration? (7 days, 14 days, 30 days?)
- Auto-release or manual with notification?
- Grace period before warning?

---

### **3. Invoice Workflow**

**Context:** Service completed → generate invoice

**QUESTION:**

- Auto-generate on status = 'completed'? Or manual trigger?
- Send to customer? (email, WhatsApp, print?)
- If payment via BP: Show BP name in payment instructions?

---

## 📐 DATABASE STANDARDS (STRICT COMPLIANCE)

### **Naming Conventions**

```sql
-- Tables: snake_case, plural
customers, service_orders, stock_movements

-- Columns: snake_case
customer_id, created_at, total_amount

-- Indexes: idx_{table}_{column}
idx_customers_deleted_at
idx_service_orders_status

-- Views: v_{descriptive_name}
v_service_order_summary
v_cash_flow_daily

-- Functions: {action}_{entity}
calculate_average_cost()
generate_invoice_number()

-- Triggers: trg_{table}_{action}
trg_service_orders_calculate_totals
trg_payments_update_invoice_status

-- ENUMs: {context}_type/status
payment_method_type, invoice_status

```

### **Mandatory Audit Trail (ALL tables)**

```sql
created_by_user_id UUID REFERENCES user_profiles(id),
created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
updated_by_user_id UUID REFERENCES user_profiles(id),
updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
deleted_by_user_id UUID REFERENCES user_profiles(id),
deleted_at TIMESTAMPTZ

```

### **Mandatory Soft Delete Index**

```sql
CREATE INDEX idx_{table}_deleted_at ON {table}(deleted_at)
WHERE deleted_at IS NULL;

```

### **Polymorphic Pattern**

```sql
reference_type VARCHAR(50)  -- 'sales_order', 'service_order', etc
reference_id UUID
reference_number VARCHAR    -- Human-readable

```

### **Auto-numbering Pattern**

```sql
-- Format: {PREFIX}-YYYYMMDD-XXXX
-- Examples:
'INV-20250120-0001'  -- Invoice
'PAY-20250120-0001'  -- Payment
'COL-20250120-0001'  -- Collection
'RSV-20250120-0001'  -- Reservation
'SVC-20250120-0001'  -- Service Order
'SO-20250120-0001'   -- Sales Order

```

---

## 🔧 CLAUDE CLI EXECUTION STRATEGY

### **TASK 1: UNDERSTANDING & VALIDATION**

**Commands:**

```bash
1. "Read all 3 files and create UNDERSTANDING.md with:
   - Total tables breakdown by module
   - Critical workflows identified
   - Cross-file dependencies mapped
   - Potential issues/conflicts spotted"

2. "Compare current schema with pending implementation plan,
   create GAP_ANALYSIS.md listing:
   - What's missing for complete Payment & Invoicing
   - Which existing tables need enhancement
   - Integration points with existing modules"

```

**Expected Output:**

- `UNDERSTANDING.md` (comprehensive summary)
- `GAP_ANALYSIS.md` (implementation roadmap)

---

### **TASK 2: CURRENT STATE DOCUMENTATION**

**Commands:**

```bash
"Create CURRENT_STATE.md documenting:
1. Existing table inventory (90 tables)
2. Implemented triggers (list all)
3. Existing views (list all)
4. Existing functions (list all)
5. Seed data provided
6. Known limitations/TODO items"

```

**Expected Output:**

- `CURRENT_STATE.md` (baseline documentation)

---

### **TASK 3: ADJUSTMENT PLANNING**

**Commands:**

```bash
"Create ADJUSTMENTS_NEEDED.md listing:
1. Tables requiring ALTER statements
   - inventory_items (costing fields)
   - partner_invoices (collection fields)
   - partner_invoice_items (collection_id)
   - customers (credit fields - future)

2. Missing constraints/indexes to add
3. View updates needed
4. Trigger modifications required
5. Function enhancements needed"

```

**Expected Output:**

- `ADJUSTMENTS_NEEDED.md` (modification checklist)

---

### **TASK 4: IMPLEMENTATION PLANNING**

**Strategy Options:**

### **OPTION A: All Tables First, Then Code**

```
Phase 1: Database Complete (all SQL)
├── Create all new tables
├── ALTER existing tables
├── Create all triggers
├── Create all views
└── Test in PostgreSQL

Phase 2: Backend API (Next.js)
├── Prisma schema generation
├── API routes per module
└── Business logic implementation

Phase 3: Frontend (React)
├── UI components
└── Feature implementation

```

**Pros:** Database fully ready, API can be built systematically
**Cons:** Long wait before testing end-to-end, high upfront effort

---

### **OPTION B: Module-by-Module (RECOMMENDED)**

```
Module 1: Payment Foundation
├── SQL: payment_methods, bank_accounts
├── Import to Supabase
├── API: GET /payment-methods, GET /bank-accounts
├── UI: Payment method selector, bank account display
├── Test: Complete payment method flow
└── COMMIT & DEPLOY

Module 2: Invoicing Core
├── SQL: customer_invoices, customer_invoice_items
├── Triggers: Invoice generation from Service Orders
├── Import to Supabase
├── API: POST /invoices, GET /invoices/:id
├── UI: Invoice display, invoice list
├── Test: Create invoice from completed service
└── COMMIT & DEPLOY

Module 3: Payment Processing
├── SQL: payments, customer_payment_collections
├── Triggers: Update invoice on payment
├── Import to Supabase
├── API: POST /payments, GET /payments
├── UI: Payment form, payment history
├── Test: DP + Pelunasan workflow
└── COMMIT & DEPLOY

Module 4: Stock Reservations
├── SQL: stock_reservations
├── Triggers: Auto-reserve on confirm
├── Import to Supabase
├── API: GET /reservations, POST /release
├── UI: Reservation status, available stock
├── Test: Prevent overselling
└── COMMIT & DEPLOY

Module 5: Reporting
├── SQL: All 7 view groups
├── Import to Supabase
├── API: GET /reports/cash-flow, etc
├── UI: Dashboard, report pages
├── Test: Data accuracy
└── COMMIT & DEPLOY

```

**Pros:** Incremental value, testable at each step, lower risk
**Cons:** More context switching, need careful dependency management

---

### **OPTION C: Hybrid (Best for CLI)**

```
Sprint 1: Foundation (SQL Only)
├── All ENUMs
├── All master tables (payment_methods, bank_accounts)
├── Seed data
└── Import to Supabase → TEST

Sprint 2: Core Tables (SQL + Minimal API)
├── customer_invoices + items
├── payments
├── customer_payment_collections
├── Basic triggers
├── Import to Supabase
├── API: CRUD endpoints only (no business logic yet)
└── Test with Postman → COMMIT

Sprint 3: Business Logic (Triggers + Functions)
├── Invoice generation triggers
├── Payment processing triggers
├── Stock reservation logic
├── Import to Supabase
└── Test workflows → COMMIT

Sprint 4: Reporting (Views + UI)
├── All 7 view groups
├── Import to Supabase
├── API: Report endpoints
├── UI: Dashboard
└── Test & Deploy

Sprint 5: Enhancements (Iterative)
├── Costing calculation
├── Partner settlement automation
├── Advanced features

```

**Pros:** Balance between foundation and incremental delivery
**Cons:** Requires discipline in sprint scoping

---

**QUESTION:** Which strategy fits your workflow best?

---

### **TASK 5: TOKEN ESTIMATION**

**Based on rental tables benchmark:**

```
Single table (full):
├── Table definition: ~500 tokens
├── Indexes: ~200 tokens
├── Triggers (2-3): ~800 tokens
├── Functions (1-2): ~600 tokens
├── Views (2-3): ~1,000 tokens
├── Seed data: ~300 tokens
├── Usage examples: ~400 tokens
└── Total: ~3,800 tokens/table

Payment & Invoicing Module:
├── 7 new tables × 3,800: ~26,600 tokens
├── 3 ALTER tables: ~2,000 tokens
├── 10 triggers: ~5,000 tokens
├── 15 functions: ~9,000 tokens
├── 25 views: ~25,000 tokens
└── Total: ~67,600 tokens

Safety margin: 80,000 tokens

```

**Strategy to Avoid Truncation:**

1. Generate files **one at a time**
2. Use **Plan Mode** for complex logic
3. Use **Edit Mode** for file modifications
4. Save frequently to disk
5. Reset conversation after every 5-6 files

---

## 📋 WORKFLOW DOCUMENTATION

### **GitHub Integration**

**Repo Structure: (adjust this to match existing project structure)**

```
nextjs_repairshop(Next.js project - existing)/
├── .github/
│   └── workflows/
│       ├── database-migration.yml
│       └── documentation-sync.yml
└── docs/
    ├── database-design/
    │   ├── schema/
    │   │   ├── 01_master_data.sql
    │   │   ├── 02_transactions.sql
    │   │   ├── 03_payment_invoicing.sql  ← NEW
    │   │   └── 04_reporting_views.sql     ← NEW
    │   ├── migrations/
    │   │   ├── v1_initial.sql
    │   │   └── v2_payment_system.sql      ← NEW
    │   ├── README_DATABASE_ARCHITECTURE.md
    │   ├── UNDERSTANDING.md               ← GENERATE
    │   ├── CURRENT_STATE.md               ← GENERATE
    │   ├── GAP_ANALYSIS.md                ← GENERATE
    │   ├── ADJUSTMENTS_NEEDED.md          ← GENERATE
    │   └── IMPLEMENTATION_PLAN.md         ← GENERATE
    └── WORKFLOW.md                             ← TRACK PROGRESS

```

---

### **CREATE NEW OR MERGE EXISTING WORKFLOW.md Template**

```markdown
# ERP Implementation Workflow

## Current Sprint: Payment & Invoicing System

### Status: In Progress

**Started:** 2025-01-20
**Target Completion:** TBD
**Responsible:** MasAwi + Claude CLI

---

## Phase 1: Understanding & Planning ⏳

- [ ] Read all database files (01, 02, README)
- [ ] Create UNDERSTANDING.md
- [ ] Create CURRENT_STATE.md
- [ ] Create GAP_ANALYSIS.md
- [ ] Create ADJUSTMENTS_NEEDED.md
- [ ] Finalize commission calculation model
- [ ] Finalize stock reservation expiry rules
- [ ] Choose execution strategy (A/B/C)
- [ ] Create IMPLEMENTATION_PLAN.md

**Issues/Blockers:**

- None

**Notes:**

- Commission model: Pending user decision
- Strategy: Leaning towards Option C (Hybrid)

---

## Phase 2: Foundation (SQL) 🔄

### Module: Master Data

- [ ] payment_methods.sql (with seed data)
- [ ] bank_accounts.sql
- [ ] Import to Supabase
- [ ] Test: Query payment methods

**Status:** Not started
**Estimated tokens:** ~8,000
**Files created:** 0/2

---

## Phase 3: Core Tables 📝

### Module: Invoicing

- [ ] customer_invoices.sql
- [ ] customer_invoice_items.sql
- [ ] Import to Supabase
- [ ] Test: Create invoice manually

### Module: Payments

- [ ] payments.sql
- [ ] customer_payment_collections.sql
- [ ] Import to Supabase
- [ ] Test: Record payment

**Status:** Not started
**Estimated tokens:** ~15,000
**Files created:** 0/4

---

## Phase 4: Integration Logic 🔗

- [ ] invoice_generation_triggers.sql
- [ ] payment_processing_triggers.sql
- [ ] Test: Auto-generate invoice from Service Order
- [ ] Test: Payment updates invoice status

**Status:** Not started
**Estimated tokens:** ~10,000

---

## Phase 5: Reporting Views 📊

- [ ] cash_flow_views.sql (Priority #1)
- [ ] revenue_analysis_views.sql (Priority #2)
- [ ] expense_tracking_views.sql (Priority #3)
- [ ] profit_margin_views.sql (Priority #4)
- [ ] inventory_reports_views.sql (Priority #5)

**Status:** Not started
**Estimated tokens:** ~25,000
**Files created:** 0/7

---

## Testing Checklist

### Database Tests

- [ ] All tables created successfully
- [ ] All constraints working
- [ ] All triggers firing correctly
- [ ] All views returning data
- [ ] Foreign keys valid

### Workflow Tests

- [ ] Service Order → Invoice generation
- [ ] Invoice → Payment (DP)
- [ ] Invoice → Payment (Pelunasan)
- [ ] BP Collection → Partner Invoice
- [ ] Stock reservation → Fulfillment
- [ ] Average cost calculation

### Reporting Tests

- [ ] Cash flow report accurate
- [ ] Revenue by channel correct
- [ ] Profit margins calculated properly

---

## Issues Log

### Issue #1: Commission Calculation

**Status:** Open
**Priority:** High
**Description:** Need to decide commission model (Gross/Net/Tiered)
**Assigned to:** User decision
**Created:** 2025-01-20

---

## Decisions Log

### Decision #1: Separate Invoice Table

**Date:** 2025-01-20
**Decision:** Create customer_invoices separate from transactions
**Rationale:** Scalability for B2B, flexibility for complex scenarios

### Decision #2: Payment Methods

**Date:** 2025-01-20
**Decision:** Support Cash, Transfer, EDC, E-wallet
**Rationale:** Cover all common payment types in Indonesia

---

## Next Actions

1. User: Decide commission model
2. Claude: Generate UNDERSTANDING.md
3. Claude: Generate implementation files
4. User: Review & approve
5. User: Import to Supabase
6. Both: Test workflows

---

**Last Updated:** 2025-01-20 by Claude CLI
```

---

## 🎯 EXECUTION INSTRUCTIONS

### **Step 1: Initial Setup**

```bash
# Confirm file locations
"List all files in /docs/database-design/"

# Read core files
"Read /docs/database-design/01_erp_database_schema.sql"
"Read /docs/database-design/02_erp_database_schema.sql"
"Read /docs/database-design/README_DATABASE_ARCHITECTURE.md"

```

---

### **Step 2: Understanding Phase**

```bash
# Create understanding document
"Based on files read, create UNDERSTANDING.md with:
- Total tables count and breakdown
- Module structure
- Critical workflows (especially Service Orders)
- Cross-dependencies
- Potential issues"

# Confirm understanding
"Explain Service Order workflow in your own words"
"Explain BP payment collection flow in your own words"

```

---

### **Step 3: Current State Documentation**

```bash
"Create CURRENT_STATE.md documenting:
- All existing tables (list by module)
- All triggers (with purpose)
- All views (with purpose)
- All functions (with purpose)
- Seed data available
- TODO items from files"

```

---

### **Step 4: Gap Analysis**

```bash
"Create GAP_ANALYSIS.md comparing:
- What exists vs what's needed for Payment & Invoicing
- Tables to create (list)
- Tables to modify (list)
- Missing triggers/views/functions
- Integration points"

```

---

### **Step 5: Pending Decisions**

```bash
"Review PENDING DECISIONS section and ask user:
1. Commission calculation model
2. Stock reservation expiry
3. Invoice workflow preferences"

# WAIT for user response before continuing

```

---

### **Step 6: Implementation Planning**

```bash
"Create IMPLEMENTATION_PLAN.md with:
- Chosen execution strategy (A/B/C)
- Detailed task breakdown
- Token estimates per task
- Dependencies mapped
- Testing checkpoints
- Rollback procedures"

```

---

### **Step 7: Workflow Setup**

```bash
"Create WORKFLOW.md tracking:
- Current phase status
- Completed tasks
- Pending tasks
- Issues log
- Decisions log
- Next actions"

"Update WORKFLOW.md after each completed task"

```

---

### **Step 8: Implementation Execution**

**Use PLAN mode for complex tasks:**

```bash
# Example: Complex trigger
"Plan: Create invoice_generation_trigger that:
- Listens to service_orders status change
- Generates customer_invoices on 'completed'
- Copies all items and services
- Calculates totals
- Handles BP payment instructions
Show me the plan first before implementing"

```

**Use EDIT mode for modifications:**

```bash
# Example: Enhance existing table
"Edit /docs/database-design/schema/inventory_items.sql:
Add columns: average_cost, last_purchase_cost, last_purchase_date
Add comments
Update any related triggers"

```

---

### **Step 9: Documentation Sync**

```bash
# After each module completion
"Update README_DATABASE_ARCHITECTURE.md:
- Add new tables to module list
- Update table count
- Add new triggers
- Add new views
- Update implementation status"

```

---

### **Step 10: Testing Protocol**

```bash
# Before marking module as complete
"Create TEST_CASES.md for [module name]:
- SQL test queries
- Expected results
- Edge cases to check
- Rollback procedures if failed"

```

---

## 🚨 CRITICAL NOTES

### **DO's:**

✅ Read ALL files before generating code
✅ Ask for clarification on unclear requirements
✅ Use PLAN mode for complex logic
✅ Save work frequently to disk
✅ Update WORKFLOW.md after each task
✅ Test SQL in isolation before integration
✅ Follow naming conventions strictly
✅ Include comprehensive comments
✅ Create usage examples in every file

### **DON'Ts:**

❌ Assume requirements - ASK first
❌ Generate all files at once (truncation risk)
❌ Skip documentation updates
❌ Modify existing files without backup
❌ Create tables without audit trail
❌ Forget soft delete indexes
❌ Hardcode configuration values
❌ Skip cross-file dependency checks

---

## 📞 CLARIFICATION PROTOCOL

**If unclear about:**

- Business logic → ASK user
- Database design → ASK user
- Integration approach → PROPOSE options, let user decide
- Naming/conventions → Follow existing patterns strictly
- Technical implementation → Use best practices, document rationale

**Question Format:**

```
QUESTION: [Clear question]
CONTEXT: [Why you need this info]
OPTIONS: [A, B, C if applicable]
IMPACT: [What depends on this decision]
RECOMMENDATION: [Your suggestion with rationale]

```

---

## 🎯 SUCCESS CRITERIA

**Phase 1 Complete when:**

- [ ] All 3 files read and understood
- [ ] UNDERSTANDING.md created
- [ ] CURRENT_STATE.md created
- [ ] GAP_ANALYSIS.md created
- [ ] All pending decisions resolved
- [ ] IMPLEMENTATION_PLAN.md finalized
- [ ] WORKFLOW.md initialized

**Module Complete when:**

- [ ] All SQL files generated
- [ ] All files tested individually
- [ ] Integration tested
- [ ] Documentation updated
- [ ] WORKFLOW.md updated
- [ ] User approval received

**Project Complete when:**

- [ ] All 7 phases done
- [ ] All tests passing
- [ ] Imported to Supabase successfully
- [ ] API endpoints working
- [ ] UI can interact with database
- [ ] Performance acceptable
- [ ] Documentation complete

---

**READY TO START?**

**First command:**

```
"Read the 3 critical files and confirm:
1. Total tables you found
2. Main modules identified
3. Service Order workflow understood
4. BP payment collection flow understood
5. Any immediate concerns or questions"

```

---

**END OF CONTEXT DOCUMENT**

---
