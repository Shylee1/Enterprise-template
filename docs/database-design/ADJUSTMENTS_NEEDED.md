# ERP DATABASE - ADJUSTMENTS NEEDED

**Version:** 1.0
**Date:** November 22, 2025
**Database:** PostgreSQL 14+
**Purpose:** Modifications to existing database objects
**Scope:** ALTER statements, constraint updates, view modifications, trigger updates

---

## 1. EXECUTIVE SUMMARY

### Overview

This document catalogs all **MODIFICATIONS** needed to existing database objects in the ERP system. Unlike NEW_TABLES.md which covers creating new objects, this document focuses on adjusting what already exists in the SQL files.

### Modification Counts

| Category                        | Count | Priority Distribution         |
| ------------------------------- | ----- | ----------------------------- |
| **Critical Typos to Fix**       | 2     | 2 P0 (Deployment Blockers)    |
| **Table Modifications (ALTER)** | 2     | 1 P1, 1 P2                    |
| **Constraint Updates**          | 1     | 1 P1                          |
| **View Updates**                | 1     | 1 P1                          |
| **Trigger Modifications**       | 0     | None (triggers are additions) |
| **Index Additions**             | 3     | 3 P1                          |
| **ENUM Type Updates**           | 1     | 1 P1                          |

### Priority Breakdown

**P0 (Critical - Deployment Blockers):**

- 2 SQL syntax typos that will cause execution failure

**P1 (High - Core Feature Requirements):**

- 1 table modification (rental_transactions - add BP fields)
- 1 constraint update (partner_commissions transaction types)
- 1 view update (v_partner_commission_summary)
- 3 index additions (rental_transactions BP indexes)
- 1 ENUM update (partner_commissions check constraint)

**P2 (Medium - Enhancement):**

- 1 table modification (inventory_items - add cost tracking fields)

**Total Estimated Effort:** 4 hours

---

## 2. CRITICAL TYPOS TO FIX (P0 - DEPLOYMENT BLOCKERS)

### 2.1. TYPO #1: Missing 'C' in CREATE TABLE

**File:** `01_erp_database_schema.sql`
**Line:** 300
**Severity:** P0 - Critical (SQL will fail to execute)
**Impact:** Entire File 01 deployment will fail

**Current (WRONG):**

```sql
REATE TABLE employee_salaries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    employee_id UUID NOT NULL REFERENCES employees(id),

    base_salary_amount NUMERIC(15, 2) CHECK (base_salary_amount >= 0),
```

**Corrected:**

```sql
CREATE TABLE employee_salaries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    employee_id UUID NOT NULL REFERENCES employees(id),

    base_salary_amount NUMERIC(15, 2) CHECK (base_salary_amount >= 0),
```

**Fix Action:**

- Open `01_erp_database_schema.sql`
- Navigate to line 300
- Change `REATE TABLE` to `CREATE TABLE`
- Save file

**Verification:**

```sql
-- After fix, verify table creation
SELECT table_name
FROM information_schema.tables
WHERE table_name = 'employee_salaries';
```

**Priority:** P0
**Effort:** 10 seconds
**Must Fix Before:** Any deployment

---

### 2.2. TYPO #2: invoice_ststus → invoice_status

**File:** `02_erp_database_schema.sql`
**Line:** 571
**Severity:** P0 - Critical (ENUM type not found)
**Impact:** partner_invoices table creation will fail

**Context - ENUM Defined Correctly (Line 101):**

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

**Current (WRONG - Line 571):**

```sql
    -- Status
    status invoice_ststus NOT NULL DEFAULT 'draft',
    payment_status payment_status NOT NULL DEFAULT 'unpaid',
```

**Corrected:**

```sql
    -- Status
    status invoice_status NOT NULL DEFAULT 'draft',
    payment_status payment_status NOT NULL DEFAULT 'unpaid',
```

**Fix Action:**

- Open `02_erp_database_schema.sql`
- Navigate to line 571 (within `partner_invoices` table definition)
- Change `invoice_ststus` to `invoice_status`
- Save file

**Verification:**

```sql
-- After fix, verify table creation
SELECT column_name, data_type, udt_name
FROM information_schema.columns
WHERE table_name = 'partner_invoices' AND column_name = 'status';
-- Expected: data_type = 'USER-DEFINED', udt_name = 'invoice_status'
```

**Priority:** P0
**Effort:** 10 seconds
**Must Fix Before:** Any deployment

---

## 3. TABLE MODIFICATIONS (ALTER STATEMENTS)

### 3.1. rental_transactions - Add Business Partner Fields (P1 - CRITICAL)

**Why This Is Needed:**

- User requirement: BP commission must work for rental transactions
- Currently rental_transactions has NO BP fields
- Other transaction types (sales_orders, pos_transactions, service_orders) already have these fields
- Without these fields, BP cannot earn commission on rental referrals

**File:** `02_erp_database_schema.sql`
**Current State (Lines 4625-4633):**

```sql
CREATE TABLE rental_transactions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    -- Identification
    rental_number VARCHAR(100) UNIQUE NOT NULL,
    rental_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- Customer
    customer_id UUID NOT NULL REFERENCES customers(id),

    -- Rental Type
    rental_type VARCHAR(20) NOT NULL DEFAULT 'individual' CHECK (rental_type IN (
        'package',      -- Rental paket bundling
        'individual'    -- Rental per item
    )),
    rental_package_id UUID REFERENCES rental_equipment_packages(id),
    ...
```

**Problem:** Missing 3 critical fields:

