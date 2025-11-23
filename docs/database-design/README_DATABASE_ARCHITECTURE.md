# ERP DATABASE ARCHITECTURE

## 📋 OVERVIEW

Comprehensive PostgreSQL database system for coffee machine service business with integrated modules for CRM, inventory, sales, POS, purchasing, production, and service management.

**Database Version:** 2.0 (Modular Structure)  
**Total Tables:** 90+  
**Modules:** 10 functional areas  
**Primary Keys:** UUID-based  
**Audit Trail:** Comprehensive (created/updated/deleted tracking)

---

## 🏗️ MODULAR STRUCTURE

### File Organization

```
├── 01_erp_database_schema.sql    # Master Data & Inventory (4,728 lines)
│   ├── Base Layer (user_profiles)
│   ├── Master Data (50+ tables)
│   ├── Inventory Management
│   ├── Stock Control & Alerts
│   └── Views & Functions
│
└── 02_erp_database_schema.sql    # Transactions & Operations (6,656 lines)
    ├── Purchase Orders
    ├── Sales Orders
    ├── POS Transactions
    ├── Service Orders (Core Focus)
    ├── Rental Management
    └── Partner Commissions
```

---

## 🎯 CORE BUSINESS MODULES

### 1. **CRM & USER MANAGEMENT**

```
user_profiles (base auth extension)
├── customers (individual/company)
│   ├── customer_contacts (PIC)
│   └── customer_machines
├── employees
│   ├── employee_salaries
│   └── job_titles
└── business_partners (referral agents/collectors)
    └── partner_commissions
```

**Key Features:**

- Dual customer type (individual/company)
- Multi-contact per company
- Referral agent tracking
- Commission calculation

---

### 2. **INVENTORY MANAGEMENT**

```
items (master products)
├── item_categories
├── units
└── inventory_items (warehouse-specific stock)
    ├── inventory_item_variations (size/color/spec)
    ├── item_price_levels (tiered pricing)
    ├── shelf_locations
    └── stock_movements (CRITICAL: all stock changes)
        ├── movement_types
        ├── stock_adjustments
        ├── stock_opname
        └── stock_alerts (auto-triggered)
```

**Key Features:**

- Multi-warehouse support
- Variation management (JSONB)
- Tiered pricing
- Automatic stock alerts (low/out-of-stock)
- Movement tracking from all sources

**Stock Movement Sources:**

- Purchase Orders (in)
- Sales Orders (out)
- Service Orders (out)
- POS Transactions (out)
- Stock Adjustments (in/out)
- Stock Opname (neutral)

---

### 3. **MACHINE CATALOG**

```
machine_categories
└── machine_catalog
    ├── customer_machines (ownership tracking)
    ├── item_machine_compatibilities (sparepart compatibility)
    └── included_accessory_types
```

**Key Features:**

- Categorized machine types
- Customer ownership history
- Warranty tracking
- Sparepart compatibility matrix

---

### 4. **PURCHASING MODULE**

```
purchase_orders
├── purchase_order_items
├── purchase_order_costs (shipping, fees, etc)
└── purchase_order_cost_types (master)
```

**Workflow:**

```
draft → submitted → approved → partial_received → received
                                              └→ cancelled
```

**Cost Allocation:**

- Direct item costs
- Additional costs (shipping, fees, insurance, customs)
- Automatic stock movement creation on receipt

---

### 5. **SALES MODULE**

```
sales_orders
├── sales_order_items
├── sales_channels
└── discounts
```

**Workflow:**

```
draft → confirmed → processing → ready_to_ship → shipped → delivered → completed
                                                                    └→ cancelled
```

**Features:**

- Multi-channel support
- Customer-level discounts
- Payment tracking
- Commission calculation

---

### 6. **POS MODULE**

```
cashier_shifts
└── pos_transactions
    ├── pos_transaction_items
    └── pos_payments
```

**Key Features:**

- Shift-based operations
- Multiple payment methods
- Real-time inventory sync
- Void/refund handling

---

### 7. **SERVICE MANAGEMENT** (★ CORE FOCUS)

