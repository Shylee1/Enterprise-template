# ERP SCHEMA INTEGRATION PLAN FOR NEXT.JS APP

**Version:** 1.0
**Date:** November 22, 2025
**Status:** Approved - Ready for Implementation
**Database:** PostgreSQL 14+ (Supabase)
**Purpose:** Integrate ERP business features into existing Next.js app foundation

---

## EXECUTIVE SUMMARY

### Integration Approach

**Current State:** Working Next.js app with user management, RBAC, branch management, and audit logging (8 tables)

**Goal:** Add ERP business features (CRM, inventory, sales, service, rental) as extensions to the existing foundation

**Strategy:**

- **KEEP** all existing tables as foundation
- **EXTEND** existing tables with ERP audit trails and warehouse features
- **ADAPT** ERP schema to use existing tables (profiles instead of user_profiles, branches instead of warehouses)
- **ADD** 70 new ERP tables for business operations
- **SKIP** 3 duplicate/inferior ERP tables

### Key Integration Points

1. **User Management:** Use existing `profiles` table, skip ERP `user_profiles`
2. **Location Management:** Extend `branches` to serve as warehouses with `warehouseType` field
3. **RBAC System:** Keep existing advanced RBAC, skip ERP `roles` table
4. **Audit Trails:** Add ERP-style audit columns (createdBy, updatedBy, deletedBy, deletedAt) to ALL tables

### Total Scope

| Component          | Current App | ERP Schema | Integration Result |
| ------------------ | ----------- | ---------- | ------------------ |
| **Tables to Keep** | 8           | 0          | 8 (extended)       |
| **Tables to Add**  | 0           | 70         | 70 (adapted)       |
| **Tables to Skip** | 0           | 3          | 0                  |
| **Total Tables**   | 8           | 73         | **78 tables**      |

**Estimated Timeline:** 7-8 weeks (phased rollout)

---

## SECTION 1: CURRENT APP SCHEMA ANALYSIS

### 1.1 Existing Database Structure (Prisma Schema)

**Total Tables:** 8 tables
**Authentication:** Supabase Auth integration
**Primary Focus:** User management, RBAC, branch management, audit logging

#### Current Tables

| #   | Table              | Purpose                 | Key Features                                    |
| --- | ------------------ | ----------------------- | ----------------------------------------------- |
| 1   | `users`            | Supabase auth sync      | Email, auth metadata                            |
| 2   | `profiles`         | Extended user data      | Full name, phone, avatar, branch assignment     |
| 3   | `branches`         | Organization hierarchy  | Parent-child structure, contact info, logo      |
| 4   | `roles`            | Role definitions        | RoleType enum, hierarchy levels                 |
| 5   | `permissions`      | Permission matrix       | Resource, action, scope (OWN/BRANCH/REGION/ALL) |
| 6   | `user_roles`       | User-role mapping       | Many-to-many junction                           |
| 7   | `role_permissions` | Role-permission mapping | Many-to-many junction                           |
| 8   | `audit_logs`       | Activity tracking       | Centralized audit log with JSON changes         |

#### Current Enums

```typescript
enum RoleType {
  SUPER_ADMIN,
  REGIONAL_MANAGER,
  BRANCH_MANAGER,
  ADMIN_STAFF,
  TECHNICIAN,
  USER,
}

enum PermissionScope {
  OWN, // Own data only
  BRANCH, // Branch-level access
  REGION, // Regional access
  ALL, // System-wide access
}

enum BranchType {
  HEADQUARTERS,
  BRANCH,
  SUB_BRANCH,
}

enum UserStatus {
  ACTIVE,
  INACTIVE,
  SUSPENDED,
}
```

#### Key Features Already Implemented

- ✅ Hierarchical branch structure (parent-child relationships)
- ✅ Advanced RBAC with permission scopes
- ✅ User profile management with branch assignment
- ✅ Centralized audit logging with change tracking
- ✅ Supabase Auth integration
- ✅ File upload (avatars/logos via Supabase Storage)
- ✅ Real-time updates (Supabase Realtime)
- ✅ E2E testing with Playwright

#### Missing from Current Schema (ERP Standard)

- ❌ Audit trail columns on tables (createdBy, updatedBy, deletedBy)
- ❌ Soft delete pattern (deletedAt timestamp)
- ❌ Warehouse/inventory functionality
- ❌ Employee management beyond user profiles
- ❌ Customer/supplier management
- ❌ Business partner commission tracking

---

## SECTION 2: ERP SCHEMA ANALYSIS

### 2.1 ERP Database Structure (from SQL Files)

**Total Tables:** 73 tables (40 in File 01 + 33 in File 02)
**Total Functions:** 85
**Total Triggers:** 92
**Total Views:** 50
**Primary Focus:** Complete business management (CRM, inventory, sales, service, rental)

#### ERP Core Modules

**Module 1: User Management & CRM** (10 tables)

- `user_profiles`, `customers`, `customer_contacts`, `employees`, `employee_salaries`
- `job_titles`, `business_partners`, `roles`, `discounts`, `sales_channels`

**Module 2: Supplier Management** (4 tables)

- `supplier_categories`, `suppliers`, `supplier_contacts`, `purchase_order_cost_types`

**Module 3: Inventory Management** (16 tables)

- `warehouses`, `shelf_locations`, `units`, `item_categories`, `items`, `inventory_items`
- `variation_names`, `variation_attributes`, `inventory_item_variations`
- `price_levels`, `item_price_levels`, `item_packages`, `item_package_bom`
- `production_batches`, `item_machine_compatibilities`, `assets`

**Module 4: Machine Catalog** (4 tables)

- `machine_categories`, `machine_catalog`, `customer_machines`, `included_accessory_types`

**Module 5: Stock Management** (8 tables)

- `movement_types`, `stock_movements`, `stock_adjustments`, `stock_adjustment_items`
- `stock_opname`, `stock_opname_items`, `stock_alerts`, `expenses`

**Module 6: Purchase Orders** (3 tables)

- `purchase_orders`, `purchase_order_items`, `purchase_order_costs`

**Module 7: Sales Orders** (2 tables)

- `sales_orders`, `sales_order_items`

**Module 8: Partner Commissions** (4 tables)

- `partner_commissions`, `partner_invoices`, `partner_invoice_items`, `partner_payments`

**Module 9: POS (Point of Sale)** (4 tables)

- `cashier_shifts`, `pos_transactions`, `pos_transaction_items`, `pos_payments`