- ❌ No `sales_partner_id` (who referred this rental?)
- ❌ No `payment_collector_id` (who collects rental payments?)
- ❌ No `sales_channel_id` (marketing channel tracking)

**Required Modification:**

```sql
-- ============================================
-- ADJUSTMENT: Add Business Partner Fields to rental_transactions
-- Priority: P1 - Critical
-- Reason: Enable BP commission on rental transactions
-- Location: After customer_id field (after line 4633)
-- ============================================

ALTER TABLE rental_transactions
    ADD COLUMN sales_partner_id UUID REFERENCES business_partners(id),
    ADD COLUMN payment_collector_id UUID REFERENCES business_partners(id),
    ADD COLUMN sales_channel_id UUID REFERENCES sales_channels(id);

-- Add indexes for performance
CREATE INDEX idx_rental_transactions_sales_partner
    ON rental_transactions(sales_partner_id)
    WHERE deleted_at IS NULL;

CREATE INDEX idx_rental_transactions_payment_collector
    ON rental_transactions(payment_collector_id)
    WHERE deleted_at IS NULL;

CREATE INDEX idx_rental_transactions_sales_channel
    ON rental_transactions(sales_channel_id)
    WHERE deleted_at IS NULL;

-- Add column comments
COMMENT ON COLUMN rental_transactions.sales_partner_id IS
    'Business partner who referred/sold this rental (earns commission)';

COMMENT ON COLUMN rental_transactions.payment_collector_id IS
    'Business partner who collects rental payments (earns collection commission)';

COMMENT ON COLUMN rental_transactions.sales_channel_id IS
    'Marketing channel (Instagram, WhatsApp, Website, etc.) for analytics';
```

**Verification After Apply:**

```sql
-- Verify columns added
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_name = 'rental_transactions'
  AND column_name IN ('sales_partner_id', 'payment_collector_id', 'sales_channel_id');

-- Verify indexes created
SELECT indexname, indexdef
FROM pg_indexes
WHERE tablename = 'rental_transactions'
  AND indexname LIKE '%partner%';

-- Verify foreign keys work
SELECT conname, contype, confrelid::regclass AS references_table
FROM pg_constraint
WHERE conrelid = 'rental_transactions'::regclass
  AND conname LIKE '%partner%';
```

**Data Migration Notes:**

- Existing rental_transactions records will have NULL for these fields (allowed)
- No data loss or corruption risk
- Backward compatible (NULLable columns)
- Application layer must handle NULLs appropriately

**Priority:** P1 - Critical
**Effort:** 30 minutes (ALTER + indexes + testing)
**Dependencies:**

- Requires `business_partners` table (already exists)
- Requires `sales_channels` table (already exists)
- Required by: Commission trigger for rentals (in NEW_TABLES.md)

---

### 3.2. inventory_items - Add Cost Tracking Fields (P2 - ENHANCEMENT)

**Why This Is Needed:**

- Better cost management and margin analysis
- Track weighted average cost (auto-calculated from purchases)
- Track last purchase cost for comparison and repricing decisions
- Enable accurate COGS (Cost of Goods Sold) calculation

**File:** `01_erp_database_schema.sql`
**Current State (Lines 1438-1461):**

```sql
CREATE TABLE inventory_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    item_id UUID NOT NULL REFERENCES items(id),
    sku VARCHAR(100) UNIQUE,
    barcode VARCHAR(100) UNIQUE,
    initial_stock_quantity NUMERIC(15,3) NOT NULL CHECK (initial_stock_quantity >= 0),
    unit_id UUID NOT NULL REFERENCES units(id),
    cost_price NUMERIC(15,2) NOT NULL CHECK (cost_price >= 0),  -- Single cost only
    default_selling_price NUMERIC(15,2) NOT NULL CHECK (default_selling_price >= 0),
    warehouse_id UUID NOT NULL REFERENCES warehouses(id),
    ...
);
```

**Problem:**

- Only one `cost_price` field (static, manual)
- Cannot track cost changes over time
- Cannot calculate weighted average cost automatically
- Cannot compare current cost vs last purchase cost

**Required Modification:**

```sql
-- ============================================
-- ADJUSTMENT: Add Cost Tracking Fields to inventory_items
-- Priority: P2 - Enhancement
-- Reason: Better cost management and margin analysis
-- Location: After cost_price field (after line 1445)
-- ============================================

ALTER TABLE inventory_items
    ADD COLUMN average_cost NUMERIC(15,2) CHECK (average_cost >= 0),
    ADD COLUMN last_purchase_cost NUMERIC(15,2) CHECK (last_purchase_cost >= 0),
    ADD COLUMN last_purchase_date DATE;

-- Add column comments
COMMENT ON COLUMN inventory_items.cost_price IS
    'Initial/standard cost price (manual entry, reference only)';

COMMENT ON COLUMN inventory_items.average_cost IS
    'Weighted average cost (auto-calculated from purchase orders)';

COMMENT ON COLUMN inventory_items.last_purchase_cost IS
    'Most recent purchase cost (for cost comparison and repricing)';

COMMENT ON COLUMN inventory_items.last_purchase_date IS
    'Date of last purchase (for cost history tracking)';

-- Initialize average_cost from cost_price for existing records
UPDATE inventory_items
SET average_cost = cost_price
WHERE average_cost IS NULL AND deleted_at IS NULL;
```

**Associated Trigger (To Be Created):**

