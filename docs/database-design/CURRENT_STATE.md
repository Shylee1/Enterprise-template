# ERP DATABASE - CURRENT STATE INVENTORY

**Version:** 2.0
**Last Updated:** November 22, 2025
**Database:** PostgreSQL 14+
**Total Lines of Code:** 13,658 lines
**Repository:** nextjs_repairshop

---

## 1. EXECUTIVE SUMMARY

### Total Counts

| Component        | File 01 | File 02 | **Total** |
| ---------------- | ------- | ------- | --------- |
| **Tables**       | 40      | 33      | **73**    |
| **Functions**    | 21      | 64      | **85**    |
| **Triggers**     | 16      | 76      | **92**    |
| **Views**        | 12      | 38      | **50**    |
| **Indexes**      | 170     | 195     | **365**   |
| **ENUMs**        | 4       | 10      | **14**    |
| **Seed Records** | 23      | 17      | **40**    |

### Implementation Status

- **Core Tables:** ✅ 100% (73/73 tables implemented)
- **Business Logic:** ✅ 85 functions, 92 triggers
- **Reporting Views:** ✅ 50 views for dashboards
- **Indexing:** ✅ 365 indexes for performance
- **Seed Data:** ✅ 40 INSERT statements for master data

### File Structure

```
docs/database-design/
├── 01_erp_database_schema.sql  (4,726 lines) - Master Data & Inventory
├── 02_erp_database_schema.sql  (8,932 lines) - Transactions & Operations
├── README_DATABASE_ARCHITECTURE.md
├── UNDERSTANDING.md
└── CURRENT_STATE.md (this file)
```

### Critical Issues Identified

1. **TYPO - Line 300 (File 01):** `REATE TABLE employee_salaries` → Missing `C` in `CREATE`
2. **ENUM TYPO - Line 570 (File 02):** `invoice_ststus` → Should be `invoice_status`
3. **Missing Tables (TODO):** `purchase_order_discounts`, `customer_payments`, `journal_entries`

---

## 2. ALL EXISTING TABLES (73 TABLES)

### Module 1: User Management & CRM (10 tables) - File 01

| Table               | Purpose                       | Key Columns                                                                   | Related Tables                              | Source      |
| ------------------- | ----------------------------- | ----------------------------------------------------------------------------- | ------------------------------------------- | ----------- |
| `user_profiles`     | Base authentication extension | id, full_name, phone, address, avatar_url                                     | employees, customers, business_partners     | File 01:132 |
| `customers`         | Individual/company customers  | customer_type, company_name, discount_id, total_orders, total_spent           | user_profiles, discounts, customer_contacts | File 01:162 |
| `customer_contacts` | Contact persons for companies | customer_id, full_name, phone, is_primary_contact, can_approve_quotation      | customers                                   | File 01:215 |
| `employees`         | Staff management              | user_profile_id, code, role_id, job_title_id, is_active                       | user_profiles, roles, job_titles            | File 01:260 |
| `employee_salaries` | Salary tracking               | employee_id, base_salary_amount, effective_start_date                         | employees                                   | File 01:300 |
| `job_titles`        | Position classifications      | code, name, display_order                                                     | employees                                   | File 01:332 |
| `business_partners` | Referral agents & collectors  | partner_type, relationship_type, commission_rate_service, can_collect_payment | user_profiles, warehouses                   | File 01:516 |
| `roles`             | User role definitions         | code, name, level                                                             | employees                                   | File 01:671 |
| `discounts`         | Discount configurations       | discount_type, value, is_active                                               | customers, employees                        | File 01:739 |
| `sales_channels`    | Marketing channels            | code, name (Instagram, WhatsApp, Website)                                     | sales_orders, pos_transactions              | File 01:700 |

### Module 2: Supplier Management (4 tables)