**Module 10: Service Management** (10 tables)

- `services`, `service_costs`, `service_inventories`, `problem_categories`
- `service_internal_cost_catalog`, `service_external_cost_catalog`
- `service_orders`, `service_order_items`, `service_order_services`
- `service_internal_costs`, `service_external_costs`, `warranty_claims`

**Module 11: Service Support** (3 tables)

- `employee_compensation`, `payment_methods`, `customer_feedback`

**Module 12: Rental Management** (6 tables)

- `rental_schemes`, `rental_equipment_packages`, `rental_equipment_package_items`
- `rental_damage_charges`, `rental_transactions`, `rental_transaction_items`

#### ERP Audit Trail Pattern

**Every ERP table includes:**

```sql
created_by_user_id UUID REFERENCES user_profiles(id),
updated_by_user_id UUID REFERENCES user_profiles(id),
deleted_by_user_id UUID REFERENCES user_profiles(id),
created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
deleted_at TIMESTAMPTZ
```

**Features:**

- User tracking for all CUD operations
- Soft delete pattern (deleted_at instead of hard DELETE)
- Timestamp tracking for audit trail
- References user_profiles for who did what

---

## SECTION 3: CONFLICT ANALYSIS

### 3.1 Critical Table Conflicts

#### CONFLICT #1: User Management

| Aspect         | Current App                               | ERP Schema                                        | Resolution                               |
| -------------- | ----------------------------------------- | ------------------------------------------------- | ---------------------------------------- |
| **Base Table** | `profiles` (userId → users.id)            | `user_profiles` (id = auth.users.id)              | **Use profiles**                         |
| **Structure**  | fullName, phone, avatar, branchId, status | full_name, phone, address, avatar_url, last_login | **Merge fields**                         |
| **Approach**   | One-to-one with Supabase users            | Direct match with Supabase users.id               | **Keep profiles, add address/lastLogin** |

**Resolution Strategy:**

- ✅ **KEEP** `profiles` table with existing structure
- ✅ **ADD** missing fields: address, lastLogin
- ✅ **SKIP** ERP `user_profiles` table
- ✅ **ADAPT** all ERP tables to reference profiles.id instead of user_profiles.id

#### CONFLICT #2: Employee Management

| Aspect             | Current App                        | ERP Schema                                | Resolution                      |
| ------------------ | ---------------------------------- | ----------------------------------------- | ------------------------------- |
| **Employee Table** | None (profiles serve as employees) | Dedicated `employees` table               | **Add employees table**         |
| **HR Data**        | Not tracked                        | recruited_date, tax_id, job_title, salary | **Add table, link to profiles** |

**Resolution Strategy:**

- ✅ **ADD** `employees` table
- ✅ **REFERENCE** profiles.id instead of user_profiles.id
- ✅ **KEEP** branch assignment in profiles (employees inherit)

#### CONFLICT #3: Roles System

| Aspect       | Current App                                  | ERP Schema                 | Resolution              |
| ------------ | -------------------------------------------- | -------------------------- | ----------------------- |
| **Table**    | `roles` (advanced RBAC)                      | `roles` (simple names)     | **Keep current roles**  |
| **Features** | RoleType enum, hierarchy levels, permissions | Basic name and description | **Current is superior** |

**Resolution Strategy:**

- ✅ **KEEP** current `roles` table (more advanced)
- ✅ **SKIP** ERP `roles` table
- ✅ **MAP** ERP job roles to current RoleType enum

#### CONFLICT #4: Branches vs Warehouses

| Aspect        | Current App                      | ERP Schema                                   | Resolution                             |
| ------------- | -------------------------------- | -------------------------------------------- | -------------------------------------- |
| **Table**     | `branches` (org hierarchy)       | `warehouses` (storage locations)             | **Merge into branches**                |
| **Purpose**   | Organization structure           | Inventory locations                          | **Single unified concept**             |
| **Types**     | HEADQUARTERS, BRANCH, SUB_BRANCH | main_warehouse, retail_store, service_center | **Extend branches with warehouseType** |
| **Hierarchy** | Parent-child structure           | Flat list                                    | **Keep hierarchy**                     |

**Resolution Strategy:**

- ✅ **KEEP** `branches` table with hierarchy
- ✅ **ADD** `warehouseType` field to branches
- ✅ **ADD** `hasInventory` boolean flag
- ✅ **SKIP** ERP `warehouses` table
- ✅ **MAP** all warehouse_id FKs → branch_id

#### CONFLICT #5: Audit Logging

| Aspect       | Current App                      | ERP Schema                              | Resolution                |
| ------------ | -------------------------------- | --------------------------------------- | ------------------------- |
| **Approach** | Centralized `audit_logs` table   | Distributed audit columns on each table | **Use BOTH**              |
| **Tracking** | Changes as JSON, actions as enum | Created/updated/deleted by user         | **Complement each other** |

**Resolution Strategy:**

- ✅ **KEEP** `audit_logs` table for detailed change tracking
- ✅ **ADD** audit columns to ALL tables (createdBy, updatedBy, deletedBy, deletedAt)
- ✅ Use both approaches (centralized + distributed)

### 3.2 Summary of Conflicts

| Current Table | ERP Table       | Conflict Type        | Resolution                                     |
| ------------- | --------------- | -------------------- | ---------------------------------------------- |
| `profiles`    | `user_profiles` | Same purpose         | **Merge:** Extend profiles, skip user_profiles |
| `branches`    | `warehouses`    | Conceptual overlap   | **Merge:** Extend branches, skip warehouses    |
| `roles`       | `roles`         | Name collision       | **Keep current:** Current RBAC is superior     |
| `audit_logs`  | Audit columns   | Different approaches | **Use both:** Centralized + distributed        |
| None          | `employees`     | New functionality    | **Add:** New table referencing profiles        |

**Tables to SKIP from ERP:**

1. ~~`user_profiles`~~ → Use `profiles` instead
2. ~~`warehouses`~~ → Use `branches` instead
3. ~~`roles`~~ → Current RBAC is better

---

## SECTION 4: WAREHOUSE → BRANCH MAPPING ANALYSIS

### 4.1 Warehouse Usage in ERP

**Purpose:** Physical stock storage and transaction locations

**Warehouse Types:**

```sql
warehouse_type CHECK (warehouse_type IN (
  'main_warehouse',   -- Primary storage facility
  'retail_store',     -- Customer-facing store
  'service_center',   -- Repair facility
  'branch'            -- Branch office
))
```

