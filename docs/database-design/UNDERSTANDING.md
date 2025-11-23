# ERP DATABASE IMPLEMENTATION - COMPREHENSIVE UNDERSTANDING

**Version:** 2.0 (Modular Structure)
**Last Updated:** January 2025
**Total Lines of Code:** 13,658 lines
**Database:** PostgreSQL 14+

---

## 1. TOTAL TABLES COUNT AND BREAKDOWN

### File Distribution

- **File 01 (01_erp_database_schema.sql):** 49 tables (Master Data & Inventory)
- **File 02 (02_erp_database_schema.sql):** 41 tables (Transactions & Operations)
- **Total Tables:** 90 tables

### Tables by Module

#### **Module 1: User Management & CRM** (10 tables)

File 01:

- `user_profiles` - Base authentication extension
- `customers` - Individual/company customers
- `customer_contacts` - Contact persons for companies
- `employees` - Staff management
- `employee_salaries` - Salary tracking
- `job_titles` - Position classifications
- `business_partners` - Referral agents & collectors
- `roles` - User role definitions
- `discounts` - Discount configurations
- `sales_channels` - Marketing channels

#### **Module 2: Supplier Management** (4 tables)

File 01:

- `supplier_categories` - Supplier classifications
- `suppliers` - Vendor information (goods/services)
- `supplier_contacts` - Supplier contact persons

File 02:

- `purchase_order_cost_types` - Additional cost types

#### **Module 3: Inventory Management** (16 tables)

File 01:

- `warehouses` - Storage locations
- `shelf_locations` - Detailed rack/bin positions
- `units` - Measurement units
- `item_categories` - Hierarchical product categories
- `items` - Master item definitions
- `inventory_items` - Warehouse-specific stock
- `variation_names` - Variation attributes (Size, Color)
- `variation_attributes` - Attribute values
- `inventory_item_variations` - Item variations junction
- `price_levels` - Pricing tiers
- `item_price_levels` - Tiered pricing per item
- `item_packages` - Assembly/package items
- `item_package_bom` - Bill of materials
- `production_batches` - Production tracking
- `item_machine_compatibilities` - Sparepart compatibility
- `assets` - Company assets (rental & maintenance)

#### **Module 4: Machine Catalog** (4 tables)

File 01:

- `machine_categories` - Machine classifications
- `machine_catalog` - Brand/model registry
- `customer_machines` - Customer ownership
- `included_accessory_types` - Accessory types

#### **Module 5: Stock Management** (8 tables)

File 01:

- `movement_types` - Stock movement categories
- `stock_movements` - All stock transactions
- `stock_adjustments` - Manual adjustments
- `stock_adjustment_items` - Adjustment details
- `stock_opname` - Physical stock count
- `stock_opname_items` - Count details
- `stock_alerts` - Low stock notifications
- `expenses` - Operational expenses

#### **Module 6: Purchase Orders** (3 tables)

File 02:

- `purchase_orders` - PO headers
- `purchase_order_items` - PO line items
- `purchase_order_costs` - Additional PO costs

#### **Module 7: Sales Orders** (2 tables)

File 02:

- `sales_orders` - Sales headers
- `sales_order_items` - Sales line items

#### **Module 8: Partner Commissions** (4 tables)

File 02:

- `partner_commissions` - Commission tracking
- `partner_invoices` - Partner billing
- `partner_invoice_items` - Invoice details
- `partner_payments` - Partner payments

#### **Module 9: Point of Sale (POS)** (4 tables)

File 02:

- `cashier_shifts` - Shift management
- `pos_transactions` - POS sales
- `pos_transaction_items` - POS line items
- `pos_payments` - Split payment support

#### **Module 10: Service Management** (10 tables)

File 02:

- `services` - Service catalog
- `service_costs` - Service cost details
- `service_inventories` - Service materials junction
- `service_orders` - Service headers (CORE TABLE)
- `service_order_items` - Spareparts used
- `service_order_services` - Labor/services
- `service_internal_costs` - Operational costs
- `service_external_costs` - 3rd party services
- `problem_categories` - Issue classifications
- `internal_cost_catalog` - Internal cost templates