```
service_orders (header)
├── service_order_items (spareparts)
├── service_order_services (labor)
├── service_internal_costs (technician work)
├── service_external_costs (vendor services)
└── warranty_claims
```

**Service Types:**

1. `customer_repair` - Paid repair/service
2. `warranty_claim` - Under warranty (free/partial)
3. `internal_maintenance` - Company asset maintenance
4. `goodwill` - Customer retention (free)
5. `rework` - Redo due to technician error

**Service Locations:**

- `workshop` - Customer brings machine
- `onsite` - Technician goes to customer

**Workflow:**

```
draft → confirmed → assigned → diagnostic → in_progress → on_hold
                                                        ↓
                                            completed → invoiced → paid
                                                     ↓
                                                 cancelled
```

**Cost Structure:**

```
SERVICE ORDER TOTAL
├── Parts Costs (inventory items)
│   ├── Purchase cost
│   └── Markup/margin
├── Service Costs (labor catalog)
│   ├── Technician rate
│   └── Customer charge
├── Internal Costs (technician work tracking)
│   ├── Hours worked
│   ├── Technician compensation
│   └── Customer charge
├── External Costs (vendor services)
│   ├── Vendor invoice (certificate, testing, calibration)
│   ├── Markup percentage
│   └── Customer charge
├── Additional Charges
│   ├── Shipping
│   ├── Tax
│   └── Discount
└── Commission (referral agent)
```

**Technician Compensation:**

- Per-service rates from `internal_cost_catalog`
- Automatic calculation via triggers
- Payment tracking per service
- Monthly aggregation via `employee_compensation`

**External Vendor Integration:**

```
external_service_catalog (calibration, testing, certification)
└── service_external_costs
    ├── Vendor quotation tracking
    ├── Invoice management
    ├── Payment tracking
    ├── Certificate tracking
    └── Lead time monitoring
```

---

### 8. **PRODUCTION MODULE**

```
item_packages (assembly items)
└── item_package_bom (bill of materials)
    └── production_batches
```

**Key Features:**

- Assembly item definition
- BOM management
- Batch production tracking
- Cost calculation

---

### 9. **RENTAL MODULE** (★ EXPANDED)

```
rental_schemes (master - rental types)
├── rental_equipment_packages (bundled equipment sets)
│   └── rental_equipment_package_items (package contents)
├── rental_damage_charges (damage cost templates)
└── rental_transactions
    └── rental_transaction_items (with damage tracking)
```

**Rental Schemes:**

- `free_with_limit` - Gratis N hari dengan min. pembelian
- `daily` - Harian dengan rate per hari
- `package` - Paket (mingguan/bulanan) dengan durasi tetap

**Package Features:**

- Bundle multiple assets dengan harga paket
- Auto-calculate discount vs individual rental
- Track active rentals & availability slots
- Support replacement assets
- Primary/optional item designation

**Damage Management:**

- 4 damage types: minor → major → total_loss → lost
- 3 calculation methods: fixed, percentage, actual_cost
- Insurance & liability support
- Category-specific damage charges
- Photo requirements & assessment guidelines

**Cost Structure:**

```
RENTAL TOTAL
├── Base Rental Fee (from scheme)
├── Penalty Charges (late return)
├── Damage Charges (from damage_charges template)
├── Discount Amount
└── Deposit (refundable)
```

---

### 10. **PARTNER MANAGEMENT**

```
business_partners (referral/collector)
└── partner_commissions
    ├── partner_invoices
    │   └── partner_invoice_items
    └── partner_payments
```

**Commission Tracking:**

- Automatic calculation from sales/service orders
- Invoice generation
- Payment reconciliation
- Multi-level commission support

---

## 🔧 TECHNICAL ARCHITECTURE

### Data Types & Standards

```sql
-- Primary Keys
id UUID PRIMARY KEY DEFAULT gen_random_uuid()

-- Audit Trail (ALL tables)
created_by_user_id UUID REFERENCES user_profiles(id)
created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
updated_by_user_id UUID REFERENCES user_profiles(id)
updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
deleted_by_user_id UUID REFERENCES user_profiles(id)
deleted_at TIMESTAMPTZ  -- Soft delete

-- Indexes
CREATE INDEX idx_{table}_deleted_at ON {table}(deleted_at) WHERE deleted_at IS NULL;
```

