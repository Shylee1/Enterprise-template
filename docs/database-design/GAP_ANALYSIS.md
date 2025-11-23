# ERP DATABASE - GAP ANALYSIS

**Version:** 1.0
**Date:** November 22, 2025
**Database:** PostgreSQL 14+
**Analyzed Against:** Complete ERP Requirements
**Current State:** 73 Tables, 85 Functions, 92 Triggers, 50 Views

---

## 1. EXECUTIVE SUMMARY

### Overview

This gap analysis compares the **CURRENT database state** (73 existing tables across 2 SQL files) against the **COMPLETE ERP system requirements** needed for a fully functional repair shop management system with integrated invoicing, payments, and accounting.

### Critical Findings

**Status Breakdown:**

- **P0 (Critical - Blocks Deployment):** 2 typos that will cause SQL execution failure
- **P1 (High - Blocks Core Features):** 7 missing critical tables + BP commission extension
- **P2 (Medium - Enhances Features):** 4 missing tables for better tracking
- **P3 (Low - Nice to Have):** 6 missing views/functions for reporting

### Gap Counts Summary

| Category                           | Count                       | Priority |
| ---------------------------------- | --------------------------- | -------- |
| **Critical Typos to Fix**          | 2                           | P0       |
| **Missing Critical Tables**        | 4                           | P1       |
| **Tables Requiring Modifications** | 1                           | P1       |
| **Missing Enhancement Tables**     | 3                           | P2       |
| **Missing Triggers**               | 4                           | P1       |
| **Missing Views**                  | 6                           | P2       |
| **Missing Functions**              | 2                           | P1       |
| **Business Logic Gaps**            | 1 (BP Commission Extension) | P1       |

### Critical Blocker Items

**THESE MUST BE FIXED BEFORE ANY DEPLOYMENT:**

1. **TYPO - File 01, Line 300:** `REATE TABLE` → Missing `C` in `CREATE TABLE employee_salaries`
2. **TYPO - File 02, Line 571:** `invoice_ststus` → Should be `invoice_status`
3. **MISSING TABLE:** `purchase_order_discounts` (referenced by existing triggers)
4. **MISSING TABLE:** `customer_payments` (no way to track customer payments currently)
5. **MISSING TABLE:** `journal_entries` (no accounting integration)
6. **MISSING TABLE:** `stock_reservations` (risk of overselling)
7. **CRITICAL GAP:** BP Commission only works for service_orders, NOT for sales_orders/pos_transactions/rental_transactions when BP brings customer

---

## 2. MISSING TABLES

### 2.1. purchase_order_discounts (P1 - CRITICAL)

**Purpose:** Track discounts applied to purchase orders from suppliers.

**Why It's Critical:**

- Referenced in TODO comments (File 02, Line 46)
- Needed for accurate supplier payment calculations
- Required for proper cost tracking and margin analysis

**Dependencies:**

- Referenced by: `purchase_orders` table
- Related to: Supplier payment reconciliation

**Schema Design Recommendation:**

```sql
CREATE TABLE purchase_order_discounts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    po_id UUID NOT NULL REFERENCES purchase_orders(id) ON DELETE CASCADE,

    -- Discount Details
    discount_type VARCHAR(20) CHECK (discount_type IN ('percentage', 'fixed_amount', 'early_payment')),
    discount_value NUMERIC(15,2) NOT NULL CHECK (discount_value >= 0),
    discount_amount NUMERIC(15,2) NOT NULL CHECK (discount_amount >= 0),

    -- Early Payment Terms (if applicable)
    payment_term_days INTEGER,
    description TEXT,

    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);
```

**References in Existing Code:**

- File 02, Line 46: `-- purchase_order_discounts (missing_table)`

**Priority:** P1 - High
**Effort:** 2 hours (table + triggers + views)

---

### 2.2. customer_payments (P1 - CRITICAL)

**Purpose:** Centralized tracking of ALL customer payments across all transaction types (sales orders, POS, service orders, rentals).

**Why It's Critical:**

- **Currently NO unified payment tracking exists** for customer transactions
- Each transaction type has `payment_status` and `paid_amount`, but no detailed payment records
- Cannot track:
  - Multiple payments for one transaction (installments)
  - Payment methods used (cash, transfer, card, etc.)
  - Payment dates and reference numbers
  - Payment reconciliation
  - Customer payment history across all transaction types

**Dependencies:**

- Referenced by: `sales_orders`, `service_orders`, `pos_transactions`, `rental_transactions`
- Integrates with: `partner_payments` (partner settlement), `journal_entries` (accounting)

**Current Gap in Code:**

- **Sales Orders:** Only has `payment_status` and `paid_amount` (File 02, Line 365+)
- **Service Orders:** Same - no detailed payment tracking (File 02, Line 983+)
- **Rental Transactions:** Same - no detailed payment tracking (File 02, Line 4625+)
- **POS:** Has `pos_payments` table (File 02, Line 867) for **split payments within ONE transaction**, but this is NOT the same as tracking customer payment history

**Schema Design Recommendation:**

```sql
CREATE TABLE customer_payments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    payment_number VARCHAR(100) NOT NULL UNIQUE,
    payment_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- Customer
    customer_id UUID NOT NULL REFERENCES customers(id),

    -- Transaction Reference (Polymorphic)
    transaction_type VARCHAR(50) NOT NULL CHECK (transaction_type IN ('sales_order', 'service_order', 'pos_transaction', 'rental_transaction')),
    transaction_id UUID NOT NULL,
    transaction_number VARCHAR(100),

    -- Payment Details
    payment_method VARCHAR(50) NOT NULL CHECK (payment_method IN ('cash', 'bank_transfer', 'credit_card', 'debit_card', 'e_wallet', 'check')),
    amount NUMERIC(15,2) NOT NULL CHECK (amount > 0),

    -- Bank/Reference Details
    bank_name VARCHAR(100),
    account_number VARCHAR(100),
    reference_number VARCHAR(100), -- Transfer reference / Card transaction ID

    -- Collector Attribution
    collected_by_partner_id UUID REFERENCES business_partners(id), -- Who collected this payment
    collected_by_employee_id UUID REFERENCES employees(id), -- Which staff received it

    -- Status & Reconciliation
    status VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'verified', 'cleared', 'cancelled', 'refunded')),
    verified_by_user_id UUID REFERENCES employees(id),
    verified_date TIMESTAMPTZ,

    -- Accounting Integration
    journal_entry_id UUID, -- REFERENCES journal_entries(id) when created

    notes TEXT,

    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_customer_payments_deleted_at ON customer_payments(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_customer_payments_number ON customer_payments(payment_number);
CREATE INDEX idx_customer_payments_customer ON customer_payments(customer_id);
CREATE INDEX idx_customer_payments_transaction_type ON customer_payments(transaction_type);
CREATE INDEX idx_customer_payments_transaction_id ON customer_payments(transaction_id);
CREATE INDEX idx_customer_payments_status ON customer_payments(status);
CREATE INDEX idx_customer_payments_date ON customer_payments(payment_date);
CREATE INDEX idx_customer_payments_collector_partner ON customer_payments(collected_by_partner_id);
```