#### **Module 11: Service Support** (3 tables)

File 02:

- `external_service_catalog` - External service templates
- `employee_compensation` - Technician payments
- `warranty_claims` - Warranty processing

#### **Module 12: Rental Management** (6 tables)

File 02:

- `rental_schemes` - Rental pricing models
- `rental_equipment_packages` - Bundled rentals
- `rental_equipment_package_items` - Package contents
- `rental_damage_charges` - Damage cost templates
- `rental_transactions` - Rental orders
- `rental_transaction_items` - Rental details

---

## 2. MODULE STRUCTURE

### Module Dependencies

```
user_profiles (BASE)
    ├── customers
    ├── employees
    └── business_partners

warehouses (CORE LOCATION)
    ├── inventory_items
    ├── stock_movements
    ├── purchase_orders
    ├── sales_orders
    ├── pos_transactions
    └── service_orders

items (MASTER PRODUCTS)
    ├── inventory_items
    ├── item_categories
    └── item_packages

suppliers (VENDORS)
    ├── purchase_orders
    └── service_external_costs

machine_catalog (PRODUCTS)
    ├── customer_machines
    └── item_machine_compatibilities
```

### Key Relationships Between Modules

1. **Inventory → All Transaction Modules**
   - `inventory_items` is referenced by: PO items, SO items, POS items, Service items

2. **Stock Movements → Transaction Polymorphism**
   - Polymorphic reference to: `purchase_orders`, `sales_orders`, `pos_transactions`, `service_orders`

3. **Business Partners → Revenue Tracking**
   - Referenced by: `sales_orders`, `pos_transactions`, `service_orders` (sales_partner_id, payment_collector_id)
   - Tracked in: `partner_commissions`, `partner_invoices`

4. **Customers → All Sales Channels**
   - Referenced by: `sales_orders`, `pos_transactions`, `service_orders`, `rental_transactions`

---

## 3. CRITICAL WORKFLOWS

### 3.1. SERVICE ORDERS WORKFLOW (MOST IMPORTANT)

**Location:** Lines 700-5900 in File 02

#### Service Types

1. `customer_repair` - Normal paid service
2. `warranty_claim` - Under warranty (free/partial)
3. `internal_maintenance` - Company asset maintenance
4. `goodwill` - Customer retention (free)
5. `rework` - Redo due to technician error

#### Workflow States

```
draft → confirmed → assigned → diagnostic → in_progress → on_hold → completed → invoiced → paid
                                                        ↓
                                                    cancelled
```

#### Cost Allocation Logic

**Service Order Total Structure:**

```
SERVICE ORDER TOTAL
├── Parts Costs (service_order_items)
│   ├── unit_cost × quantity
│   ├── unit_price × quantity
│   ├── billing_percentage (0-100%)
│   ├── customer_charge_amount (STORED: qty × price × billing%)
│   └── internal_cost_amount (STORED: absorbed cost)
│
├── Service/Labor Costs (service_order_services)
│   ├── internal_cost_per_hour
│   ├── customer_price_per_hour
│   ├── actual_hours OR estimated_hours
│   ├── total_internal_cost (STORED)
│   ├── total_customer_price (STORED)
│   ├── billing_percentage
│   └── technician_payment_amount
│
├── Internal Operational Costs (service_internal_costs)
│   ├── customer_charge_amount
│   ├── employee_share_percentage
│   ├── employee_share_amount
│   └── company_retention_amount (STORED)
│
└── External Vendor Costs (service_external_costs)
    ├── vendor_invoice_amount
    ├── markup_percentage
    ├── customer_charge_amount
    ├── profit_margin (STORED)
    └── profit_percentage (STORED)
```

#### Billing Scenarios

**1. Full Customer Payment (customer_repair)**

- `cost_allocation` = 'customer'
- `billing_percentage` = 100%
- `billed_to_customer` = true
- All costs charged to customer

**2. Partial Warranty Coverage (warranty_claim)**