### Naming Conventions

```
Tables:          snake_case (plural: customers, items)
Columns:         snake_case (user_id, created_at)
Indexes:         idx_{table}_{column(s)}
Foreign Keys:    fk_{table}_{referenced_table}
Views:           v_{descriptive_name}
Functions:       {action}_{entity}
Triggers:        trg_{table}_{action}
ENUMs:           {context}_type/status
```

### ENUM Types (18 types)

```sql
-- Customer & Business
customer_type: individual, company
discount_type: percentage, fixed_amount

-- Inventory
movement_direction: in, out, neutral
production_status: planned, in_progress, completed, cancelled

-- Purchase Orders
po_status: draft, submitted, approved, partial_received, received, cancelled
po_payment_status: unpaid, partial, paid

-- Sales
sales_order_status: draft, confirmed, processing, ready_to_ship, shipped, delivered, completed, cancelled
payment_status: unpaid, partial, paid, refunded

-- POS
pos_status: completed, void, refund

-- Service
service_type: customer_repair, warranty_claim, internal_maintenance, goodwill, rework
service_location_type: workshop, onsite
service_order_status: draft, confirmed, assigned, diagnostic, in_progress, on_hold, completed, invoiced, paid, cancelled
warranty_claim_status: pending, approved, rejected, completed

-- Partners
commission_status: pending, approved, invoiced, paid, cancelled
invoice_status: draft, sent, partial_paid, paid, overdue, cancelled
partner_payment_status: pending, verified, cleared, rejected

-- Rental
scheme_types: free_with_limit, daily, package

-- Rental Damage
damage_type_enum: minor_damage, major_damage, total_loss, lost
```

---

## 🔄 CRITICAL TRIGGERS & AUTOMATION

### 1. **Stock Movement Triggers**

```sql
-- Automatic stock alert checking
trg_stock_movements_check_alerts
- Triggers on INSERT/UPDATE to stock_movements
- Checks current stock vs min_stock_level
- Creates/resolves stock_alerts automatically
```

### 2. **Service Order Calculation Triggers**

```sql
-- Auto-calculate totals on service_order_items
trg_service_order_items_calculate

-- Auto-calculate totals on service_order_services
trg_service_order_services_calculate

-- Auto-calculate internal costs
trg_service_internal_costs_calculate

-- Auto-calculate external costs with markup
trg_service_external_costs_calculate

-- Recalculate service_orders header totals
trg_service_orders_recalculate_totals
```

### 3. **Purchase Order Triggers**

```sql
-- Recalculate PO totals on item changes
trg_purchase_order_items_update_totals

-- Recalculate PO totals on cost changes
trg_purchase_order_costs_update_totals
```

### 4. **Rental Package Triggers**

```sql
-- Auto-calculate package discount
trg_calculate_package_discount
- Calculate discount_percentage from individual_price_sum vs package_price

-- Update active rentals count
trg_update_package_active_rentals
- Increment/decrement current_active_rentals based on transaction status

-- Update individual price sum
trg_update_package_price_sum (insert/update/delete)
- Recalculate package individual_price_sum when items added/removed/updated

-- Auto-set line numbers
trg_set_package_item_line_number
- Auto-assign line_number for package items
```

### 5. **Rental Validation Triggers**

```sql
-- Validate scheme fields
trg_validate_rental_scheme_fields
- Validate scheme_type specific requirements (duration, free_limit, etc)

-- Validate damage calculation
trg_validate_damage_charge_calculation
- Validate calculation_method fields (percentage_value for percentage method)

-- Validate package item asset
trg_validate_package_item_asset
- Check asset availability and condition requirements
```

---

## 📊 CRITICAL VIEWS (30+ views)

### Inventory Views