| Table                       | Purpose                  | Key Columns                                                                | Related Tables                       | Source      |
| --------------------------- | ------------------------ | -------------------------------------------------------------------------- | ------------------------------------ | ----------- |
| `supplier_categories`       | Supplier classifications | code, name, category_type (goods/service/both)                             | suppliers                            | File 01:375 |
| `suppliers`                 | Vendor information       | supplier_type, category_id, payment_terms, credit_limit, markup_percentage | supplier_categories, purchase_orders | File 01:418 |
| `supplier_contacts`         | Supplier contact persons | supplier_id, full_name, phone, is_primary_contact                          | suppliers                            | File 01:478 |
| `purchase_order_cost_types` | Additional PO cost types | code, name (Shipping, Insurance)                                           | purchase_order_costs                 | File 02:164 |

### Module 3: Inventory Management (16 tables) - File 01

| Table                          | Purpose                               | Key Columns                                                        | Related Tables                   | Source       |
| ------------------------------ | ------------------------------------- | ------------------------------------------------------------------ | -------------------------------- | ------------ |
| `warehouses`                   | Storage locations                     | code, name, address, is_active                                     | inventory_items, stock_movements | File 01:777  |
| `shelf_locations`              | Detailed rack/bin positions           | warehouse_id, aisle, rack, shelf, bin                              | inventory_items                  | File 01:802  |
| `units`                        | Measurement units                     | code, name (pcs, kg, liter)                                        | items                            | File 01:1367 |
| `item_categories`              | Hierarchical product categories       | code, name, parent_category_id                                     | items                            | File 01:1389 |
| `items`                        | Master item definitions               | code, name, category_id, unit_id, item_type                        | inventory_items                  | File 01:1413 |
| `inventory_items`              | Warehouse-specific stock              | item_id, warehouse_id, supplier_id, min_stock_level, current_stock | items, warehouses, suppliers     | File 01:1438 |
| `variation_names`              | Variation attributes (Size, Color)    | name, display_order                                                | variation_attributes             | File 01:1480 |
| `variation_attributes`         | Attribute values                      | variation_name_id, value                                           | inventory_item_variations        | File 01:1499 |
| `inventory_item_variations`    | Item variations junction              | inventory_item_id, variation_attribute_id, sku                     | inventory_items                  | File 01:1521 |
| `price_levels`                 | Pricing tiers                         | code, name (Retail, Wholesale, VIP)                                | item_price_levels                | File 01:1547 |
| `item_price_levels`            | Tiered pricing per item               | inventory_item_id, price_level_id, price                           | inventory_items, price_levels    | File 01:1567 |
| `item_packages`                | Assembly/package items                | code, name, is_active                                              | item_package_bom                 | File 01:1591 |
| `item_package_bom`             | Bill of materials                     | package_id, inventory_item_id, quantity_required                   | item_packages, inventory_items   | File 01:1632 |
| `production_batches`           | Production tracking                   | batch_number, item_package_id, quantity_produced, status           | item_packages                    | File 01:1655 |
| `item_machine_compatibilities` | Sparepart compatibility               | inventory_item_id, machine_catalog_id                              | inventory_items, machine_catalog | File 01:1689 |
| `assets`                       | Company assets (rental & maintenance) | code, name, asset_type, current_status, purchase_price             | rental_equipment_package_items   | File 01:974  |

### Module 4: Machine Catalog (4 tables) - File 01

| Table                      | Purpose                 | Key Columns                                                                      | Related Tables                    | Source      |
| -------------------------- | ----------------------- | -------------------------------------------------------------------------------- | --------------------------------- | ----------- |
| `machine_categories`       | Machine classifications | code, name, parent_category_id                                                   | machine_catalog                   | File 01:828 |
| `machine_catalog`          | Brand/model registry    | category_id, brand, model, machine_type                                          | customer_machines, service_orders | File 01:853 |
| `customer_machines`        | Customer ownership      | customer_id, machine_catalog_id, serial_number, purchase_date, warranty_end_date | customers, machine_catalog        | File 01:884 |
| `included_accessory_types` | Accessory types         | code, name (Portafilter, Steam Wand)                                             | machine_catalog                   | File 01:930 |

### Module 5: Stock Management (8 tables) - File 01