**Required Triggers:**

1. Auto-generate payment_number (e.g., `PAY-20251122-0001`)
2. Update transaction `paid_amount` when payment is verified
3. Update transaction `payment_status` based on total verified payments
4. Create journal entry when payment is verified (if accounting module enabled)

**References in Existing Code:**

- File 02, Line 47: `-- customer_payments`

**Priority:** P1 - High
**Effort:** 4 hours (table + 4 triggers + 3 views)

---

### 2.3. journal_entries (P1 - CRITICAL)

**Purpose:** Double-entry accounting integration for ALL financial transactions.

**Why It's Critical:**

- **No accounting integration currently exists**
- Cannot generate financial reports (Trial Balance, Income Statement, Balance Sheet)
- Cannot track company financial position
- Required for:
  - GAAP/IFRS compliance
  - Tax reporting
  - Financial audits
  - Management accounting

**Dependencies:**

- Referenced by: `customer_payments`, `partner_payments`, `purchase_orders`, `sales_orders`, `service_orders`, `expenses`
- Requires: Chart of Accounts (COA) table

**Schema Design Recommendation:**

```sql
-- Chart of Accounts
CREATE TABLE chart_of_accounts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    account_code VARCHAR(50) NOT NULL UNIQUE,
    account_name VARCHAR(200) NOT NULL,
    account_type VARCHAR(50) NOT NULL CHECK (account_type IN ('asset', 'liability', 'equity', 'revenue', 'expense')),
    account_subtype VARCHAR(50), -- 'current_asset', 'fixed_asset', 'accounts_receivable', etc.
    parent_account_id UUID REFERENCES chart_of_accounts(id),
    is_active BOOLEAN DEFAULT true,

    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

-- Journal Entries (Header)
CREATE TABLE journal_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    entry_number VARCHAR(100) NOT NULL UNIQUE,
    entry_date DATE NOT NULL DEFAULT CURRENT_DATE,
    posting_date DATE NOT NULL DEFAULT CURRENT_DATE,

    -- Entry Type
    entry_type VARCHAR(50) NOT NULL CHECK (entry_type IN ('manual', 'auto_sales', 'auto_purchase', 'auto_payment', 'auto_expense')),

    -- Source Document (Polymorphic)
    source_document_type VARCHAR(50), -- 'sales_order', 'purchase_order', 'customer_payment', etc.
    source_document_id UUID,
    source_document_number VARCHAR(100),

    -- Status
    status VARCHAR(20) NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'posted', 'void')),
    posted_by_user_id UUID REFERENCES employees(id),
    posted_at TIMESTAMPTZ,

    description TEXT,
    notes TEXT,

    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

-- Journal Entry Lines (Details)
CREATE TABLE journal_entry_lines (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    journal_entry_id UUID NOT NULL REFERENCES journal_entries(id) ON DELETE CASCADE,
    line_number INTEGER NOT NULL,

    account_id UUID NOT NULL REFERENCES chart_of_accounts(id),

    -- Debit/Credit
    debit_amount NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (debit_amount >= 0),
    credit_amount NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (credit_amount >= 0),

    description TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT check_debit_or_credit CHECK (
        (debit_amount > 0 AND credit_amount = 0) OR
        (credit_amount > 0 AND debit_amount = 0)
    )
);

CREATE INDEX idx_journal_entries_deleted_at ON journal_entries(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_journal_entries_number ON journal_entries(entry_number);
CREATE INDEX idx_journal_entries_date ON journal_entries(entry_date);
CREATE INDEX idx_journal_entries_status ON journal_entries(status);
CREATE INDEX idx_journal_entry_lines_journal ON journal_entry_lines(journal_entry_id);
CREATE INDEX idx_journal_entry_lines_account ON journal_entry_lines(account_id);
```

**Required Triggers:**

1. Validate debits = credits before posting
2. Auto-generate entry_number
3. Prevent modification of posted entries
4. Auto-create journal entries from customer_payments, partner_payments, etc.

**References in Existing Code:**

- File 02, Line 48: `-- journal_entries`
- File 01, Line 369: Finance Staff role exists
- Multiple tables have accounting-related fields (tax_category, is_tax_deductible, depreciation_method)

**Priority:** P1 - High (for financial compliance)
**Effort:** 8 hours (3 tables + 6 triggers + 8 views for financial reports)

---

### 2.4. stock_reservations (P1 - CRITICAL)

**Purpose:** Reserve inventory for pending orders to prevent overselling.

**Why It's Critical:**

- **Risk of overselling** - multiple orders can claim the same stock
- No way to lock stock for:
  - Draft/confirmed sales orders
  - Draft/confirmed service orders
  - Reserved rental equipment
- Cannot accurately show "available to promise" stock

**Dependencies:**

- Referenced by: `sales_orders`, `service_orders`, `rental_transactions`, `stock_movements`
- Related to: `inventory_items`, `v_current_stock` view

**Current Gap:**

- `v_current_stock` view only shows physical stock, not available stock
- File 01, Line 55: `-- stock_reservations (Reserve stock untuk service order, sales order)`

**Schema Design Recommendation:**

```sql
CREATE TABLE stock_reservations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reservation_number VARCHAR(100) NOT NULL UNIQUE,

    -- Inventory
    inventory_item_id UUID NOT NULL REFERENCES inventory_items(id),
    warehouse_id UUID NOT NULL REFERENCES warehouses(id),

    -- Quantity
    reserved_quantity NUMERIC(15,3) NOT NULL CHECK (reserved_quantity > 0),
    fulfilled_quantity NUMERIC(15,3) NOT NULL DEFAULT 0 CHECK (fulfilled_quantity >= 0),
    remaining_quantity NUMERIC(15,3) GENERATED ALWAYS AS (reserved_quantity - fulfilled_quantity) STORED,

    -- Source Document (Polymorphic)
    source_type VARCHAR(50) NOT NULL CHECK (source_type IN ('sales_order', 'service_order', 'rental_transaction', 'production_order')),
    source_id UUID NOT NULL,
    source_number VARCHAR(100),

    -- Reservation Period
    reserved_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at TIMESTAMPTZ, -- Auto-release if not fulfilled by this time

    -- Status
    status VARCHAR(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'fulfilled', 'cancelled', 'expired')),
    fulfilled_at TIMESTAMPTZ,
    cancelled_at TIMESTAMPTZ,
    cancellation_reason TEXT,

    notes TEXT,

    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_stock_reservations_deleted_at ON stock_reservations(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_stock_reservations_number ON stock_reservations(reservation_number);
CREATE INDEX idx_stock_reservations_inventory_item ON stock_reservations(inventory_item_id);
CREATE INDEX idx_stock_reservations_warehouse ON stock_reservations(warehouse_id);
CREATE INDEX idx_stock_reservations_source_type ON stock_reservations(source_type);
CREATE INDEX idx_stock_reservations_source_id ON stock_reservations(source_id);
CREATE INDEX idx_stock_reservations_status ON stock_reservations(status);
CREATE INDEX idx_stock_reservations_expires_at ON stock_reservations(expires_at) WHERE status = 'active';
```