**Referenced by 16 tables:**

- Inventory: inventory_items, shelf_locations, stock_movements, stock_adjustments, stock_opname
- Transactions: purchase_orders, sales_orders, pos_transactions, service_orders
- Rental: rental_transactions

### 4.2 Branch Usage in Current App

**Purpose:** Organizational hierarchy for access control

**Branch Types:**

```typescript
enum BranchType {
  HEADQUARTERS, // Main office (can be warehouse)
  BRANCH, // Regional branch (can be warehouse/store)
  SUB_BRANCH, // Sub-branch (can be service center)
}
```

**Features:**

- Parent-child hierarchy (multi-level)
- Contact information (address, phone, email)
- Branding (logo)
- User assignment for RBAC
- Regional access control

### 4.3 Unified Mapping Strategy

#### Conceptual Mapping

| ERP Warehouse Type | Current Branch Type      | Mapping |
| ------------------ | ------------------------ | ------- |
| `main_warehouse`   | `HEADQUARTERS`           | 1:1     |
| `retail_store`     | `BRANCH`                 | 1:1     |
| `service_center`   | `BRANCH`                 | 1:1     |
| `branch`           | `BRANCH` or `SUB_BRANCH` | 1:1     |

#### Extended Branch Model

```prisma
model Branch {
  // ... existing fields ...

  // NEW: Warehouse functionality
  warehouseType  String?  @map("warehouse_type")
  // Values: 'main_warehouse', 'retail_store', 'service_center', 'branch'

  hasInventory   Boolean  @default(false) @map("has_inventory")
  // Enable/disable inventory features per branch

  // NEW: Inventory relations
  inventoryItems   InventoryItem[]
  shelfLocations   ShelfLocation[]
  stockMovements   StockMovement[]
  // ... etc
}
```

#### Benefits of Unified Approach

1. **Single Source of Truth:** One location table for org structure + inventory
2. **Hierarchy Preserved:** Keep parent-child relationships
3. **Flexible:** Not all branches need inventory (admin offices)
4. **Scalable:** Can add warehouse features to any branch
5. **User-Friendly:** Users see familiar branch structure

---

## SECTION 5: INTEGRATION STRATEGY

### 5.1 Tables to KEEP (Current App Foundation)

**Core Foundation - 8 tables:**

1. ✅ `users` - Supabase auth (no changes)
2. ✅ `profiles` - Extended user data (**extend with address, lastLogin**)
3. ✅ `branches` - Organization hierarchy (**extend with warehouseType, hasInventory**)
4. ✅ `roles` - Advanced RBAC (keep as-is)
5. ✅ `permissions` - Permission matrix (**extend with ERP resources**)
6. ✅ `user_roles` - User-role mapping (**add audit columns**)
7. ✅ `role_permissions` - Role-permission mapping (**add audit columns**)
8. ✅ `audit_logs` - Centralized audit (keep as-is)

**Modifications Needed:**

| Table         | Changes                                         | Reason                    |
| ------------- | ----------------------------------------------- | ------------------------- |
| `profiles`    | Add: address, lastLogin                         | Match ERP user_profiles   |
| `branches`    | Add: warehouseType, hasInventory                | Enable inventory features |
| `permissions` | Add: inventory, sales, service, etc. resources  | Cover ERP modules         |
| ALL tables    | Add: createdBy, updatedBy, deletedBy, deletedAt | ERP audit trail standard  |

### 5.2 Tables to ADD (ERP Business Features)

**Add 70 New Tables** (all with audit trail columns):

**Category 1: Master Data (15 tables)**

- customers, customer_contacts
- employees, employee_salaries, job_titles
- suppliers, supplier_categories, supplier_contacts
- business_partners
- discounts, sales_channels
- purchase_order_cost_types, payment_methods
- problem_categories

**Category 2: Inventory (16 tables)**

- units, item_categories, items, inventory_items
- shelf_locations
- variation_names, variation_attributes, inventory_item_variations
- price_levels, item_price_levels
- item_packages, item_package_bom
- production_batches, item_machine_compatibilities
- assets

**Category 3: Machine Catalog (4 tables)**

- machine_categories, machine_catalog
- customer_machines, included_accessory_types

**Category 4: Stock Management (8 tables)**

- movement_types, stock_movements
- stock_adjustments, stock_adjustment_items
- stock_opname, stock_opname_items
- stock_alerts, expenses

**Category 5: Transactions (19 tables)**

- Purchase: purchase_orders, purchase_order_items, purchase_order_costs
- Sales: sales_orders, sales_order_items
- POS: cashier_shifts, pos_transactions, pos_transaction_items, pos_payments
- Service: services, service_costs, service_inventories, service_internal_cost_catalog, service_external_cost_catalog, service_orders, service_order_items, service_order_services, service_internal_costs, service_external_costs
- Support: warranty_claims, employee_compensation, customer_feedback

**Category 6: Partner Commissions (4 tables)**

- partner_commissions, partner_invoices, partner_invoice_items, partner_payments

**Category 7: Rental Management (6 tables)**

- rental_schemes, rental_equipment_packages, rental_equipment_package_items
- rental_damage_charges, rental_transactions, rental_transaction_items

### 5.3 Tables to SKIP (Duplicates/Inferior)

**Skip 3 ERP Tables:**

1. ~~`user_profiles`~~ - Replaced by current `profiles` table
2. ~~`warehouses`~~ - Merged into current `branches` table
3. ~~`roles`~~ - Current RBAC system is superior

### 5.4 Foreign Key Adaptations Required

**All ERP tables must adapt these FK references:**

| ERP Original FK                           | New FK Reference               | Affected Tables                                                                                                                                                                            |
| ----------------------------------------- | ------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `user_profile_id` → `user_profiles.id`    | `profileId` → `profiles.id`    | customers, employees, business_partners, ALL audit columns                                                                                                                                 |
| `warehouse_id` → `warehouses.id`          | `branchId` → `branches.id`     | inventory_items, stock_movements, purchase_orders, sales_orders, pos_transactions, service_orders, shelf_locations, stock_adjustments, stock_opname, rental_transactions (16 tables total) |
| `from_warehouse_id` → `warehouses.id`     | `fromBranchId` → `branches.id` | stock_movements                                                                                                                                                                            |
| `to_warehouse_id` → `warehouses.id`       | `toBranchId` → `branches.id`   | stock_movements                                                                                                                                                                            |
| `created_by_user_id` → `user_profiles.id` | `createdBy` → `profiles.id`    | ALL tables with audit columns                                                                                                                                                              |
| `updated_by_user_id` → `user_profiles.id` | `updatedBy` → `profiles.id`    | ALL tables with audit columns                                                                                                                                                              |
| `deleted_by_user_id` → `user_profiles.id` | `deletedBy` → `profiles.id`    | ALL tables with audit columns                                                                                                                                                              |