- `cost_allocation` = 'warranty'
- `billing_percentage` = 30% (customer pays 30%)
- Warranty covers 70%
- Example: Part costs Rp 1,000,000
  - Customer charge: Rp 300,000 (30%)
  - Internal absorbed: Rp 700,000 (70%)

**3. Full Warranty/Goodwill (goodwill/rework)**

- `cost_allocation` = 'internal'
- `billing_percentage` = 0%
- `billed_to_customer` = false
- Company absorbs all costs

**4. Vendor Warranty**

- `cost_allocation` = 'vendor'
- Vendor pays for parts/service
- May charge customer markup

#### Related Tables & Triggers

**Tables:**

- `service_orders` (header)
- `service_order_items` (spareparts)
- `service_order_services` (labor)
- `service_internal_costs` (transport, installation)
- `service_external_costs` (welding, calibration)
- `problem_categories` (issue classification)
- `internal_cost_catalog` (cost templates)
- `external_service_catalog` (vendor services)
- `warranty_claims` (warranty processing)

**Triggers:** (From File 02)

- Auto-calculate item subtotals
- Auto-calculate service costs
- Recalculate service order totals
- Update technician compensation

---

### 3.2. BUSINESS PARTNER PAYMENT COLLECTION FLOW

**Key Players:**

1. **Sales Partner** (`sales_partner_id`) - Refers customers, earns commission
2. **Payment Collector** (`payment_collector_id`) - Collects payments from customers

#### Monthly Settlement Process

**Step 1: Commission Generation**

- Automatic on sales/POS/service order completion
- Creates `partner_commissions` record
- Status: `pending`

**Step 2: Commission Approval**

- Manager reviews commissions
- Status: `pending` → `approved`

**Step 3: Invoice Generation**

- Create `partner_invoices` for collector
- Period: e.g., Jan 1 - Jan 31
- Aggregates all transactions

**Step 4: Invoice Settlement**

```
total_sales         = Sum of all sales collected
total_commission    = Sum of commissions earned
invoice_amount      = total_sales - total_commission
```

**Step 5: Payment Recording**

- Collector pays `invoice_amount` to company
- Creates `partner_payments`
- Status: `pending` → `verified` → `cleared`

#### Commission Calculation

- Item commission: `commission_rate_item` × item total
- Service commission: `commission_rate_service` × service total
- Can use `global_commission` for all types

---

### 3.3. PURCHASE ORDERS WORKFLOW

**States:**

```
draft → submitted → approved → partial_received → received
                                                ↓
                                            cancelled
```

**Process:**

1. Create PO (draft)
2. Add items (`purchase_order_items`)
3. Add costs (`purchase_order_costs`: shipping, fees)
4. Submit for approval
5. Approve PO
6. Receive goods (create `stock_movements`)
7. Update `quantity_received`
8. Status changes based on receipt progress

---

### 3.4. SALES ORDERS WORKFLOW

**States:**

```
draft → confirmed → processing → ready_to_ship → shipped → delivered → completed
                                                                      ↓
                                                                  cancelled
```

**Features:**

- Multi-channel tracking
- Partner commission calculation
- Customer discount application
- Stock reservation (future)

---

### 3.5. POS WORKFLOW

**Process:**

1. Open cashier shift (`cashier_shifts`)
2. Record `opening_cash`
3. Create transactions (`pos_transactions`)
4. Support split payments (`pos_payments`)
5. Close shift
6. Record `closing_cash`
7. Calculate `cash_difference`

**Automatic Actions:**

- Create `stock_movements` (OUT)
- Calculate commissions if partner involved
- Real-time inventory sync

---

### 3.6. RENTAL WORKFLOW

**Rental Schemes:**

1. `free_with_limit` - Free N days with min purchase
2. `daily` - Daily rate
3. `package` - Weekly/monthly fixed duration

**Damage Management:**

```
Damage Types:
├── minor_damage (scratches, knob broken)
├── major_damage (portafilter, pump)
├── total_loss (water/fire damage)
└── lost (equipment not returned)

Calculation Methods:
├── fixed - Fixed amount
├── percentage - % of asset value
└── actual_cost - Actual repair invoice
```

---