**Required Views:**

```sql
-- Available Stock (Physical - Reserved)
CREATE OR REPLACE VIEW v_available_stock AS
SELECT
    ii.id AS inventory_item_id,
    ii.warehouse_id,
    COALESCE(vcs.current_stock, 0) AS physical_stock,
    COALESCE(SUM(sr.remaining_quantity) FILTER (WHERE sr.status = 'active'), 0) AS reserved_stock,
    COALESCE(vcs.current_stock, 0) - COALESCE(SUM(sr.remaining_quantity) FILTER (WHERE sr.status = 'active'), 0) AS available_stock
FROM inventory_items ii
LEFT JOIN v_current_stock vcs ON vcs.inventory_item_id = ii.id
LEFT JOIN stock_reservations sr ON sr.inventory_item_id = ii.id AND sr.deleted_at IS NULL
WHERE ii.deleted_at IS NULL
GROUP BY ii.id, ii.warehouse_id, vcs.current_stock;
```

**Required Triggers:**

1. Auto-generate reservation_number
2. Auto-create reservation when sales_order/service_order is confirmed
3. Auto-fulfill reservation when stock movement is created
4. Auto-expire reservations (scheduled job or trigger on SELECT)
5. Prevent stock movement if insufficient available stock

**References in Existing Code:**

- File 01, Line 55: `-- stock_reservations (Reserve stock untuk service order, sales order)`
- CURRENT_STATE.md, Line 197: Listed as TODO
- CURRENT_STATE.md, Line 245: Listed as High severity missing table

**Priority:** P1 - High
**Effort:** 6 hours (table + 5 triggers + 2 views)

---

### 2.5. stock_valuation (P2 - ENHANCEMENT)

**Purpose:** Track inventory costing methods (FIFO, LIFO, Weighted Average) for accurate cost of goods sold (COGS) calculation.

**Why It's Needed:**

- Current implementation only has `cost_price` field (single cost)
- Cannot track:
  - Different purchase costs over time
  - FIFO/LIFO cost layers
  - Weighted average cost updates
  - Accurate COGS for financial reporting

**Dependencies:**

- Related to: `inventory_items`, `purchase_order_items`, `stock_movements`

**Current Limitation:**

- `inventory_items.cost_price` (File 01, Line 1445) - Single cost only, no historical tracking

**Schema Design Recommendation:**

```sql
CREATE TABLE stock_valuation_layers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    inventory_item_id UUID NOT NULL REFERENCES inventory_items(id),
    warehouse_id UUID NOT NULL REFERENCES warehouses(id),

    -- Layer Identification
    layer_date TIMESTAMPTZ NOT NULL,
    reference_type VARCHAR(50), -- 'purchase_order', 'stock_adjustment'
    reference_id UUID,

    -- Quantity & Cost
    quantity_in NUMERIC(15,3) NOT NULL DEFAULT 0,
    quantity_out NUMERIC(15,3) NOT NULL DEFAULT 0,
    remaining_quantity NUMERIC(15,3) NOT NULL,
    unit_cost NUMERIC(15,2) NOT NULL,
    total_cost NUMERIC(15,2) GENERATED ALWAYS AS (remaining_quantity * unit_cost) STORED,

    -- Valuation Method
    valuation_method VARCHAR(20) NOT NULL CHECK (valuation_method IN ('fifo', 'lifo', 'average')),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

**References in Existing Code:**

- File 01, Line 56: `-- stock_valuation (FIFO/LIFO/Average costing, Inventory valuation reports)`

**Priority:** P2 - Medium (enhances financial reporting accuracy)
**Effort:** 6 hours (table + triggers + functions)

---

### 2.6. production_orders (P3 - FUTURE)

**Purpose:** Full manufacturing/assembly order management for item packages.

**Why It's Listed:**

- Current `production_batches` table exists (File 01, Line 1655) but limited
- No full production workflow (draft → in_progress → completed)
- No production material consumption tracking

**Current Implementation:**

- `item_packages` - Define assemblies (File 01, Line 1591)
- `item_package_bom` - Bill of materials (File 01, Line 1632)
- `production_batches` - Basic batch tracking (File 01, Line 1655)

**Gap:**

- No detailed production workflow
- No material issue/return tracking
- No production variance analysis

**References in Existing Code:**

- File 01, Lines 57-59:
  ```
  -- production_orders
  -- production_order_items
  -- production_order_materials
  ```

**Priority:** P3 - Low (current production_batches sufficient for now)
**Effort:** 12 hours (3 tables + full workflow)

---

## 3. TABLES REQUIRING MODIFICATIONS

### 3.1. inventory_items - ADD Cost Tracking Fields (P2 - ENHANCEMENT)

**Current State:** (File 01, Lines 1438-1461)

```sql
CREATE TABLE inventory_items (
    ...
    cost_price NUMERIC(15,2) NOT NULL CHECK (cost_price >= 0),
    ...
);
```

**Problem:**

- Only one `cost_price` field
- Cannot track:
  - Average cost (for weighted average costing)
  - Last purchase cost (for comparison)
  - Cost history

**Recommended Modification:**

```sql
ALTER TABLE inventory_items
    ADD COLUMN average_cost NUMERIC(15,2) CHECK (average_cost >= 0),
    ADD COLUMN last_purchase_cost NUMERIC(15,2) CHECK (last_purchase_cost >= 0),
    ADD COLUMN last_purchase_date DATE;

COMMENT ON COLUMN inventory_items.cost_price IS 'Initial/standard cost price';
COMMENT ON COLUMN inventory_items.average_cost IS 'Weighted average cost (auto-calculated from purchases)';
COMMENT ON COLUMN inventory_items.last_purchase_cost IS 'Most recent purchase cost for comparison';
```

**Required Trigger:**

```sql
-- Update average_cost when purchase_order_items are received
CREATE OR REPLACE FUNCTION update_inventory_average_cost()
RETURNS TRIGGER AS $$
BEGIN
    -- Calculate weighted average cost
    UPDATE inventory_items
    SET
        average_cost = (
            (COALESCE(average_cost, cost_price) * COALESCE(current_stock, 0)) +
            (NEW.unit_cost * NEW.quantity_received)
        ) / (COALESCE(current_stock, 0) + NEW.quantity_received),
        last_purchase_cost = NEW.unit_cost,
        last_purchase_date = CURRENT_DATE
    WHERE id = NEW.inventory_item_id;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_inventory_average_cost