```sql
-- ============================================
-- TRIGGER: Update Average Cost on Purchase Receipt
-- ============================================
CREATE OR REPLACE FUNCTION update_inventory_average_cost()
RETURNS TRIGGER AS $$
DECLARE
    v_current_stock NUMERIC(15,3);
    v_current_avg_cost NUMERIC(15,2);
BEGIN
    -- Only update when quantity_received changes
    IF (TG_OP = 'UPDATE' AND NEW.quantity_received = OLD.quantity_received) THEN
        RETURN NEW;
    END IF;

    -- Get current stock and average cost
    SELECT
        COALESCE(SUM(sm.quantity_change), 0),
        COALESCE(ii.average_cost, ii.cost_price)
    INTO v_current_stock, v_current_avg_cost
    FROM inventory_items ii
    LEFT JOIN stock_movements sm ON sm.inventory_item_id = ii.id
    WHERE ii.id = NEW.inventory_item_id
    GROUP BY ii.id, ii.average_cost, ii.cost_price;

    -- Calculate weighted average cost
    -- Formula: ((Current Stock × Current Avg Cost) + (New Qty × New Cost)) / (Current Stock + New Qty)
    UPDATE inventory_items
    SET
        average_cost = CASE
            WHEN (v_current_stock + NEW.quantity_received) > 0 THEN
                ((v_current_avg_cost * v_current_stock) + (NEW.unit_cost * NEW.quantity_received))
                / (v_current_stock + NEW.quantity_received)
            ELSE
                NEW.unit_cost
        END,
        last_purchase_cost = NEW.unit_cost,
        last_purchase_date = CURRENT_DATE,
        updated_at = NOW()
    WHERE id = NEW.inventory_item_id;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_inventory_average_cost
AFTER INSERT OR UPDATE OF quantity_received ON purchase_order_items
FOR EACH ROW
WHEN (NEW.quantity_received > 0)
EXECUTE FUNCTION update_inventory_average_cost();

COMMENT ON FUNCTION update_inventory_average_cost() IS
    'Auto-calculates weighted average cost when purchase orders are received';
```

**Verification After Apply:**

```sql
-- Verify columns added
SELECT column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_name = 'inventory_items'
  AND column_name IN ('average_cost', 'last_purchase_cost', 'last_purchase_date');

-- Test average cost calculation (after creating trigger)
-- 1. Create test purchase order item
-- 2. Verify average_cost updated
-- 3. Verify last_purchase_cost and last_purchase_date updated

-- Verify trigger exists
SELECT trigger_name, event_manipulation, event_object_table, action_statement
FROM information_schema.triggers
WHERE trigger_name = 'trigger_update_inventory_average_cost';
```

**Data Migration Notes:**

- All new columns are NULLable (safe for existing records)
- UPDATE statement initializes average_cost from cost_price
- Existing records will have NULL for last_purchase_cost/date until next purchase
- No data loss risk

**Priority:** P2 - Medium
**Effort:** 1 hour (ALTER + trigger + testing)
**Dependencies:**

- Requires `purchase_order_items` table (already exists)
- Requires `stock_movements` table (already exists)
- Enhances: Inventory valuation reporting

---

## 4. CONSTRAINT MODIFICATIONS

### 4.1. partner_commissions - Update Transaction Type CHECK Constraint (P1)

**Why This Is Needed:**

- Add 'rental_transaction' to allowed transaction types
- Enable commission creation for rental transactions
- Align with user requirement: BP earns commission on ALL transaction types

**File:** `02_erp_database_schema.sql`
**Current State (Line 502):**

```sql
CREATE TABLE partner_commissions (
    ...
    -- Source Transaction (Polymorphic)
    transaction_type VARCHAR(50) NOT NULL CHECK (transaction_type IN ('sales_order', 'pos_transaction', 'service_order')),
    ...
);
```

**Problem:**

- ❌ 'rental_transaction' NOT in allowed values
- Inserting commission for rental will fail CHECK constraint
- Inconsistent with other transaction types (sales, POS, service all supported)

**Required Modification:**

```sql
-- ============================================
-- ADJUSTMENT: Update partner_commissions Transaction Type Constraint
-- Priority: P1 - Critical
-- Reason: Allow commission for rental_transactions
-- ============================================

-- Step 1: Drop existing CHECK constraint
ALTER TABLE partner_commissions
DROP CONSTRAINT IF EXISTS partner_commissions_transaction_type_check;

-- Step 2: Add updated CHECK constraint with rental_transaction
ALTER TABLE partner_commissions
ADD CONSTRAINT partner_commissions_transaction_type_check
CHECK (transaction_type IN (
    'sales_order',
    'pos_transaction',
    'service_order',
    'rental_transaction'  -- NEW: Allow rental commissions
));

-- Add comment
COMMENT ON CONSTRAINT partner_commissions_transaction_type_check ON partner_commissions IS
    'Allowed transaction types: sales_order, pos_transaction, service_order, rental_transaction';
```

**Verification After Apply:**

```sql
-- Verify constraint updated
SELECT conname, contype, pg_get_constraintdef(oid) AS constraint_definition
FROM pg_constraint
WHERE conrelid = 'partner_commissions'::regclass
  AND conname = 'partner_commissions_transaction_type_check';

-- Test constraint allows rental_transaction
INSERT INTO partner_commissions (
    commission_number,
    partner_id,
    transaction_type,  -- Should accept 'rental_transaction'
    transaction_id,
    transaction_date,
    sales_amount,
    commission_rate,
    commission_amount
) VALUES (
    'TEST-RENTAL-COMMISSION',
    (SELECT id FROM business_partners LIMIT 1),
    'rental_transaction',  -- Test this value
    gen_random_uuid(),
    NOW(),
    1000000,
    5.0,
    50000
);

-- Clean up test
DELETE FROM partner_commissions WHERE commission_number = 'TEST-RENTAL-COMMISSION';
```