---

## SECTION 6: AUDIT TRAIL IMPLEMENTATION

### 6.1 ERP Audit Trail Standard

**Pattern to add to ALL tables:**

```prisma
model Example {
  id        String    @id @default(uuid())
  // ... business fields ...

  // Audit trail (REQUIRED on all tables)
  createdBy String?   @map("created_by")
  updatedBy String?   @map("updated_by")
  deletedBy String?   @map("deleted_by")
  createdAt DateTime  @default(now()) @map("created_at")
  updatedAt DateTime  @updatedAt @map("updated_at")
  deletedAt DateTime? @map("deleted_at")

  // Relations
  createdByProfile Profile? @relation("ExampleCreatedBy", fields: [createdBy], references: [id])
  updatedByProfile Profile? @relation("ExampleUpdatedBy", fields: [updatedBy], references: [id])
  deletedByProfile Profile? @relation("ExampleDeletedBy", fields: [deletedBy], references: [id])

  @@index([deletedAt])
  @@map("examples")
}
```

### 6.2 Current Tables Requiring Audit Columns

**Add audit trail to ALL existing tables:**

1. `profiles` - Add createdBy, updatedBy, deletedBy, deletedAt
2. `branches` - Add createdBy, updatedBy, deletedBy, deletedAt
3. `roles` - Add createdBy, updatedBy, deletedBy, deletedAt
4. `permissions` - Add createdBy, updatedBy, deletedBy, deletedAt
5. `user_roles` - Add createdBy, updatedBy, deletedBy, deletedAt
6. `role_permissions` - Add createdBy, updatedBy, deletedBy, deletedAt
7. `audit_logs` - Already has userId (keep as-is, add deletedAt if needed)

**Note:** `users` table is managed by Supabase Auth - don't modify

### 6.3 Soft Delete Implementation

**Pattern:**

```typescript
// BEFORE: Hard delete (don't use)
await prisma.branch.delete({ where: { id } })

// AFTER: Soft delete (use this)
await prisma.branch.update({
  where: { id },
  data: {
    deletedAt: new Date(),
    deletedBy: currentUser.profileId,
  },
})

// Query only non-deleted records
await prisma.branch.findMany({
  where: {
    deletedAt: null, // Filter out deleted records
  },
})
```

**Benefits:**

- Data recovery possible
- Audit trail preserved
- Foreign key integrity maintained
- Historical reporting accurate

### 6.4 Application Code Changes

**Required Updates:**

1. **Create Operations:** Set createdBy

   ```typescript
   await prisma.branch.create({
     data: {
       name: 'New Branch',
       createdBy: currentUser.profileId,
     },
   })
   ```

2. **Update Operations:** Set updatedBy

   ```typescript
   await prisma.branch.update({
     where: { id },
     data: {
       name: 'Updated Name',
       updatedBy: currentUser.profileId,
     },
   })
   ```

3. **Delete Operations:** Use soft delete

   ```typescript
   await prisma.branch.update({
     where: { id },
     data: {
       deletedAt: new Date(),
       deletedBy: currentUser.profileId,
     },
   })
   ```

4. **All Queries:** Filter deleted records
   ```typescript
   await prisma.branch.findMany({
     where: {
       deletedAt: null, // Exclude soft-deleted
     },
   })
   ```

---

## SECTION 7: PHASED IMPLEMENTATION ROADMAP

### Phase 1: Foundation Preparation (Week 1) - **CURRENT PHASE**

**Step 1.1: Documentation** ✅

- [x] Create ERP_INTEGRATION_PLAN.md (this document)
- [ ] Update DATABASE_WORKFLOW.md
- [ ] Update GitHub issues

**Step 1.2: Extend Current Tables**

**Add to profiles:**

```prisma
model Profile {
  // ... existing fields ...
  address      String?
  lastLogin    DateTime?  @map("last_login")

  // Audit trail
  createdBy    String?    @map("created_by")
  updatedBy    String?    @map("updated_by")
  deletedBy    String?    @map("deleted_by")
  deletedAt    DateTime?  @map("deleted_at")

  // Relations
  createdByProfile Profile? @relation("ProfileCreatedBy", fields: [createdBy], references: [id])
  updatedByProfile Profile? @relation("ProfileUpdatedBy", fields: [updatedBy], references: [id])
  deletedByProfile Profile? @relation("ProfileDeletedBy", fields: [deletedBy], references: [id])

  @@index([deletedAt])
}
```

**Add to branches:**

```prisma
model Branch {
  // ... existing fields ...
  warehouseType  String?   @map("warehouse_type")
  hasInventory   Boolean   @default(false) @map("has_inventory")

  // Audit trail
  createdBy      String?   @map("created_by")
  updatedBy      String?   @map("updated_by")
  deletedBy      String?   @map("deleted_by")
  deletedAt      DateTime? @map("deleted_at")

  // Relations (audit)
  createdByProfile Profile? @relation("BranchCreatedBy", fields: [createdBy], references: [id])
  updatedByProfile Profile? @relation("BranchUpdatedBy", fields: [updatedBy], references: [id])
  deletedByProfile Profile? @relation("BranchDeletedBy", fields: [deletedBy], references: [id])

  @@index([deletedAt])
}
```

**Add audit trail to:** roles, permissions, user_roles, role_permissions

**Step 1.3: Generate Migrations**

```bash
npx prisma migrate dev --name add-audit-trails-to-existing-tables
npx prisma migrate dev --name extend-branches-for-warehouse-features
```

**Step 1.4: Update Application Code**

- Update all delete operations to use soft delete
- Add createdBy/updatedBy to all create/update operations
- Add deletedAt filter to all queries

**Step 1.5: Extend Permissions**