### 3.7. STOCK MANAGEMENT WORKFLOW

**Stock Movement Sources:**

1. Purchase Orders (IN)
2. Sales Orders (OUT)
3. POS Transactions (OUT)
4. Service Orders (OUT)
5. Stock Adjustments (IN/OUT)
6. Stock Opname (NEUTRAL)
7. Production (IN/OUT)
8. Transfers (NEUTRAL)

**Automatic Stock Alerts:**

- Trigger: After INSERT/UPDATE on `stock_movements`
- Check: `current_stock` vs `min_stock_level`
- Create: `stock_alerts` (low_stock/out_of_stock)
- Auto-resolve: When stock replenished

---

## 4. CROSS-FILE DEPENDENCIES

### File 02 → File 01 (Valid References)

```sql
-- Purchase Orders
purchase_orders.supplier_id → suppliers
purchase_orders.warehouse_id → warehouses
purchase_order_items.inventory_item_id → inventory_items

-- Sales Orders
sales_orders.customer_id → customers
sales_orders.warehouse_id → warehouses
sales_orders.sales_partner_id → business_partners
sales_order_items.inventory_item_id → inventory_items

-- Service Orders
service_orders.customer_id → customers
service_orders.customer_machine_id → customer_machines
service_orders.machine_id → machine_catalog
service_orders.warehouse_id → warehouses
service_order_items.inventory_item_id → inventory_items

-- POS
pos_transactions.customer_id → customers
pos_transactions.warehouse_id → warehouses
pos_transaction_items.inventory_item_id → inventory_items

-- Rental
rental_equipment_package_items.asset_id → assets
rental_damage_charges.machine_category_id → machine_categories
```

### File 01 → File 02 (Polymorphic)

```sql
-- Stock Movements (Polymorphic Reference)
stock_movements.reference_type = 'purchase_order' → purchase_orders
stock_movements.reference_type = 'sales_order' → sales_orders
stock_movements.reference_type = 'service_order' → service_orders
stock_movements.reference_type = 'pos_transaction' → pos_transactions
```

### Shared ENUMs

- `payment_status` - Used across sales, POS, service orders
- `customer_type` - Individual vs Company
- `discount_type` - Percentage vs Fixed amount

---

## 5. EXISTING IMPLEMENTATION

### Triggers (40+ triggers)

#### File 01 - Inventory & Stock

1. `trigger_generate_expense_number` - Auto-generate expense numbers
2. `trigger_check_expense_approval_threshold` - Auto-approve high expenses
3. `trigger_check_transfer_locations` - Validate transfer warehouses
4. `trigger_calculate_movement_total_value` - Auto-calculate movement values
5. `trigger_set_movement_quantity_sign` - Set IN/OUT signs
6. `trigger_generate_movement_number` - Auto-generate movement numbers
7. `trigger_generate_adjustment_number` - Auto-generate adjustment numbers
8. `trigger_calculate_adjustment_item_total_value` - Calculate adjustment totals
9. `trigger_set_adjustment_item_line_number` - Auto-increment line numbers
10. `trigger_generate_opname_number` - Auto-generate opname numbers
11. `trigger_calculate_opname_item_variance` - Calculate stock variances
12. `trigger_update_opname_totals_after_item_insert/update/delete` - Update opname summaries
13. `trigger_set_opname_item_line_number` - Auto-increment opname lines
14. `trigger_check_stock_alerts_after_movement` - Auto-create stock alerts

#### File 02 - Rental & Transactions

15. `trigger_update_rental_schemes_timestamp` - Update rental scheme timestamps
16. `trigger_validate_rental_scheme_fields` - Validate scheme configurations
17. `trigger_calculate_package_discount` - Auto-calculate package discounts
18. `trigger_update_package_active_rentals` - Track active rental count
19. `trigger_validate_package_item_asset` - Validate asset availability
20. `trigger_update_package_price_sum_insert/update/delete` - Recalculate package prices

### Views (30+ views)

#### File 01 - Inventory Views