**Data Migration Notes:**

- No existing data affected (constraint relaxation, not restriction)
- Backward compatible
- No rollback needed if reverted

**Priority:** P1 - Critical
**Effort:** 15 minutes
**Dependencies:**

- Required by: Commission trigger for rental_transactions (in NEW_TABLES.md)

---

## 5. VIEW UPDATES

### 5.1. v_partner_commission_summary - Add Rental Transaction Tracking (P1)

**Why This Is Needed:**

- View currently may not include rental_transaction count/amounts
- Dashboard and reports need unified commission summary across ALL transaction types
- Ensure rental commissions visible in partner performance reports

**File:** `02_erp_database_schema.sql`
**Current State (Lines 6692+):**

```sql
CREATE OR REPLACE VIEW v_partner_commission_summary AS
SELECT
    pc.id,
    pc.commission_number,
    pc.transaction_date,
    pc.transaction_type,
    pc.transaction_number,
    pc.status,

    -- Partner Info
    bp.id AS partner_id,
    CASE WHEN bp.partner_type = 'company' THEN bp.company_name ELSE up.full_name END AS partner_name,
    bp.partner_type,
    bp.relationship_type,

    -- Customer
    pc.customer_name,

    -- Commission Details
    pc.sales_amount,
    pc.commission_rate,
    pc.commission_amount,
    pc.commission_type,
    ...
FROM partner_commissions pc
JOIN business_partners bp ON bp.id = pc.partner_id
LEFT JOIN user_profiles up ON up.id = bp.user_profile_id
WHERE pc.deleted_at IS NULL;
```

**Required Update:**

```sql
-- ============================================
-- ADJUSTMENT: Update v_partner_commission_summary View
-- Priority: P1 - Critical
-- Reason: Include rental_transaction aggregates
-- ============================================

CREATE OR REPLACE VIEW v_partner_commission_summary AS
SELECT
    bp.id AS partner_id,
    bp.partner_name,
    bp.partner_type,
    bp.relationship_type,

    -- Transaction Counts by Type
    COUNT(pc.id) FILTER (WHERE pc.transaction_type = 'sales_order') AS total_sales_orders,
    COUNT(pc.id) FILTER (WHERE pc.transaction_type = 'pos_transaction') AS total_pos_transactions,
    COUNT(pc.id) FILTER (WHERE pc.transaction_type = 'service_order') AS total_service_orders,
    COUNT(pc.id) FILTER (WHERE pc.transaction_type = 'rental_transaction') AS total_rental_transactions,  -- NEW
    COUNT(pc.id) AS total_commissions,

    -- Sales Amounts by Type
    COALESCE(SUM(pc.sales_amount) FILTER (WHERE pc.transaction_type = 'sales_order'), 0) AS sales_order_amount,
    COALESCE(SUM(pc.sales_amount) FILTER (WHERE pc.transaction_type = 'pos_transaction'), 0) AS pos_transaction_amount,
    COALESCE(SUM(pc.sales_amount) FILTER (WHERE pc.transaction_type = 'service_order'), 0) AS service_order_amount,
    COALESCE(SUM(pc.sales_amount) FILTER (WHERE pc.transaction_type = 'rental_transaction'), 0) AS rental_transaction_amount,  -- NEW
    SUM(pc.sales_amount) AS total_sales,

    -- Commission Amounts by Type
    COALESCE(SUM(pc.commission_amount) FILTER (WHERE pc.transaction_type = 'sales_order'), 0) AS sales_order_commission,
    COALESCE(SUM(pc.commission_amount) FILTER (WHERE pc.transaction_type = 'pos_transaction'), 0) AS pos_commission,
    COALESCE(SUM(pc.commission_amount) FILTER (WHERE pc.transaction_type = 'service_order'), 0) AS service_commission,
    COALESCE(SUM(pc.commission_amount) FILTER (WHERE pc.transaction_type = 'rental_transaction'), 0) AS rental_commission,  -- NEW
    SUM(pc.commission_amount) AS total_commission_earned,

    -- Commission Status Breakdown
    COALESCE(SUM(pc.commission_amount) FILTER (WHERE pc.status = 'pending'), 0) AS pending_commission,
    COALESCE(SUM(pc.commission_amount) FILTER (WHERE pc.status = 'approved'), 0) AS approved_commission,
    COALESCE(SUM(pc.commission_amount) FILTER (WHERE pc.status = 'paid'), 0) AS paid_commission,
    COALESCE(SUM(pc.commission_amount) FILTER (WHERE pc.status = 'cancelled'), 0) AS cancelled_commission,

    -- Latest Activity
    MAX(pc.transaction_date) AS last_transaction_date,
    MAX(pc.created_at) AS last_commission_created

FROM business_partners bp
LEFT JOIN partner_commissions pc ON pc.partner_id = bp.id AND pc.deleted_at IS NULL
WHERE bp.deleted_at IS NULL
GROUP BY bp.id, bp.partner_name, bp.partner_type, bp.relationship_type
ORDER BY total_commission_earned DESC;

COMMENT ON VIEW v_partner_commission_summary IS
    'Partner commission summary with breakdown by transaction type (sales, POS, service, rental)';
```

**Verification After Apply:**