- `v_current_stock` - Real-time stock levels
- `v_inventory_valuation` - Stock value by warehouse
- `v_low_stock_items` - Items below minimum
- `v_stock_movement_history` - Detailed movement tracking
- `v_active_stock_alerts` - Current alerts by severity
- `v_stock_alert_summary` - Dashboard metrics

### Service Order Views

- `v_service_order_summary` - Order list with key metrics
- `v_service_order_details` - Complete order information
- `v_service_order_items` - Sparepart details
- `v_service_order_services` - Labor service details
- `v_service_order_internal_costs` - Technician work tracking
- `v_service_order_external_costs` - Vendor service tracking
- `v_service_order_full_breakdown` - Financial analysis
- `v_technician_workload` - Performance metrics

### Purchase Order Views

- `v_purchase_order_summary` - PO list with totals
- `v_purchase_order_details` - Complete PO information
- `v_purchase_order_items` - Item details with costs

### Sales & POS Views

- `v_sales_order_summary` - Sales order list
- `v_sales_order_details` - Complete sales information
- `v_pos_transaction_summary` - POS transaction list

### Rental Views

- `v_rental_schemes_active` - Active schemes with pricing display
- `v_rental_schemes_summary` - Scheme usage statistics
- `v_rental_packages_available` - Available packages with slots
- `v_rental_package_details` - Package with all items
- `v_rental_package_performance` - Package rental metrics
- `v_rental_damage_charges_active` - Active damage charges
- `v_damage_charges_by_category` - Charges grouped by category
- `v_damage_charge_usage_stats` - Damage occurrence statistics
- `v_rental_package_items_details` - Package items with assets
- `v_package_composition_summary` - Package composition stats

---

## 🔧 CRITICAL FUNCTIONS (Business Logic)

### Rental Functions

```sql
-- Validate scheme fields based on type
validate_rental_scheme_fields()

-- Calculate package discount percentage
calculate_package_discount()

-- Update package active rental count
update_package_active_rentals_on_transaction()

-- Check package availability for date range
check_package_availability(p_package_id, p_rental_date)

-- Calculate damage charge amount
calculate_damage_charge_amount(p_damage_charge_id, p_asset_value, p_actual_repair_cost)

-- Get applicable damage charges for category
get_applicable_damage_charges(p_machine_category_id)

-- Get available assets for package rental
get_available_assets_for_package(p_package_id, p_start_date, p_end_date)

-- Find replacement asset for package item
find_replacement_asset(p_package_item_id, p_start_date, p_end_date)

-- Update package individual price sum
update_package_individual_price_sum()
```

---

## 🌱 SEED DATA PROVIDED

### Rental Module

**rental_schemes:** 6 schemes

- FREE_3D, FREE_7D (gratis dengan min. pembelian)
- DAILY (harian Rp 100k)
- WEEKLY, BIWEEKLY, MONTHLY (paket 7/14/30 hari)

**rental_equipment_packages:** 3 packages

- PKG-ESPRESSO-BASIC (pemula)
- PKG-ESPRESSO-PRO (profesional)
- PKG-GRINDER-DUAL (double grinder)

**rental_damage_charges:** 12 damage types

- Minor: scratch, knob broken (Rp 100k-250k)
- Major: portafilter, pump, burr (Rp 500k-2M)
- Total loss: water/fire damage (80-100% asset value)
- Lost: equipment not returned (100% asset value)

**purchase_order_cost_types:** 10 cost types

- SHIPPING, SERVICE_FEE, ADMIN_FEE, INSURANCE, etc.

---

## 🔗 CROSS-FILE DEPENDENCIES

### File 01 → File 02 (Valid References)

```
stock_movements.reference_type polymorphic:
├── 'purchase_order' → purchase_orders ✅
├── 'sales_order' → sales_orders ✅
├── 'service_order' → service_orders ✅
└── 'pos_transaction' → pos_transactions ✅

rental
├── rental_equipment_package_items.asset_id → assets ✅
├── rental_damage_charges.machine_category_id → machine_categories ✅
├── rental_transaction_items.asset_id → assets ✅
└── rental_transaction_items.damage_charge_id → rental_damage_charges ✅
```