1. `v_machine_compatible_parts` - Sparepart compatibility lookup
2. `v_current_stock` - Real-time stock levels
3. `v_stock_movement_history` - Complete movement history
4. `v_stock_adjustment_summary` - Adjustment summaries
5. `v_stock_adjustment_details` - Detailed adjustments
6. `v_stock_opname_summary` - Opname summaries
7. `v_stock_opname_details` - Detailed opname
8. `v_stock_opname_variance` - Variance analysis
9. `v_stock_opname_pending_items` - Items to count
10. `v_active_stock_alerts` - Current alerts
11. `v_stock_alert_history` - Alert history
12. `v_stock_alert_summary` - Dashboard metrics

#### File 02 - Rental Views

13. `v_rental_schemes_active` - Active rental schemes
14. `v_rental_schemes_summary` - Scheme statistics
15. `v_rental_packages_available` - Available packages
16. `v_rental_package_details` - Package with items
17. `v_rental_package_performance` - Rental metrics
18. `v_rental_damage_charges_active` - Active damage charges
19. `v_damage_charges_by_category` - Charges by category
20. `v_damage_charge_usage_stats` - Damage statistics
21. `v_rental_package_items_details` - Package item details
22. `v_package_composition_summary` - Package composition

### Functions (50+ functions)

#### File 01 - Stock Management Functions

1. `generate_expense_number()` - Auto-generate expense IDs
2. `check_expense_approval_threshold()` - Approval logic
3. `check_transfer_locations()` - Validate transfers
4. `calculate_movement_total_value()` - Movement calculations
5. `set_movement_quantity_sign()` - Sign logic
6. `generate_movement_number()` - Movement IDs
7. `generate_adjustment_number()` - Adjustment IDs
8. `calculate_adjustment_item_total_value()` - Item calculations
9. `set_adjustment_item_line_number()` - Line numbering
10. `complete_stock_adjustment()` - Finalize adjustments
11. `approve_stock_adjustment()` - Approval workflow
12. `generate_opname_number()` - Opname IDs
13. `calculate_opname_item_variance()` - Variance calculations
14. `update_opname_summary_totals()` - Update summaries
15. `set_opname_item_line_number()` - Line numbering
16. `start_stock_opname()` - Initiate stock count
17. `complete_stock_opname()` - Finalize stock count
18. `update_physical_stock()` - Update counted stock
19. `check_and_create_stock_alerts()` - Alert automation
20. `acknowledge_stock_alert()` - Alert management
21. `dismiss_stock_alert()` - Dismiss alerts

#### File 02 - Rental Functions

22. `validate_rental_scheme_fields()` - Scheme validation
23. `calculate_package_discount()` - Discount calculation
24. `update_package_active_rentals_on_transaction()` - Rental tracking
25. `check_package_availability()` - Availability check
26. `calculate_damage_charge_amount()` - Damage cost calculation
27. `get_applicable_damage_charges()` - Get damage costs
28. `get_available_assets_for_package()` - Asset availability
29. `find_replacement_asset()` - Find replacements
30. `update_package_individual_price_sum()` - Price updates

### Indexes (300+ indexes)

**Standard Indexes on All Tables:**

- `idx_{table}_deleted_at` - Soft delete filter
- `idx_{table}_{foreign_key}` - FK lookups
- `idx_{table}_number` - Document number lookups
- `idx_{table}_date` - Date range queries
- `idx_{table}_status` - Status filtering

**Specialized Indexes:**

- GIN indexes for JSONB columns (accessories, attachments, notes)
- Composite indexes for common query patterns
- Partial indexes for active records only

### Seed Data Provided

#### File 01

- **job_titles:** 12 positions (Director, Manager, Supervisor, Technicians, Admin, etc.)
- **supplier_categories:** 10 categories (Spare Parts, Raw Materials, Services)
- **business_partners:** 1 (Head Office)
- **roles:** 5 roles (Admin, Manager, Supervisor, Staff, Technician)
- **sales_channels:** 10 channels (Instagram, WhatsApp, Website, etc.)
- **movement_types:** 23 types (Purchase, Sale, Transfer, Adjustment, etc.)

#### File 02

