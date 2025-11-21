# CONTEXT TRANSFER: ERP Payment & Invoicing Implementation

## CRITICAL INSTRUCTION FOR NEXT CLAUDE
⚠️ **READ THESE FILES FIRST - NO EXCEPTIONS:**
1. `/mnt/project/01_erp_database_schema.sql` (4,728 lines - Master Data)
2. `/mnt/project/02_erp_database_schema.sql` (6,656 lines - Transactions)
3. `/mnt/project/README_DATABASE_ARCHITECTURE.md` (Complete architecture)

**DO NOT assume anything. READ actual code. If unsure, ASK first before generating.**

---

## PROJECT STATUS

### ✅ COMPLETED MODULES
- Base Layer: user_profiles, customers, employees
- CRM: customers (individual/company), customer_contacts
- Suppliers: suppliers, supplier_categories, supplier_contacts
- Inventory: items, inventory_items, variations, stock_movements, stock_alerts
- Machine Catalog: machine_categories, machine_catalog, customer_machines
- Purchase Orders: full workflow with cost allocation
- Sales Orders: multi-channel with commissions
- POS: cashier shifts, transactions
- **Service Orders: COMPLETE** (most complex module)
  - service_orders, service_order_items, service_order_services
  - service_internal_costs, service_external_costs
  - warranty_claims, problem_categories
  - Comprehensive cost tracking & technician compensation
- **Rental: COMPLETE** (4 tables enhanced)
  - rental_schemes (3 types with validation)
  - rental_equipment_packages (with discount calculation)
  - rental_equipment_package_items (with replacement support)
  - rental_damage_charges (4 types, 3 calculation methods)
  - rental_transactions, rental_transaction_items
- Partner Management: business_partners, partner_commissions, partner_invoices, partner_payments
- Production: item_packages, production_batches (basic)

### 🚧 CURRENT TASK: PAYMENT & INVOICING SYSTEM

**Design finalized, ready to implement:**

#### **Phase 1: Core Tables (Priority)**
1. ✅ **customer_invoices** - Separate invoice table (decision: YES)
2. ✅ **customer_invoice_items** - Invoice line items
3. ✅ **payment_methods** - Master data (Cash, Transfer, EDC, QRIS)
4. ✅ **bank_accounts** - Company bank accounts
5. ✅ **payments** - Universal payment tracking (polymorphic)
6. ✅ **customer_payment_collections** - BP collects from customer
7. ✅ **stock_reservations** - Prevent overselling

#### **Phase 1B: Enhancements**
8. ALTER inventory_items (add average_cost, last_purchase_cost)
9. ALTER partner_invoices (add collection fields)
10. ALTER partner_invoice_items (add collection_id)
11. ALTER customer_invoices (add payment_collector_partner_id)

#### **Phase 2: Integration (Triggers & Functions)**
12. Invoice generation triggers (from SO/Service/Rental)
13. Payment processing triggers (update statuses)
14. Stock reservation triggers (create/fulfill/expire)
15. Inventory costing triggers (moving average)