```sql
-- Verify view updated
SELECT viewname, definition
FROM pg_views
WHERE viewname = 'v_partner_commission_summary';

-- Test view returns rental data
SELECT
    partner_name,
    total_rental_transactions,
    rental_transaction_amount,
    rental_commission
FROM v_partner_commission_summary
WHERE total_rental_transactions > 0;

-- Verify column names
SELECT column_name
FROM information_schema.columns
WHERE table_name = 'v_partner_commission_summary'
  AND column_name LIKE '%rental%';
```

**Priority:** P1 - Critical
**Effort:** 30 minutes
**Dependencies:**

- Depends on: partner_commissions constraint update (Section 4.1)
- Depends on: rental_transactions BP fields (Section 3.1)

---

## 6. TRIGGER MODIFICATIONS

**No existing triggers require modification.**

All trigger work involves **creating NEW triggers** for:

- Service order commission creation
- Rental transaction commission creation
- Customer payment status updates

See **NEW_TABLES.md** for new trigger definitions.

---

## 7. INDEX ADDITIONS

All index additions are covered in Section 3.1 (rental_transactions modification).

**Summary:**

- `idx_rental_transactions_sales_partner`
- `idx_rental_transactions_payment_collector`
- `idx_rental_transactions_sales_channel`

---

## 8. ENUM TYPE MODIFICATIONS

**No ENUM types require modification.**

The constraint update in Section 4.1 handles adding 'rental_transaction' to allowed values via CHECK constraint (not ENUM).

**Note:** If future requirements demand true ENUM type for transaction_type, migration would require:

1. Create new ENUM with all values
2. ALTER table to change column type
3. Drop old ENUM (if not used elsewhere)

---

## 9. DEPLOYMENT ORDER

**CRITICAL:** Apply adjustments in this exact order to avoid dependency issues:

```sql
-- ============================================
-- DEPLOYMENT SCRIPT: Database Adjustments
-- Version: 1.0
-- Date: 2025-11-22
-- ============================================

BEGIN;

-- ============================================
-- STEP 1: FIX TYPOS (P0 - DEPLOYMENT BLOCKERS)
-- ============================================
-- Manual file edits (not SQL commands):
-- 1. Edit 01_erp_database_schema.sql line 300: REATE → CREATE
-- 2. Edit 02_erp_database_schema.sql line 571: invoice_ststus → invoice_status
-- 3. Save both files
-- 4. Re-deploy schema files
-- NOTE: Skip to Step 2 if schema already deployed and typos fixed manually

-- ============================================
-- STEP 2: MODIFY CONSTRAINTS (Allow New Data)
-- ============================================

-- 2.1. Update partner_commissions transaction type constraint
ALTER TABLE partner_commissions
DROP CONSTRAINT IF EXISTS partner_commissions_transaction_type_check;

ALTER TABLE partner_commissions
ADD CONSTRAINT partner_commissions_transaction_type_check
CHECK (transaction_type IN ('sales_order', 'pos_transaction', 'service_order', 'rental_transaction'));

-- Verification
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'partner_commissions_transaction_type_check'
          AND pg_get_constraintdef(oid) LIKE '%rental_transaction%'
    ) THEN
        RAISE EXCEPTION 'Constraint update failed: rental_transaction not in CHECK constraint';
    END IF;
    RAISE NOTICE 'Step 2 completed: Constraints updated';
END $$;

-- ============================================
-- STEP 3: ALTER TABLES (Add Columns)
-- ============================================

-- 3.1. Add BP fields to rental_transactions (P1 - Critical)
ALTER TABLE rental_transactions
    ADD COLUMN IF NOT EXISTS sales_partner_id UUID REFERENCES business_partners(id),
    ADD COLUMN IF NOT EXISTS payment_collector_id UUID REFERENCES business_partners(id),
    ADD COLUMN IF NOT EXISTS sales_channel_id UUID REFERENCES sales_channels(id);

COMMENT ON COLUMN rental_transactions.sales_partner_id IS
    'Business partner who referred/sold this rental (earns commission)';
COMMENT ON COLUMN rental_transactions.payment_collector_id IS
    'Business partner who collects rental payments (earns collection commission)';
COMMENT ON COLUMN rental_transactions.sales_channel_id IS
    'Marketing channel (Instagram, WhatsApp, Website, etc.) for analytics';

-- 3.2. Add cost tracking fields to inventory_items (P2 - Enhancement)
ALTER TABLE inventory_items
    ADD COLUMN IF NOT EXISTS average_cost NUMERIC(15,2) CHECK (average_cost >= 0),
    ADD COLUMN IF NOT EXISTS last_purchase_cost NUMERIC(15,2) CHECK (last_purchase_cost >= 0),
    ADD COLUMN IF NOT EXISTS last_purchase_date DATE;

COMMENT ON COLUMN inventory_items.cost_price IS
    'Initial/standard cost price (manual entry, reference only)';
COMMENT ON COLUMN inventory_items.average_cost IS
    'Weighted average cost (auto-calculated from purchase orders)';
COMMENT ON COLUMN inventory_items.last_purchase_cost IS
    'Most recent purchase cost (for cost comparison and repricing)';
COMMENT ON COLUMN inventory_items.last_purchase_date IS
    'Date of last purchase (for cost history tracking)';

-- Initialize average_cost for existing records
UPDATE inventory_items
SET average_cost = cost_price
WHERE average_cost IS NULL AND deleted_at IS NULL;

-- Verification
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'rental_transactions' AND column_name = 'sales_partner_id'
    ) THEN
        RAISE EXCEPTION 'Column addition failed: sales_partner_id not found';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'inventory_items' AND column_name = 'average_cost'
    ) THEN
        RAISE EXCEPTION 'Column addition failed: average_cost not found';
    END IF;

    RAISE NOTICE 'Step 3 completed: Columns added';
END $$;

-- ============================================
-- STEP 4: CREATE INDEXES
-- ============================================

-- 4.1. Rental transactions BP indexes
CREATE INDEX IF NOT EXISTS idx_rental_transactions_sales_partner
    ON rental_transactions(sales_partner_id)
    WHERE deleted_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_rental_transactions_payment_collector
    ON rental_transactions(payment_collector_id)
    WHERE deleted_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_rental_transactions_sales_channel
    ON rental_transactions(sales_channel_id)
    WHERE deleted_at IS NULL;

-- Verification
DO $$
BEGIN
    IF (SELECT COUNT(*) FROM pg_indexes
        WHERE tablename = 'rental_transactions'
          AND indexname LIKE '%partner%') < 2 THEN
        RAISE EXCEPTION 'Index creation failed: Missing BP indexes';
    END IF;
    RAISE NOTICE 'Step 4 completed: Indexes created';
END $$;

-- ============================================
-- STEP 5: UPDATE VIEWS
-- ============================================

-- 5.1. Update v_partner_commission_summary
CREATE OR REPLACE VIEW v_partner_commission_summary AS
SELECT
    bp.id AS partner_id,
    bp.partner_name,
    bp.partner_type,
    bp.relationship_type,

    -- Transaction Counts
    COUNT(pc.id) FILTER (WHERE pc.transaction_type = 'sales_order') AS total_sales_orders,
    COUNT(pc.id) FILTER (WHERE pc.transaction_type = 'pos_transaction') AS total_pos_transactions,
    COUNT(pc.id) FILTER (WHERE pc.transaction_type = 'service_order') AS total_service_orders,
    COUNT(pc.id) FILTER (WHERE pc.transaction_type = 'rental_transaction') AS total_rental_transactions,
    COUNT(pc.id) AS total_commissions,

    -- Sales Amounts
    COALESCE(SUM(pc.sales_amount) FILTER (WHERE pc.transaction_type = 'sales_order'), 0) AS sales_order_amount,
    COALESCE(SUM(pc.sales_amount) FILTER (WHERE pc.transaction_type = 'pos_transaction'), 0) AS pos_transaction_amount,
    COALESCE(SUM(pc.sales_amount) FILTER (WHERE pc.transaction_type = 'service_order'), 0) AS service_order_amount,
    COALESCE(SUM(pc.sales_amount) FILTER (WHERE pc.transaction_type = 'rental_transaction'), 0) AS rental_transaction_amount,
    SUM(pc.sales_amount) AS total_sales,

    -- Commission Amounts
    COALESCE(SUM(pc.commission_amount) FILTER (WHERE pc.transaction_type = 'sales_order'), 0) AS sales_order_commission,
    COALESCE(SUM(pc.commission_amount) FILTER (WHERE pc.transaction_type = 'pos_transaction'), 0) AS pos_commission,
    COALESCE(SUM(pc.commission_amount) FILTER (WHERE pc.transaction_type = 'service_order'), 0) AS service_commission,
    COALESCE(SUM(pc.commission_amount) FILTER (WHERE pc.transaction_type = 'rental_transaction'), 0) AS rental_commission,
    SUM(pc.commission_amount) AS total_commission_earned,

    -- Status Breakdown
    COALESCE(SUM(pc.commission_amount) FILTER (WHERE pc.status = 'pending'), 0) AS pending_commission,
    COALESCE(SUM(pc.commission_amount) FILTER (WHERE pc.status = 'approved'), 0) AS approved_commission,
    COALESCE(SUM(pc.commission_amount) FILTER (WHERE pc.status = 'paid'), 0) AS paid_commission,
    COALESCE(SUM(pc.commission_amount) FILTER (WHERE pc.status = 'cancelled'), 0) AS cancelled_commission,

    -- Latest Activity
    MAX(pc.transaction_date) AS last_transaction_date,
    MAX(pc.created_at) AS last_commission_created

FROM business_partners bp
LEFT JOIN partner_commissions pc ON pc.partner_id = bp.id AND pc.deleted_at IS NULL
WHERE bp.deleted_at IS NULL
GROUP BY bp.id, bp.partner_name, bp.partner_type, bp.relationship_type
ORDER BY total_commission_earned DESC;

COMMENT ON VIEW v_partner_commission_summary IS
    'Partner commission summary with breakdown by transaction type (sales, POS, service, rental)';

-- Verification
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'v_partner_commission_summary'
          AND column_name = 'total_rental_transactions'
    ) THEN
        RAISE EXCEPTION 'View update failed: rental columns not found';
    END IF;
    RAISE NOTICE 'Step 5 completed: Views updated';
END $$;

-- ============================================
-- STEP 6: CREATE AVERAGE COST TRIGGER (P2)
-- ============================================

CREATE OR REPLACE FUNCTION update_inventory_average_cost()
RETURNS TRIGGER AS $$
DECLARE
    v_current_stock NUMERIC(15,3);
    v_current_avg_cost NUMERIC(15,2);
BEGIN
    -- Only update when quantity_received changes
    IF (TG_OP = 'UPDATE' AND NEW.quantity_received = OLD.quantity_received) THEN
        RETURN NEW;
    END IF;

    -- Get current stock and average cost
    SELECT
        COALESCE(SUM(sm.quantity_change), 0),
        COALESCE(ii.average_cost, ii.cost_price)
    INTO v_current_stock, v_current_avg_cost
    FROM inventory_items ii
    LEFT JOIN stock_movements sm ON sm.inventory_item_id = ii.id
    WHERE ii.id = NEW.inventory_item_id
    GROUP BY ii.id, ii.average_cost, ii.cost_price;

    -- Calculate weighted average cost
    UPDATE inventory_items
    SET
        average_cost = CASE
            WHEN (v_current_stock + NEW.quantity_received) > 0 THEN
                ((v_current_avg_cost * v_current_stock) + (NEW.unit_cost * NEW.quantity_received))
                / (v_current_stock + NEW.quantity_received)
            ELSE
                NEW.unit_cost
        END,
        last_purchase_cost = NEW.unit_cost,
        last_purchase_date = CURRENT_DATE,
        updated_at = NOW()
    WHERE id = NEW.inventory_item_id;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_update_inventory_average_cost ON purchase_order_items;

CREATE TRIGGER trigger_update_inventory_average_cost
AFTER INSERT OR UPDATE OF quantity_received ON purchase_order_items
FOR EACH ROW
WHEN (NEW.quantity_received > 0)
EXECUTE FUNCTION update_inventory_average_cost();

COMMENT ON FUNCTION update_inventory_average_cost() IS
    'Auto-calculates weighted average cost when purchase orders are received';

-- Verification
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.triggers
        WHERE trigger_name = 'trigger_update_inventory_average_cost'
    ) THEN
        RAISE EXCEPTION 'Trigger creation failed: average cost trigger not found';
    END IF;
    RAISE NOTICE 'Step 6 completed: Triggers created';
END $$;

-- ============================================
-- FINAL VERIFICATION
-- ============================================

DO $$
DECLARE
    v_adjustment_count INTEGER := 0;
BEGIN
    -- Count successful adjustments
    SELECT COUNT(*) INTO v_adjustment_count
    FROM (
        SELECT 1 WHERE EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'rental_transactions' AND column_name = 'sales_partner_id')
        UNION ALL
        SELECT 1 WHERE EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'inventory_items' AND column_name = 'average_cost')
        UNION ALL
        SELECT 1 WHERE EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'partner_commissions_transaction_type_check')
        UNION ALL
        SELECT 1 WHERE EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'v_partner_commission_summary' AND column_name = 'total_rental_transactions')
        UNION ALL
        SELECT 1 WHERE EXISTS (SELECT 1 FROM information_schema.triggers WHERE trigger_name = 'trigger_update_inventory_average_cost')
    ) t;

    IF v_adjustment_count = 5 THEN
        RAISE NOTICE '====================================';
        RAISE NOTICE 'ALL ADJUSTMENTS COMPLETED SUCCESSFULLY';
        RAISE NOTICE '====================================';
        RAISE NOTICE 'Adjustments applied: %', v_adjustment_count;
    ELSE
        RAISE WARNING 'Some adjustments may have failed. Expected 5, got %', v_adjustment_count;
    END IF;
END $$;

COMMIT;
```