```sql
-- Add ERP module permissions
INSERT INTO permissions (resource, action, scope) VALUES
  ('inventory', 'create', 'BRANCH'),
  ('inventory', 'read', 'BRANCH'),
  ('inventory', 'update', 'BRANCH'),
  ('inventory', 'delete', 'ALL'),
  ('stock', 'adjust', 'BRANCH'),
  ('stock', 'transfer', 'ALL'),
  ('purchases', 'create', 'BRANCH'),
  ('purchases', 'approve', 'ALL'),
  ('sales', 'create', 'BRANCH'),
  ('pos', 'transact', 'OWN'),
  ('service', 'create', 'BRANCH'),
  ('rental', 'create', 'BRANCH'),
  ('reports', 'inventory', 'BRANCH'),
  ('reports', 'sales', 'BRANCH');
```

**Deliverables:**

- ✅ Extended profiles table
- ✅ Extended branches table
- ✅ Audit trails on all existing tables
- ✅ ERP permissions added
- ✅ Application code updated for soft delete

**Estimated Time:** ~10 hours

---

### Phase 2: Master Data Tables (Week 2)

**Step 2.1: Create Customer Management**

- customers (profileId → profiles.id)
- customer_contacts

**Step 2.2: Create Employee Management**

- employees (profileId → profiles.id, branchId → branches.id)
- employee_salaries
- job_titles

**Step 2.3: Create Supplier Management**

- supplier_categories
- suppliers
- supplier_contacts

**Step 2.4: Create Business Partner Management**

- business_partners (profileId → profiles.id, branchId → branches.id)
- sales_channels
- discounts

**Step 2.5: Create Support Tables**

- payment_methods
- problem_categories
- purchase_order_cost_types

**Step 2.6: Seed Data**

```sql
-- Job Titles
INSERT INTO job_titles (name) VALUES
  ('General Manager'), ('Branch Manager'), ('Technician'),
  ('Sales Staff'), ('Admin Staff');

-- Sales Channels
INSERT INTO sales_channels (name) VALUES
  ('Walk-in'), ('Online'), ('Phone'), ('Business Partner');

-- Payment Methods
INSERT INTO payment_methods (name) VALUES
  ('Cash'), ('Bank Transfer'), ('Credit Card'), ('Debit Card');
```

**Deliverables:**

- ✅ 15 master data tables created
- ✅ All with audit trail columns
- ✅ Seed data loaded

**Estimated Time:** ~8 hours

---

### Phase 3: Inventory Module (Week 3)

**Step 3.1: Inventory Core**

- units, item_categories, items
- inventory_items (branchId → branches.id)
- shelf_locations (branchId → branches.id)

**Step 3.2: Variations & Pricing**

- variation_names, variation_attributes, inventory_item_variations
- price_levels, item_price_levels

**Step 3.3: Packages & BOM**

- item_packages, item_package_bom
- production_batches
- item_machine_compatibilities

**Step 3.4: Assets**

- assets

**Step 3.5: Machine Catalog**

- machine_categories, machine_catalog
- customer_machines, included_accessory_types

**Deliverables:**

- ✅ 20 inventory tables created
- ✅ Inventory features enabled on HQ branch
- ✅ Test items created

**Estimated Time:** ~12 hours

---

### Phase 4: Stock Management (Week 4)

**Step 4.1: Stock Movement**

- movement_types
- stock_movements (branchId, fromBranchId, toBranchId → branches.id)

**Step 4.2: Stock Adjustments**

- stock_adjustments (branchId → branches.id)
- stock_adjustment_items

**Step 4.3: Stock Opname (Physical Count)**

- stock_opname (branchId → branches.id)
- stock_opname_items

**Step 4.4: Stock Alerts & Expenses**

- stock_alerts
- expenses

**Step 4.5: Views & Functions**

- v_inventory_valuation_summary
- v_stock_movement_analytics

**Deliverables:**

- ✅ 8 stock management tables
- ✅ Stock movement tracking functional
- ✅ Stock alerts configured

**Estimated Time:** ~10 hours

---

### Phase 5: Transaction Modules (Week 5-6)

**Step 5.1: Purchase Orders (Week 5)**

- purchase_orders (branchId → branches.id)
- purchase_order_items
- purchase_order_costs

**Step 5.2: Sales Orders**

- sales_orders (branchId → branches.id)
- sales_order_items

**Step 5.3: POS Module**

- cashier_shifts (branchId → branches.id)
- pos_transactions (branchId → branches.id)
- pos_transaction_items
- pos_payments

**Step 5.4: Service Module (Week 6)**

- services, service_costs, service_inventories
- service_internal_cost_catalog, service_external_cost_catalog
- service_orders (branchId → branches.id)
- service_order_items, service_order_services
- service_internal_costs, service_external_costs

**Step 5.5: Service Support**

- warranty_claims
- employee_compensation
- customer_feedback

**Deliverables:**

- ✅ 19 transaction tables
- ✅ Purchase → stock integration
- ✅ Sales → stock integration
- ✅ Service order management functional

**Estimated Time:** ~20 hours

---

### Phase 6: Partner Commission & Rental (Week 7)

**Step 6.1: Partner Commissions**

- partner_commissions
- partner_invoices, partner_invoice_items
- partner_payments

**Step 6.2: Rental Management**

- rental_schemes
- rental_equipment_packages, rental_equipment_package_items
- rental_damage_charges
- rental_transactions (branchId → branches.id)
- rental_transaction_items

**Step 6.3: Commission Calculation Triggers**

- Trigger for sales_order commission
- Trigger for pos_transaction commission
- Trigger for service_order commission
- Trigger for rental_transaction commission

**Deliverables:**

- ✅ 10 commission/rental tables
- ✅ Commission calculation automated
- ✅ Rental management functional

**Estimated Time:** ~12 hours

---

### Phase 7: Testing & Optimization (Week 8)

**Step 7.1: Data Integrity Testing**

- Verify all foreign keys work
- Test cascade operations
- Validate constraints

**Step 7.2: Business Logic Testing**

- Stock movements update inventory correctly
- Commission calculations accurate
- Service order totals correct
- Rental damage charges apply

**Step 7.3: Performance Optimization**

- Add missing indexes
- Optimize slow queries
- Materialize complex views if needed

**Step 7.4: Documentation**

- Update API documentation
- Create user guides
- Document business rules

**Deliverables:**

- ✅ All tests passing
- ✅ Performance optimized
- ✅ Documentation complete

**Estimated Time:** ~10 hours

---

## SECTION 8: MIGRATION CHECKLIST

### Pre-Migration

- [ ] Backup current database
- [ ] Document current branch structure
- [ ] Identify branches that need inventory features
- [ ] List users who need employee records
- [ ] Map current roles to job titles

### Phase 1 - Foundation