| Table                    | Purpose                   | Key Columns                                                                 | Related Tables                  | Source       |
| ------------------------ | ------------------------- | --------------------------------------------------------------------------- | ------------------------------- | ------------ |
| `movement_types`         | Stock movement categories | code, name, direction (in/out/neutral)                                      | stock_movements                 | File 01:1859 |
| `stock_movements`        | All stock transactions    | inventory_item_id, movement_type_id, quantity, reference_type, reference_id | inventory_items, movement_types | File 01:1937 |
| `stock_adjustments`      | Manual adjustments        | adjustment_number, warehouse_id, status, reason                             | stock_adjustment_items          | File 01:2004 |
| `stock_adjustment_items` | Adjustment details        | adjustment_id, inventory_item_id, quantity_change                           | stock_adjustments               | File 01:2052 |
| `stock_opname`           | Physical stock count      | opname_number, warehouse_id, status, total_variance_value                   | stock_opname_items              | File 01:2094 |
| `stock_opname_items`     | Count details             | opname_id, inventory_item_id, system_quantity, physical_quantity, variance  | stock_opname                    | File 01:2149 |
| `stock_alerts`           | Low stock notifications   | inventory_item_id, alert_type (low_stock/out_of_stock), is_resolved         | inventory_items                 | File 01:2207 |
| `expenses`               | Operational expenses      | expense_number, expense_type, amount, requires_approval, is_approved        | -                               | File 01:1147 |

### Module 6: Purchase Orders (3 tables) - File 02

| Table                  | Purpose             | Key Columns                                                                | Related Tables                              | Source      |
| ---------------------- | ------------------- | -------------------------------------------------------------------------- | ------------------------------------------- | ----------- |
| `purchase_orders`      | PO headers          | po_number, supplier_id, warehouse_id, status, payment_status, total_amount | suppliers, warehouses, purchase_order_items | File 02:232 |
| `purchase_order_items` | PO line items       | po_id, inventory_item_id, quantity_ordered, quantity_received, unit_price  | purchase_orders, inventory_items            | File 02:299 |
| `purchase_order_costs` | Additional PO costs | po_id, cost_type_id, amount (shipping, insurance)                          | purchase_orders, purchase_order_cost_types  | File 02:206 |

### Module 7: Sales Orders (2 tables) - File 02

| Table               | Purpose          | Key Columns                                                                         | Related Tables                           | Source      |
| ------------------- | ---------------- | ----------------------------------------------------------------------------------- | ---------------------------------------- | ----------- |
| `sales_orders`      | Sales headers    | sales_order_number, customer_id, warehouse_id, status, payment_status, total_amount | customers, warehouses, sales_order_items | File 02:365 |
| `sales_order_items` | Sales line items | sales_order_id, inventory_item_id, quantity, unit_price, total_price                | sales_orders, inventory_items            | File 02:447 |

### Module 8: Partner Commissions (4 tables) - File 02

| Table                   | Purpose             | Key Columns                                                                         | Related Tables                           | Source      |
| ----------------------- | ------------------- | ----------------------------------------------------------------------------------- | ---------------------------------------- | ----------- |
| `partner_commissions`   | Commission tracking | commission_number, partner_id, transaction_type, transaction_id, amount, status     | business_partners                        | File 02:496 |
| `partner_invoices`      | Partner billing     | invoice_number, partner_id, period_start, period_end, total_sales, total_commission | business_partners, partner_invoice_items | File 02:551 |
| `partner_invoice_items` | Invoice details     | invoice_id, transaction_reference, sales_amount, commission_amount                  | partner_invoices                         | File 02:606 |
| `partner_payments`      | Partner payments    | payment_number, invoice_id, amount, payment_date, status                            | partner_invoices                         | File 02:655 |

### Module 9: Point of Sale (4 tables) - File 02

| Table                   | Purpose               | Key Columns                                                                     | Related Tables                                   | Source      |
| ----------------------- | --------------------- | ------------------------------------------------------------------------------- | ------------------------------------------------ | ----------- |
| `cashier_shifts`        | Shift management      | shift_number, cashier_id, opening_cash, closing_cash, cash_difference, status   | employees                                        | File 02:703 |
| `pos_transactions`      | POS sales             | transaction_number, shift_id, customer_id, total_amount, payment_status, status | cashier_shifts, customers, pos_transaction_items | File 02:751 |
| `pos_transaction_items` | POS line items        | transaction_id, inventory_item_id, quantity, unit_price, total_price            | pos_transactions, inventory_items                | File 02:820 |
| `pos_payments`          | Split payment support | transaction_id, payment_method, amount, payment_date                            | pos_transactions                                 | File 02:867 |