---

## 10. ROLLBACK PLAN

**In case adjustments cause issues, use this rollback procedure:**

```sql
-- ============================================
-- ROLLBACK SCRIPT: Database Adjustments
-- ============================================

BEGIN;

-- ============================================
-- ROLLBACK STEP 1: Remove Trigger
-- ============================================
DROP TRIGGER IF EXISTS trigger_update_inventory_average_cost ON purchase_order_items;
DROP FUNCTION IF EXISTS update_inventory_average_cost();

-- ============================================
-- ROLLBACK STEP 2: Revert View
-- ============================================
-- NOTE: You must restore the original view definition from backup
-- Or manually remove rental_transaction columns from SELECT

-- ============================================
-- ROLLBACK STEP 3: Drop Indexes
-- ============================================
DROP INDEX IF EXISTS idx_rental_transactions_sales_partner;
DROP INDEX IF EXISTS idx_rental_transactions_payment_collector;
DROP INDEX IF EXISTS idx_rental_transactions_sales_channel;

-- ============================================
-- ROLLBACK STEP 4: Remove Columns
-- ============================================
-- WARNING: This will DELETE ALL DATA in these columns

-- 4.1. Remove inventory_items cost tracking
ALTER TABLE inventory_items
    DROP COLUMN IF EXISTS average_cost,
    DROP COLUMN IF EXISTS last_purchase_cost,
    DROP COLUMN IF EXISTS last_purchase_date;

-- 4.2. Remove rental_transactions BP fields
ALTER TABLE rental_transactions
    DROP COLUMN IF EXISTS sales_partner_id,
    DROP COLUMN IF EXISTS payment_collector_id,
    DROP COLUMN IF EXISTS sales_channel_id;

-- ============================================
-- ROLLBACK STEP 5: Revert Constraint
-- ============================================
ALTER TABLE partner_commissions
DROP CONSTRAINT IF EXISTS partner_commissions_transaction_type_check;

ALTER TABLE partner_commissions
ADD CONSTRAINT partner_commissions_transaction_type_check
CHECK (transaction_type IN ('sales_order', 'pos_transaction', 'service_order'));
-- NOTE: rental_transaction removed

COMMIT;

-- Verification
SELECT 'Rollback completed' AS status;
```

**IMPORTANT ROLLBACK NOTES:**

- Rollback will **DELETE ALL DATA** in removed columns
- If rental commissions already created, they will become invalid (constraint violation)
- If average cost already calculated, historical data lost
- **Before rollback:** Export data if needed for recovery
- **Test rollback** in development environment first

---