AFTER INSERT OR UPDATE OF quantity_received ON purchase_order_items
FOR EACH ROW EXECUTE FUNCTION update_inventory_average_cost();
```

**Priority:** P2 - Medium (enhances cost tracking)
**Effort:** 2 hours (ALTER + trigger + testing)

---

## 4. CRITICAL USER REQUIREMENT - BP COMMISSION EXTENSION

### 🚨 FLAG FOR GITHUB ISSUE - BP Commission Extension

**User Requirement:**

> "implement this scenario for other transaction header (sales order, pos, rental, other) that correspondent to business_partner transaction. example: customers buy parts via BP, so BP earns commission"

---

### 4.1. Current State Analysis

**Existing Implementation:** (File 02, Lines 496-520)

**partner_commissions table structure:**

```sql
CREATE TABLE partner_commissions (
    ...
    -- Source Transaction (Polymorphic)
    transaction_type VARCHAR(50) NOT NULL CHECK (transaction_type IN ('sales_order', 'pos_transaction', 'service_order')),
    transaction_id UUID NOT NULL,
    ...
    commission_type VARCHAR(20) CHECK (commission_type IN ('item', 'service', 'mixed')),
    ...
);
```

**Key Finding:** The `partner_commissions` table **ALREADY SUPPORTS** polymorphic references to:

- `sales_order`
- `pos_transaction`
- `service_order`

However, **only 2 triggers exist:**

1. `trigger_create_commission_from_sales_order` (File 02, Line 6255)
2. `trigger_create_commission_from_pos` (File 02, Line 7500)

**MISSING TRIGGERS:**

- ❌ No trigger for `service_order` commission creation
- ❌ No trigger for `rental_transaction` commission creation

---

### 4.2. Transaction Table Analysis

#### ✅ sales_orders - ALREADY HAS BP FIELDS

**File 02, Lines 365-374:**

```sql
CREATE TABLE sales_orders (
    ...
    sales_partner_id UUID REFERENCES business_partners(id),
    payment_collector_id UUID REFERENCES business_partners(id),
    sales_channel_id UUID REFERENCES sales_channels(id),
    ...
);
```

**Status:** ✅ Schema complete, ✅ Trigger exists (Line 6255)

---

#### ✅ pos_transactions - ALREADY HAS BP FIELDS

**File 02, Lines 751-760:**

```sql
CREATE TABLE pos_transactions (
    ...
    customer_id UUID REFERENCES customers(id),
    sales_partner_id UUID REFERENCES business_partners(id),
    payment_collector_id UUID REFERENCES business_partners(id),
    ...
);
```

**Status:** ✅ Schema complete, ✅ Trigger exists (Line 7500)

---

#### ✅ service_orders - ALREADY HAS BP FIELDS

**File 02, Lines 983-1000:**

```sql
CREATE TABLE service_orders (
    ...
    sales_partner_id UUID REFERENCES business_partners(id),
    payment_collector_id UUID REFERENCES business_partners(id),
    ...
);
```

**Status:** ✅ Schema complete, ❌ **TRIGGER MISSING**

---

#### ❌ rental_transactions - **MISSING BP FIELDS**

**File 02, Lines 4625-4633:**

```sql
CREATE TABLE rental_transactions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    rental_number VARCHAR(100) UNIQUE NOT NULL,
    rental_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    customer_id UUID NOT NULL REFERENCES customers(id),
    -- ❌ NO sales_partner_id
    -- ❌ NO payment_collector_id
    ...
);
```

**Status:** ❌ **Schema incomplete**, ❌ **Trigger missing**

---

### 4.3. Required Schema Changes

#### MODIFICATION 1: rental_transactions Table

**File 02, Line 4633 - ADD AFTER customer_id:**

```sql
ALTER TABLE rental_transactions
    ADD COLUMN sales_partner_id UUID REFERENCES business_partners(id),
    ADD COLUMN payment_collector_id UUID REFERENCES business_partners(id),
    ADD COLUMN sales_channel_id UUID REFERENCES sales_channels(id);

CREATE INDEX idx_rental_transactions_sales_partner ON rental_transactions(sales_partner_id);
CREATE INDEX idx_rental_transactions_payment_collector ON rental_transactions(payment_collector_id);
CREATE INDEX idx_rental_transactions_sales_channel ON rental_transactions(sales_channel_id);

COMMENT ON COLUMN rental_transactions.sales_partner_id IS 'Business partner who referred/sold this rental';
COMMENT ON COLUMN rental_transactions.payment_collector_id IS 'Business partner who collects rental payments';
COMMENT ON COLUMN rental_transactions.sales_channel_id IS 'Marketing channel (Instagram, WhatsApp, etc.)';
```

**Effort:** 1 hour

---

### 4.4. Missing Triggers

#### TRIGGER 1: Service Order Commission

**File:** 02_erp_database_schema.sql
**Location:** Add after POS commission trigger (after Line 7502)

```sql
-- ============================================
-- FUNCTION: Create Commission from Service Order
-- ============================================
CREATE OR REPLACE FUNCTION create_commission_from_service_order()
RETURNS TRIGGER AS $$
DECLARE
    v_commission_rate NUMERIC(5,2);
    v_commission_amount NUMERIC(15,2);
    v_commission_type VARCHAR(20);
BEGIN
    -- Only process if service order is completed/invoiced and has a sales partner
    IF NEW.sales_partner_id IS NULL THEN
        RETURN NEW;
    END IF;

    IF NEW.status NOT IN ('completed', 'invoiced', 'paid') THEN
        RETURN NEW;
    END IF;

    -- Get commission rate from business_partner
    SELECT
        COALESCE(global_commission, commission_rate_service) INTO v_commission_rate
    FROM business_partners
    WHERE id = NEW.sales_partner_id;

    -- Calculate commission amount
    v_commission_amount := NEW.total_amount * v_commission_rate / 100;

    -- Determine commission type (service orders can have items + service)
    v_commission_type := 'mixed';

    -- Create commission record
    INSERT INTO partner_commissions (
        partner_id,
        transaction_type,
        transaction_id,
        transaction_number,
        transaction_date,
        customer_id,
        customer_name,
        sales_amount,
        commission_rate,
        commission_amount,
        commission_type,
        status
    ) VALUES (
        NEW.sales_partner_id,
        'service_order',
        NEW.id,
        NEW.service_number,
        NEW.service_date,
        NEW.customer_id,
        (SELECT full_name FROM user_profiles WHERE id = (SELECT user_profile_id FROM customers WHERE id = NEW.customer_id)),
        NEW.total_amount,
        v_commission_rate,
        v_commission_amount,
        v_commission_type,
        'pending'
    )
    ON CONFLICT DO NOTHING; -- Prevent duplicates

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_create_commission_from_service_order
AFTER INSERT OR UPDATE OF status, total_amount, sales_partner_id ON service_orders
FOR EACH ROW EXECUTE FUNCTION create_commission_from_service_order();
```

**Effort:** 1.5 hours

---

#### TRIGGER 2: Rental Transaction Commission

**File:** 02_erp_database_schema.sql
**Location:** Add in Rental Transactions section (after Line 4728)

```sql
-- ============================================
-- FUNCTION: Create Commission from Rental Transaction
-- ============================================
CREATE OR REPLACE FUNCTION create_commission_from_rental()
RETURNS TRIGGER AS $$
DECLARE
    v_commission_rate NUMERIC(5,2);
    v_commission_amount NUMERIC(15,2);