#### **Phase 3: Reporting Views**
16. Cash flow views (Priority #1)
17. Revenue analysis views (Priority #2)
18. Expense tracking views (Priority #3)
19. Profit margin views (Priority #4)
20. Inventory reports (Priority #5)
21. Operational metrics (Priority #6)
22. Customer analytics (Priority #7)

---

## CRITICAL BUSINESS RULES

### **Payment Collection via Business Partners**
**Flow:**
```
Customer → BP (drop point) → Workshop
         ↓
    Customer pays BP
         ↓
    BP pays Workshop (monthly)
```

**Key Points:**
- BP collects payment from customer (tracked in `customer_payment_collections`)
- Workshop bills BP monthly (via `partner_invoices`)
- Commission deducted from collections
- Settlement: Collections - Commission = Net Payable to BP

### **Invoice Design Decisions**
✅ Separate invoice table (not transaction = invoice)
✅ Invoice numbering: INV-YYYYMMDD-XXXX
✅ Generate customer invoice for transparency
✅ Generate partner invoice for BP billing
✅ Payment terms: mostly Net 0 (COD), some DP+Pelunasan

### **Payment Methods**
- Cash
- Bank Transfer (BCA, Mandiri, BRI)
- EDC (BCA, Mandiri)
- E-wallet (QRIS, GoPay, OVO)
- No photo upload (manual input only, use JSONB for future)

### **Stock Management**
- Reservations: manual release with warning
- Expiry: configurable in backend (not hardcoded)
- Valuation: Moving average cost (not FIFO)

### **Credit Management**
- NOT needed currently (future expansion)
- Focus: DP + pelunasan workflow

### **Reporting**
- Priority: Cash flow → Revenue → Expense → Profit → Inventory → Ops → Customer
- Export: CSV/Excel (no specific accounting software target)
- Cash-basis accounting (not double-entry)

---

## PENDING DECISIONS

### **Commission Calculation** ⚠️ NEEDS DECISION
**Options:**
- A: Gross collection (5% of total)
- B: Net after costs (10% of profit)
- C: Tiered by volume
- **→ Ask user which model to implement**

### **Dispute Scenarios**
- Free text input (manual)
- Common scenarios as dropdown + free text

---

## DATABASE STANDARDS (MUST FOLLOW)

### **Naming Conventions**
```sql
-- Tables: snake_case plural
customers, service_orders, stock_movements

-- Columns: snake_case
customer_id, created_at, total_amount

-- Indexes: idx_{table}_{column}
idx_customers_deleted_at

-- Views: v_{descriptive_name}
v_service_order_summary

-- Functions: {action}_{entity}
calculate_damage_charge_amount()

-- Triggers: trg_{table}_{action} or trigger_{action}_{table}
trg_service_orders_calculate_totals

-- ENUMs: {context}_type/status
payment_method_type, invoice_status
```

### **Standard Audit Trail (ALL tables)**
```sql
created_by_user_id UUID REFERENCES user_profiles(id)
created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
updated_by_user_id UUID REFERENCES user_profiles(id)
updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
deleted_by_user_id UUID REFERENCES user_profiles(id)
deleted_at TIMESTAMPTZ  -- Soft delete
```

### **Standard Indexes (ALL tables)**
```sql
CREATE INDEX idx_{table}_deleted_at ON {table}(deleted_at) WHERE deleted_at IS NULL;
```

### **Polymorphic References Pattern**
```sql
reference_type VARCHAR(50)  -- 'sales_order', 'service_order', etc
reference_id UUID
reference_number VARCHAR    -- Human-readable
```

### **Auto-numbering Pattern**
```sql
-- Format: {PREFIX}-YYYYMMDD-XXXX
'INV-20250120-0001'
'PAY-20250120-0001'
'COL-20250120-0001'
'RSV-20250120-0001'
```

---

## FILE STRUCTURE FOR IMPLEMENTATION

### **Batch 1: ENUMs (No dependencies)**
```
payment_method_type_enum.sql
payment_transaction_status_enum.sql
invoice_status_enum.sql
reservation_status_enum.sql
```

### **Batch 2: Master Data**
```
payment_methods.sql (with seed data: 9 methods)
bank_accounts.sql (structure only, no seed)
```

### **Batch 3: Core Tables**
```
customer_invoices.sql
customer_invoice_items.sql
payments.sql
customer_payment_collections.sql
stock_reservations.sql
```

### **Batch 4: Enhancements (ALTER statements)**
```
inventory_items_enhancement.sql
partner_invoices_enhancement.sql
customer_invoices_enhancement.sql
```

### **Batch 5: Triggers**
```
invoice_generation_triggers.sql
payment_processing_triggers.sql
stock_reservation_triggers.sql
inventory_costing_triggers.sql
```

### **Batch 6: Views (7 groups)**
```
cash_flow_views.sql
revenue_analysis_views.sql
expense_tracking_views.sql
profit_margin_views.sql
inventory_reports_views.sql
operational_metrics_views.sql
customer_analytics_views.sql
```

### **Batch 7: Documentation**
```
README_PAYMENT_INVOICING.md
README_REPORTING.md
UPDATE: README_DATABASE_ARCHITECTURE.md
```

---

## NEXT STEPS

1. **Ask user:** Commission calculation model (A/B/C)?
2. **Generate files** in order (Batch 1 → 7)
3. **Each file must include:**
   - Table definition with constraints
   - Indexes (standard + specific)
   - Comments (table + critical columns)
   - Triggers (if applicable)
   - Functions (if applicable)
   - Views (if applicable)
   - Seed data (if master data)
   - Usage examples (comprehensive)
4. **One file at a time** to avoid truncation
5. **Follow existing patterns** from rental tables

---

## CRITICAL REMINDERS

- ✅ Read actual project files first
- ✅ Follow naming conventions exactly
- ✅ Include audit trail in ALL tables
- ✅ Use soft delete (deleted_at)
- ✅ Create standard indexes
- ✅ Add comprehensive comments
- ✅ Include usage examples
- ✅ Test polymorphic references carefully
- ❌ Don't assume - ASK if unsure
- ❌ Don't generate all at once (causes truncation)
- ❌ Don't deviate from established patterns

---

## USER PREFERENCES
- Jawaban singkat, langsung inti
- Klarifikasi sebelum detail panjang
- Satu langkah per respon
- Token status setiap respon
- Peringatan jika mendekati limit
- Kode hanya saat diminta
- Fokus pada generasi kode berkualitas

---

**TOKEN STATUS:** ~140,000/190,000 used (26% remaining)
**LAST UPDATED:** 2025-01-20
**READY FOR:** Commission decision → File generation
```

---

## **🎯 INSTRUCTIONS FOR YOU (User)**

**Copy dokumen di atas ke chat baru dengan instruksi:**
```
Saya transfer context dari chat sebelumnya untuk lanjut implementasi Payment & Invoicing System.

CRITICAL INSTRUCTIONS:
1. READ project files dahulu: 01_erp_database_schema.sql, 02_erp_database_schema.sql, README_DATABASE_ARCHITECTURE.md
2. PAHAMI full context dari CONTEXT TRANSFER document
3. Jika ada yang TIDAK JELAS atau RAGU, TANYAKAN dahulu sebelum generate kode
4. Follow DATABASE STANDARDS exactly (naming, audit trail, indexes)
5. Generate files ONE BY ONE (tidak sekaligus - avoid truncation)
6. Each file format sama seperti rental tables yang sudah dibuat

FIRST QUESTION: Commission calculation model?
- Model A: Gross collection (5% dari total payment)
- Model B: Net after costs (10% dari profit)
- Model C: Tiered by volume

Setelah saya jawab, mulai generate files dari Batch 1.

User preferences: 
- Jawaban singkat, langsung inti
- Minta klarifikasi sebelum detail panjang
- Satu file per response
- Status token setiap response
- Fokus kualitas kode