- [ ] Extend Profile model (address, lastLogin, audit columns)
- [ ] Extend Branch model (warehouseType, hasInventory, audit columns)
- [ ] Add audit columns to roles, permissions, user_roles, role_permissions
- [ ] Generate and run migrations
- [ ] Update application code for soft delete
- [ ] Add ERP permissions to database
- [ ] Test RBAC with new permissions

### Phase 2 - Master Data

- [ ] Create 15 master data tables
- [ ] Seed job titles, sales channels, payment methods
- [ ] Create employee records for existing users (if needed)
- [ ] Test customer/supplier CRUD operations

### Phase 3 - Inventory

- [ ] Create 20 inventory tables
- [ ] Set hasInventory=true for warehouse branches
- [ ] Create test items and inventory
- [ ] Test inventory CRUD operations

### Phase 4 - Stock Management

- [ ] Create 8 stock management tables
- [ ] Configure stock movement types
- [ ] Test stock adjustments
- [ ] Test stock opname (physical count)
- [ ] Configure stock alerts

### Phase 5 - Transactions

- [ ] Create 19 transaction tables
- [ ] Test purchase order → stock movement
- [ ] Test sales order → stock movement
- [ ] Test POS transactions
- [ ] Test service orders with parts
- [ ] Test commission calculations

### Phase 6 - Partner & Rental

- [ ] Create 10 commission/rental tables
- [ ] Configure rental schemes
- [ ] Test partner commission calculation
- [ ] Test rental transactions
- [ ] Test damage charges

### Phase 7 - Testing

- [ ] Run full integration tests
- [ ] Performance testing with realistic data volume
- [ ] Security testing
- [ ] User acceptance testing

### Post-Migration

- [ ] Monitor application errors
- [ ] Verify data integrity
- [ ] Gather user feedback
- [ ] Document lessons learned

---

## SECTION 9: PRISMA SCHEMA EXAMPLES

### Extended Profile Model

```prisma
model Profile {
  id          String     @id @default(uuid())
  userId      String     @unique @map("user_id")
  fullName    String     @map("full_name")
  phone       String?
  avatar      String?
  address     String?      // NEW: From ERP
  lastLogin   DateTime?    @map("last_login")  // NEW: Track login
  status      UserStatus   @default(ACTIVE)
  branchId    String       @map("branch_id")

  // Audit trail (NEW)
  createdBy   String?      @map("created_by")
  updatedBy   String?      @map("updated_by")
  deletedBy   String?      @map("deleted_by")
  createdAt   DateTime     @default(now()) @map("created_at")
  updatedAt   DateTime     @updatedAt @map("updated_at")
  deletedAt   DateTime?    @map("deleted_at")

  // Existing Relations
  user      User         @relation(fields: [userId], references: [id], onDelete: Cascade)
  branch    Branch       @relation("ProfileBranch", fields: [branchId], references: [id])
  userRoles UserRole[]

  // NEW ERP Relations
  employee         Employee?
  customer         Customer?
  businessPartner  BusinessPartner?

  // Audit Relations (NEW)
  createdByProfile Profile?  @relation("ProfileCreatedBy", fields: [createdBy], references: [id], onDelete: SetNull)
  updatedByProfile Profile?  @relation("ProfileUpdatedBy", fields: [updatedBy], references: [id], onDelete: SetNull)
  deletedByProfile Profile?  @relation("ProfileDeletedBy", fields: [deletedBy], references: [id], onDelete: SetNull)

  // Created/Updated references (NEW)
  profilesCreated  Profile[] @relation("ProfileCreatedBy")
  profilesUpdated  Profile[] @relation("ProfileUpdatedBy")
  profilesDeleted  Profile[] @relation("ProfileDeletedBy")
  branchesCreated  Branch[]  @relation("BranchCreatedBy")
  branchesUpdated  Branch[]  @relation("BranchUpdatedBy")
  customersCreated Customer[] @relation("CustomerCreatedBy")
  // ... etc for all tables

  @@index([userId])
  @@index([branchId])
  @@index([deletedAt])
  @@map("profiles")
}
```

### Extended Branch Model

```prisma
model Branch {
  id          String     @id @default(uuid())
  name        String
  code        String     @unique
  type        BranchType
  parentId    String?    @map("parent_id")
  address     String?
  phone       String?
  email       String?
  logo        String?
  isActive    Boolean    @default(true) @map("is_active")

  // NEW: Warehouse functionality
  warehouseType  String?   @map("warehouse_type")
  hasInventory   Boolean   @default(false) @map("has_inventory")

  // Audit trail (NEW)
  createdBy   String?    @map("created_by")
  updatedBy   String?    @map("updated_by")
  deletedBy   String?    @map("deleted_by")
  createdAt   DateTime   @default(now()) @map("created_at")
  updatedAt   DateTime   @updatedAt @map("updated_at")
  deletedAt   DateTime?  @map("deleted_at")

  // Existing Relations
  parent   Branch?   @relation("BranchHierarchy", fields: [parentId], references: [id])
  children Branch[]  @relation("BranchHierarchy")
  profiles Profile[] @relation("ProfileBranch")

  // NEW ERP Relations (inventory)
  inventoryItems      InventoryItem[]
  shelfLocations      ShelfLocation[]
  stockMovements      StockMovement[]      @relation("BranchMovements")
  stockMovementsFrom  StockMovement[]      @relation("FromBranch")
  stockMovementsTo    StockMovement[]      @relation("ToBranch")
  stockAdjustments    StockAdjustment[]
  stockOpname         StockOpname[]

  // NEW ERP Relations (transactions)
  purchaseOrders      PurchaseOrder[]
  salesOrders         SalesOrder[]
  posTransactions     PosTransaction[]
  serviceOrders       ServiceOrder[]
  rentalTransactions  RentalTransaction[]

  // NEW ERP Relations (master data)
  businessPartners    BusinessPartner[]
  employees           Employee[]
  cashierShifts       CashierShift[]

  // Audit Relations (NEW)
  createdByProfile Profile? @relation("BranchCreatedBy", fields: [createdBy], references: [id], onDelete: SetNull)
  updatedByProfile Profile? @relation("BranchUpdatedBy", fields: [updatedBy], references: [id], onDelete: SetNull)
  deletedByProfile Profile? @relation("BranchDeletedBy", fields: [deletedBy], references: [id], onDelete: SetNull)

  @@index([parentId])
  @@index([type])
  @@index([deletedAt])
  @@map("branches")
}
```

### New Employee Model (Adapted)