BEGIN
    -- Only process if rental has a sales partner and is completed
    IF NEW.sales_partner_id IS NULL THEN
        RETURN NEW;
    END IF;

    IF NEW.status NOT IN ('returned', 'completed') THEN
        RETURN NEW;
    END IF;

    -- Get commission rate from business_partner
    SELECT
        COALESCE(global_commission, commission_rate_item) INTO v_commission_rate
    FROM business_partners
    WHERE id = NEW.sales_partner_id;

    -- Calculate commission amount (rental is item-based)
    v_commission_amount := NEW.total_amount * v_commission_rate / 100;

    -- Create commission record
    INSERT INTO partner_commissions (
        partner_id,
        transaction_type,
        transaction_id,
        transaction_number,
        transaction_date,
        customer_id,
        customer_name,
        sales_amount,
        commission_rate,
        commission_amount,
        commission_type,
        status
    ) VALUES (
        NEW.sales_partner_id,
        'rental_transaction',
        NEW.id,
        NEW.rental_number,
        NEW.rental_date,
        NEW.customer_id,
        (SELECT full_name FROM user_profiles WHERE id = (SELECT user_profile_id FROM customers WHERE id = NEW.customer_id)),
        NEW.total_amount,
        v_commission_rate,
        v_commission_amount,
        'item',
        'pending'
    )
    ON CONFLICT DO NOTHING;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_create_commission_from_rental
AFTER INSERT OR UPDATE OF status, total_amount, sales_partner_id ON rental_transactions
FOR EACH ROW EXECUTE FUNCTION create_commission_from_rental();
```

**Effort:** 1.5 hours

---

### 4.5. View Updates Required

#### UPDATE: v_partner_commission_summary

**Current State:** View exists (File 02, Line 6692) but may not include service_order and rental_transaction

**Required Update:**

```sql
-- Ensure view includes ALL transaction types
CREATE OR REPLACE VIEW v_partner_commission_summary AS
SELECT
    bp.id AS partner_id,
    bp.partner_name,
    bp.partner_type,
    COUNT(pc.id) FILTER (WHERE pc.transaction_type = 'sales_order') AS total_sales_orders,
    COUNT(pc.id) FILTER (WHERE pc.transaction_type = 'pos_transaction') AS total_pos_transactions,
    COUNT(pc.id) FILTER (WHERE pc.transaction_type = 'service_order') AS total_service_orders,
    COUNT(pc.id) FILTER (WHERE pc.transaction_type = 'rental_transaction') AS total_rentals,
    COUNT(pc.id) AS total_commissions,
    SUM(pc.sales_amount) AS total_sales,
    SUM(pc.commission_amount) AS total_commission_earned,
    SUM(pc.commission_amount) FILTER (WHERE pc.status = 'pending') AS pending_commission,
    SUM(pc.commission_amount) FILTER (WHERE pc.status = 'approved') AS approved_commission,
    SUM(pc.commission_amount) FILTER (WHERE pc.status = 'paid') AS paid_commission
FROM business_partners bp
LEFT JOIN partner_commissions pc ON pc.partner_id = bp.id AND pc.deleted_at IS NULL
WHERE bp.deleted_at IS NULL
GROUP BY bp.id, bp.partner_name, bp.partner_type;
```

**Effort:** 0.5 hours

---

### 4.6. Update partner_commissions CHECK Constraint

**Current:** (File 02, Line 502)

```sql
transaction_type VARCHAR(50) NOT NULL CHECK (transaction_type IN ('sales_order', 'pos_transaction', 'service_order')),
```

**Required Change:**

```sql
ALTER TABLE partner_commissions
DROP CONSTRAINT IF EXISTS partner_commissions_transaction_type_check;

ALTER TABLE partner_commissions
ADD CONSTRAINT partner_commissions_transaction_type_check
CHECK (transaction_type IN ('sales_order', 'pos_transaction', 'service_order', 'rental_transaction'));
```

**Effort:** 0.25 hours

---

### 4.7. BP Commission Extension - Summary

**Total Effort:** 4.75 hours

**Deliverables:**

1. ✅ ALTER rental_transactions (add 3 columns + 3 indexes)
2. ✅ CREATE trigger for service_order commission
3. ✅ CREATE trigger for rental_transaction commission
4. ✅ UPDATE v_partner_commission_summary view
5. ✅ UPDATE partner_commissions CHECK constraint
6. ✅ Test all 4 transaction types create commissions correctly

**Priority:** P1 - Critical (core business requirement)

---

## 5. MISSING TRIGGERS

### 5.1. Service Order Commission Trigger (P1)

**See Section 4.4 above**

### 5.2. Rental Commission Trigger (P1)

**See Section 4.4 above**

### 5.3. Customer Payment → Update Transaction Status (P1)

**Purpose:** Auto-update transaction `paid_amount` and `payment_status` when customer payment is verified.

**Trigger Logic:**

```sql
CREATE OR REPLACE FUNCTION update_transaction_payment_status()
RETURNS TRIGGER AS $$
DECLARE
    v_total_paid NUMERIC(15,2);
    v_total_amount NUMERIC(15,2);
    v_new_status payment_status;
BEGIN
    -- Only process verified payments
    IF NEW.status != 'verified' THEN
        RETURN NEW;
    END IF;

    -- Calculate total verified payments
    SELECT COALESCE(SUM(amount), 0)
    INTO v_total_paid
    FROM customer_payments
    WHERE transaction_type = NEW.transaction_type
      AND transaction_id = NEW.transaction_id
      AND status = 'verified'
      AND deleted_at IS NULL;

    -- Update corresponding transaction
    CASE NEW.transaction_type
        WHEN 'sales_order' THEN
            UPDATE sales_orders
            SET
                paid_amount = v_total_paid,
                payment_status = CASE
                    WHEN v_total_paid = 0 THEN 'unpaid'
                    WHEN v_total_paid >= total_amount THEN 'paid'
                    ELSE 'partial'
                END
            WHERE id = NEW.transaction_id;

        WHEN 'service_order' THEN
            UPDATE service_orders
            SET
                paid_amount = v_total_paid,
                payment_status = CASE
                    WHEN v_total_paid = 0 THEN 'unpaid'
                    WHEN v_total_paid >= total_amount THEN 'paid'
                    ELSE 'partial'
                END
            WHERE id = NEW.transaction_id;

        WHEN 'pos_transaction' THEN
            UPDATE pos_transactions
            SET
                paid_amount = v_total_paid,
                payment_status = CASE
                    WHEN v_total_paid = 0 THEN 'unpaid'
                    WHEN v_total_paid >= total_amount THEN 'paid'
                    ELSE 'partial'
                END
            WHERE id = NEW.transaction_id;

        WHEN 'rental_transaction' THEN
            UPDATE rental_transactions
            SET
                paid_amount = v_total_paid,
                payment_status = CASE
                    WHEN v_total_paid = 0 THEN 'unpaid'
                    WHEN v_total_paid >= total_amount THEN 'paid'
                    ELSE 'partial'
                END
            WHERE id = NEW.transaction_id;
    END CASE;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_transaction_payment_status