- **purchase_order_cost_types:** 10 types (Shipping, Service Fee, Insurance, etc.)
- **problem_categories:** 10 categories (No Power, Leak, Pressure, Temperature, etc.)
- **rental_schemes:** 6 schemes (FREE_3D, FREE_7D, DAILY, WEEKLY, BIWEEKLY, MONTHLY)
- **rental_equipment_packages:** 3 packages (Espresso Basic/Pro, Grinder Dual)
- **rental_damage_charges:** 12 damage types (Minor to Total Loss)

---

## 6. POTENTIAL ISSUES/CONCERNS

### Missing Constraints

1. **Circular Dependencies Risk**
   - `business_partners.parent_partner_id` - Has self-reference check
   - `machine_categories.parent_category_id` - Has self-reference check
   - ✅ Properly handled with `check_no_self_reference` constraints

### Incomplete Implementations

1. **TODO in File 02:**
   - `purchase_order_discounts` (missing table)
   - `customer_payments` (missing table)
   - `journal_entries` (missing table)

2. **Future References (Commented):**
   - `quotations` table (referenced but not implemented)
   - `invoices` table (referenced but not implemented)
   - `rental_transactions` (referenced in service_orders but implemented)

### Performance Concerns

1. **Large JSONB Fields**
   - `onhold_sessions` in service_orders
   - `included_accessories` in service_orders
   - `attachments` in multiple tables
   - **Mitigation:** GIN indexes created for JSONB queries

2. **Polymorphic References**
   - `stock_movements.reference_type/reference_id`
   - `partner_commissions.transaction_type/transaction_id`
   - **Concern:** No FK enforcement, relies on application logic

3. **Generated Columns**
   - Many STORED generated columns (profit_margin, customer_charge_amount, etc.)
   - **Impact:** Recalculated on every row update

### Naming Inconsistencies

1. **ENUM Typo:**
   - `invoice_ststus` instead of `invoice_status` (line 570, File 02)
   - **Critical:** Will cause creation failure

2. **Typo in Table:**
   - Line 299 File 01: `REATE TABLE employee_salaries` missing `C`

### TODOs/FIXMEs Found

**In File 01:**

- Lines 51-59: TODO list for future features
  - `stock_reservations`
  - `stock_valuation` (FIFO/LIFO/Average)
  - `production_orders` full module

**In File 02:**

- Lines 43-48: TODO list
  - `purchase_order_discounts`
  - `customer_payments`
  - `journal_entries`

---

## 7. KEY DESIGN PATTERNS

### 1. Audit Trail Pattern

**Implementation:**

```sql
created_by_user_id UUID REFERENCES user_profiles(id)
created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
updated_by_user_id UUID REFERENCES user_profiles(id)
updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
deleted_by_user_id UUID REFERENCES user_profiles(id)
deleted_at TIMESTAMPTZ
```

**Usage:** ALL 90 tables

### 2. Soft Delete Pattern

```sql
deleted_at TIMESTAMPTZ
WHERE deleted_at IS NULL  -- Filter in all queries
```

**Index:** `idx_{table}_deleted_at`

### 3. Polymorphic References Pattern

```sql
reference_type VARCHAR(50)  -- 'purchase_order', 'sales_order'
reference_id UUID           -- ID of referenced record
```

**Tables:** `stock_movements`, `partner_commissions`

### 4. Auto-Numbering Pattern

```sql
-- Document Numbers
service_number VARCHAR(100) UNIQUE  -- SRV-YYYYMMDD-XXXX
po_number VARCHAR(100) UNIQUE       -- PO-YYYYMMDD-XXXX
```

**Triggers:** Auto-generate via functions

### 5. Cost Allocation Pattern

```sql
-- Dual tracking: Internal vs Customer
unit_cost          -- Internal cost
unit_price         -- Customer price
billing_percentage -- How much to bill (0-100%)
cost_allocation    -- 'customer'|'warranty'|'internal'|'vendor'
```

**Tables:** All service order detail tables

### 6. Flexible Pricing Pattern

```sql
-- Multiple pricing levels
default_selling_price  -- Base price
price_levels          -- Table for tiers
item_price_levels     -- Per-item tier pricing
```