```prisma
model Employee {
  id              String    @id @default(uuid())
  profileId       String    @unique @map("profile_id")  // FK to profiles (not user_profiles)
  branchId        String    @map("branch_id")           // NEW: Branch assignment
  code            String?   @unique
  recruitedDate   DateTime? @map("recruited_date")
  jobTitleId      String    @map("job_title_id")
  taxId           String?   @map("tax_id")  // NPWP
  discountId      String?   @map("discount_id")
  isActive        Boolean   @default(true) @map("is_active")
  notes           Json?     // JSONB: place_of_birth, date_of_birth, social media

  // Audit trail
  createdBy       String?   @map("created_by")
  updatedBy       String?   @map("updated_by")
  deletedBy       String?   @map("deleted_by")
  createdAt       DateTime  @default(now()) @map("created_at")
  updatedAt       DateTime  @updatedAt @map("updated_at")
  deletedAt       DateTime? @map("deleted_at")

  // Relations
  profile         Profile     @relation(fields: [profileId], references: [id], onDelete: Cascade)
  branch          Branch      @relation(fields: [branchId], references: [id])
  jobTitle        JobTitle    @relation(fields: [jobTitleId], references: [id])
  discount        Discount?   @relation(fields: [discountId], references: [id])

  salaries        EmployeeSalary[]
  serviceOrders   ServiceOrder[]
  cashierShifts   CashierShift[]
  compensation    EmployeeCompensation[]

  // Audit Relations
  createdByProfile Profile? @relation("EmployeeCreatedBy", fields: [createdBy], references: [id], onDelete: SetNull)
  updatedByProfile Profile? @relation("EmployeeUpdatedBy", fields: [updatedBy], references: [id], onDelete: SetNull)
  deletedByProfile Profile? @relation("EmployeeDeletedBy", fields: [deletedBy], references: [id], onDelete: SetNull)

  @@index([profileId])
  @@index([branchId])
  @@index([jobTitleId])
  @@index([deletedAt])
  @@map("employees")
}
```

### New InventoryItem Model (Adapted)

```prisma
model InventoryItem {
  id                    String    @id @default(uuid())
  itemId                String    @map("item_id")
  branchId              String    @map("branch_id")  // CHANGED: warehouse → branch
  sku                   String?   @unique
  barcode               String?   @unique
  initialStockQuantity  Decimal   @map("initial_stock_quantity") @db.Decimal(15, 4)
  unitId                String    @map("unit_id")
  costPrice             Decimal   @map("cost_price") @db.Decimal(15, 2)
  defaultSellingPrice   Decimal   @map("default_selling_price") @db.Decimal(15, 2)
  defaultShelfLocationId String?  @map("default_shelf_location_id")
  supplierId            String?   @map("supplier_id")
  oversellAllowed       Boolean   @default(false) @map("oversell_allowed")
  minStockLevel         Decimal?  @map("min_stock_level") @db.Decimal(15, 4)
  currentStock          Decimal   @default(0) @map("current_stock") @db.Decimal(15, 4)
  isActive              Boolean   @default(true) @map("is_active")

  // Audit trail
  createdBy             String?   @map("created_by")
  updatedBy             String?   @map("updated_by")
  deletedBy             String?   @map("deleted_by")
  createdAt             DateTime  @default(now()) @map("created_at")
  updatedAt             DateTime  @updatedAt @map("updated_at")
  deletedAt             DateTime? @map("deleted_at")

  // Relations
  item                  Item       @relation(fields: [itemId], references: [id])
  branch                Branch     @relation(fields: [branchId], references: [id])  // CHANGED
  unit                  Unit       @relation(fields: [unitId], references: [id])
  supplier              Supplier?  @relation(fields: [supplierId], references: [id])
  defaultShelfLocation  ShelfLocation? @relation(fields: [defaultShelfLocationId], references: [id])

  variations            InventoryItemVariation[]
  priceLevels           ItemPriceLevel[]
  stockMovements        StockMovement[]
  stockAlerts           StockAlert[]
  purchaseOrderItems    PurchaseOrderItem[]
  salesOrderItems       SalesOrderItem[]
  posTransactionItems   PosTransactionItem[]
  serviceOrderItems     ServiceOrderItem[]

  // Audit Relations
  createdByProfile Profile? @relation("InventoryItemCreatedBy", fields: [createdBy], references: [id], onDelete: SetNull)
  updatedByProfile Profile? @relation("InventoryItemUpdatedBy", fields: [updatedBy], references: [id], onDelete: SetNull)
  deletedByProfile Profile? @relation("InventoryItemDeletedBy", fields: [deletedBy], references: [id], onDelete: SetNull)

  @@index([itemId])
  @@index([branchId])
  @@index([supplierId])
  @@index([deletedAt])
  @@map("inventory_items")
}
```

---

## SECTION 10: RISK ASSESSMENT

### High-Priority Risks

| Risk                                           | Probability | Impact | Mitigation                                                        |
| ---------------------------------------------- | ----------- | ------ | ----------------------------------------------------------------- |
| **Breaking existing app functionality**        | Medium      | High   | Thorough testing, phased rollout, feature flags                   |
| **Data inconsistency during migration**        | Low         | High   | Database backup, transaction-based migrations, validation queries |
| **Performance degradation with large dataset** | Medium      | Medium | Proper indexing, query optimization, caching strategy             |
| **Foreign key constraint violations**          | Low         | High   | Careful FK mapping, test migrations on copy of production data    |

### Medium-Priority Risks

| Risk                                 | Probability | Impact | Mitigation                                                            |
| ------------------------------------ | ----------- | ------ | --------------------------------------------------------------------- |
| **User confusion with new features** | Medium      | Medium | User training, documentation, gradual feature rollout                 |
| **Audit trail overhead**             | Low         | Medium | Optimize audit queries, consider async logging for high-volume tables |
| **Complex migration rollback**       | Low         | Medium | Snapshot-based rollback, maintain old codebase until stable           |

### Low-Priority Risks

| Risk                                  | Probability | Impact | Mitigation                                             |
| ------------------------------------- | ----------- | ------ | ------------------------------------------------------ |
| **Soft delete query performance**     | Low         | Low    | Proper indexing on deletedAt, consider partial indexes |
| **Storage overhead from soft delete** | Low         | Low    | Archive old deleted records periodically               |

---

## SECTION 11: SUCCESS CRITERIA

### Technical Success Criteria