### File 02 → File 01 (Valid References)

```
Purchase Orders:
├── supplier_id → suppliers ✅
├── warehouse_id → warehouses ✅
└── inventory_item_id → inventory_items ✅

Sales Orders:
├── customer_id → customers ✅
├── warehouse_id → warehouses ✅
└── inventory_item_id → inventory_items ✅

Service Orders:
├── customer_id → customers ✅
├── customer_machine_id → customer_machines ✅
├── machine_id → machine_catalog ✅
├── warehouse_id → warehouses ✅
└── inventory_item_id → inventory_items ✅

POS:
├── customer_id → customers ✅
├── warehouse_id → warehouses ✅
└── inventory_item_id → inventory_items ✅
```

---

## 📝 IMPLEMENTATION STATUS

### ✅ Completed

- [x] Base Layer (user_profiles)
- [x] CRM Module (customers, employees)
- [x] Supplier Management
- [x] Inventory Management (items, variations, stock)
- [x] Machine Catalog
- [x] Stock Movements & Alerts (automatic)
- [x] Purchase Orders (with cost allocation)
- [x] Sales Orders (with commissions)
- [x] POS Transactions
- [x] Service Orders (comprehensive workflow)
- [x] Service Cost Tracking (internal/external)
- [x] Warranty Claims
- [x] Production Batches
- [x] Rental Management
- [x] Partner Commissions
- [x] All Core Views (30+)
- [x] All Triggers (automatic calculations)
- [x] Rental Module (ENHANCED ⭐)
  - [x] Rental Schemes (3 types with validation)
  - [x] Equipment Packages (with discount calculation)
  - [x] Package Items (with replacement support)
  - [x] Damage Charges (4 types, 3 calculation methods)
  - [x] Auto-update package availability
  - [x] Damage cost calculation functions

### 🚧 TODO (Documented in Files)

```
File 01:
- [ ] stock_reservations (reserve for orders)
- [ ] stock_valuation (FIFO/LIFO/Average)
- [ ] production_orders (full production module)

File 02:
- [ ] purchase_order_discounts (missing table)
- [ ] customer_payments (payment tracking)
- [ ] journal_entries (accounting integration)
```

### 🔮 Future Expansion

```
- discount_items (item-specific discounts)
- tiered_pricing (quantity-based pricing)
- cost_centers (budget tracking)
- departments (organizational structure)
- companies (multi-company support)
- machine_[type]_specs (machine specifications)
- stock_transfers (inter-warehouse)
- batch_tracking (lot tracking)
- serial_numbers (unit tracking)
```

---

## 💡 DESIGN PRINCIPLES

### 1. **Hybrid Approach**

- Relational integrity for core business logic
- JSONB for flexible/variable data (notes, specs, metadata)

### 2. **Comprehensive vs Fragmented**

- Balance between maintainability and completeness
- Modular files but integrated dependencies

### 3. **Automatic Calculation**

- Triggers handle totals, subtotals, taxes
- Reduce manual calculation errors
- Maintain data consistency

### 4. **Soft Delete Pattern**

```sql
deleted_by_user_id UUID
deleted_at TIMESTAMPTZ
WHERE deleted_at IS NULL  -- All queries filter soft-deleted
```

### 5. **Audit Trail**

- WHO created/updated/deleted
- WHEN action occurred
- Full history preservation

### 6. **Polymorphic References**

```sql
reference_type VARCHAR(50)  -- 'purchase_order', 'sales_order', etc
reference_id UUID           -- ID of referenced record
```

### 7. **Array Support for Flexibility**

```sql
replacement_asset_ids UUID[]  -- Multiple replacement options
photo_requirements JSONB      -- Dynamic photo requirements
tags JSONB                     -- Flexible tagging
```

- Arrays untuk multi-value relationships
- JSONB untuk semi-structured data
- GIN indexes untuk array/JSONB queries

### 8. **Automatic Availability Tracking**

- Package availability updated real-time
- Asset allocation checking
- Replacement asset suggestions
- Prevents double-booking

### 9. **Polymorphic Damage Costing**