### 7. JSONB Flexibility Pattern

```sql
specifications JSONB
attachments JSONB
notes JSONB
included_accessories JSONB
```

**Indexes:** GIN indexes for fast querying

### 8. Generated Column Pattern

```sql
-- Auto-calculated fields
customer_charge_amount NUMERIC(15,2) GENERATED ALWAYS AS (
    quantity * unit_price * billing_percentage / 100
) STORED
```

---

## 8. BUSINESS LOGIC HIGHLIGHTS

### Payment Terms

- **Net 0**: COD (Cash on Delivery)
- **DP+Pelunasan**: Down Payment + Settlement
- **Net 7/30/60**: Payment due in 7/30/60 days

### Commission Calculations

**Sales Partner Commission:**

```
Commission = sales_amount × commission_rate
```

**Payment Collector Settlement:**

```
Invoice Amount = Total Sales - Total Commission
Collector pays company: Invoice Amount
```

### Stock Valuation Method

**Moving Average:**

- Cost updated on each purchase
- Formula: `(current_stock_value + new_purchase_value) / total_quantity`

### Warranty Tracking

**Service Warranty:**

- Default: 14 days from completion
- Auto-calculated: `service_warranty_end_date`
- Generated column based on completion date

**Machine Warranty:**

- Tracked in `customer_machines`
- Linked to `warranty_claims` for claims

### Multi-Branch Support

**Warehouse-Based:**

- All transactions require `warehouse_id`
- Stock tracked per warehouse
- Transfers between warehouses supported

**Business Partner Branches:**

- Hierarchical structure via `parent_partner_id`
- Can have warehouse assignment
- Drop point support for service orders

---

## 9. DEPLOYMENT NOTES

### Execution Order

```bash
1. psql -d your_database -f 01_erp_database_schema.sql
2. psql -d your_database -f 02_erp_database_schema.sql
```

### Prerequisites

- PostgreSQL 14+
- Extension: `uuid-ossp` (or use `gen_random_uuid()` built-in)
- Supabase `auth.users` table (or custom auth implementation)

### Critical Fixes Needed Before Deployment

1. **Fix typo in File 01, line 299:**

   ```sql
   -- Current (WRONG):
   REATE TABLE employee_salaries

   -- Should be:
   CREATE TABLE employee_salaries
   ```

2. **Fix typo in File 02, line 570:**

   ```sql
   -- Current (WRONG):
   status invoice_ststus NOT NULL DEFAULT 'draft'

   -- Should be:
   CREATE TYPE invoice_status AS ENUM (...)
   status invoice_status NOT NULL DEFAULT 'draft'
   ```

### Verification Queries

```sql
-- Check all tables created
SELECT COUNT(*) FROM information_schema.tables
WHERE table_schema = 'public';
-- Expected: 90

-- Check all triggers
SELECT COUNT(*) FROM information_schema.triggers;
-- Expected: 40+

-- Check all views
SELECT COUNT(*) FROM information_schema.views
WHERE table_schema = 'public';
-- Expected: 30+

-- Check all functions
SELECT COUNT(*) FROM information_schema.routines
WHERE routine_schema = 'public' AND routine_type = 'FUNCTION';
-- Expected: 50+
```

---

## 10. MAINTENANCE RECOMMENDATIONS

1. **Add Missing Tables:**
   - `purchase_order_discounts`
   - `customer_payments`
   - `journal_entries`

2. **Implement Stock Reservations:**
   - Prevent overselling
   - Lock stock for pending orders

3. **Add Stock Valuation Methods:**
   - FIFO, LIFO, Weighted Average
   - Cost tracking per batch

4. **Create Invoice Module:**
   - Centralized billing
   - Payment tracking
   - Integration with accounting

5. **Implement Quotation System:**
   - Customer quotations
   - Approval workflow
   - Conversion to orders

6. **Add Reporting Views:**
   - Sales analytics
   - Inventory valuation
   - Service performance
   - Partner commission reports

---

**END OF COMPREHENSIVE UNDERSTANDING DOCUMENT**