- [ ] All 78 tables deployed and functional
- [ ] All foreign keys correctly adapted (warehouse_id → branch_id, user_profile_id → profileId)
- [ ] Audit trail columns on all tables
- [ ] Soft delete pattern implemented across all tables
- [ ] Application code updated for soft delete
- [ ] All existing features still work (users, branches, roles, permissions)
- [ ] No data loss during migration
- [ ] Database performance acceptable (query response < 200ms for typical queries)

### Business Success Criteria

- [ ] Inventory management operational
- [ ] Stock movements tracked accurately
- [ ] Purchase orders create stock correctly
- [ ] Sales orders deduct stock correctly
- [ ] Service orders track parts usage
- [ ] BP commission calculates for all 4 transaction types
- [ ] Rental management functional
- [ ] POS transactions integrate with inventory
- [ ] Reporting views provide accurate data

### User Acceptance Criteria

- [ ] Users can perform daily operations without issues
- [ ] No significant workflow disruptions
- [ ] Performance meets user expectations
- [ ] User feedback overall positive
- [ ] Training materials adequate

---

## SECTION 12: ROLLBACK PLAN

### Pre-Migration Safety Measures

1. **Full Database Backup:**

   ```bash
   pg_dump -h <host> -U <user> -d <database> -F c -b -v -f erp_pre_migration_backup.dump
   ```

2. **Database Snapshot (Supabase):**
   - Use Supabase dashboard to create point-in-time snapshot
   - Label: "Pre-ERP-Integration"

3. **Application Code Backup:**
   ```bash
   git tag -a pre-erp-integration -m "State before ERP integration"
   git push origin pre-erp-integration
   ```

### Rollback Procedure (If Needed)

**Option 1: Schema-Only Rollback (Minimal Impact)**

```bash
# Revert migrations
npx prisma migrate resolve --rolled-back <migration-name>

# Restore pre-migration schema
psql -h <host> -U <user> -d <database> -f schema_backup.sql
```

**Option 2: Full Database Restore (Complete Rollback)**

```bash
# Restore from dump
pg_restore -h <host> -U <user> -d <database> -c erp_pre_migration_backup.dump

# Or restore Supabase snapshot via dashboard
```

**Option 3: Application Code Rollback**

```bash
# Checkout pre-integration tag
git checkout pre-erp-integration

# Rebuild application
npm run build
npm run deploy
```

### Rollback Decision Criteria

**Trigger rollback if:**

- Data corruption detected
- Critical functionality broken
- Performance degradation > 50%
- Foreign key violations preventing operations
- Unresolvable migration errors

**Do NOT rollback for:**

- Minor UI bugs (fix forward)
- Single feature not working (disable feature flag)
- Performance issues on specific query (optimize query)

---

## SECTION 13: NEXT STEPS

### Immediate Actions (This Week)

1. ✅ **Create This Document** (ERP_INTEGRATION_PLAN.md) - DONE
2. [ ] **Update GitHub Issues:**
   - Close Issue #14 (staging deployment - no longer applicable)
   - Create NEW Issue #14: "ERP Integration - Phase 1: Extend Foundation"
   - Update Issues #15-#22 to reflect integration approach
3. [ ] **Update DATABASE_WORKFLOW.md** with integration strategy
4. [ ] **Review and Approve Plan** with stakeholders
5. [ ] **Begin Phase 1 Implementation** (extend current tables)

### Stakeholder Approval Required

**Before proceeding with implementation, confirm:**

- [ ] Integration strategy approved (extend existing, not replace)
- [ ] Phased rollout timeline acceptable (7-8 weeks)
- [ ] Warehouse → Branch mapping approved
- [ ] Audit trail standard approved
- [ ] Resource allocation confirmed

### Resources Needed

**Development Team:**

- Database Administrator: 40 hours
- Backend Developer: 60 hours
- Frontend Developer: 40 hours (UI updates)
- QA Tester: 30 hours

**Tools & Infrastructure:**

- Supabase database (existing)
- Staging environment (optional, for testing)
- Migration scripts
- Seed data

---

## APPENDIX A: GLOSSARY

| Term            | Definition                                                                         |
| --------------- | ---------------------------------------------------------------------------------- |
| **Audit Trail** | Record of who created/updated/deleted a record and when                            |
| **Soft Delete** | Marking records as deleted (deletedAt timestamp) instead of removing from database |
| **Hard Delete** | Permanently removing records from database (NOT recommended)                       |
| **RBAC**        | Role-Based Access Control - permission system based on user roles                  |
| **FK**          | Foreign Key - reference to another table's primary key                             |
| **ERP**         | Enterprise Resource Planning - integrated business management system               |
| **Warehouse**   | Physical stock storage location (mapped to Branch in this integration)             |
| **Branch**      | Organizational location (can also serve as warehouse with inventory features)      |
| **Profile**     | Extended user data linked to Supabase auth user                                    |
| **DTO**         | Data Transfer Object - object for transferring data between layers                 |

---

## APPENDIX B: REFERENCE DOCUMENTS

**Planning Documents:**

1. `UNDERSTANDING.md` - Complete ERP database architecture analysis
2. `CURRENT_STATE.md` - Baseline inventory (73 ERP tables, 85 functions, 92 triggers, 50 views)
3. `GAP_ANALYSIS.md` - 27 identified gaps (P0-P3)
4. `ADJUSTMENTS_NEEDED.md` - Original deployment scripts (now superseded by this integration plan)
5. `IMPLEMENTATION_PLAN.md` - Original phased deployment strategy (now superseded)
6. `DATABASE_WORKFLOW.md` - Project tracking and status dashboard
7. `ERP_INTEGRATION_PLAN.md` - **This document** (supersedes original deployment strategy)

**SQL Files:**

1. `01_erp_database_schema.sql` - Master data & inventory (40 tables)
2. `02_erp_database_schema.sql` - Transactions & operations (33 tables)

**Application Code:**

- `prisma/schema.prisma` - Current Prisma schema (to be extended)
- `features/*/` - Feature-based application structure

---

## DOCUMENT VERSION HISTORY

| Version | Date       | Author       | Changes                                                                                                                    |
| ------- | ---------- | ------------ | -------------------------------------------------------------------------------------------------------------------------- |
| 1.0     | 2025-11-22 | AI Assistant | Initial integration plan created based on user clarification that ERP is feature addition to existing app, not replacement |

---

**END OF ERP INTEGRATION PLAN**

_For questions or clarifications, refer to the GitHub issues or consult the development team._