- Fixed amount (simple damages)
- Percentage of asset value (total loss)
- Actual repair cost (complex repairs)
- Insurance deductible support

---

## 🎨 SERVICE ORDER WORKFLOW (Primary Focus)

### Reception Phase

```
1. Customer brings machine / Request onsite service
2. Create service_order (draft)
3. Record machine info (customer_machine_id)
4. Initial problem description (problem_categories)
5. Assign technician (assigned_technician_id)
```

### Diagnostic Phase

```
1. Status: diagnostic
2. Technician inspects machine
3. Identify problems
4. Add services (service_order_services)
5. Add required parts (service_order_items)
6. Calculate costs automatically
```

### Quotation Phase (if needed)

```
IF total_amount > quotation_threshold:
    1. Generate quotation
    2. Send to customer
    3. Status: on_hold (waiting approval)
    4. Track: quotation_sent_at, quotation_approved_at
```

### Repair Phase

```
1. Status: in_progress
2. Consume parts (stock_movements out)
3. Track technician work (service_internal_costs)
4. External services (service_external_costs)
5. Update actual hours
```

### Quality Control

```
1. Status: completed
2. QC check (qc_by_user_id)
3. Record: qc_passed, qc_notes, qc_date
IF failed:
    - Rework or create new service_order (type: rework)
```

### Invoicing & Payment

```
1. Status: invoiced
2. Generate invoice
3. Customer payment
4. Status: paid
5. Create stock_movements for all parts
6. Trigger partner commissions (if applicable)
```

### Technician Compensation

```
1. service_internal_costs tracks per-service work
2. Automatic calculation: hours × technician_rate
3. Payment status: pending, approved, paid
4. Monthly aggregation: employee_compensation
```

---

## 🎨 RENTAL WORKFLOW

### Package Creation Phase

```
1. Create rental_schemes (define pricing model)
2. Create rental_equipment_packages (bundle definition)
3. Add rental_equipment_package_items (assets in package)
4. System auto-calculates:
   - individual_price_sum (sum of items)
   - discount_percentage (package vs individual)
```

### Rental Booking Phase

```
1. Customer selects package/individual rental
2. Check availability: check_package_availability()
3. If item unavailable, find replacement: find_replacement_asset()
4. Create rental_transaction (draft)
5. Add rental_transaction_items with condition photos
6. Calculate: base_fee, deposit, total_amount
7. Status: draft → confirmed
```

### Active Rental Phase

```
1. Status: confirmed → active (on rental_start_date)
2. Track: actual_duration_days, overdue_days
3. System auto-updates: package current_active_rentals
4. Monitor: rental_end_date for overdue detection
```

### Return & Settlement Phase

```
1. Customer returns equipment
2. Inspect condition: compare condition_at_return vs condition_at_rental
3. IF damaged:
   - Select damage_charge_id from rental_damage_charges
   - Calculate: calculate_damage_charge_amount()
   - Add to transaction: damage_charges
4. Calculate penalties: overdue_days × penalty_per_day
5. Final settlement:
   - Total = base_fee + penalties + damages - discount
   - Return deposit (if applicable)
6. Status: returned → completed
```

### Damage Assessment Workflow

```
IF has_damage = true:
   1. Identify damage_type (minor/major/total_loss/lost)
   2. Get applicable charge from rental_damage_charges
   3. Calculate based on calculation_method:
      - fixed: use charge_amount
      - percentage: asset_value × percentage_value
      - actual_cost: use repair invoice amount
   4. Apply insurance deductible (if covered)
   5. Apply customer_liability_percentage
   6. Record in rental_transaction_items.damage_charge_amount
```

---

## 🔐 SECURITY & ACCESS

### Row Level Security (RLS)

- Implement per company policy
- User-based data access
- Role-based permissions

### Sensitive Data

- Passwords: Handled by auth.users (Supabase)
- Financial: Restrict access by role
- Customer PII: GDPR-ready structure

---

## 📈 PERFORMANCE CONSIDERATIONS

### Indexing Strategy