### Module 10: Service Management (10 tables) - File 02

| Table                    | Purpose                    | Key Columns                                                                                 | Related Tables                                      | Source       |
| ------------------------ | -------------------------- | ------------------------------------------------------------------------------------------- | --------------------------------------------------- | ------------ |
| `services`               | Service catalog            | code, name, service_category, default_price                                                 | service_costs                                       | File 02:910  |
| `service_costs`          | Service cost details       | service_id, cost_type, amount                                                               | services                                            | File 02:937  |
| `service_inventories`    | Service materials junction | service_id, inventory_item_id, quantity_required                                            | services, inventory_items                           | File 02:959  |
| `service_orders`         | Service headers (CORE)     | service_number, customer_id, customer_machine_id, service_type, status, total_amount        | customers, customer_machines, service_order_items   | File 02:983  |
| `service_order_items`    | Spareparts used            | service_order_id, inventory_item_id, quantity, unit_cost, unit_price, billing_percentage    | service_orders, inventory_items                     | File 02:1208 |
| `service_order_services` | Labor/services             | service_order_id, service_id, technician_id, actual_hours, billing_percentage               | service_orders, services, employees                 | File 02:1291 |
| `service_internal_costs` | Operational costs          | service_order_id, cost_catalog_id, amount, employee_share_percentage                        | service_orders, internal_cost_catalog               | File 02:1394 |
| `service_external_costs` | 3rd party services         | service_order_id, service_catalog_id, supplier_id, vendor_invoice_amount, markup_percentage | service_orders, external_service_catalog, suppliers | File 02:1463 |
| `problem_categories`     | Issue classifications      | code, name (No Power, Leak, Pressure)                                                       | service_orders                                      | File 02:1591 |
| `internal_cost_catalog`  | Internal cost templates    | code, name, default_amount (Transport, Installation)                                        | service_internal_costs                              | File 02:1636 |

### Module 11: Service Support (3 tables) - File 02

| Table                      | Purpose                    | Key Columns                                                                   | Related Tables                    | Source       |
| -------------------------- | -------------------------- | ----------------------------------------------------------------------------- | --------------------------------- | ------------ |
| `external_service_catalog` | External service templates | code, name, default_cost, default_markup_percentage (Welding, Calibration)    | service_external_costs            | File 02:1785 |
| `employee_compensation`    | Technician payments        | service_order_id, employee_id, compensation_type, amount, payment_date        | service_orders, employees         | File 02:1952 |
| `warranty_claims`          | Warranty processing        | claim_number, customer_machine_id, service_order_id, claim_status, resolution | customer_machines, service_orders | File 02:2145 |

### Module 12: Rental Management (6 tables) - File 02

| Table                            | Purpose               | Key Columns                                                                              | Related Tables                                 | Source       |
| -------------------------------- | --------------------- | ---------------------------------------------------------------------------------------- | ---------------------------------------------- | ------------ |
| `rental_schemes`                 | Rental pricing models | code, name, scheme_type (free_with_limit/daily/package), rate                            | rental_equipment_packages                      | File 02:2250 |
| `rental_equipment_packages`      | Bundled rentals       | code, name, rental_scheme_id, total_individual_price, package_price                      | rental_schemes, rental_equipment_package_items | File 02:2663 |
| `rental_equipment_package_items` | Package contents      | package_id, asset_id, quantity, individual_rental_price                                  | rental_equipment_packages, assets              | File 02:3975 |
| `rental_damage_charges`          | Damage cost templates | code, machine_category_id, damage_type (minor/major/total_loss), calculation_method      | machine_categories                             | File 02:3269 |
| `rental_transactions`            | Rental orders         | rental_number, customer_id, package_id, rental_start_date, rental_end_date, total_amount | customers, rental_equipment_packages           | File 02:4625 |
| `rental_transaction_items`       | Rental details        | rental_id, asset_id, rental_scheme_id, daily_rate, total_rental_amount                   | rental_transactions, assets                    | File 02:4752 |