AFTER INSERT OR UPDATE OF status ON customer_payments
FOR EACH ROW EXECUTE FUNCTION update_transaction_payment_status();
```

**Effort:** 1 hour

---

### 5.4. Stock Reservation Auto-Expire (P1)

**Purpose:** Auto-expire reservations that exceed their expiry time.

**Implementation:** Scheduled job or trigger

```sql
CREATE OR REPLACE FUNCTION expire_stock_reservations()
RETURNS void AS $$
BEGIN
    UPDATE stock_reservations
    SET
        status = 'expired',
        updated_at = NOW()
    WHERE status = 'active'
      AND expires_at IS NOT NULL
      AND expires_at < NOW();
END;
$$ LANGUAGE plpgsql;

-- Call this function via pg_cron or application scheduler
-- Example: SELECT expire_stock_reservations();
```

**Effort:** 0.5 hours

---

## 6. MISSING VIEWS

### 6.1. v_customer_payment_history (P2)

**Purpose:** Complete customer payment history across all transaction types.

```sql
CREATE OR REPLACE VIEW v_customer_payment_history AS
SELECT
    cp.id,
    cp.payment_number,
    cp.payment_date,
    c.id AS customer_id,
    up.full_name AS customer_name,
    cp.transaction_type,
    cp.transaction_number,
    cp.amount,
    cp.payment_method,
    cp.status,
    bp.partner_name AS collected_by_partner,
    e.full_name AS collected_by_employee
FROM customer_payments cp
JOIN customers c ON c.id = cp.customer_id
JOIN user_profiles up ON up.id = c.user_profile_id
LEFT JOIN business_partners bp ON bp.id = cp.collected_by_partner_id
LEFT JOIN employees e ON e.id = cp.collected_by_employee_id
WHERE cp.deleted_at IS NULL
ORDER BY cp.payment_date DESC;
```

---

### 6.2. v_customer_outstanding_balance (P2)

**Purpose:** Show outstanding balance for each customer across all transaction types.

```sql
CREATE OR REPLACE VIEW v_customer_outstanding_balance AS
SELECT
    c.id AS customer_id,
    up.full_name AS customer_name,

    -- Sales Orders
    COALESCE(SUM(so.total_amount) FILTER (WHERE so.payment_status != 'paid'), 0) AS outstanding_sales_orders,

    -- Service Orders
    COALESCE(SUM(svo.total_amount) FILTER (WHERE svo.payment_status != 'paid'), 0) AS outstanding_service_orders,

    -- POS Transactions
    COALESCE(SUM(pos.total_amount) FILTER (WHERE pos.payment_status != 'paid'), 0) AS outstanding_pos,

    -- Rentals
    COALESCE(SUM(rt.total_amount) FILTER (WHERE rt.payment_status != 'paid'), 0) AS outstanding_rentals,

    -- Total Outstanding
    COALESCE(SUM(so.total_amount) FILTER (WHERE so.payment_status != 'paid'), 0) +
    COALESCE(SUM(svo.total_amount) FILTER (WHERE svo.payment_status != 'paid'), 0) +
    COALESCE(SUM(pos.total_amount) FILTER (WHERE pos.payment_status != 'paid'), 0) +
    COALESCE(SUM(rt.total_amount) FILTER (WHERE rt.payment_status != 'paid'), 0) AS total_outstanding

FROM customers c
JOIN user_profiles up ON up.id = c.user_profile_id
LEFT JOIN sales_orders so ON so.customer_id = c.id AND so.deleted_at IS NULL
LEFT JOIN service_orders svo ON svo.customer_id = c.id AND svo.deleted_at IS NULL
LEFT JOIN pos_transactions pos ON pos.customer_id = c.id AND pos.deleted_at IS NULL
LEFT JOIN rental_transactions rt ON rt.customer_id = c.id AND rt.deleted_at IS NULL
WHERE c.deleted_at IS NULL
GROUP BY c.id, up.full_name;
```

---

### 6.3. v_inventory_valuation (P2)

**Purpose:** Current inventory value across all warehouses.

```sql
CREATE OR REPLACE VIEW v_inventory_valuation AS
SELECT
    ii.id AS inventory_item_id,
    i.name AS item_name,
    ii.sku,
    w.name AS warehouse_name,
    COALESCE(vcs.current_stock, 0) AS current_stock,
    COALESCE(ii.average_cost, ii.cost_price) AS unit_cost,
    COALESCE(vcs.current_stock, 0) * COALESCE(ii.average_cost, ii.cost_price) AS total_value
FROM inventory_items ii
JOIN items i ON i.id = ii.item_id
JOIN warehouses w ON w.id = ii.warehouse_id
LEFT JOIN v_current_stock vcs ON vcs.inventory_item_id = ii.id
WHERE ii.deleted_at IS NULL
  AND ii.is_active = true;
```

---

### 6.4. v_available_stock (P1)

**See Section 2.4 (stock_reservations)**

---

### 6.5. v_partner_revenue_report (P2)

**Purpose:** Partner performance across all transaction types.

```sql
CREATE OR REPLACE VIEW v_partner_revenue_report AS
SELECT
    bp.id AS partner_id,
    bp.partner_name,
    bp.partner_type,

    -- Sales Orders
    COUNT(DISTINCT so.id) AS sales_order_count,
    COALESCE(SUM(so.total_amount), 0) AS sales_order_revenue,

    -- POS
    COUNT(DISTINCT pos.id) AS pos_count,
    COALESCE(SUM(pos.total_amount), 0) AS pos_revenue,

    -- Service Orders
    COUNT(DISTINCT svo.id) AS service_order_count,
    COALESCE(SUM(svo.total_amount), 0) AS service_revenue,

    -- Rentals
    COUNT(DISTINCT rt.id) AS rental_count,
    COALESCE(SUM(rt.total_amount), 0) AS rental_revenue,

    -- Total
    COALESCE(SUM(so.total_amount), 0) +
    COALESCE(SUM(pos.total_amount), 0) +
    COALESCE(SUM(svo.total_amount), 0) +
    COALESCE(SUM(rt.total_amount), 0) AS total_revenue,

    -- Commission
    COALESCE(SUM(pc.commission_amount), 0) AS total_commission_earned