## 11. TESTING CHECKLIST

### Pre-Deployment Testing

- [ ] **Typo Fix Verification**

  ```sql
  -- Test File 01 executes without syntax errors
  psql -d test_db -f 01_erp_database_schema.sql

  -- Test File 02 executes without syntax errors
  psql -d test_db -f 02_erp_database_schema.sql
  ```

- [ ] **Constraint Update Test**

  ```sql
  -- Verify rental_transaction allowed
  INSERT INTO partner_commissions (
      commission_number, partner_id, transaction_type, transaction_id,
      transaction_date, sales_amount, commission_rate, commission_amount
  ) VALUES (
      'TEST-RENTAL-001',
      (SELECT id FROM business_partners LIMIT 1),
      'rental_transaction',  -- Should work
      gen_random_uuid(), NOW(), 100000, 5.0, 5000
  );

  -- Cleanup
  DELETE FROM partner_commissions WHERE commission_number = 'TEST-RENTAL-001';
  ```

- [ ] **Column Addition Test**

  ```sql
  -- Verify rental_transactions has BP fields
  SELECT column_name, data_type
  FROM information_schema.columns
  WHERE table_name = 'rental_transactions'
    AND column_name IN ('sales_partner_id', 'payment_collector_id');

  -- Verify inventory_items has cost fields
  SELECT column_name, data_type
  FROM information_schema.columns
  WHERE table_name = 'inventory_items'
    AND column_name IN ('average_cost', 'last_purchase_cost');
  ```

- [ ] **Index Performance Test**

  ```sql
  -- Verify indexes used in queries
  EXPLAIN ANALYZE
  SELECT * FROM rental_transactions
  WHERE sales_partner_id = (SELECT id FROM business_partners LIMIT 1);
  -- Should use idx_rental_transactions_sales_partner
  ```

- [ ] **View Data Test**
  ```sql
  -- Verify view returns rental data
  SELECT partner_name, total_rental_transactions, rental_commission
  FROM v_partner_commission_summary
  ORDER BY rental_commission DESC;
  ```

### Post-Deployment Testing

- [ ] **Existing Data Integrity**

  ```sql
  -- Verify no data corruption
  SELECT COUNT(*) FROM rental_transactions WHERE deleted_at IS NULL;
  SELECT COUNT(*) FROM inventory_items WHERE deleted_at IS NULL;
  SELECT COUNT(*) FROM partner_commissions WHERE deleted_at IS NULL;
  ```

- [ ] **New Features Work**

  ```sql
  -- Test: Create rental with BP
  INSERT INTO rental_transactions (
      rental_number, customer_id, sales_partner_id, ...
  ) VALUES (...);

  -- Test: Average cost updates on purchase
  -- (Create purchase order, receive items, verify average_cost changed)
  ```

- [ ] **Performance Not Degraded**
  ```sql
  -- Compare query times before/after
  EXPLAIN ANALYZE SELECT * FROM rental_transactions LIMIT 100;
  EXPLAIN ANALYZE SELECT * FROM v_partner_commission_summary;
  ```

---

## 12. IMPLEMENTATION SCRIPT (PRODUCTION-READY)

**See Section 9: Deployment Order** for complete, copy-paste ready SQL script.

**Usage:**

```bash
# Download deployment script
# Save as: database_adjustments.sql

# Apply to database
psql -d your_database_name -f database_adjustments.sql

# Monitor output for errors
# All steps include verification and error handling
```

---

## 13. SUMMARY METRICS

| Metric                  | Count          | Effort      |
| ----------------------- | -------------- | ----------- |
| **Critical Typos**      | 2              | 30 seconds  |
| **Table Modifications** | 2              | 1.5 hours   |
| **Constraint Updates**  | 1              | 15 minutes  |
| **View Updates**        | 1              | 30 minutes  |
| **Index Additions**     | 3              | 15 minutes  |
| **Trigger Additions**   | 1              | 45 minutes  |
| **TOTAL**               | 10 adjustments | **4 hours** |

**Priority Breakdown:**

- P0 (Deployment Blockers): 2 typos - **30 seconds**
- P1 (Critical Features): 7 items - **2.5 hours**
- P2 (Enhancements): 2 items - **1 hour**

---

## 14. DEPENDENCIES MAP

```
Deployment Order Dependencies:

P0: Typo Fixes
    ↓
    Required by: All subsequent deployments

P1: Constraint Update (partner_commissions)
    ↓
    Enables: Rental commission creation
    Required by: Rental commission trigger (NEW_TABLES.md)

P1: Table Modification (rental_transactions)
    ↓
    Adds: sales_partner_id, payment_collector_id, sales_channel_id
    Enables: BP commission on rentals
    Required by: Rental commission trigger (NEW_TABLES.md)

P1: Index Creation
    ↓
    Improves: Query performance for BP filters
    Optional but recommended: Deploy with table modification

P1: View Update (v_partner_commission_summary)
    ↓
    Depends on: Constraint update + Table modification
    Enables: Rental commission reporting

P2: Table Modification (inventory_items)
    ↓
    Adds: average_cost, last_purchase_cost, last_purchase_date
    Enables: Better cost tracking

P2: Trigger Creation (average cost)
    ↓
    Depends on: inventory_items modification
    Enables: Auto-calculation of weighted average cost
```

---

**END OF ADJUSTMENTS_NEEDED.md**

_Document Version: 1.0_
_Generated: November 22, 2025_
_Database Version: 2.0_
_Total Adjustments: 10_
_Estimated Implementation Time: 4 hours_