```sql
-- Primary lookups
CREATE INDEX idx_{table}_deleted_at WHERE deleted_at IS NULL
CREATE INDEX idx_{table}_{foreign_key}
CREATE INDEX idx_{table}_{status}

-- Composite indexes for common queries
CREATE INDEX idx_{table}_{col1}_{col2} WHERE conditions

-- Partial indexes for filtered queries
CREATE INDEX idx_{table}_{col} WHERE {filter_condition}
```

### View Performance

- Views denormalize for read performance
- No computed columns in base tables
- Triggers maintain calculated fields

### Query Optimization

- Use views for complex queries
- Leverage indexed columns
- Avoid N+1 queries with JOINs

---

## 🧪 DATA VALIDATION

### Check Constraints

```sql
-- Quantity validations
CHECK (quantity > 0)
CHECK (amount >= 0)

-- Rating validations
CHECK (rating >= 0 AND rating <= 5)

-- Date validations
CHECK (end_date > start_date)

-- Conditional validations
CHECK (
    customer_type = 'individual' OR
    (customer_type = 'company' AND company_name IS NOT NULL)
)
```

### Foreign Key Integrity

- CASCADE delete for dependent records
- RESTRICT delete for referenced master data

---

## 📚 USAGE EXAMPLES (In Files)

Each module includes comprehensive usage examples:

- INSERT operations
- UPDATE workflows
- Complex queries
- View usage
- Function calls
- Trigger behavior

**Location:**

- Lines 4619-4727 in File 01 (Stock Alerts)
- Lines 6613-6656 in File 02 (Service Orders)

---

## 🚀 DEPLOYMENT NOTES

### Prerequisites

```
PostgreSQL: 14+
Extensions: uuid-ossp (for gen_random_uuid)
Auth: Supabase auth.users or custom auth table
```

### Deployment Order

```bash
1. Execute 01_erp_database_schema.sql
   - Creates base layer
   - Creates master data tables
   - Creates inventory management
   - Creates views and triggers

2. Execute 02_erp_database_schema.sql
   - Creates transaction tables
   - Creates service module
   - Creates rental module
   - Creates all transaction views

3. Verify dependencies
   - All foreign keys valid
   - All triggers active
   - All views created
```

### Migration Strategy

- Use soft deletes for data preservation
- Version control schema changes
- Test in staging environment
- Backup before major changes

---

## 🎓 LEARNING INSIGHTS

### Key Design Decisions

1. **Service Order as Core**
   - Most complex workflow
   - Multiple cost types
   - Comprehensive tracking
   - Foundation for future modules

2. **Automatic Stock Management**
   - Single source of truth: stock_movements
   - Automatic alert generation
   - Real-time stock calculation
   - Audit trail for all changes

3. **Flexible Cost Allocation**
   - Support multiple cost types
   - Automatic markup calculation
   - Profit margin tracking
   - Vendor payment tracking

4. **Modular but Integrated**
   - Separate files for maintainability
   - Cross-references validated
   - Consistent patterns across modules
   - Scalable architecture

---

## 📞 SUPPORT & MAINTENANCE

### Documentation

- Inline comments for complex logic
- View descriptions
- Function parameter documentation
- Usage examples

### Monitoring

- Stock alerts for inventory issues
- Performance tracking for service orders
- Commission calculation accuracy
- Payment reconciliation

### Troubleshooting

- Check deleted_at for missing records
- Verify foreign key relationships
- Review trigger execution
- Analyze view performance

---

## 🏆 BEST PRACTICES

### When Adding New Tables

1. Follow naming conventions
2. Include audit trail columns
3. Add soft delete support
4. Create appropriate indexes
5. Add table/column comments
6. Create associated views
7. Implement triggers if needed
8. Document usage examples

### When Adding New Modules

1. Define ENUMs first
2. Create master data tables
3. Create transaction headers
4. Create transaction details
5. Implement calculation logic
6. Create supporting views
7. Test cross-module integration
8. Update this documentation

---

**Last Updated:** January 2025  
**Schema Version:** 2.0  
**Total Lines:** 11,384  
**Maintainer:** MasAwi Development Team