FROM business_partners bp
LEFT JOIN sales_orders so ON so.sales_partner_id = bp.id AND so.deleted_at IS NULL
LEFT JOIN pos_transactions pos ON pos.sales_partner_id = bp.id AND pos.deleted_at IS NULL
LEFT JOIN service_orders svo ON svo.sales_partner_id = bp.id AND svo.deleted_at IS NULL
LEFT JOIN rental_transactions rt ON rt.sales_partner_id = bp.id AND rt.deleted_at IS NULL
LEFT JOIN partner_commissions pc ON pc.partner_id = bp.id AND pc.deleted_at IS NULL
WHERE bp.deleted_at IS NULL
GROUP BY bp.id, bp.partner_name, bp.partner_type;
```

---

### 6.6. v_stock_reservation_summary (P1)

**Purpose:** Track active stock reservations.

```sql
CREATE OR REPLACE VIEW v_stock_reservation_summary AS
SELECT
    sr.inventory_item_id,
    i.name AS item_name,
    ii.sku,
    w.name AS warehouse_name,
    COUNT(sr.id) AS active_reservations,
    SUM(sr.reserved_quantity) AS total_reserved_quantity,
    SUM(sr.fulfilled_quantity) AS total_fulfilled_quantity,
    SUM(sr.remaining_quantity) AS total_remaining_quantity
FROM stock_reservations sr
JOIN inventory_items ii ON ii.id = sr.inventory_item_id
JOIN items i ON i.id = ii.item_id
JOIN warehouses w ON w.id = sr.warehouse_id
WHERE sr.status = 'active' AND sr.deleted_at IS NULL
GROUP BY sr.inventory_item_id, i.name, ii.sku, w.name;
```

---

## 7. MISSING FUNCTIONS

### 7.1. generate_payment_number() (P1)

**Purpose:** Auto-generate customer payment numbers (PAY-20251122-0001).

```sql
CREATE OR REPLACE FUNCTION generate_payment_number()
RETURNS TRIGGER AS $$
DECLARE
    v_date_part VARCHAR(8);
    v_sequence INTEGER;
    v_payment_number VARCHAR(100);
BEGIN
    -- Generate date part (YYYYMMDD)
    v_date_part := TO_CHAR(NEW.payment_date, 'YYYYMMDD');

    -- Get next sequence number for today
    SELECT COALESCE(MAX(CAST(SUBSTRING(payment_number FROM 13 FOR 4) AS INTEGER)), 0) + 1
    INTO v_sequence
    FROM customer_payments
    WHERE payment_number LIKE 'PAY-' || v_date_part || '-%';

    -- Format: PAY-20251122-0001
    v_payment_number := 'PAY-' || v_date_part || '-' || LPAD(v_sequence::TEXT, 4, '0');

    NEW.payment_number := v_payment_number;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_generate_payment_number
BEFORE INSERT ON customer_payments
FOR EACH ROW EXECUTE FUNCTION generate_payment_number();
```

---

### 7.2. generate_reservation_number() (P1)

**Purpose:** Auto-generate stock reservation numbers (RES-20251122-0001).

```sql
CREATE OR REPLACE FUNCTION generate_reservation_number()
RETURNS TRIGGER AS $$
DECLARE
    v_date_part VARCHAR(8);
    v_sequence INTEGER;
    v_reservation_number VARCHAR(100);
BEGIN
    v_date_part := TO_CHAR(NEW.reserved_at, 'YYYYMMDD');

    SELECT COALESCE(MAX(CAST(SUBSTRING(reservation_number FROM 13 FOR 4) AS INTEGER)), 0) + 1
    INTO v_sequence
    FROM stock_reservations
    WHERE reservation_number LIKE 'RES-' || v_date_part || '-%';

    v_reservation_number := 'RES-' || v_date_part || '-' || LPAD(v_sequence::TEXT, 4, '0');

    NEW.reservation_number := v_reservation_number;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_generate_reservation_number