---

## 3. TODO ITEMS FROM FILES

### File 01 TODOs (Lines 51-59)

#### Missing Tables

```sql
-- TODO: Add current_stock_quantity computed from stock_movements table
-- TODO: stock_reservations (Reserve stock untuk service order, sales order)
-- TODO: stock_valuation (FIFO/LIFO/Average costing, Inventory valuation reports)
-- TODO: production_orders
-- TODO: production_order_items
-- TODO: production_order_materials
```

### File 02 TODOs (Lines 43-48)

#### Missing Tables

```sql
-- TODO: purchase_order_discounts (missing_table)
-- TODO: customer_payments
-- TODO: journal_entries
```

---

## 4. KNOWN LIMITATIONS

### Critical Typos (MUST FIX BEFORE DEPLOYMENT)

#### File 01, Line 300

```sql
-- WRONG:
REATE TABLE employee_salaries (

-- CORRECT:
CREATE TABLE employee_salaries (
```

#### File 02, Line 570 (Approximate)

```sql
-- WRONG:
status invoice_ststus NOT NULL DEFAULT 'draft'

-- CORRECT:
CREATE TYPE invoice_status AS ENUM (...);
status invoice_status NOT NULL DEFAULT 'draft'
```

### Missing Critical Tables

| Missing Component                | Impact                      | Severity |
| -------------------------------- | --------------------------- | -------- |
| `purchase_order_discounts` table | PO discounts not tracked    | Medium   |
| `customer_payments` table        | Payment tracking incomplete | High     |
| `journal_entries` table          | No accounting integration   | High     |
| `stock_reservations` table       | Risk of overselling         | High     |
| `stock_valuation` logic          | No FIFO/LIFO costing        | Medium   |

---

## 5. DEPLOYMENT CHECKLIST

### Pre-Deployment Fixes Required

- [ ] **FIX:** Line 300 File 01 - `REATE TABLE` → `CREATE TABLE`
- [ ] **FIX:** Line 570 File 02 - `invoice_ststus` → `invoice_status`
- [ ] **CREATE:** `purchase_order_discounts` table
- [ ] **CREATE:** `customer_payments` table
- [ ] **CREATE:** `journal_entries` table
- [ ] **REVIEW:** Polymorphic reference handling in application
- [ ] **TEST:** All triggers fire correctly
- [ ] **TEST:** All functions execute without errors
- [ ] **VERIFY:** All seed data inserts successfully

### Deployment Order

```bash
# Step 1: Create ENUMs and base tables
psql -d database_name -f 01_erp_database_schema.sql

# Step 2: Create transaction tables
psql -d database_name -f 02_erp_database_schema.sql

# Step 3: Verify deployment
psql -d database_name -c "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public';"
# Expected: 73

psql -d database_name -c "SELECT COUNT(*) FROM information_schema.triggers;"
# Expected: 92

psql -d database_name -c "SELECT COUNT(*) FROM information_schema.views WHERE table_schema = 'public';"
# Expected: 50
```

---

## 6. SUMMARY STATISTICS

| Metric                  | Value  |
| ----------------------- | ------ |
| **Total Tables**        | 73     |
| **Total Functions**     | 85     |
| **Total Triggers**      | 92     |
| **Total Views**         | 50     |
| **Total Indexes**       | 365    |
| **Total ENUMs**         | 14     |
| **Total Lines of Code** | 13,658 |
| **File 01 Size**        | 178 KB |
| **File 02 Size**        | 320 KB |
| **Seed Data Inserts**   | 40+    |

---

**NOTE:** For complete details including all triggers, views, functions, and indexes, refer to UNDERSTANDING.md.

**END OF CURRENT STATE INVENTORY**

_Last Updated: November 22, 2025_
_Document Version: 1.0_
_Database Version: 2.0_