BEFORE INSERT ON stock_reservations
FOR EACH ROW EXECUTE FUNCTION generate_reservation_number();
```

---

## 8. INTEGRATION POINTS

### 8.1. Customer Payments Integration

**Integrates With:**

- Sales Orders (payment tracking)
- Service Orders (payment tracking)
- POS Transactions (payment tracking)
- Rental Transactions (payment tracking)
- Partner Payments (reconciliation)
- Journal Entries (accounting)

**Data Flow:**

```
Customer Payment Created → Verify Payment → Update Transaction Status → Create Journal Entry
```

---

### 8.2. Stock Reservations Integration

**Integrates With:**

- Sales Orders (reserve stock when confirmed)
- Service Orders (reserve parts when scheduled)
- Rental Transactions (reserve equipment)
- Stock Movements (fulfill reservations)
- v_current_stock (show available stock)

**Data Flow:**

```
Order Confirmed → Create Reservation → Check Available Stock → Fulfill on Stock Movement
```

---

### 8.3. Journal Entries Integration

**Integrates With:**

- Customer Payments (cash/bank entries)
- Partner Payments (commission payouts)
- Purchase Orders (accounts payable)
- Sales Orders (accounts receivable)
- Expenses (expense tracking)

**Data Flow:**

```
Transaction Completed → Create Journal Entry → Post to Ledger → Generate Financial Reports
```

---

### 8.4. BP Commission Integration

**Integrates With:**

- Sales Orders (sales commission)
- POS Transactions (sales commission)
- Service Orders (service commission)
- Rental Transactions (rental commission)
- Partner Invoices (settlement)
- Partner Payments (payouts)

**Data Flow:**

```
Transaction Completed → Auto-Create Commission → Approve → Include in Invoice → Settle Payment
```

---

## 9. CRITICAL TYPOS TO FIX FIRST (P0)

### 9.1. TYPO 1: Missing 'C' in CREATE TABLE (P0 - CRITICAL)

**File:** 01_erp_database_schema.sql
**Line:** 300
**Current (WRONG):**

```sql
REATE TABLE employee_salaries (
```

**Correct:**

```sql
CREATE TABLE employee_salaries (
```

**Impact:** SQL execution will **FAIL** - entire File 01 deployment blocked
**Priority:** P0 - Must fix before deployment
**Effort:** 1 minute

---

### 9.2. TYPO 2: invoice_ststus → invoice_status (P0 - CRITICAL)

**File:** 02_erp_database_schema.sql
**Line:** 571
**Current (WRONG):**

```sql
status invoice_ststus NOT NULL DEFAULT 'draft',
```

**Context:** ENUM is defined correctly at Line 101:

```sql
CREATE TYPE invoice_status AS ENUM (
    'draft',
    'sent',
    'partially_paid',
    'paid',
    'overdue',
    'cancelled',
    'void'
);
```

**Correct:**

```sql
status invoice_status NOT NULL DEFAULT 'draft',
```

**Impact:** Table `partner_invoices` creation will **FAIL** - ENUM type not found
**Priority:** P0 - Must fix before deployment
**Effort:** 1 minute

---

## 10. PRIORITY CATEGORIZATION

### P0 (Blocks Deployment) - FIX IMMEDIATELY

| Item   | File    | Line | Description                         | Effort |
| ------ | ------- | ---- | ----------------------------------- | ------ |
| TYPO 1 | File 01 | 300  | `REATE TABLE` → `CREATE TABLE`      | 1 min  |
| TYPO 2 | File 02 | 571  | `invoice_ststus` → `invoice_status` | 1 min  |

**Total P0 Effort:** 2 minutes

---

### P1 (Blocks Core Features) - HIGH PRIORITY

| Item                              | Category         | Description                            | Effort     |
| --------------------------------- | ---------------- | -------------------------------------- | ---------- |
| customer_payments table           | Missing Table    | Track ALL customer payments            | 4 hours    |
| stock_reservations table          | Missing Table    | Prevent overselling                    | 6 hours    |
| journal_entries table             | Missing Table    | Accounting integration                 | 8 hours    |
| purchase_order_discounts table    | Missing Table    | PO discount tracking                   | 2 hours    |
| BP Commission Extension           | Business Logic   | Add service/rental commission triggers | 4.75 hours |
| Service Order Commission Trigger  | Missing Trigger  | Auto-create commission                 | 1.5 hours  |
| Rental Commission Trigger         | Missing Trigger  | Auto-create commission                 | 1.5 hours  |
| Customer Payment Status Trigger   | Missing Trigger  | Update transaction status              | 1 hour     |
| Stock Reservation Expire Function | Missing Function | Auto-expire reservations               | 0.5 hours  |
| v_available_stock view            | Missing View     | Show available stock                   | 0.5 hours  |
| v_stock_reservation_summary view  | Missing View     | Track reservations                     | 0.5 hours  |

**Total P1 Effort:** 30.25 hours

---

### P2 (Enhances Features) - MEDIUM PRIORITY

| Item                                | Category           | Description                          | Effort    |
| ----------------------------------- | ------------------ | ------------------------------------ | --------- |
| inventory_items modifications       | Table Modification | Add average_cost, last_purchase_cost | 2 hours   |
| stock_valuation_layers table        | Missing Table      | FIFO/LIFO costing                    | 6 hours   |
| v_customer_payment_history view     | Missing View       | Payment history report               | 0.5 hours |
| v_customer_outstanding_balance view | Missing View       | Customer AR report                   | 0.5 hours |
| v_inventory_valuation view          | Missing View       | Inventory value report               | 0.5 hours |
| v_partner_revenue_report view       | Missing View       | Partner performance                  | 0.5 hours |

**Total P2 Effort:** 10 hours

---

### P3 (Nice to Have) - LOW PRIORITY

| Item                             | Category      | Description                       | Effort  |
| -------------------------------- | ------------- | --------------------------------- | ------- |
| production_orders table          | Missing Table | Full production workflow          | 4 hours |
| production_order_items table     | Missing Table | Production BOM consumption        | 3 hours |
| production_order_materials table | Missing Table | Material issue/return             | 3 hours |
| Additional financial reports     | Missing Views | Trial Balance, P&L, Balance Sheet | 6 hours |

**Total P3 Effort:** 16 hours

---

## 11. IMPLEMENTATION ROADMAP

### Phase 1: Critical Fixes (P0) - 2 minutes

1. Fix TYPO 1 (File 01, Line 300)
2. Fix TYPO 2 (File 02, Line 571)
3. Deploy and verify schema creates successfully

---

### Phase 2: Core Payment & Stock Features (P1) - 30.25 hours

**Week 1:**

1. Create `customer_payments` table + triggers (4 hours)
2. Create `stock_reservations` table + triggers (6 hours)
3. Create `purchase_order_discounts` table (2 hours)
4. Implement BP Commission Extension (4.75 hours)
   - ALTER rental_transactions
   - CREATE service_order commission trigger
   - CREATE rental commission trigger
   - UPDATE views and constraints

**Week 2:** 5. Create `journal_entries` + `chart_of_accounts` tables (8 hours) 6. Create remaining P1 triggers and views (3.5 hours) 7. Testing and validation (2 hours)

---

### Phase 3: Enhanced Tracking (P2) - 10 hours

**Week 3:**

1. Modify `inventory_items` for cost tracking (2 hours)
2. Create `stock_valuation_layers` table (6 hours)
3. Create P2 views for reporting (2 hours)

---

### Phase 4: Production Module (P3) - 16 hours

**Future Sprint:**

1. Create production_orders module (10 hours)
2. Create financial reporting views (6 hours)

---

## 12. TESTING CHECKLIST

### P0 Testing

- [ ] File 01 executes without errors
- [ ] File 02 executes without errors
- [ ] All 73 tables created successfully

### P1 Testing

- [ ] customer_payments table accepts payments for all transaction types
- [ ] stock_reservations prevents overselling
- [ ] BP commission auto-creates for sales_order, pos, service_order, rental
- [ ] journal_entries double-entry validation works
- [ ] All P1 views return correct data

### P2 Testing

- [ ] inventory_items average_cost updates on purchase
- [ ] stock_valuation tracks FIFO layers correctly
- [ ] All P2 views return accurate financial data

---

## 13. SUMMARY METRICS

| Metric                              | Count       |
| ----------------------------------- | ----------- |
| **Existing Tables**                 | 73          |
| **Missing Critical Tables (P1)**    | 4           |
| **Missing Enhancement Tables (P2)** | 1           |
| **Missing Future Tables (P3)**      | 3           |
| **Tables to Modify**                | 1           |
| **Critical Typos (P0)**             | 2           |
| **Missing Triggers (P1)**           | 4           |
| **Missing Views (P1+P2)**           | 6           |
| **Missing Functions (P1)**          | 2           |
| **Total P0 Effort**                 | 2 minutes   |
| **Total P1 Effort**                 | 30.25 hours |
| **Total P2 Effort**                 | 10 hours    |
| **Total P3 Effort**                 | 16 hours    |
| **Total Implementation Effort**     | 56.25 hours |

---

## 14. GITHUB ISSUE RECOMMENDATIONS

### Issue #1: Critical Typos (P0)

**Title:** [P0] Fix critical SQL typos blocking deployment
**Labels:** P0, bug, deployment-blocker
**Estimate:** 5 minutes

### Issue #2: Customer Payments Module (P1)

**Title:** [P1] Implement customer_payments table and payment tracking
**Labels:** P1, feature, payments
**Estimate:** 4 hours

### Issue #3: Stock Reservations Module (P1)

**Title:** [P1] Implement stock_reservations to prevent overselling
**Labels:** P1, feature, inventory
**Estimate:** 6 hours

### Issue #4: BP Commission Extension (P1)

**Title:** [P1] Extend BP commission to service_orders and rental_transactions
**Labels:** P1, feature, business-partner
**Estimate:** 4.75 hours
**Description:** User requirement - BP should earn commission when bringing customers for ALL transaction types

### Issue #5: Accounting Integration (P1)

**Title:** [P1] Implement journal_entries and double-entry accounting
**Labels:** P1, feature, accounting
**Estimate:** 8 hours

### Issue #6: PO Discounts (P1)

**Title:** [P1] Implement purchase_order_discounts table
**Labels:** P1, feature, purchasing
**Estimate:** 2 hours

---

**END OF GAP ANALYSIS**

_Document Version: 1.0_
_Generated: November 22, 2025_
_Database Version: 2.0_
_Total Analysis Time: Comprehensive review of 13,658 lines of SQL_
