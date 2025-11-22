-- ============================================
-- ERP DATABASE SCHEMA: MASTER TABLES
-- ============================================

-- ============================================
-- TABLE LIST:
-- ============================================
-- user_profiles
-- customers				dependencies: discounts
-- customer_contacts
-- employees
-- employee_salaries
-- job_titles
-- supplier_categories
-- suppliers
-- supplier_contacts
-- business_partners
-- roles
-- sales_channels
-- discounts
-- warehouses
-- shelf_locations
-- machine_categories
-- machine_catalog
-- customer_machines
-- included_accessory_types
-- assets - enhanched
-- expenses - enhanched
-- units
-- item_categories
-- items
-- inventory_items
-- variation_names
-- variation_attributes
-- inventory_item_variations
-- price_levels
-- item_price_levels
-- item_packages
-- item_package_bom
-- production_batches
-- item_machine_compatibilities - enhanched
-- movement_types
-- stock_movements
-- stock_adjustments
-- stock_adjustment_items
-- stock_opname
-- stock_opname_items
-- stock_alerts
-- ============================================

-- ============================================
-- TODO:
-- ============================================
-- Add current_stock_quantity computed from stock_movements table
-- stock_reservations (Reserve stock untuk service order, sales order)
-- stock_valuation (FIFO/LIFO/Average costing, Inventory valuation reports)
-- production_orders
-- production_order_items
-- production_order_materials
-- ============================================

-- ============================================
-- FUTURE EXPANSION:
-- ============================================
-- discount_items (item-specific discounts)
-- discount_categories (category-specific discounts)
-- discount_conditions (complex rules: buy X get Y, bundles, etc)
-- item_units (packaging hierarchy)
-- tiered_pricing (quantity-based pricing)
-- cost_centers (budget tracking per department)
-- departments (HR, Finance, Sales)
-- companies (multi-company/holding structure)
-- machine_espresso_specs (espresso machine specifications)
-- machine_grinder_specs (grinder specifications)
-- machine_[type]_specs (other machine type specifications)
-- stock_transfers + stock_transfer_items (Antar lokasi gudang, Status: pending, in_transit, completed
-- batch_tracking / serial_numbers (Batch/lot tracking, Serial number tracking)
-- ============================================
/*
1. Foundation Layer ✅
	user_profiles (base) → employees, customers
2. Master Data Dependencies ✅
	✅ customers.discount_id → discounts
	✅ employees.user_profile_id → user_profiles  
	✅ suppliers.category_id → supplier_categories
	✅ inventory_items.item_id → items
	✅ inventory_items.warehouse_id → warehouses
	✅ inventory_items.supplier_id → suppliers
	✅ customer_machines.customer_id → customers
	✅ customer_machines.machine_catalog_id → machine_catalog
CROSS-FILE REFERENCES
✅ 1. FILE 01 → FILE 02 (All Valid)
-- Stock Movements
stock_movements.reference_type = 'purchase_order' → purchase_orders ✅
stock_movements.reference_type = 'sales_order' → sales_orders ✅
stock_movements.reference_type = 'service_order' → service_orders ✅
stock_movements.reference_type = 'pos_transaction' → pos_transactions ✅
✅ 2. FILE 02 → FILE 01 (All Valid)
-- Purchase Orders
purchase_orders.supplier_id → suppliers ✅
purchase_orders.warehouse_id → warehouses ✅
purchase_order_items.inventory_item_id → inventory_items ✅

-- Sales Orders
sales_orders.customer_id → customers ✅
sales_orders.warehouse_id → warehouses ✅
sales_order_items.inventory_item_id → inventory_items ✅

-- Service Orders
service_orders.customer_id → customers ✅
service_orders.customer_machine_id → customer_machines ✅
service_orders.machine_id → machine_catalog ✅
service_orders.warehouse_id → warehouses ✅
service_order_items.inventory_item_id → inventory_items ✅

-- POS
pos_transactions.customer_id → customers ✅
pos_transactions.warehouse_id → warehouses ✅
pos_transaction_items.inventory_item_id → inventory_items ✅
*/
-- ============================================
-- ENUM:
-- ============================================
CREATE TYPE customer_type AS ENUM ('individual', 'company');
CREATE TYPE discount_type AS ENUM ('percentage', 'fixed_amount');
CREATE TYPE movement_direction AS ENUM ('in', 'out', 'neutral');
CREATE TYPE production_status AS ENUM ('planned', 'in_progress', 'completed', 'cancelled');

-- ============================================
-- BASE LAYER: USER PROFILES
-- ============================================
CREATE TABLE user_profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    
    -- Basic Info
    full_name VARCHAR(200) NOT NULL,
    phone VARCHAR(20),
    address TEXT,
    avatar_url TEXT,
    
    -- Login Tracking
    last_login TIMESTAMPTZ,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_user_profiles_deleted_at ON user_profiles(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_user_profiles_phone ON user_profiles(phone);

COMMENT ON TABLE user_profiles IS 'Base user data extending auth.users - all people in system';
COMMENT ON COLUMN user_profiles.id IS 'Same as auth.users.id - single source of truth';

-- ============================================
-- MASTER: CUSTOMERS
-- ============================================
CREATE TABLE customers (
    id UUID PRIMARY KEY REFERENCES user_profiles(id) ON DELETE CASCADE,
    
    -- Classification
    customer_type customer_type NOT NULL DEFAULT 'individual',
    
    -- Company Info (nullable if individual)
    company_name VARCHAR(200),
    office_phone VARCHAR(20),
    office_email VARCHAR(200),
    office_address TEXT,
    tax_id VARCHAR(50), -- NPWP

    -- Business
    discount_id UUID REFERENCES discounts(id),
    
    -- Performance Tracking (computed/cached)
    rating NUMERIC(3,2) CHECK (rating >= 0 AND rating <= 5),
    total_orders INTEGER DEFAULT 0,
    total_spent NUMERIC(15,2) DEFAULT 0,
    
    -- Status
    is_active BOOLEAN NOT NULL DEFAULT true,
	
	-- Notes
	notes JSONB, -- Structure: {"office_google_map_url": "...","website_url": "...", "instagram_url": "...", "tiktok_url": "...", "notes": "..." }
	
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    CONSTRAINT check_company_data CHECK (
        customer_type = 'individual' OR 
        (customer_type = 'company' AND company_name IS NOT NULL)
    )
);

CREATE INDEX idx_customers_deleted_at ON customers(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_customers_active ON customers(is_active) WHERE deleted_at IS NULL;
CREATE INDEX idx_customers_type ON customers(customer_type);
CREATE INDEX idx_customers_discount ON customers(discount_id);

COMMENT ON TABLE customers IS 'Customer master data - supports individual and company types';
COMMENT ON COLUMN customers.customer_type IS 'individual: person | company: organization';
COMMENT ON COLUMN customers.office_phone IS 'Company phone (for company type), null for individual';

-- ============================================
-- DETAIL: CUSTOMER CONTACTS (PIC for Companies)
-- ============================================
CREATE TABLE customer_contacts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id UUID NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
    
    -- Person Info
    full_name VARCHAR(200) NOT NULL,
    phone VARCHAR(20),
    email VARCHAR(200),
    address TEXT,
    role VARCHAR(100), -- 'Owner','Manager','Purchasing','Technical'
    
    -- Flags
    is_primary_contact BOOLEAN NOT NULL DEFAULT false,
    
    -- Permissions
    can_request_service BOOLEAN DEFAULT true,
    can_approve_quotation BOOLEAN DEFAULT false,
    can_view_invoice BOOLEAN DEFAULT true,
    
    -- Login Capability (optional - if this PIC can access customer portal)
    user_profile_id UUID REFERENCES user_profiles(id),

	-- Notes
    notes JSONB, -- Structure: {"office_google_map_url": "...","website_url": "...", "instagram_url": "...", "tiktok_url": "...", "notes": "..." }
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_customer_contacts_customer ON customer_contacts(customer_id);
CREATE INDEX idx_customer_contacts_primary ON customer_contacts(customer_id, is_primary_contact) WHERE is_primary_contact = true;
CREATE INDEX idx_customer_contacts_user ON customer_contacts(user_profile_id);

COMMENT ON TABLE customer_contacts IS 'Contact persons for company customers - multiple PICs per company';
COMMENT ON COLUMN customer_contacts.role IS 'Job title/position (Manager, Supervisor, Technician, etc)';
COMMENT ON COLUMN customer_contacts.user_profile_id IS 'Link to user_profiles if this contact can login to customer portal';

-- ============================================
-- MASTER: EMPLOYEES
-- ============================================
CREATE TABLE employees (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_profile_id UUID NOT NULL REFERENCES user_profiles(id),
    
    -- HR Data
    code VARCHAR(50) UNIQUE,
    recruited_date DATE,
    role_id UUID NOT NULL REFERENCES roles(id),
	job_title_id UUID NOT NULL REFERENCES job_titles(id),
    tax_id VARCHAR(50), -- NPWP
    
    -- Benefits
    discount_id UUID REFERENCES discounts(id),
    
    -- Status
    is_active BOOLEAN NOT NULL DEFAULT true,
    
    -- Notes
	notes JSONB, -- Structure: {"place_of_birth": "...","date_of_birth": "...", "instagram_url": "...", "tiktok_url": "...", "notes": "..." }
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_employees_deleted_at ON employees(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_employees_user ON employees(user_profile_id);
CREATE INDEX idx_employees_role ON employees(role_id);
CREATE INDEX idx_employees_active ON employees(is_active) WHERE deleted_at IS NULL;

COMMENT ON TABLE employees IS 'Employee master data extending user_profiles';
COMMENT ON COLUMN employees.user_profile_id IS 'Link to user_profiles for contact info (phone, address from there)';

-- ============================================
-- MASTER DATA: EMPLOYEE SALARIES
-- ============================================
CREATE TABLE employee_salaries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	employee_id UUID NOT NULL REFERENCES employees(id),
    
    base_salary_amount NUMERIC(15, 2) CHECK (base_salary_amount >= 0),
    overtime_salary_amount NUMERIC(15,2),
    salary_frequency VARCHAR(20) NOT NULL, -- e.g., 'ANNUAL', 'MONTHLY'
    
    effective_start_date DATE NOT NULL,
    effective_end_date DATE,
    is_active BOOLEAN NOT NULL DEFAULT true,
    
	-- Notes
	notes JSONB,
	
    -- Audit Trail    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_employee_salaries_active ON employee_salaries(is_active) WHERE deleted_at IS NULL;
CREATE INDEX idx_employee_salaries_employee ON employee_salaries(employee_id);

COMMENT ON TABLE employee_salaries IS 'Employee salaries';

-- ============================================
-- MASTER DATA: JOB TITLES
-- ============================================
CREATE TABLE job_titles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(50) NOT NULL UNIQUE,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    is_active BOOLEAN NOT NULL DEFAULT true,
    display_order INTEGER NOT NULL DEFAULT 0,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_job_titles_code ON job_titles(code) WHERE deleted_at IS NULL;
CREATE INDEX idx_job_titles_active ON job_titles(is_active) WHERE deleted_at IS NULL;
CREATE INDEX idx_job_titles_deleted_at ON job_titles(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE job_titles IS 'Master data for job titles/positions (Manager, Supervisor, Technician, etc)';
COMMENT ON COLUMN job_titles.code IS 'Unique code for job title (MGR, SPV, TECH, etc)';

-- ============================================
-- SEED DATA: JOB TITLES
-- ============================================
INSERT INTO job_titles (code, name, display_order, description) VALUES
('DIR', 'Director', 1, 'Top management - Director level'),
('MGR', 'Manager', 2, 'Manager level'),
('SPV', 'Supervisor', 3, 'Supervisor level'),
('TECH_SENIOR', 'Senior Technician', 4, 'Senior level technician'),
('TECH', 'Technician', 5, 'Regular technician'),
('TECH_JR', 'Junior Technician', 6, 'Entry level technician'),
('ADMIN', 'Admin', 7, 'Administrative staff'),
('CS', 'Customer Service', 8, 'Customer service representative'),
('SALES', 'Sales', 9, 'Sales representative'),
('WH', 'Warehouse Staff', 10, 'Warehouse/inventory staff'),
('FIN', 'Finance Staff', 11, 'Finance/accounting staff'),
('HR', 'HR Staff', 12, 'Human resources staff');

-- ============================================
-- MASTER: SUPPLIER CATEGORIES
-- ============================================
CREATE TABLE supplier_categories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(50) NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    category_type VARCHAR(20) NOT NULL CHECK (category_type IN ('goods','service','both')),
    description TEXT,
    is_active BOOLEAN DEFAULT true,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_supplier_categories_deleted_at ON supplier_categories(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_supplier_categories_type ON supplier_categories(category_type);

COMMENT ON TABLE supplier_categories IS 'Categories for suppliers (goods/service/both)';

-- SUPPLIER CATEGORIES
INSERT INTO supplier_categories (code, name, category_type, description) VALUES
-- Goods
('SPARE_PARTS', 'Spare Parts Supplier', 'goods', 'Coffee machine spare parts'),
('RAW_MATERIAL', 'Raw Material Supplier', 'goods', 'Raw materials for production'),
('PACKAGING', 'Packaging Supplier', 'goods', 'Packaging materials'),

-- Services
('WELDING', 'Welding Service', 'service', 'Metal welding and fabrication'),
('ELECTRICAL', 'Electrical Repair', 'service', 'Electrical system repair'),
('MACHINING', 'Machining Service', 'service', 'CNC machining and turning'),
('CALIBRATION', 'Calibration Service', 'service', 'Equipment calibration'),
('CLEANING', 'Industrial Cleaning', 'service', 'Deep cleaning service'),

-- Both
('AUTHORIZED_DEALER', 'Authorized Dealer', 'both', 'Official brand dealer - parts & service'),
('WORKSHOP_PARTNER', 'Workshop Partner', 'both', 'Partner workshop - parts supply & repair');

-- ============================================
-- MASTER: SUPPLIERS (Unified - Goods & Services)
-- ============================================
CREATE TABLE suppliers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Classification
    supplier_type VARCHAR(20) NOT NULL CHECK (supplier_type IN ('goods','service','both')),
    category_id UUID REFERENCES supplier_categories(id),
    
    -- Basic Info
    name VARCHAR(200) NOT NULL,
    code VARCHAR(50) UNIQUE,
    tax_id VARCHAR(50), -- NPWP
    
    -- Contact
    phone VARCHAR(20),
    email VARCHAR(200),
    address TEXT,
    
    -- Business Terms
    payment_terms VARCHAR(100),
    credit_limit NUMERIC(15,2) DEFAULT 0 CHECK (credit_limit >= 0),
    credit_days INTEGER DEFAULT 0 CHECK (credit_days >= 0),
    
    -- Service Provider Specific (nullable if goods only)
    service_specialization TEXT,
    hourly_rate NUMERIC(15,2) CHECK (hourly_rate >= 0),
    markup_percentage NUMERIC(5,2) DEFAULT 0 CHECK (markup_percentage >= 0),
    
    -- Performance Tracking (computed/cached)
    rating NUMERIC(3,2) CHECK (rating >= 0 AND rating <= 5),
    total_orders INTEGER DEFAULT 0,
    total_spent NUMERIC(15,2) DEFAULT 0,
    
    -- Status
    is_active BOOLEAN DEFAULT true,

	-- Notes
    notes JSONB, -- Structure: {"office_google_map_url": "...","website_url": "...", "instagram_url": "...", "tiktok_url": "...", "notes": "..." }
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_suppliers_deleted_at ON suppliers(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_suppliers_type ON suppliers(supplier_type);
CREATE INDEX idx_suppliers_category ON suppliers(category_id);
CREATE INDEX idx_suppliers_active ON suppliers(is_active) WHERE deleted_at IS NULL;

COMMENT ON TABLE suppliers IS 'Unified suppliers for goods, services, or both';
COMMENT ON COLUMN suppliers.supplier_type IS 'goods: parts only | service: labor only | both: hybrid vendor';
COMMENT ON COLUMN suppliers.service_specialization IS 'Comma-separated specializations: Welding, Valve Replacement, Electrical';
COMMENT ON COLUMN suppliers.markup_percentage IS 'Default markup % when reselling external service to customer';

-- ============================================
-- DETAIL: SUPPLIER CONTACTS
-- ============================================
CREATE TABLE supplier_contacts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    supplier_id UUID NOT NULL REFERENCES suppliers(id) ON DELETE CASCADE,
    
    -- Contact Info
    full_name VARCHAR(200) NOT NULL,
    phone VARCHAR(20),
    email VARCHAR(200),
    address TEXT,
    role VARCHAR(100), -- 'Sales','Technical','Accounting','Logistics'
    
    -- Flags
    is_primary_contact BOOLEAN NOT NULL DEFAULT false,

	-- Notes
	notes JSONB, -- Structure: {"place_of_birth": "...","date_of_birth": "...", "instagram_url": "...", "tiktok_url": "...", "notes": "..." }
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_supplier_contacts_supplier ON supplier_contacts(supplier_id);
CREATE INDEX idx_supplier_contacts_primary ON supplier_contacts(supplier_id, is_primary_contact) WHERE is_primary_contact = true;

COMMENT ON TABLE supplier_contacts IS 'Contact persons for suppliers';
COMMENT ON COLUMN supplier_contacts.role IS 'Job function (Sales, Technical Support, Accounting, etc)';

-- ============================================
-- MASTER: BUSINESS PARTNERS (Sales/Marketing Network)
-- ============================================
CREATE TYPE partner_type AS ENUM ('individual', 'company');
CREATE TYPE relationship_type AS ENUM ('internal', 'external', 'corporate');

CREATE TABLE business_partners (
    id UUID PRIMARY KEY REFERENCES user_profiles(id) ON DELETE CASCADE,
    
    -- Partner Classification
    partner_type partner_type NOT NULL DEFAULT 'individual',
    relationship_type relationship_type NOT NULL DEFAULT 'external',
    is_main_office BOOLEAN NOT NULL DEFAULT false,
    
    -- Company Info (if partner_type = company)
    company_name VARCHAR(200),
    company_address TEXT,
    operating_hours JSONB,
    
    -- Hierarchy
    parent_partner_id UUID REFERENCES business_partners(id),
    
    -- Warehouse Link (for internal partners/branches)
    warehouse_id UUID REFERENCES warehouses(id),
    
    -- Capabilities
    can_refer BOOLEAN NOT NULL DEFAULT false,
    can_sell BOOLEAN NOT NULL DEFAULT false,
    can_collect_payment BOOLEAN NOT NULL DEFAULT false,
    can_receive_machines BOOLEAN NOT NULL DEFAULT false,
    
    -- Commission Rates
    commission_rate_service NUMERIC(5,2) CHECK (commission_rate_service >= 0 AND commission_rate_service <= 100),
    commission_rate_item NUMERIC(5,2) CHECK (commission_rate_item >= 0 AND commission_rate_item <= 100),
    global_commission NUMERIC(5,2) CHECK (global_commission >= 0 AND global_commission <= 100),
    
    -- Status
    is_active BOOLEAN NOT NULL DEFAULT true,
	
	-- Notes
	notes JSONB,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    CONSTRAINT check_company_name CHECK (partner_type = 'individual' OR company_name IS NOT NULL),
    CONSTRAINT check_no_self_parent CHECK (id != parent_partner_id)
);

CREATE INDEX idx_business_partners_deleted_at ON business_partners(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_business_partners_active ON business_partners(is_active) WHERE deleted_at IS NULL;
CREATE INDEX idx_business_partners_type ON business_partners(partner_type);
CREATE INDEX idx_business_partners_relationship ON business_partners(relationship_type);
CREATE INDEX idx_business_partners_parent ON business_partners(parent_partner_id);
CREATE INDEX idx_business_partners_warehouse ON business_partners(warehouse_id);
CREATE INDEX idx_business_partners_can_refer ON business_partners(can_refer) WHERE can_refer = true;
CREATE INDEX idx_business_partners_can_collect ON business_partners(can_collect_payment) WHERE can_collect_payment = true;
CREATE INDEX idx_business_partners_can_receive ON business_partners(can_receive_machines) WHERE can_receive_machines = true;

COMMENT ON TABLE business_partners IS 'Sales & marketing network - agents, branches, franchises';
COMMENT ON COLUMN business_partners.partner_type IS 'individual: person | company: organization';
COMMENT ON COLUMN business_partners.relationship_type IS 'internal: employee/branch | external: agent | corporate: head office';
COMMENT ON COLUMN business_partners.can_receive_machines IS 'Can accept machines as drop point for service orders';
COMMENT ON COLUMN business_partners.operating_hours IS 'JSON: {"mon-fri": "08:00-17:00", "sat": "08:00-12:00"}';

-- BUSINESS PARTNER
INSERT INTO business_partners (id, partner_type, relationship_type, is_main_office, company_name, can_refer, can_sell, can_collect_payment, can_receive_machines) 
SELECT gen_random_uuid(), 'company', 'corporate', true, 'Head Office', true, true, true, true
WHERE NOT EXISTS (SELECT 1 FROM business_partners WHERE is_main_office = true);

-- ============================================
-- SUMMARY & USAGE NOTES
-- ============================================

/*
DATA HIERARCHY:
================

1. user_profiles (base)
   ├── customers (end users)
   │   └── customer_contacts (PICs for company customers)
   ├── employees (internal staff)
   └── business_partners (sales network)

2. suppliers (external vendors)
   └── supplier_contacts (vendor PICs)

KEY PRINCIPLES:
===============

1. NO DATA DUPLICATION
   - phone, address, email → stored ONCE in appropriate table
   - employees get contact from user_profiles (via JOIN)
   - customer_contacts have own contact (independent from user_profiles)

2. CLEAR CLASSIFICATION
   - customers.customer_type → 'individual' or 'company'
   - suppliers.supplier_type → 'goods', 'service', or 'both'
   - business_partners.partner_type → 'individual' or 'company'

3. OPTIONAL LOGIN
   - user_profiles.id references auth.users(id)
   - Walk-in customer: create user_profiles without auth.users
   - customer_contacts.user_profile_id → NULL if no portal access

4. SUPPORTING DATA
   - Performance metrics: rating, total_orders, total_spent
   - Notes: Birth info: place_of_birth, date_of_birth, google_map_url,  instagram_url, tiktok_url, social_media_other

QUERY EXAMPLES:
===============

-- Get customer with contact info
SELECT 
    c.*,
    up.full_name,
    up.phone,
    up.address
FROM customers c
JOIN user_profiles up ON c.id = up.id
WHERE c.is_active = true;

-- Get company customer with all PICs
SELECT 
    c.company_name,
    cc.full_name AS pic_name,
    cc.phone AS pic_phone,
    cc.role AS pic_role,
    cc.is_primary_contact
FROM customers c
JOIN customer_contacts cc ON c.id = cc.customer_id
WHERE c.customer_type = 'company'
AND c.deleted_at IS NULL
AND cc.deleted_at IS NULL;

-- Get employee with contact
SELECT 
    e.code,
    up.full_name,
    up.phone,
    up.address,
    e.recruited_date
FROM employees e
JOIN user_profiles up ON e.user_profile_id = up.id
WHERE e.is_active = true;

-- Get all service providers
SELECT *
FROM suppliers
WHERE supplier_type IN ('service','both')
AND is_active = true;
*/

-- ============================================
-- MASTER DATA: ROLES
-- ============================================
CREATE TABLE roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
     
    -- Audit Trail   
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_roles_deleted_at ON roles(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE roles IS 'Master data for employee roles (manager, admin, technician, etc)';

-- ROLES:
INSERT INTO roles (name, description) VALUES
  ('Admin', 'System administrator'),
  ('Manager', 'Warehouse manager'),
  ('Supervisor', 'Supervisor'),
  ('Staff', 'Regular staff'),
  ('Technician', 'Technician');

-- ============================================
-- MASTER DATA: SALES CHANNELS
-- ============================================
CREATE TABLE sales_channels (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(50) NOT NULL UNIQUE,
    name VARCHAR(200) NOT NULL,
    channel_type VARCHAR(50) NOT NULL CHECK (channel_type IN ('social_media', 'direct', 'online', 'marketplace', 'phone', 'email', 'other')),
    description TEXT,
    is_active BOOLEAN NOT NULL DEFAULT true,
    display_order INTEGER NOT NULL DEFAULT 0,
    
    -- Audit Trail    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_sales_channels_code ON sales_channels(code) WHERE deleted_at IS NULL;
CREATE INDEX idx_sales_channels_active ON sales_channels(is_active) WHERE deleted_at IS NULL;

COMMENT ON TABLE sales_channels IS 'Master data for sales channels (Instagram, WhatsApp, walk-in, website, etc)';
  
-- SALES CHANNELS
INSERT INTO sales_channels (code, name, channel_type, display_order) VALUES
('INSTAGRAM', 'Instagram', 'social_media', 1),
('WHATSAPP', 'WhatsApp', 'social_media', 2),
('FACEBOOK', 'Facebook', 'social_media', 3),
('TIKTOK', 'TikTok', 'social_media', 4),
('WEBSITE', 'Website', 'online', 5),
('MARKETPLACE', 'Marketplace', 'marketplace', 6),
('WALK_IN', 'Walk-in / Direct', 'direct', 7),
('PHONE', 'Phone Call', 'phone', 8),
('EMAIL', 'Email', 'email', 9),
('OTHER', 'Other', 'other', 99);

-- ============================================
-- MASTER DATA: DISCOUNTS
-- ============================================
CREATE TABLE discounts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(50) NOT NULL UNIQUE,
    name VARCHAR(200) NOT NULL,
    discount_type discount_type NOT NULL DEFAULT 'percentage',
    discount_value NUMERIC(15,2) NOT NULL CHECK (discount_value >= 0),
    min_purchase_amount NUMERIC(15,2) CHECK (min_purchase_amount >= 0),
    max_discount_amount NUMERIC(15,2) CHECK (max_discount_amount >= 0),
    valid_from TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    valid_until TIMESTAMPTZ,
    is_active BOOLEAN NOT NULL DEFAULT true,
    description TEXT,
     
    -- Audit Trail   
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    CONSTRAINT check_valid_dates CHECK (valid_until IS NULL OR valid_until > valid_from),
    CONSTRAINT check_percentage_value CHECK (
        discount_type != 'percentage' OR discount_value <= 100
    )
);

CREATE INDEX idx_discounts_code ON discounts(code) WHERE deleted_at IS NULL;
CREATE INDEX idx_discounts_active ON discounts(is_active) WHERE deleted_at IS NULL;
CREATE INDEX idx_discounts_valid_dates ON discounts(valid_from, valid_until);

COMMENT ON TABLE discounts IS 'Master data for discount configurations (simple structure)';
COMMENT ON COLUMN discounts.code IS 'Unique discount code (e.g., MEMBER10, EMP25)';
COMMENT ON COLUMN discounts.max_discount_amount IS 'Maximum discount cap for percentage type';

-- ============================================
-- MASTER DATA: WAREHOUSES
-- ============================================
CREATE TABLE warehouses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(50) NOT NULL UNIQUE,
    name VARCHAR(200) NOT NULL,
    warehouse_type VARCHAR(50) NOT NULL CHECK (warehouse_type IN ('main_warehouse', 'retail_store', 'service_center', 'branch')),
    address TEXT,
    phone VARCHAR(20),
    is_active BOOLEAN NOT NULL DEFAULT true,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_warehouses_code ON warehouses(code) WHERE deleted_at IS NULL;
CREATE INDEX idx_warehouses_active ON warehouses(is_active) WHERE deleted_at IS NULL;

COMMENT ON TABLE warehouses IS 'Master data for warehouses, stores, and distribution centers';

-- ============================================
-- MASTER DATA: SHELF LOCATIONS (Rak/Bin)
-- ============================================
CREATE TABLE shelf_locations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    warehouse_id UUID NOT NULL REFERENCES warehouses(id),
    code VARCHAR(50) NOT NULL,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    UNIQUE(warehouse_id, code)
);

CREATE INDEX idx_shelf_locations_warehouse ON shelf_locations(warehouse_id);
CREATE INDEX idx_shelf_locations_code ON shelf_locations(warehouse_id, code);

COMMENT ON TABLE shelf_locations IS 'Detailed storage locations (racks, shelves, bins) within warehouses';
COMMENT ON COLUMN shelf_locations.code IS 'Location code within warehouse (e.g., A1, B2, DISPLAY-1)';

-- ============================================
-- MASTER DATA: MACHINE CATEGORIES
-- ============================================
CREATE TABLE machine_categories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    parent_category_id UUID REFERENCES machine_categories(id),
    
    -- Audit Trail    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
	
    CONSTRAINT check_no_self_reference CHECK (id != parent_category_id)
);

CREATE INDEX idx_machine_categories_deleted_at ON machine_categories(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_machine_categories_parent ON machine_categories(parent_category_id);

COMMENT ON TABLE machine_categories IS 'Hierarchical Categories for machines (espresso machine, grinder, etc), supports sub-categories';

-- ============================================
-- MASTER DATA: MACHINE CATALOGS - Only as global machine brand and model referrence, not for sold machines. no need warranty & price information.
-- ============================================
CREATE TABLE machine_catalog (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    brand VARCHAR(100),
    model VARCHAR(100),
    category_id UUID REFERENCES machine_categories(id),
    description TEXT,
       
	-- Specs (untuk future expansion)
    specifications JSONB,
	
	-- images
	image_url TEXT,
    
    -- Audit Trail	
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_machine_catalog_deleted_at ON machine_catalog(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_machine_catalog_category ON machine_catalog(category_id);
CREATE INDEX idx_machine_catalog_brand_model ON machine_catalog(brand, model);

COMMENT ON TABLE machine_catalog IS 'Master data for machine models (brand + model)';

-- ============================================
-- MASTER DATA: CUSTOMER MACHINES (Simplified)
-- ============================================
CREATE TABLE customer_machines (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id UUID NOT NULL REFERENCES customers(id),
    machine_id UUID NOT NULL REFERENCES machine_catalog(id),
    
    -- Identification
    serial_number VARCHAR(100) UNIQUE NOT NULL,
    barcode VARCHAR(100) UNIQUE,
    barcode_image_url TEXT,
    
    -- Service History (computed/cached)
    last_service_date DATE,
    next_service_due_date DATE,
    total_service_count INTEGER DEFAULT 0,
    
    -- Status
    current_status VARCHAR(20) DEFAULT 'active' CHECK (
        current_status IN ('active','in_service','retired','sold','lost')
    ),
    
    -- Notes
    notes TEXT,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_customer_machines_customer ON customer_machines(customer_id);
CREATE INDEX idx_customer_machines_machine ON customer_machines(machine_id);
CREATE INDEX idx_customer_machines_serial ON customer_machines(serial_number);
CREATE INDEX idx_customer_machines_barcode ON customer_machines(barcode);
CREATE INDEX idx_customer_machines_status ON customer_machines(current_status);

COMMENT ON TABLE customer_machines IS 'Registry of customer-owned machines';
COMMENT ON COLUMN customer_machines.serial_number IS 'Manufacturer serial number';
COMMENT ON COLUMN customer_machines.barcode IS 'System-generated barcode for quick lookup';
COMMENT ON COLUMN customer_machines.current_status IS 'active|in_service|retired|sold|lost';

-- ============================================
-- 2. MASTER DATA: INCLUDED ACCESSORY TYPES
-- ============================================
CREATE TABLE included_accessory_types (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
        
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_included_accessory_types_deleted_at ON included_accessory_types(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE included_accessory_types IS 'Master data for machine accessories that come with customer machines';

-- ============================================
-- SEED DATA: INCLUDED ACCESSORY TYPES
-- ============================================
INSERT INTO included_accessory_types (name, description) VALUES
('Machine Only', 'Hanya mesin tanpa accessories'),
('Portafilter Single Spout', 'Portafilter dengan 1 spout'),
('Portafilter Double Spout', 'Portafilter dengan 2 spout'),
('Tamper', 'Alat penekan kopi'),
('Tray', 'Nampan/tatakan'),
('Hopper', 'Wadah biji kopi'),
('Tutup Hopper', 'Penutup wadah biji kopi'),
('Grinding Unit Only', 'Unit penggiling saja'),
('Ice Scoop', 'Sendok es'),
('Cup Sealer Roll', 'Roll plastik cup sealer'),
('Box', 'Kotak/kemasan mesin'),
('Tanpa Portafilter', 'Mesin tanpa portafilter'),
('Tanpa Water Tank', 'Mesin tanpa tangki air'),
('Tanpa Tray', 'Mesin tanpa tray'),
('Tanpa Hopper', 'Mesin tanpa hopper'),
('Tanpa Tutup Hopper', 'Mesin tanpa tutup hopper'),
('Tanpa Cup Sealer Roll', 'Mesin tanpa roll cup sealer'),
('Tanpa Kabel Power', 'Mesin tanpa kabel power');

-- ============================================
-- MASTER DATA: ASSETS (Enhanced for Rental & Maintenance)
-- ============================================
CREATE TABLE assets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Basic Info
    name VARCHAR(200) NOT NULL,
    asset_code VARCHAR(50) UNIQUE,
    asset_type VARCHAR(50) NOT NULL CHECK (asset_type IN (
        'equipment',        -- Peralatan kerja (tools, mesin kecil)
        'machine',          -- Mesin besar (coffee machine untuk rental)
        'vehicle',          -- Kendaraan operasional
        'furniture',        -- Furniture kantor
        'property',         -- Property/bangunan
        'electronics',      -- Elektronik (komputer, printer)
        'other'
    )),
    
    -- Identification
    serial_number VARCHAR(100) UNIQUE,
    barcode VARCHAR(100) UNIQUE,
    brand VARCHAR(100),
    model VARCHAR(100),
    
    -- Purchase Info
    purchase_date DATE,
    purchase_price NUMERIC(15,2) DEFAULT 0 CHECK (purchase_price >= 0),
    supplier_id UUID REFERENCES suppliers(id),
    purchase_order_reference VARCHAR(100),
    
    -- Location
    warehouse_id UUID REFERENCES warehouses(id),
    current_location_notes TEXT, -- "Di gudang lantai 2", "Di workshop"
    
    -- Rental Management
    is_available_for_rental BOOLEAN DEFAULT false,
    rental_daily_rate NUMERIC(15,2) CHECK (rental_daily_rate >= 0),
    rental_condition_status VARCHAR(20) DEFAULT 'excellent' CHECK (rental_condition_status IN (
        'excellent',        -- Kondisi sempurna
        'good',            -- Kondisi baik
        'fair',            -- Kondisi cukup
        'needs_repair',    -- Perlu perbaikan
        'out_of_service'   -- Tidak layak pakai
    )),
    
    -- Rental Statistics (computed/cached)
    total_rental_days INTEGER DEFAULT 0,
    total_rental_revenue NUMERIC(15,2) DEFAULT 0,
    last_rental_date DATE,
    times_rented INTEGER DEFAULT 0,
    
    -- Current Rental Status
    current_rental_status VARCHAR(20) DEFAULT 'available' CHECK (current_rental_status IN (
        'available',       -- Tersedia untuk rental
        'rented',          -- Sedang dirental
        'reserved',        -- Di-booking untuk rental
        'maintenance',     -- Sedang maintenance
        'retired'          -- Sudah tidak digunakan
    )),
	current_rental_transaction_id UUID, -- REFERENCES rental_transactions(id)
    rented_to_customer_id UUID REFERENCES customers(id),
    rental_start_date DATE,
    rental_expected_return_date DATE,
    
    -- Maintenance Tracking
    last_maintenance_date DATE,
    next_maintenance_due_date DATE,
    maintenance_interval_days INTEGER, -- Interval maintenance (misal: 90 hari)
    total_maintenance_cost NUMERIC(15,2) DEFAULT 0,
    maintenance_notes TEXT,
    
    -- Depreciation & Accounting
    depreciation_method VARCHAR(20) CHECK (depreciation_method IN (
        'straight_line',     -- Garis lurus
        'declining_balance', -- Saldo menurun
        'none'              -- Tidak didepresiasi
    )),
    useful_life_years INTEGER,
    salvage_value NUMERIC(15,2) CHECK (salvage_value >= 0),
    current_book_value NUMERIC(15,2),
    accumulated_depreciation NUMERIC(15,2) DEFAULT 0,
    
    -- Overall Status
    asset_status VARCHAR(50) DEFAULT 'active' CHECK (asset_status IN (
        'active',          -- Aktif digunakan
        'in_use',          -- Sedang digunakan
        'maintenance',     -- Sedang maintenance
        'rented',          -- Sedang dirental
		'pending_sale',    -- Menunggu penjualan
		'sold',			   -- Terjual
		'traded_in',	   -- Tukar ke supplier
		'donated',		   -- Didonasikan
		'scrapped',		   -- Dipecah per parts
        'idle',            -- Tidak digunakan sementara
        'retired',         -- Sudah pensiun
        'disposed',        -- Sudah dibuang/dijual
        'lost'             -- Hilang
    )),
    
    -- Disposal Info
    disposal_date DATE,
    disposal_reason TEXT,
    disposal_value NUMERIC(15,2),
    
    -- Last Physical Check
    last_checked_date DATE,
    last_checked_by_user_id UUID REFERENCES employees(id),
    
    -- Additional Info
    specifications JSONB, -- {"power": "220V", "capacity": "2L", "weight": "5kg"}
    attachments JSONB, -- {"manual": "url1", "photos": ["url2","url3"], "purchase_invoice": "url4"}
    notes TEXT,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    -- Constraints
    CONSTRAINT check_rental_rate_if_available CHECK (
        is_available_for_rental = false OR rental_daily_rate IS NOT NULL
    ),
    CONSTRAINT check_rental_dates CHECK (
        rental_expected_return_date IS NULL OR 
        rental_start_date IS NULL OR 
        rental_expected_return_date >= rental_start_date
    ),
    CONSTRAINT check_maintenance_interval CHECK (
        maintenance_interval_days IS NULL OR maintenance_interval_days > 0
    ),
    CONSTRAINT check_useful_life CHECK (
        useful_life_years IS NULL OR useful_life_years > 0
    )
);

-- Indexes
CREATE INDEX idx_assets_deleted_at ON assets(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_assets_code ON assets(asset_code) WHERE deleted_at IS NULL;
CREATE INDEX idx_assets_type ON assets(asset_type);
CREATE INDEX idx_assets_status ON assets(asset_status);
CREATE INDEX idx_assets_warehouse ON assets(warehouse_id);
CREATE INDEX idx_assets_supplier ON assets(supplier_id);
CREATE INDEX idx_assets_rental_status ON assets(current_rental_status) WHERE is_available_for_rental = true;
CREATE INDEX idx_assets_rental_available ON assets(is_available_for_rental, current_rental_status) 
    WHERE is_available_for_rental = true AND current_rental_status = 'available';
CREATE INDEX idx_assets_current_rental_transaction ON assets(current_rental_transaction_id);
CREATE INDEX idx_assets_maintenance_due ON assets(next_maintenance_due_date) 
    WHERE next_maintenance_due_date IS NOT NULL;
CREATE INDEX idx_assets_rented_customer ON assets(rented_to_customer_id) WHERE rented_to_customer_id IS NOT NULL;

-- JSONB Indexes
CREATE INDEX idx_assets_specifications ON assets USING GIN (specifications);
CREATE INDEX idx_assets_attachments ON assets USING GIN (attachments);

-- Comments
COMMENT ON TABLE assets IS 'Master data for company assets: equipment, machines, vehicles with rental & maintenance tracking';
COMMENT ON COLUMN assets.asset_code IS 'Unique asset code (e.g., AST-001, MCH-002)';
COMMENT ON COLUMN assets.is_available_for_rental IS 'Flag if this asset can be rented out to customers';
COMMENT ON COLUMN assets.rental_daily_rate IS 'Daily rental rate (required if available_for_rental = true)';
COMMENT ON COLUMN assets.rental_condition_status IS 'Physical condition for rental purposes';
COMMENT ON COLUMN assets.current_rental_status IS 'Current rental availability status';
COMMENT ON COLUMN assets.current_rental_transaction_id IS 'Refference to current rental transaction id';
COMMENT ON COLUMN assets.rented_to_customer_id IS 'Customer currently renting this asset (NULL if not rented)';
COMMENT ON COLUMN assets.maintenance_interval_days IS 'Days between scheduled maintenance (e.g., 90 days)';
COMMENT ON COLUMN assets.depreciation_method IS 'Accounting depreciation method';
COMMENT ON COLUMN assets.current_book_value IS 'Current accounting book value (purchase_price - accumulated_depreciation)';
COMMENT ON COLUMN assets.specifications IS 'JSONB: Technical specs {"power":"220V", "capacity":"2L"}';
COMMENT ON COLUMN assets.attachments IS 'JSONB: Document URLs {"manual":"url", "photos":["url1","url2"]}';

-- ============================================
-- MASTER DATA: EXPENSES (Enhanced with Approval & Recurring)
-- ============================================
CREATE TABLE expenses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Basic Info
    expense_number VARCHAR(100) UNIQUE, -- Auto-generated: EXP-YYYYMMDD-XXXX
    name VARCHAR(200) NOT NULL,
    
    -- Classification
    category VARCHAR(50) NOT NULL CHECK (category IN (
        'rent',              -- Sewa gedung/tempat
        'utilities',         -- Listrik, air, internet
        'salary',            -- Gaji karyawan
        'employee_benefit',  -- Tunjangan, BPJS, bonus
        'maintenance',       -- Maintenance gedung/peralatan
        'marketing',         -- Advertising, promosi
        'supplies',          -- Office supplies, consumables
        'insurance',         -- Asuransi
        'transportation',    -- BBM, parkir, tol
        'professional_fees', -- Lawyer, consultant, accountant
        'tax',              -- Pajak (bukan PPN)
        'bank_fees',        -- Biaya admin bank
        'asset_disposal',   -- Loss/gain dari penjualan asset
        'depreciation',     -- Depreciation expense
        'entertainment',    -- Entertainment, meals
        'training',         -- Training & development
        'license',          -- Software license, permits
        'other'
    )),
    
    -- Amount
    amount NUMERIC(15,2) NOT NULL CHECK (amount >= 0),
    currency VARCHAR(3) DEFAULT 'IDR',
    
    -- Date
    expense_date DATE NOT NULL DEFAULT CURRENT_DATE,
    
    -- Payment Info
    payment_method VARCHAR(50) CHECK (payment_method IN (
        'cash',
        'bank_transfer',
        'credit_card',
        'debit_card',
        'check',
        'petty_cash',
        'other'
    )),
    payment_status VARCHAR(20) DEFAULT 'unpaid' CHECK (payment_status IN (
        'unpaid',
        'paid',
        'partial',
        'overdue'
    )),
    paid_date DATE,
    paid_amount NUMERIC(15,2) DEFAULT 0 CHECK (paid_amount >= 0),
    
    -- Vendor/Payee Reference
    vendor_id UUID REFERENCES suppliers(id),
    partner_id UUID REFERENCES business_partners(id),
    employee_id UUID REFERENCES employees(id), -- For salary/reimbursement
    payee_name VARCHAR(200), -- Manual entry jika tidak ada master
    
    -- Recurring Expense Tracking
    is_recurring BOOLEAN DEFAULT false,
    recurrence_frequency VARCHAR(20) CHECK (recurrence_frequency IN (
        'daily',
        'weekly',
        'monthly',
        'quarterly',
        'yearly',
        NULL
    )),
    recurring_parent_id UUID REFERENCES expenses(id), -- Link ke parent recurring expense
    next_due_date DATE,
    
    -- Budget Control (Future: link to departments/cost_centers)
    department_id UUID, -- REFERENCES departments(id) - future
    cost_center_id UUID, -- REFERENCES cost_centers(id) - future
    budget_category VARCHAR(50),
    
    -- Approval Workflow
    requires_approval BOOLEAN DEFAULT false,
    approval_status VARCHAR(20) DEFAULT 'pending' CHECK (approval_status IN (
        'pending',
        'approved',
        'rejected',
        'not_required'
    )),
    approval_threshold NUMERIC(15,2), -- Auto-require approval if amount > threshold
    approved_by_user_id UUID REFERENCES employees(id),
    approved_date TIMESTAMPTZ,
    rejection_reason TEXT,
    
    -- Documentation
    reference_number VARCHAR(100), -- Invoice number, receipt number
    attachments JSONB, -- {"receipt": "url1", "invoice": "url2", "proof_of_payment": "url3"}
    
    -- Description & Notes
    description TEXT NOT NULL,
    notes TEXT,
    
    -- Tax Info
    is_tax_deductible BOOLEAN DEFAULT true,
    tax_category VARCHAR(50), -- For accounting categorization
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    -- Constraints
    CONSTRAINT check_paid_amount CHECK (paid_amount <= amount),
    CONSTRAINT check_recurring_frequency CHECK (
        is_recurring = false OR recurrence_frequency IS NOT NULL
    ),
    CONSTRAINT check_approval_logic CHECK (
        requires_approval = false OR approval_status != 'not_required'
    )
);

-- Indexes
CREATE INDEX idx_expenses_deleted_at ON expenses(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_expenses_number ON expenses(expense_number) WHERE deleted_at IS NULL;
CREATE INDEX idx_expenses_category ON expenses(category);
CREATE INDEX idx_expenses_date ON expenses(expense_date);
CREATE INDEX idx_expenses_vendor ON expenses(vendor_id);
CREATE INDEX idx_expenses_partner ON expenses(partner_id);
CREATE INDEX idx_expenses_employee ON expenses(employee_id);
CREATE INDEX idx_expenses_payment_status ON expenses(payment_status);
CREATE INDEX idx_expenses_approval_status ON expenses(approval_status);
CREATE INDEX idx_expenses_recurring ON expenses(is_recurring) WHERE is_recurring = true;
CREATE INDEX idx_expenses_next_due ON expenses(next_due_date) WHERE next_due_date IS NOT NULL;
CREATE INDEX idx_expenses_recurring_parent ON expenses(recurring_parent_id);

-- JSONB Index
CREATE INDEX idx_expenses_attachments ON expenses USING GIN (attachments);

-- Comments
COMMENT ON TABLE expenses IS 'Company operational expenses with approval workflow and recurring tracking';
COMMENT ON COLUMN expenses.expense_number IS 'Auto-generated expense number: EXP-YYYYMMDD-XXXX';
COMMENT ON COLUMN expenses.category IS 'Expense category for accounting classification';
COMMENT ON COLUMN expenses.is_recurring IS 'Flag for recurring expenses (rent, subscriptions, etc)';
COMMENT ON COLUMN expenses.recurrence_frequency IS 'How often this expense recurs (monthly, yearly, etc)';
COMMENT ON COLUMN expenses.recurring_parent_id IS 'Link to parent expense if this is auto-generated from recurring';
COMMENT ON COLUMN expenses.next_due_date IS 'Next due date for recurring expenses';
COMMENT ON COLUMN expenses.requires_approval IS 'Flag if this expense needs manager approval';
COMMENT ON COLUMN expenses.approval_threshold IS 'Auto-set requires_approval=true if amount > threshold';
COMMENT ON COLUMN expenses.reference_number IS 'External reference: invoice number, receipt number, etc';
COMMENT ON COLUMN expenses.attachments IS 'JSONB: Document URLs {"receipt":"url1", "invoice":"url2"}';
COMMENT ON COLUMN expenses.is_tax_deductible IS 'Flag if this expense is tax deductible for accounting';
COMMENT ON COLUMN expenses.payee_name IS 'Manual payee name if not in vendor/partner/employee master';

-- ============================================
-- FUNCTION: Generate Expense Number
-- ============================================
CREATE OR REPLACE FUNCTION generate_expense_number()
RETURNS TRIGGER AS $$
DECLARE
    next_seq INTEGER;
    date_part VARCHAR(10);
BEGIN
    IF NEW.expense_number IS NOT NULL AND NEW.expense_number != '' THEN
        RETURN NEW;
    END IF;
    
    date_part := TO_CHAR(NEW.expense_date, 'YYYYMMDD');
    
    SELECT COALESCE(MAX(SUBSTRING(expense_number, 14)::INTEGER), 0) + 1
    INTO next_seq
    FROM expenses
    WHERE expense_number LIKE 'EXP-' || date_part || '%'
    AND deleted_at IS NULL;
    
    NEW.expense_number := 'EXP-' || date_part || '-' || LPAD(next_seq::TEXT, 4, '0');
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_generate_expense_number
BEFORE INSERT ON expenses
FOR EACH ROW 
EXECUTE FUNCTION generate_expense_number();

COMMENT ON FUNCTION generate_expense_number() IS 'Auto-generate expense number: EXP-YYYYMMDD-XXXX';

-- ============================================
-- FUNCTION: Auto-set Approval Requirement
-- ============================================
CREATE OR REPLACE FUNCTION check_expense_approval_threshold()
RETURNS TRIGGER AS $$
DECLARE
    company_approval_threshold NUMERIC(15,2) := 5000000; -- 5 juta default threshold
BEGIN
    -- Auto-require approval if amount exceeds threshold
    IF NEW.amount > company_approval_threshold THEN
        NEW.requires_approval := true;
        NEW.approval_threshold := company_approval_threshold;
        
        IF NEW.approval_status = 'not_required' THEN
            NEW.approval_status := 'pending';
        END IF;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_check_expense_approval_threshold
BEFORE INSERT OR UPDATE ON expenses
FOR EACH ROW 
EXECUTE FUNCTION check_expense_approval_threshold();

COMMENT ON FUNCTION check_expense_approval_threshold() IS 'Auto-require approval for expenses above threshold';

-- ============================================
-- MASTER DATA: UNITS (Satuan)
-- ============================================
CREATE TABLE units (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(50) NOT NULL UNIQUE,
    symbol VARCHAR(10) NOT NULL,
    
    -- Audit Trail    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_units_deleted_at ON units(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE units IS 'Master data for measurement units (pcs, kg, liter, meter, box, pack)';
COMMENT ON COLUMN units.symbol IS 'Short symbol for display (pcs, kg, L, m)';

-- ============================================
-- MASTER DATA: ITEM CATEGORIES
-- ============================================
CREATE TABLE item_categories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(200) NOT NULL,
    parent_category_id UUID REFERENCES item_categories(id),
    
    -- Audit Trail    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    CONSTRAINT check_no_self_reference CHECK (id != parent_category_id)
);

CREATE INDEX idx_item_categories_deleted_at ON item_categories(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_item_categories_parent ON item_categories(parent_category_id);

COMMENT ON TABLE item_categories IS 'Hierarchical item categories (supports sub-categories)';

-- ============================================
-- MASTER DATA: ITEMS
-- ============================================
CREATE TABLE items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(200) NOT NULL,
    category_id UUID REFERENCES item_categories(id),
    min_stock_level NUMERIC(15,3) CHECK (min_stock_level >= 0),
	reorder_quantity NUMERIC(15,3),
    description TEXT,
    
    -- Audit Trail    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_items_deleted_at ON items(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_items_category ON items(category_id);

COMMENT ON TABLE items IS 'Master data for items (base item definition)';

-- ============================================
-- MASTER DATA: INVENTORY ITEMS
-- ============================================
CREATE TABLE inventory_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    item_id UUID NOT NULL REFERENCES items(id),
    sku VARCHAR(100) UNIQUE,
    barcode VARCHAR(100) UNIQUE,
    initial_stock_quantity NUMERIC(15,3) NOT NULL CHECK (initial_stock_quantity >= 0),
    unit_id UUID NOT NULL REFERENCES units(id),
    cost_price NUMERIC(15,2) NOT NULL CHECK (cost_price >= 0),
    default_selling_price NUMERIC(15,2) NOT NULL CHECK (default_selling_price >= 0),
	warehouse_id UUID NOT NULL REFERENCES warehouses(id),
	default_shelf_location_id UUID REFERENCES shelf_locations(id),
    supplier_id UUID REFERENCES suppliers(id),
	oversell_allowed BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN NOT NULL DEFAULT true,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    CONSTRAINT check_price_logic CHECK (default_selling_price >= cost_price)
);

CREATE INDEX idx_inventory_items_deleted_at ON inventory_items(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_inventory_items_item ON inventory_items(item_id);
CREATE INDEX idx_inventory_items_sku ON inventory_items(sku);
CREATE INDEX idx_inventory_items_barcode ON inventory_items(barcode);
CREATE INDEX idx_inventory_items_supplier ON inventory_items(supplier_id);
CREATE INDEX idx_inventory_items_active ON inventory_items(is_active) WHERE deleted_at IS NULL;
CREATE INDEX idx_inventory_items_warehouse ON inventory_items(warehouse_id);
CREATE INDEX idx_inventory_items_shelf ON inventory_items(default_shelf_location_id);

COMMENT ON TABLE inventory_items IS 'Items for sale (with variants, pricing, stock)';
COMMENT ON COLUMN inventory_items.initial_stock_quantity IS 'Initial stock quantity when item is created';
COMMENT ON COLUMN inventory_items.warehouse_id IS 'Default warehouse for this item';
COMMENT ON COLUMN inventory_items.default_shelf_location_id IS 'Default shelf/rack location for stock opname (optional)';

-- ============================================
-- MASTER DATA: VARIATION NAMES
-- ============================================
CREATE TABLE variation_names (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL UNIQUE,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_variation_names_deleted_at ON variation_names(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE variation_names IS 'Variation attribute names (Color, Size, Material, etc)';

-- ============================================
-- MASTER DATA: VARIATION ATTRIBUTES
-- ============================================
CREATE TABLE variation_attributes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    variation_name_id UUID NOT NULL REFERENCES variation_names(id) ON DELETE CASCADE,
    value VARCHAR(100) NOT NULL,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    UNIQUE(variation_name_id, value)
);

CREATE INDEX idx_variation_attributes_name ON variation_attributes(variation_name_id);

COMMENT ON TABLE variation_attributes IS 'Variation attribute values (Red, Blue, Large, XL, etc)';

-- ============================================
-- JUNCTION TABLE: INVENTORY ITEM VARIATIONS
-- ============================================
CREATE TABLE inventory_item_variations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    inventory_item_id UUID NOT NULL REFERENCES inventory_items(id) ON DELETE CASCADE,
    variation_attribute_id UUID NOT NULL REFERENCES variation_attributes(id) ON DELETE CASCADE,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    UNIQUE(inventory_item_id, variation_attribute_id)
);

CREATE INDEX idx_inv_prod_variations_item ON inventory_item_variations(inventory_item_id);
CREATE INDEX idx_inv_prod_variations_attribute ON inventory_item_variations(variation_attribute_id);

COMMENT ON TABLE inventory_item_variations IS 'Junction table: links inventory items to multiple variation attributes (Color:Red, Size:L)';

-- NOTE: Application logic should prevent duplicate variation_name_id per inventory_item_id
-- Example: Item cannot have both Color:Red AND Color:Blue

-- ============================================
-- MASTER DATA: PRICE LEVELS
-- ============================================
CREATE TABLE price_levels (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_price_levels_deleted_at ON price_levels(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE price_levels IS 'Price levels for different customer types (retail, wholesale, VIP, sales agent, etc)';

-- ============================================
-- MASTER DATA: ITEM PRICE LEVELS
-- ============================================
CREATE TABLE item_price_levels (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    inventory_item_id UUID NOT NULL REFERENCES inventory_items(id) ON DELETE CASCADE,
    price_level_id UUID NOT NULL REFERENCES price_levels(id) ON DELETE CASCADE,
    selling_price NUMERIC(15,2) NOT NULL CHECK (selling_price >= 0),
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    UNIQUE(inventory_item_id, price_level_id)
);

CREATE INDEX idx_item_price_levels_item ON item_price_levels(inventory_item_id);
CREATE INDEX idx_item_price_levels_level ON item_price_levels(price_level_id);

COMMENT ON TABLE item_price_levels IS 'Custom pricing per item per price level';

-- ============================================
-- MASTER DATA: ITEM PACKAGES (Recipe/Blueprint)
-- ============================================
CREATE TABLE item_packages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(200) NOT NULL,
    sku VARCHAR(100) UNIQUE,
    barcode VARCHAR(100) UNIQUE,
    unit_id UUID NOT NULL REFERENCES units(id),
    cost_item_package_price NUMERIC(15,2) CHECK (cost_item_package_price >= 0),
    default_selling_price NUMERIC(15,2) CHECK (default_selling_price >= 0),
    category_id UUID REFERENCES item_categories(id),
	warehouse_id UUID REFERENCES warehouses(id),
	default_shelf_location_id UUID REFERENCES shelf_locations(id),
    min_stock_level NUMERIC(15,3) CHECK (min_stock_level >= 0),
    yield_quantity NUMERIC(15,3) CHECK (yield_quantity > 0),
    is_active BOOLEAN NOT NULL DEFAULT true,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    CONSTRAINT check_package_price_logic CHECK (default_selling_price >= cost_item_package_price)
);

CREATE INDEX idx_item_packages_deleted_at ON item_packages(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_item_packages_sku ON item_packages(sku);
CREATE INDEX idx_item_packages_barcode ON item_packages(barcode);
CREATE INDEX idx_item_packages_category ON item_packages(category_id);
CREATE INDEX idx_item_packages_warehouse ON item_packages(warehouse_id);
CREATE INDEX idx_item_packages_shelf ON item_packages(default_shelf_location_id);
CREATE INDEX idx_item_packages_active ON item_packages(is_active) WHERE deleted_at IS NULL;

COMMENT ON TABLE item_packages IS 'Master data for item packages/recipes (blueprint for manufacturing)';
COMMENT ON COLUMN item_packages.warehouse_id IS 'Default warehouse for finished goods';
COMMENT ON COLUMN item_packages.default_shelf_location_id IS 'Default shelf location for finished goods (optional)';
COMMENT ON COLUMN item_packages.yield_quantity IS 'Expected output quantity per production batch';

-- ============================================
-- JUNCTION TABLE: ITEM PACKAGE BOM (Bill of Materials)
-- ============================================
CREATE TABLE item_package_bom (
    item_package_id UUID NOT NULL REFERENCES item_packages(id) ON DELETE CASCADE,
    inventory_item_id UUID NOT NULL REFERENCES inventory_items(id),
    quantity_used NUMERIC(15,3) NOT NULL CHECK (quantity_used > 0),
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    PRIMARY KEY (item_package_id, inventory_item_id)
);

CREATE INDEX idx_item_package_bom_package ON item_package_bom(item_package_id);
CREATE INDEX idx_item_package_bom_item ON item_package_bom(inventory_item_id);

COMMENT ON TABLE item_package_bom IS 'Junction table: Bill of Materials - ingredients/components for item packages';

-- ============================================
-- TRANSACTION: PRODUCTION BATCHES
-- ============================================
CREATE TABLE production_batches (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    batch_number VARCHAR(100) NOT NULL UNIQUE,
    item_package_id UUID NOT NULL REFERENCES item_packages(id),
    pic_user_id UUID REFERENCES employees(id),
    production_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    actual_yield_quantity NUMERIC(15,3) CHECK (actual_yield_quantity >= 0),
    actual_cost NUMERIC(15,2) CHECK (actual_cost >= 0),
    status production_status NOT NULL DEFAULT 'planned',
    notes TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_production_batches_deleted_at ON production_batches(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_production_batches_batch_number ON production_batches(batch_number);
CREATE INDEX idx_production_batches_package ON production_batches(item_package_id);
CREATE INDEX idx_production_batches_pic ON production_batches(pic_user_id);
CREATE INDEX idx_production_batches_status ON production_batches(status);
CREATE INDEX idx_production_batches_date ON production_batches(production_date);

COMMENT ON TABLE production_batches IS 'Transaction: Production batch records (actual manufacturing)';
COMMENT ON COLUMN production_batches.batch_number IS 'Unique batch number for tracking';
COMMENT ON COLUMN production_batches.pic_user_id IS 'Person in charge of this production batch';
COMMENT ON COLUMN production_batches.actual_yield_quantity IS 'Actual output quantity (can differ from expected)';

-- ============================================
-- JUNCTION TABLE: ITEM MACHINE COMPATIBILITIES (Enhanced)
-- ============================================
CREATE TABLE item_machine_compatibilities (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Core References
    inventory_item_id UUID NOT NULL REFERENCES inventory_items(id) ON DELETE CASCADE,
    machine_id UUID NOT NULL REFERENCES machine_catalog(id) ON DELETE CASCADE,
    
    -- Compatibility Details
    compatibility_type VARCHAR(20) DEFAULT 'compatible' CHECK (compatibility_type IN (
        'exact_fit',       -- Part yang exact match untuk model ini
        'compatible',      -- Compatible tapi bukan original
        'universal',       -- Universal part (fit untuk banyak model)
        'alternative',     -- Alternative/substitute part
        'may_work'        -- Mungkin cocok, perlu dicek
    )),
    
    -- Part Details
    is_original_part BOOLEAN DEFAULT false,  -- OEM vs Aftermarket
    is_recommended BOOLEAN DEFAULT true,     -- Apakah recommended untuk digunakan
    quantity_required INTEGER DEFAULT 1 CHECK (quantity_required > 0), -- Jumlah part yang dibutuhkan per mesin
    
    -- Installation Info
    installation_difficulty VARCHAR(20) CHECK (installation_difficulty IN (
        'easy',           -- User bisa pasang sendiri
        'medium',         -- Perlu skill teknis dasar
        'hard',           -- Perlu teknisi profesional
        'expert_only'     -- Hanya teknisi senior
    )),
    installation_time_minutes INTEGER, -- Estimasi waktu pasang
    requires_special_tools BOOLEAN DEFAULT false,
    special_tools_description TEXT,
    
    -- Usage Statistics (computed/cached)
    total_times_used INTEGER DEFAULT 0,       -- Berapa kali part ini dipakai untuk model ini
    last_used_date DATE,                       -- Kapan terakhir dipakai
    average_lifespan_days INTEGER,            -- Rata-rata umur part (dari historical data)
    failure_rate_percentage NUMERIC(5,2),     -- Persentase kegagalan part ini
    
    -- Cost Info (untuk estimasi)
    typical_labor_cost NUMERIC(15,2),         -- Typical biaya pasang
    typical_service_time_minutes INTEGER,     -- Typical total waktu service
    
    -- Priority & Availability
    priority_level INTEGER DEFAULT 50 CHECK (priority_level >= 0 AND priority_level <= 100), -- 100 = most common
    is_frequently_needed BOOLEAN DEFAULT false, -- Flag untuk parts yang sering dibutuhkan
    
    -- Documentation
    installation_notes TEXT,
    compatibility_notes TEXT,
    technical_notes TEXT,
    attachments JSONB, -- {"manual": "url1", "diagram": "url2", "video": "url3"}
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    -- Constraints
    UNIQUE(inventory_item_id, machine_id),
    CONSTRAINT check_lifespan CHECK (average_lifespan_days IS NULL OR average_lifespan_days > 0),
    CONSTRAINT check_failure_rate CHECK (failure_rate_percentage IS NULL OR (failure_rate_percentage >= 0 AND failure_rate_percentage <= 100))
);

-- Indexes
CREATE INDEX idx_item_machine_comp_item ON item_machine_compatibilities(inventory_item_id) WHERE deleted_at IS NULL;
CREATE INDEX idx_item_machine_comp_machine ON item_machine_compatibilities(machine_id) WHERE deleted_at IS NULL;
CREATE INDEX idx_item_machine_comp_type ON item_machine_compatibilities(compatibility_type);
CREATE INDEX idx_item_machine_comp_original ON item_machine_compatibilities(is_original_part) WHERE is_original_part = true;
CREATE INDEX idx_item_machine_comp_recommended ON item_machine_compatibilities(is_recommended) WHERE is_recommended = true;
CREATE INDEX idx_item_machine_comp_frequent ON item_machine_compatibilities(is_frequently_needed) WHERE is_frequently_needed = true;
CREATE INDEX idx_item_machine_comp_priority ON item_machine_compatibilities(priority_level) WHERE priority_level >= 80;
CREATE INDEX idx_item_machine_comp_deleted ON item_machine_compatibilities(deleted_at) WHERE deleted_at IS NULL;

-- Composite indexes untuk common queries
CREATE INDEX idx_item_machine_comp_lookup ON item_machine_compatibilities(machine_id, compatibility_type, is_recommended) 
    WHERE deleted_at IS NULL AND is_recommended = true;

-- JSONB Index
CREATE INDEX idx_item_machine_comp_attachments ON item_machine_compatibilities USING GIN (attachments);

-- Comments
COMMENT ON TABLE item_machine_compatibilities IS 'Junction table: sparepart compatibility with machine models including usage statistics';
COMMENT ON COLUMN item_machine_compatibilities.compatibility_type IS 'Level of compatibility: exact_fit, compatible, universal, alternative, may_work';
COMMENT ON COLUMN item_machine_compatibilities.is_original_part IS 'TRUE if OEM (Original Equipment Manufacturer), FALSE if aftermarket';
COMMENT ON COLUMN item_machine_compatibilities.quantity_required IS 'Number of this part needed per machine (e.g., 2 for portafilter gaskets)';
COMMENT ON COLUMN item_machine_compatibilities.installation_difficulty IS 'How difficult to install: easy, medium, hard, expert_only';
COMMENT ON COLUMN item_machine_compatibilities.total_times_used IS 'Cached count: how many times this part was used for this machine model';
COMMENT ON COLUMN item_machine_compatibilities.average_lifespan_days IS 'Average lifespan of this part for this machine (from service history)';
COMMENT ON COLUMN item_machine_compatibilities.failure_rate_percentage IS 'Percentage of times this part failed prematurely';
COMMENT ON COLUMN item_machine_compatibilities.priority_level IS '0-100: Higher = more commonly needed (e.g., portafilter gasket = 95)';
COMMENT ON COLUMN item_machine_compatibilities.is_frequently_needed IS 'Flag for most common replacement parts';
COMMENT ON COLUMN item_machine_compatibilities.attachments IS 'JSONB: {"manual":"url", "diagram":"url", "video":"url"}';

-- ============================================
-- VIEW: Compatible Parts Lookup (Helper untuk UI)
-- ============================================
CREATE OR REPLACE VIEW v_machine_compatible_parts AS
SELECT 
    imc.id AS compatibility_id,
    
    -- Machine Info
    m.id AS machine_id,
    m.brand AS machine_brand,
    m.model AS machine_model,
    mc.name AS machine_category,
    
    -- Item Info
    ii.id AS inventory_item_id,
    i.name AS item_name,
    ii.sku,
    ii.barcode,
    ii.cost_price,
    ii.default_selling_price,
    u.symbol AS unit,
    
    -- Stock Info
    COALESCE(
        (SELECT SUM(sm.quantity) + ii.initial_stock_quantity 
         FROM stock_movements sm 
         WHERE sm.inventory_item_id = ii.id 
         AND sm.deleted_at IS NULL),
        ii.initial_stock_quantity
    ) AS current_stock,
    
    -- Compatibility Info
    imc.compatibility_type,
    imc.is_original_part,
    imc.is_recommended,
    imc.quantity_required,
    imc.priority_level,
    imc.is_frequently_needed,
    
    -- Installation
    imc.installation_difficulty,
    imc.installation_time_minutes,
    imc.requires_special_tools,
    
    -- Statistics
    imc.total_times_used,
    imc.last_used_date,
    imc.average_lifespan_days,
    imc.failure_rate_percentage,
    
    -- Cost Estimation
    imc.typical_labor_cost,
    imc.typical_service_time_minutes,
    (ii.default_selling_price * imc.quantity_required + COALESCE(imc.typical_labor_cost, 0)) AS estimated_total_cost,
    
    -- Notes
    imc.installation_notes,
    imc.compatibility_notes
    
FROM item_machine_compatibilities imc
JOIN inventory_items ii ON imc.inventory_item_id = ii.id
JOIN items i ON ii.item_id = i.id
JOIN units u ON ii.unit_id = u.id
JOIN machine_catalog m ON imc.machine_id = m.id
LEFT JOIN machine_categories mc ON m.category_id = mc.id
WHERE imc.deleted_at IS NULL
AND ii.deleted_at IS NULL
ORDER BY imc.priority_level DESC, imc.is_recommended DESC, i.name;

COMMENT ON VIEW v_machine_compatible_parts IS 'Lookup view for finding compatible parts for machines with stock and cost info';

-- ============================================
-- MASTER DATA: MOVEMENT TYPES
-- ============================================
CREATE TABLE movement_types (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(50) NOT NULL UNIQUE,
    name VARCHAR(200) NOT NULL,
    direction movement_direction NOT NULL CHECK (direction IN ('in', 'out', 'neutral')),
    category VARCHAR(50) NOT NULL,
    description TEXT,
    is_active BOOLEAN NOT NULL DEFAULT true,
    display_order INTEGER NOT NULL DEFAULT 0,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_movement_types_code ON movement_types(code) WHERE deleted_at IS NULL;
CREATE INDEX idx_movement_types_category ON movement_types(category) WHERE deleted_at IS NULL;
CREATE INDEX idx_movement_types_active ON movement_types(is_active) WHERE deleted_at IS NULL;
CREATE INDEX idx_movement_types_order ON movement_types(display_order);

COMMENT ON TABLE movement_types IS 'Master data for stock movement types (flexible table for multi-business)';
COMMENT ON COLUMN movement_types.code IS 'Unique code for system reference (PURCHASE, SALE, ADJUSTMENT_IN, etc)';
COMMENT ON COLUMN movement_types.direction IS 'Stock direction: in (increase), out (decrease), neutral (transfer/repack)';
COMMENT ON COLUMN movement_types.category IS 'Grouping: purchasing, sales, production, adjustment, transfer, usage, disposal';
COMMENT ON COLUMN movement_types.display_order IS 'Sort order by priority/frequency';

-- ============================================
-- SEED DATA: MOVEMENT TYPES (Priority Ordered)
-- ============================================

-- Priority 1: CRITICAL - Most frequent operations
INSERT INTO movement_types (code, name, direction, category, display_order, description) VALUES
('INITIAL_STOCK', 'Initial Stock / Opening Balance', 'in', 'adjustment', 1, 'Stock awal saat setup sistem atau awal periode'),
('PURCHASE', 'Purchase from Supplier', 'in', 'purchasing', 2, 'Pembelian barang dari supplier'),
('SALE', 'Sale to Customer', 'out', 'sales', 3, 'Penjualan barang ke customer'),
('POS_SALE', 'POS Transaction', 'out', 'sales', 4, 'Penjualan langsung via Point of Sale');

-- Priority 2: IMPORTANT - Regular operations
INSERT INTO movement_types (code, name, direction, category, display_order, description) VALUES
('SALE_RETURN', 'Customer Return', 'in', 'sales', 10, 'Customer mengembalikan barang ke toko'),
('PURCHASE_RETURN', 'Return to Supplier', 'out', 'purchasing', 11, 'Retur barang ke supplier (cacat/tidak sesuai)'),
('ADJUSTMENT_IN', 'Stock Adjustment (Increase)', 'in', 'adjustment', 12, 'Koreksi penambahan stok (stock opname)'),
('ADJUSTMENT_OUT', 'Stock Adjustment (Decrease)', 'out', 'adjustment', 13, 'Koreksi pengurangan stok (stock opname)'),
('SERVICE_USAGE', 'Service Usage', 'out', 'usage', 14, 'Pemakaian spare parts/materials untuk service'),
('PRODUCTION_IN', 'Production Output', 'in', 'production', 15, 'Hasil produksi masuk ke gudang'),
('PRODUCTION_OUT', 'Production Input', 'out', 'production', 16, 'Bahan baku keluar untuk produksi');

-- Priority 3: REGULAR - Common but less frequent
INSERT INTO movement_types (code, name, direction, category, display_order, description) VALUES
('TRANSFER_IN', 'Transfer In', 'in', 'transfer', 20, 'Transfer masuk dari lokasi/gudang lain'),
('TRANSFER_OUT', 'Transfer Out', 'out', 'transfer', 21, 'Transfer keluar ke lokasi/gudang lain'),
('INTERNAL_USE', 'Internal Use', 'out', 'usage', 22, 'Pemakaian internal (demo, sample, promosi, konsumsi)'),
('WRITE_OFF', 'Write Off / Disposal', 'out', 'disposal', 23, 'Barang dibuang (expired, rusak total, obsolete)');

-- Priority 4: OPTIONAL - Business specific
INSERT INTO movement_types (code, name, direction, category, display_order, description) VALUES
('CONSIGNMENT_OUT', 'Consignment Out', 'out', 'consignment', 30, 'Barang keluar untuk konsinyasi (titip jual)'),
('CONSIGNMENT_IN', 'Consignment Return', 'in', 'consignment', 31, 'Barang konsinyasi kembali (tidak laku)'),
('RENTAL_OUT', 'Rental Out', 'out', 'rental', 32, 'Barang keluar untuk disewakan'),
('RENTAL_IN', 'Rental Return', 'in', 'rental', 33, 'Barang sewa dikembalikan'),
('DONATION', 'Donation / Charity', 'out', 'disposal', 34, 'Donasi/hibah barang'),
('QUALITY_REJECT', 'Quality Control Reject', 'out', 'disposal', 35, 'Barang gagal quality control');

-- Priority 5: ADVANCED - Manufacturing/Complex
INSERT INTO movement_types (code, name, direction, category, display_order, description) VALUES
('REPACK', 'Repackaging', 'neutral', 'production', 40, 'Ubah kemasan (contoh: 1 karton → 12 pcs)'),
('DISASSEMBLY', 'Product Disassembly', 'neutral', 'production', 41, 'Bongkar produk jadi menjadi komponen'),
('ASSEMBLY', 'Product Assembly', 'neutral', 'production', 42, 'Rakit komponen menjadi produk jadi'),
('LOAN_OUT', 'Loan Out', 'out', 'loan', 43, 'Pinjamkan barang ke pihak lain'),
('LOAN_IN', 'Loan Return', 'in', 'loan', 44, 'Barang pinjaman dikembalikan');

-- ============================================
-- TRANSACTION: STOCK MOVEMENTS
-- ============================================
CREATE TABLE stock_movements (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    movement_number VARCHAR(100) NOT NULL UNIQUE,
    movement_type_id UUID NOT NULL REFERENCES movement_types(id),
    inventory_item_id UUID NOT NULL REFERENCES inventory_items(id),
    
    -- Quantity & Pricing
    quantity NUMERIC(15,3) NOT NULL CHECK (quantity != 0),
    unit_cost NUMERIC(15,2) NOT NULL CHECK (unit_cost >= 0),
    total_value NUMERIC(15,2) NOT NULL CHECK (total_value >= 0),
    
    -- Location
    warehouse_id UUID NOT NULL REFERENCES warehouses(id),
    shelf_location_id UUID REFERENCES shelf_locations(id),
    from_warehouse_id UUID REFERENCES warehouses(id),
    to_warehouse_id UUID REFERENCES warehouses(id),
    from_shelf_location_id UUID REFERENCES shelf_locations(id),
    to_shelf_location_id UUID REFERENCES shelf_locations(id),
    
    -- Polymorphic Reference (Source Transaction)
    reference_type VARCHAR(100),
    reference_id UUID,
    
    -- Additional Info
    movement_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    notes TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

-- Indexes for performance
CREATE INDEX idx_stock_movements_deleted_at ON stock_movements(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_stock_movements_number ON stock_movements(movement_number);
CREATE INDEX idx_stock_movements_item ON stock_movements(inventory_item_id);
CREATE INDEX idx_stock_movements_type ON stock_movements(movement_type_id);
CREATE INDEX idx_stock_movements_date ON stock_movements(movement_date);
CREATE INDEX idx_stock_movements_warehouse ON stock_movements(warehouse_id);
CREATE INDEX idx_stock_movements_shelf ON stock_movements(shelf_location_id);
CREATE INDEX idx_stock_movements_reference ON stock_movements(reference_type, reference_id);

-- Composite indexes for common queries
CREATE INDEX idx_stock_movements_item_date ON stock_movements(inventory_item_id, movement_date) WHERE deleted_at IS NULL;
CREATE INDEX idx_stock_movements_item_type ON stock_movements(inventory_item_id, movement_type_id) WHERE deleted_at IS NULL;

COMMENT ON TABLE stock_movements IS 'Transaction: All stock movements (in/out) with polymorphic source reference';
COMMENT ON COLUMN stock_movements.movement_number IS 'Unique movement number for tracking (auto-generated)';
COMMENT ON COLUMN stock_movements.quantity IS 'Quantity moved (positive for IN, negative for OUT based on movement_type direction)';
COMMENT ON COLUMN stock_movements.unit_cost IS 'Cost per unit at time of movement (for COGS calculation)';
COMMENT ON COLUMN stock_movements.total_value IS 'Total value = quantity × unit_cost (for inventory valuation)';
COMMENT ON COLUMN stock_movements.warehouse_id IS 'Warehouse where movement occurred';
COMMENT ON COLUMN stock_movements.shelf_location_id IS 'Specific shelf location (optional, for detailed tracking)';
COMMENT ON COLUMN stock_movements.from_warehouse_id IS 'Source warehouse (for inter-warehouse transfers)';
COMMENT ON COLUMN stock_movements.to_warehouse_id IS 'Destination warehouse (for inter-warehouse transfers)';
COMMENT ON COLUMN stock_movements.from_shelf_location_id IS 'Source shelf location (for transfers)';
COMMENT ON COLUMN stock_movements.to_shelf_location_id IS 'Destination shelf location (for transfers)';
COMMENT ON COLUMN stock_movements.reference_type IS 'Source transaction type: purchase_order, sales_order, pos_transaction, service_order, production_batch, stock_adjustment, etc';
COMMENT ON COLUMN stock_movements.reference_id IS 'Source transaction ID (polymorphic reference)';
COMMENT ON COLUMN stock_movements.movement_date IS 'Date and time of movement (can be backdated for historical entries)';

-- ============================================
-- TRANSACTION: STOCK ADJUSTMENTS
-- ============================================
CREATE TABLE stock_adjustments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    adjustment_number VARCHAR(100) NOT NULL UNIQUE,
    adjustment_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    adjustment_type VARCHAR(20) NOT NULL CHECK (adjustment_type IN ('increase', 'decrease')),
    
    -- Location
    warehouse_id UUID NOT NULL REFERENCES warehouses(id),
    
    -- Reason
    reason VARCHAR(50) NOT NULL,
    reason_description TEXT,
    
    -- Approval (optional workflow)
    status VARCHAR(20) NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'submitted', 'approved', 'rejected', 'completed')),
    submitted_date TIMESTAMPTZ,
    approved_date TIMESTAMPTZ,
    approved_by_user_id UUID REFERENCES employees(id),
    
    -- Metadata
    notes TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_stock_adjustments_deleted_at ON stock_adjustments(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_stock_adjustments_number ON stock_adjustments(adjustment_number);
CREATE INDEX idx_stock_adjustments_warehouse ON stock_adjustments(warehouse_id);
CREATE INDEX idx_stock_adjustments_status ON stock_adjustments(status);
CREATE INDEX idx_stock_adjustments_date ON stock_adjustments(adjustment_date);
CREATE INDEX idx_stock_adjustments_type ON stock_adjustments(adjustment_type);
CREATE INDEX idx_stock_adjustments_reason ON stock_adjustments(reason);

COMMENT ON TABLE stock_adjustments IS 'Stock adjustment headers - manual stock corrections (damaged, lost, expired, found, etc)';
COMMENT ON COLUMN stock_adjustments.adjustment_number IS 'Unique adjustment number (auto-generated): SA-YYYYMMDD-XXXX';
COMMENT ON COLUMN stock_adjustments.adjustment_type IS 'Type: increase (add stock) or decrease (reduce stock)';
COMMENT ON COLUMN stock_adjustments.reason IS 'Adjustment reason code (damaged, lost, expired, found, stock_opname, etc)';
COMMENT ON COLUMN stock_adjustments.reason_description IS 'Detailed description of the reason';
COMMENT ON COLUMN stock_adjustments.status IS 'Workflow status: draft, submitted, approved, rejected, completed';

-- ============================================
-- TRANSACTION: STOCK ADJUSTMENT ITEMS
-- ============================================
CREATE TABLE stock_adjustment_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    stock_adjustment_id UUID NOT NULL REFERENCES stock_adjustments(id) ON DELETE CASCADE,
    line_number INTEGER NOT NULL,
    
    -- Item
    inventory_item_id UUID NOT NULL REFERENCES inventory_items(id),
    
    -- Quantity
    quantity_adjusted NUMERIC(15,3) NOT NULL CHECK (quantity_adjusted != 0),
    unit_cost NUMERIC(15,2) NOT NULL CHECK (unit_cost >= 0),
    total_value NUMERIC(15,2) NOT NULL CHECK (total_value >= 0),
    
    -- Location (optional - specific shelf)
    shelf_location_id UUID REFERENCES shelf_locations(id),
    
    -- Metadata
    notes TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    UNIQUE(stock_adjustment_id, line_number)
);

CREATE INDEX idx_stock_adjustment_items_adjustment ON stock_adjustment_items(stock_adjustment_id);
CREATE INDEX idx_stock_adjustment_items_item ON stock_adjustment_items(inventory_item_id);
CREATE INDEX idx_stock_adjustment_items_deleted_at ON stock_adjustment_items(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE stock_adjustment_items IS 'Stock adjustment line items - items being adjusted';
COMMENT ON COLUMN stock_adjustment_items.line_number IS 'Line number within adjustment (1, 2, 3, ...)';
COMMENT ON COLUMN stock_adjustment_items.quantity_adjusted IS 'Quantity adjusted (positive for increase, negative for decrease)';
COMMENT ON COLUMN stock_adjustment_items.unit_cost IS 'Cost per unit (for inventory valuation)';
COMMENT ON COLUMN stock_adjustment_items.total_value IS 'Total value: ABS(quantity_adjusted) × unit_cost';

-- ============================================
-- TRANSACTION: STOCK OPNAME (Stock Taking)
-- ============================================
CREATE TABLE stock_opname (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    opname_number VARCHAR(100) NOT NULL UNIQUE,
    opname_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    
    -- Location
    warehouse_id UUID NOT NULL REFERENCES warehouses(id),
    
    -- Schedule & Execution
    scheduled_date DATE,
    start_date TIMESTAMPTZ,
    completion_date TIMESTAMPTZ,
    
    -- Person in Charge
    pic_user_id UUID REFERENCES employees(id),
    
    -- Status
    status VARCHAR(20) NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'in_progress', 'completed', 'cancelled')),
    
    -- Summary (calculated from items)
    total_items INTEGER DEFAULT 0,
    total_variance_items INTEGER DEFAULT 0,
    total_variance_value NUMERIC(15,2) DEFAULT 0,
    
    -- Metadata
    notes TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_stock_opname_deleted_at ON stock_opname(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_stock_opname_number ON stock_opname(opname_number);
CREATE INDEX idx_stock_opname_warehouse ON stock_opname(warehouse_id);
CREATE INDEX idx_stock_opname_status ON stock_opname(status);
CREATE INDEX idx_stock_opname_date ON stock_opname(opname_date);
CREATE INDEX idx_stock_opname_scheduled ON stock_opname(scheduled_date);
CREATE INDEX idx_stock_opname_pic ON stock_opname(pic_user_id);

COMMENT ON TABLE stock_opname IS 'Stock opname/taking headers - periodic physical stock count';
COMMENT ON COLUMN stock_opname.opname_number IS 'Unique opname number (auto-generated): SO-YYYYMMDD-XXXX';
COMMENT ON COLUMN stock_opname.scheduled_date IS 'Planned date for stock opname';
COMMENT ON COLUMN stock_opname.start_date IS 'Actual start datetime (when status changed to in_progress)';
COMMENT ON COLUMN stock_opname.completion_date IS 'Actual completion datetime (when status changed to completed)';
COMMENT ON COLUMN stock_opname.pic_user_id IS 'Person in charge of this stock opname';
COMMENT ON COLUMN stock_opname.total_variance_items IS 'Count of items with variance (system_stock != physical_stock)';
COMMENT ON COLUMN stock_opname.total_variance_value IS 'Total financial impact of variances';

-- ============================================
-- TRANSACTION: STOCK OPNAME ITEMS
-- ============================================
CREATE TABLE stock_opname_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    stock_opname_id UUID NOT NULL REFERENCES stock_opname(id) ON DELETE CASCADE,
    line_number INTEGER NOT NULL,
    
    -- Item & Location
    inventory_item_id UUID NOT NULL REFERENCES inventory_items(id),
    shelf_location_id UUID REFERENCES shelf_locations(id),
    
    -- Stock Counts
    system_stock NUMERIC(15,3),
    physical_stock NUMERIC(15,3),
    variance NUMERIC(15,3),
    variance_percent NUMERIC(5,2),
    
    -- Valuation
    unit_cost NUMERIC(15,2) NOT NULL CHECK (unit_cost >= 0),
    variance_value NUMERIC(15,2),
    
    -- Status
    is_counted BOOLEAN NOT NULL DEFAULT false,
    counted_at TIMESTAMPTZ,
    counted_by_user_id UUID REFERENCES employees(id),
    
    -- Metadata
    notes TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    UNIQUE(stock_opname_id, line_number)
);

CREATE INDEX idx_stock_opname_items_opname ON stock_opname_items(stock_opname_id);
CREATE INDEX idx_stock_opname_items_item ON stock_opname_items(inventory_item_id);
CREATE INDEX idx_stock_opname_items_shelf ON stock_opname_items(shelf_location_id);
CREATE INDEX idx_stock_opname_items_counted ON stock_opname_items(is_counted);
CREATE INDEX idx_stock_opname_items_deleted_at ON stock_opname_items(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE stock_opname_items IS 'Stock opname line items - physical count vs system stock';
COMMENT ON COLUMN stock_opname_items.line_number IS 'Line number within opname (1, 2, 3, ...)';
COMMENT ON COLUMN stock_opname_items.system_stock IS 'Stock qty from system (captured at start)';
COMMENT ON COLUMN stock_opname_items.physical_stock IS 'Actual physical count qty';
COMMENT ON COLUMN stock_opname_items.variance IS 'Difference: physical_stock - system_stock (can be + or -)';
COMMENT ON COLUMN stock_opname_items.variance_percent IS 'Variance percentage: (variance / system_stock) × 100';
COMMENT ON COLUMN stock_opname_items.unit_cost IS 'Cost per unit (for variance valuation)';
COMMENT ON COLUMN stock_opname_items.variance_value IS 'Financial impact: variance × unit_cost';
COMMENT ON COLUMN stock_opname_items.is_counted IS 'Flag if physical count has been entered';
COMMENT ON COLUMN stock_opname_items.counted_at IS 'When physical count was entered';
COMMENT ON COLUMN stock_opname_items.counted_by_user_id IS 'Who entered the physical count';

-- ============================================
-- TRANSACTION: STOCK ALERTS
-- ============================================
CREATE TABLE stock_alerts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    inventory_item_id UUID NOT NULL REFERENCES inventory_items(id),
    
    -- Alert Details
    alert_type VARCHAR(50) NOT NULL CHECK (alert_type IN ('low_stock', 'out_of_stock', 'overstock', 'reorder_point')),
    alert_level VARCHAR(20) NOT NULL CHECK (alert_level IN ('info', 'warning', 'critical')),
    
    -- Threshold & Current Values
    threshold_value NUMERIC(15,3),
    current_stock NUMERIC(15,3) NOT NULL,
    
    -- Status
    status VARCHAR(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'acknowledged', 'resolved', 'dismissed')),
    triggered_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    acknowledged_at TIMESTAMPTZ,
    acknowledged_by_user_id UUID REFERENCES employees(id),
    resolved_at TIMESTAMPTZ,
    resolved_by_user_id UUID REFERENCES employees(id),
    
    -- Additional Info
    message TEXT,
    notes TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_stock_alerts_deleted_at ON stock_alerts(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_stock_alerts_item ON stock_alerts(inventory_item_id);
CREATE INDEX idx_stock_alerts_type ON stock_alerts(alert_type);
CREATE INDEX idx_stock_alerts_level ON stock_alerts(alert_level);
CREATE INDEX idx_stock_alerts_status ON stock_alerts(status);
CREATE INDEX idx_stock_alerts_triggered ON stock_alerts(triggered_at);
CREATE INDEX idx_stock_alerts_active ON stock_alerts(inventory_item_id, status) WHERE status = 'active';

COMMENT ON TABLE stock_alerts IS 'Stock alert notifications for low stock, out of stock, and overstock conditions';
COMMENT ON COLUMN stock_alerts.alert_type IS 'Type of alert: low_stock, out_of_stock, overstock, reorder_point';
COMMENT ON COLUMN stock_alerts.alert_level IS 'Severity level: info, warning, critical';
COMMENT ON COLUMN stock_alerts.threshold_value IS 'Threshold value that triggered the alert (e.g., min_stock_level)';
COMMENT ON COLUMN stock_alerts.current_stock IS 'Stock quantity when alert was triggered';
COMMENT ON COLUMN stock_alerts.status IS 'Alert status: active, acknowledged, resolved, dismissed';
COMMENT ON COLUMN stock_alerts.message IS 'Auto-generated alert message';

-- ============================================
-- MODULE INVENTORY : FUNCTIONS & TRIGGERS
-- ============================================

-- ============================================
-- FUNCTION: Check Transfer Locations
-- ============================================
-- Constraint: Transfer movements must have from/to warehouses
CREATE OR REPLACE FUNCTION check_transfer_locations()
RETURNS TRIGGER AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM movement_types 
        WHERE id = NEW.movement_type_id 
        AND category = 'transfer'
    ) THEN
        IF NEW.from_warehouse_id IS NULL OR NEW.to_warehouse_id IS NULL THEN
            RAISE EXCEPTION 'Transfer movements require both from_warehouse_id and to_warehouse_id';
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_check_transfer_locations
BEFORE INSERT OR UPDATE ON stock_movements
FOR EACH ROW EXECUTE FUNCTION check_transfer_locations();

-- Constraint: Calculate total_value from quantity × unit_cost
CREATE OR REPLACE FUNCTION calculate_movement_total_value()
RETURNS TRIGGER AS $$
BEGIN
    NEW.total_value := ABS(NEW.quantity) * NEW.unit_cost;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_calculate_movement_total_value
BEFORE INSERT OR UPDATE ON stock_movements
FOR EACH ROW EXECUTE FUNCTION calculate_movement_total_value();

-- Constraint: Set quantity sign based on movement_type direction
CREATE OR REPLACE FUNCTION set_movement_quantity_sign()
RETURNS TRIGGER AS $$
DECLARE
    movement_direction VARCHAR(10);
BEGIN
    SELECT direction INTO movement_direction
    FROM movement_types
    WHERE id = NEW.movement_type_id;
    
    IF movement_direction = 'in' AND NEW.quantity < 0 THEN
        NEW.quantity := ABS(NEW.quantity);
    ELSIF movement_direction = 'out' AND NEW.quantity > 0 THEN
        NEW.quantity := -1 * ABS(NEW.quantity);
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_set_movement_quantity_sign
BEFORE INSERT OR UPDATE ON stock_movements
FOR EACH ROW EXECUTE FUNCTION set_movement_quantity_sign();

-- ============================================
-- FUNCTION: Generate Movement Number
-- ============================================
CREATE OR REPLACE FUNCTION generate_movement_number()
RETURNS TRIGGER AS $$
DECLARE
    prefix VARCHAR(10);
    next_seq INTEGER;
    date_part VARCHAR(10);
BEGIN
    -- Get prefix from movement type code
    SELECT SUBSTRING(code, 1, 3) INTO prefix
    FROM movement_types
    WHERE id = NEW.movement_type_id;
    
    -- Date part: YYYYMMDD
    date_part := TO_CHAR(NEW.movement_date, 'YYYYMMDD');
    
    -- Get next sequence for today
    SELECT COALESCE(MAX(SUBSTRING(movement_number, LENGTH(prefix) + LENGTH(date_part) + 2)::INTEGER), 0) + 1
    INTO next_seq
    FROM stock_movements
    WHERE movement_number LIKE prefix || date_part || '%'
    AND deleted_at IS NULL;
    
    -- Generate: PREFIX-YYYYMMDD-XXXX
    NEW.movement_number := prefix || '-' || date_part || '-' || LPAD(next_seq::TEXT, 4, '0');
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_generate_movement_number
BEFORE INSERT ON stock_movements
FOR EACH ROW 
WHEN (NEW.movement_number IS NULL OR NEW.movement_number = '')
EXECUTE FUNCTION generate_movement_number();

COMMENT ON FUNCTION generate_movement_number() IS 'Auto-generate movement number: PREFIX-YYYYMMDD-XXXX (e.g., PUR-20250112-0001)';

-- ============================================
-- USAGE EXAMPLES & NOTES
-- ============================================

/*
=== EXAMPLE QUERIES ===

-- 1. Check current stock for all items:
SELECT * FROM v_current_stock ORDER BY item_name;

-- 2. Get stock movement history for a specific item:
SELECT * FROM v_stock_movement_history 
WHERE sku = 'SKU-001' 
ORDER BY movement_date DESC;

-- 3. Calculate stock value (inventory valuation):
SELECT 
    item_name,
    current_stock,
    cost_price,
    (current_stock * cost_price) AS stock_value
FROM v_current_stock
WHERE current_stock > 0;

-- 4. Low stock alert:
SELECT 
    item_name,
    current_stock,
    p.min_stock_level
FROM v_current_stock vcs
JOIN inventory_items ip ON vcs.inventory_item_id = ip.id
JOIN items p ON ip.item_id = p.id
WHERE vcs.current_stock < p.min_stock_level;

-- 5. Stock movements by category (today):
SELECT 
    mt.category,
    COUNT(*) AS movement_count,
    SUM(ABS(sm.quantity)) AS total_quantity
FROM stock_movements sm
JOIN movement_types mt ON sm.movement_type_id = mt.id
WHERE sm.movement_date::DATE = CURRENT_DATE
AND sm.deleted_at IS NULL
GROUP BY mt.category;

-- 6. Inventory turnover by item:
SELECT 
    p.name,
    SUM(CASE WHEN mt.direction = 'out' THEN ABS(sm.quantity) ELSE 0 END) AS total_sold,
    vcs.current_stock,
    CASE 
        WHEN vcs.current_stock > 0 
        THEN SUM(CASE WHEN mt.direction = 'out' THEN ABS(sm.quantity) ELSE 0 END) / vcs.current_stock 
        ELSE 0 
    END AS turnover_ratio
FROM stock_movements sm
JOIN movement_types mt ON sm.movement_type_id = mt.id
JOIN inventory_items ip ON sm.inventory_item_id = ip.id
JOIN items p ON ip.item_id = p.id
JOIN v_current_stock vcs ON ip.id = vcs.inventory_item_id
WHERE sm.movement_date >= CURRENT_DATE - INTERVAL '30 days'
AND sm.deleted_at IS NULL
GROUP BY p.name, vcs.current_stock;

=== POLYMORPHIC REFERENCE EXAMPLES ===

-- Purchase from supplier:
INSERT INTO stock_movements (
    movement_type_id, 
    inventory_item_id, 
    quantity, 
    unit_cost,
    warehouse_id,
    shelf_location_id,
    reference_type, 
    reference_id,
    movement_date,
    notes
) VALUES (
    (SELECT id FROM movement_types WHERE code = 'PURCHASE'),
    'item-uuid',
    100,
    50000,
    'warehouse-uuid',
    'shelf-location-uuid',
    'purchase_order',
    'po-uuid-123',
    NOW(),
    'Purchase from PT Supplier ABC'
);

-- POS sale:
INSERT INTO stock_movements (
    movement_type_id, 
    inventory_item_id, 
    quantity, 
    unit_cost,
    warehouse_id,
    shelf_location_id,
    reference_type, 
    reference_id,
    movement_date
) VALUES (
    (SELECT id FROM movement_types WHERE code = 'POS_SALE'),
    'item-uuid',
    -5,  -- Will be converted to negative automatically
    50000,
    'warehouse-uuid',
    'shelf-location-uuid',
    'pos_transaction',
    'pos-uuid-456',
    NOW()
);

-- Service usage:
INSERT INTO stock_movements (
    movement_type_id, 
    inventory_item_id, 
    quantity, 
    unit_cost,
    warehouse_id,
    shelf_location_id,
    reference_type, 
    reference_id,
    movement_date,
    notes
) VALUES (
    (SELECT id FROM movement_types WHERE code = 'SERVICE_USAGE'),
    'item-uuid',
    -2,
    50000,
    'warehouse-uuid',
    'shelf-location-uuid',
    'service_order',
    'service-uuid-789',
    NOW(),
    'Used for espresso machine repair'
);

-- Stock transfer (warehouse to warehouse):
INSERT INTO stock_movements (
    movement_type_id, 
    inventory_item_id, 
    quantity, 
    unit_cost,
    warehouse_id,
    from_warehouse_id,
    to_warehouse_id,
    from_shelf_location_id,
    to_shelf_location_id,
    reference_type, 
    reference_id,
    movement_date,
    notes
) VALUES (
    (SELECT id FROM movement_types WHERE code = 'TRANSFER_OUT'),
    'item-uuid',
    -50,
    50000,
    'from-warehouse-uuid',  -- Main warehouse (source)
    'from-warehouse-uuid',
    'to-warehouse-uuid',
    'from-shelf-uuid',
    'to-shelf-uuid',
    'stock_transfer',
    'transfer-uuid-abc',
    NOW(),
    'Transfer from Main Warehouse to Retail Store'
);

-- Corresponding TRANSFER_IN entry (create separate record):
INSERT INTO stock_movements (
    movement_type_id, 
    inventory_item_id, 
    quantity, 
    unit_cost,
    warehouse_id,
    from_warehouse_id,
    to_warehouse_id,
    from_shelf_location_id,
    to_shelf_location_id,
    reference_type, 
    reference_id,
    movement_date,
    notes
) VALUES (
    (SELECT id FROM movement_types WHERE code = 'TRANSFER_IN'),
    'item-uuid',
    50,
    50000,
    'to-warehouse-uuid',  -- Main warehouse (destination)
    'from-warehouse-uuid',
    'to-warehouse-uuid',
    'from-shelf-uuid',
    'to-shelf-uuid',
    'stock_transfer',
    'transfer-uuid-abc',  -- Same reference_id
    NOW(),
    'Transfer from Main Warehouse to Retail Store'
);

=== NOTES ===

1. **Quantity Sign Convention:**
   - Trigger automatically sets sign based on movement_type direction
   - IN movements: positive quantity
   - OUT movements: negative quantity
   - NEUTRAL movements: depends on context (use positive for increment, negative for decrement)

2. **Total Value Calculation:**
   - Automatically calculated: ABS(quantity) × unit_cost
   - Trigger ensures consistency

3. **Movement Number:**
   - Auto-generated if not provided: PREFIX-YYYYMMDD-XXXX
   - Example: PUR-20250112-0001, SAL-20250112-0023

4. **Polymorphic Reference:**
   - reference_type: Module name (purchase_order, sales_order, pos_transaction, service_order, etc)
   - reference_id: UUID of source transaction
   - Allows traceability to original transaction

5. **Current Stock Calculation:**
   - Use v_current_stock view
   - Calculated as: initial_stock_quantity + SUM(all movements)
   - Real-time accurate

6. **Transfer Movements:**
   - Must have both from_warehouse_id and to_warehouse_id
   - Validated by trigger
   - Create TWO records: TRANSFER_OUT (negative) + TRANSFER_IN (positive)
   - Use same reference_id for both records

7. **Backdating:**
   - movement_date can be set to past date
   - Useful for historical data entry or corrections

8. **Unit Cost:**
   - Record actual cost at time of movement
   - Critical for COGS (Cost of Goods Sold) calculation
   - For sales: use actual cost from inventory
   - For purchases: use purchase price

9. **Warehouse & Shelf Location:**
   - warehouse_id: REQUIRED - main warehouse location
   - shelf_location_id: OPTIONAL - detailed rack/bin location
   - For transfers: use from_* / to_* fields

10. **Soft Delete:**
    - Never hard delete stock movements
    - Always use soft delete (set deleted_at)
    - Preserves historical accuracy

11. **Multi-Business Support:**
    - Flexible movement_types table
    - Each business can add custom movement types
    - Polymorphic reference supports any source transaction type

*/


-- ============================================
-- FUNCTION: Generate Stock Adjustment Number
-- ============================================
CREATE OR REPLACE FUNCTION generate_adjustment_number()
RETURNS TRIGGER AS $$
DECLARE
    next_seq INTEGER;
    date_part VARCHAR(10);
BEGIN
    -- Date part: YYYYMMDD
    date_part := TO_CHAR(NEW.adjustment_date, 'YYYYMMDD');
    
    -- Get next sequence for today
    SELECT COALESCE(MAX(SUBSTRING(adjustment_number, 13)::INTEGER), 0) + 1
    INTO next_seq
    FROM stock_adjustments
    WHERE adjustment_number LIKE 'SA-' || date_part || '%'
    AND deleted_at IS NULL;
    
    -- Generate: SA-YYYYMMDD-XXXX
    NEW.adjustment_number := 'SA-' || date_part || '-' || LPAD(next_seq::TEXT, 4, '0');
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_generate_adjustment_number
BEFORE INSERT ON stock_adjustments
FOR EACH ROW 
WHEN (NEW.adjustment_number IS NULL OR NEW.adjustment_number = '')
EXECUTE FUNCTION generate_adjustment_number();

COMMENT ON FUNCTION generate_adjustment_number() IS 'Auto-generate adjustment number: SA-YYYYMMDD-XXXX (e.g., SA-20250112-0001)';

-- ============================================
-- FUNCTION: Calculate Adjustment Item Total Value
-- ============================================
CREATE OR REPLACE FUNCTION calculate_adjustment_item_total_value()
RETURNS TRIGGER AS $$
BEGIN
    NEW.total_value := ABS(NEW.quantity_adjusted) * NEW.unit_cost;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_calculate_adjustment_item_total_value
BEFORE INSERT OR UPDATE ON stock_adjustment_items
FOR EACH ROW 
EXECUTE FUNCTION calculate_adjustment_item_total_value();

COMMENT ON FUNCTION calculate_adjustment_item_total_value() IS 'Auto-calculate total_value for adjustment items';

-- ============================================
-- FUNCTION: Auto-set Line Number for Adjustment Items
-- ============================================
CREATE OR REPLACE FUNCTION set_adjustment_item_line_number()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.line_number IS NULL THEN
        SELECT COALESCE(MAX(line_number), 0) + 1
        INTO NEW.line_number
        FROM stock_adjustment_items
        WHERE stock_adjustment_id = NEW.stock_adjustment_id
        AND deleted_at IS NULL;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_set_adjustment_item_line_number
BEFORE INSERT ON stock_adjustment_items
FOR EACH ROW 
EXECUTE FUNCTION set_adjustment_item_line_number();

COMMENT ON FUNCTION set_adjustment_item_line_number() IS 'Auto-generate line_number if not provided';

-- ============================================
-- FUNCTION: COMPLETE STOCK ADJUSTMENT
-- ============================================
CREATE OR REPLACE FUNCTION complete_stock_adjustment(
    p_adjustment_id UUID,
    p_completed_by_user_id UUID DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_item RECORD;
    v_movement_type_code VARCHAR(50);
    v_movement_type_id UUID;
    v_adjustment_type VARCHAR(20);
    v_warehouse_id UUID;
    v_adjustment_status VARCHAR(20);
    v_movement_count INTEGER := 0;
BEGIN
    -- Get adjustment details
    SELECT 
        adjustment_type,
        warehouse_id,
        status
    INTO 
        v_adjustment_type,
        v_warehouse_id,
        v_adjustment_status
    FROM stock_adjustments
    WHERE id = p_adjustment_id
    AND deleted_at IS NULL;
    
    -- Validation: Adjustment exists
    IF v_adjustment_type IS NULL THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Stock adjustment not found'
        );
    END IF;
    
    -- Validation: Status must be approved
    IF v_adjustment_status != 'approved' THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Stock adjustment must be approved before completion',
            'current_status', v_adjustment_status
        );
    END IF;
    
    -- Determine movement type based on adjustment type
    IF v_adjustment_type = 'increase' THEN
        v_movement_type_code := 'ADJUSTMENT_IN';
    ELSE
        v_movement_type_code := 'ADJUSTMENT_OUT';
    END IF;
    
    -- Get movement type ID
    SELECT id INTO v_movement_type_id
    FROM movement_types
    WHERE code = v_movement_type_code
    AND deleted_at IS NULL;
    
    IF v_movement_type_id IS NULL THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Movement type ' || v_movement_type_code || ' not found'
        );
    END IF;
    
    -- Loop through all adjustment items and create stock movements
    FOR v_item IN 
        SELECT 
            id,
            inventory_item_id,
            quantity_adjusted,
            unit_cost,
            shelf_location_id,
            notes
        FROM stock_adjustment_items
        WHERE stock_adjustment_id = p_adjustment_id
        AND deleted_at IS NULL
        ORDER BY line_number
    LOOP
        -- Create stock movement
        INSERT INTO stock_movements (
            movement_type_id,
            inventory_item_id,
            quantity,
            unit_cost,
            warehouse_id,
            shelf_location_id,
            reference_type,
            reference_id,
            movement_date,
            notes,
            created_by_user_id
        ) VALUES (
            v_movement_type_id,
            v_item.inventory_item_id,
            v_item.quantity_adjusted,  -- Already has correct sign
            v_item.unit_cost,
            v_warehouse_id,
            v_item.shelf_location_id,
            'stock_adjustment',
            p_adjustment_id,
            NOW(),
            v_item.notes,
            p_completed_by_user_id
        );
        
        v_movement_count := v_movement_count + 1;
    END LOOP;
    
    -- Update adjustment status to completed
    UPDATE stock_adjustments
    SET 
        status = 'completed',
        updated_by_user_id = p_completed_by_user_id,
        updated_at = NOW()
    WHERE id = p_adjustment_id;
    
    -- Return success
    RETURN json_build_object(
        'success', true,
        'message', 'Stock adjustment completed successfully',
        'adjustment_id', p_adjustment_id,
        'movements_created', v_movement_count,
        'status', 'completed'
    );
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Database error: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION complete_stock_adjustment IS 'Complete stock adjustment: create stock_movements for all items, update status to completed';

-- ============================================
-- FUNCTION: APPROVE STOCK ADJUSTMENT
-- ============================================
CREATE OR REPLACE FUNCTION approve_stock_adjustment(
    p_adjustment_id UUID,
    p_approved_by_user_id UUID,
    p_auto_complete BOOLEAN DEFAULT false
)
RETURNS JSON AS $$
DECLARE
    v_adjustment_status VARCHAR(20);
    v_result JSON;
BEGIN
    -- Get current status
    SELECT status INTO v_adjustment_status
    FROM stock_adjustments
    WHERE id = p_adjustment_id
    AND deleted_at IS NULL;
    
    -- Validation: Adjustment exists
    IF v_adjustment_status IS NULL THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Stock adjustment not found'
        );
    END IF;
    
    -- Validation: Must be in submitted status
    IF v_adjustment_status != 'submitted' THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Only submitted adjustments can be approved',
            'current_status', v_adjustment_status
        );
    END IF;
    
    -- Update to approved
    UPDATE stock_adjustments
    SET 
        status = 'approved',
        approved_date = NOW(),
        approved_by_user_id = p_approved_by_user_id,
        updated_by_user_id = p_approved_by_user_id,
        updated_at = NOW()
    WHERE id = p_adjustment_id;
    
    -- Auto-complete if requested
    IF p_auto_complete THEN
        v_result := complete_stock_adjustment(p_adjustment_id, p_approved_by_user_id);
        RETURN v_result;
    END IF;
    
    -- Return success
    RETURN json_build_object(
        'success', true,
        'message', 'Stock adjustment approved successfully',
        'adjustment_id', p_adjustment_id,
        'status', 'approved'
    );
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Database error: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION approve_stock_adjustment IS 'Approve stock adjustment (with optional auto-complete)';

-- ============================================
-- FUNCTION: Generate Stock Opname Number
-- ============================================
CREATE OR REPLACE FUNCTION generate_opname_number()
RETURNS TRIGGER AS $$
DECLARE
    next_seq INTEGER;
    date_part VARCHAR(10);
BEGIN
    -- Date part: YYYYMMDD
    date_part := TO_CHAR(NEW.opname_date, 'YYYYMMDD');
    
    -- Get next sequence for today
    SELECT COALESCE(MAX(SUBSTRING(opname_number, 13)::INTEGER), 0) + 1
    INTO next_seq
    FROM stock_opname
    WHERE opname_number LIKE 'SO-' || date_part || '%'
    AND deleted_at IS NULL;
    
    -- Generate: SO-YYYYMMDD-XXXX
    NEW.opname_number := 'SO-' || date_part || '-' || LPAD(next_seq::TEXT, 4, '0');
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_generate_opname_number
BEFORE INSERT ON stock_opname
FOR EACH ROW 
WHEN (NEW.opname_number IS NULL OR NEW.opname_number = '')
EXECUTE FUNCTION generate_opname_number();

COMMENT ON FUNCTION generate_opname_number() IS 'Auto-generate opname number: SO-YYYYMMDD-XXXX (e.g., SO-20250112-0001)';

-- ============================================
-- FUNCTION: Calculate Opname Item Variance
-- ============================================
CREATE OR REPLACE FUNCTION calculate_opname_item_variance()
RETURNS TRIGGER AS $$
BEGIN
    -- Only calculate if physical_stock is set
    IF NEW.physical_stock IS NOT NULL THEN
        -- Calculate variance
        NEW.variance := NEW.physical_stock - COALESCE(NEW.system_stock, 0);
        
        -- Calculate variance percentage
        IF NEW.system_stock IS NOT NULL AND NEW.system_stock != 0 THEN
            NEW.variance_percent := (NEW.variance / NEW.system_stock) * 100;
        ELSE
            NEW.variance_percent := NULL;
        END IF;
        
        -- Calculate variance value
        NEW.variance_value := NEW.variance * NEW.unit_cost;
        
        -- Mark as counted
        IF NOT NEW.is_counted THEN
            NEW.is_counted := true;
            NEW.counted_at := NOW();
        END IF;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_calculate_opname_item_variance
BEFORE INSERT OR UPDATE ON stock_opname_items
FOR EACH ROW 
EXECUTE FUNCTION calculate_opname_item_variance();

COMMENT ON FUNCTION calculate_opname_item_variance() IS 'Auto-calculate variance, variance_percent, and variance_value when physical_stock is entered';

-- ============================================
-- FUNCTION: Update Opname Summary Totals
-- ============================================
CREATE OR REPLACE FUNCTION update_opname_summary_totals()
RETURNS TRIGGER AS $$
DECLARE
    v_opname_id UUID;
    v_total_items INTEGER;
    v_total_variance_items INTEGER;
    v_total_variance_value NUMERIC(15,2);
BEGIN
    -- Get opname ID
    IF TG_OP = 'DELETE' THEN
        v_opname_id := OLD.stock_opname_id;
    ELSE
        v_opname_id := NEW.stock_opname_id;
    END IF;
    
    -- Calculate totals
    SELECT 
        COUNT(*),
        COUNT(*) FILTER (WHERE variance != 0),
        COALESCE(SUM(variance_value), 0)
    INTO 
        v_total_items,
        v_total_variance_items,
        v_total_variance_value
    FROM stock_opname_items
    WHERE stock_opname_id = v_opname_id
    AND deleted_at IS NULL
    AND is_counted = true;
    
    -- Update opname header
    UPDATE stock_opname
    SET 
        total_items = v_total_items,
        total_variance_items = v_total_variance_items,
        total_variance_value = v_total_variance_value,
        updated_at = NOW()
    WHERE id = v_opname_id;
    
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_opname_totals_after_item_insert
AFTER INSERT ON stock_opname_items
FOR EACH ROW EXECUTE FUNCTION update_opname_summary_totals();

CREATE TRIGGER trigger_update_opname_totals_after_item_update
AFTER UPDATE ON stock_opname_items
FOR EACH ROW EXECUTE FUNCTION update_opname_summary_totals();

CREATE TRIGGER trigger_update_opname_totals_after_item_delete
AFTER DELETE ON stock_opname_items
FOR EACH ROW EXECUTE FUNCTION update_opname_summary_totals();

COMMENT ON FUNCTION update_opname_summary_totals() IS 'Recalculate opname header totals when items change';

-- ============================================
-- FUNCTION: Auto-set Line Number for Opname Items
-- ============================================
CREATE OR REPLACE FUNCTION set_opname_item_line_number()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.line_number IS NULL THEN
        SELECT COALESCE(MAX(line_number), 0) + 1
        INTO NEW.line_number
        FROM stock_opname_items
        WHERE stock_opname_id = NEW.stock_opname_id
        AND deleted_at IS NULL;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_set_opname_item_line_number
BEFORE INSERT ON stock_opname_items
FOR EACH ROW 
EXECUTE FUNCTION set_opname_item_line_number();

COMMENT ON FUNCTION set_opname_item_line_number() IS 'Auto-generate line_number if not provided';

-- ============================================
-- FUNCTION: START STOCK OPNAME
-- ============================================
CREATE OR REPLACE FUNCTION start_stock_opname(
    p_opname_id UUID,
    p_started_by_user_id UUID DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_warehouse_id UUID;
    v_opname_status VARCHAR(20);
    v_item_count INTEGER := 0;
    v_item RECORD;
BEGIN
    -- Get opname details
    SELECT 
        warehouse_id,
        status
    INTO 
        v_warehouse_id,
        v_opname_status
    FROM stock_opname
    WHERE id = p_opname_id
    AND deleted_at IS NULL;
    
    -- Validation: Opname exists
    IF v_warehouse_id IS NULL THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Stock opname not found'
        );
    END IF;
    
    -- Validation: Status must be draft
    IF v_opname_status != 'draft' THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Only draft opname can be started',
            'current_status', v_opname_status
        );
    END IF;
    
    -- Loop through all active items in warehouse and capture system stock
    FOR v_item IN 
        SELECT 
            ip.id AS inventory_item_id,
            ip.default_shelf_location_id,
            ip.cost_price,
            COALESCE(SUM(sm.quantity), 0) + ip.initial_stock_quantity AS current_stock
        FROM inventory_items ip
        LEFT JOIN stock_movements sm ON ip.id = sm.inventory_item_id 
            AND sm.deleted_at IS NULL
        WHERE ip.warehouse_id = v_warehouse_id
        AND ip.deleted_at IS NULL
        AND ip.is_active = true
        GROUP BY ip.id, ip.default_shelf_location_id, ip.cost_price, ip.initial_stock_quantity
        ORDER BY ip.sku
    LOOP
        -- Insert opname item with system stock
        INSERT INTO stock_opname_items (
            stock_opname_id,
            inventory_item_id,
            shelf_location_id,
            system_stock,
            unit_cost,
            created_by_user_id
        ) VALUES (
            p_opname_id,
            v_item.inventory_item_id,
            v_item.default_shelf_location_id,
            v_item.current_stock,
            v_item.cost_price,
            p_started_by_user_id
        );
        
        v_item_count := v_item_count + 1;
    END LOOP;
    
    -- Update opname status to in_progress
    UPDATE stock_opname
    SET 
        status = 'in_progress',
        start_date = NOW(),
        updated_by_user_id = p_started_by_user_id,
        updated_at = NOW()
    WHERE id = p_opname_id;
    
    -- Return success
    RETURN json_build_object(
        'success', true,
        'message', 'Stock opname started successfully',
        'opname_id', p_opname_id,
        'items_created', v_item_count,
        'status', 'in_progress'
    );
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Database error: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION start_stock_opname IS 'Start stock opname: capture current system stock for all items in warehouse';

-- ============================================
-- FUNCTION: COMPLETE STOCK OPNAME
-- ============================================
CREATE OR REPLACE FUNCTION complete_stock_opname(
    p_opname_id UUID,
    p_completed_by_user_id UUID DEFAULT NULL,
    p_auto_adjust BOOLEAN DEFAULT true
)
RETURNS JSON AS $$
DECLARE
    v_opname_status VARCHAR(20);
    v_warehouse_id UUID;
    v_adjustment_id UUID;
    v_variance_items INTEGER;
    v_item RECORD;
    v_has_increase BOOLEAN := false;
    v_has_decrease BOOLEAN := false;
    v_adjustment_increase_id UUID;
    v_adjustment_decrease_id UUID;
BEGIN
    -- Get opname details
    SELECT 
        status,
        warehouse_id
    INTO 
        v_opname_status,
        v_warehouse_id
    FROM stock_opname
    WHERE id = p_opname_id
    AND deleted_at IS NULL;
    
    -- Validation: Opname exists
    IF v_opname_status IS NULL THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Stock opname not found'
        );
    END IF;
    
    -- Validation: Status must be in_progress
    IF v_opname_status != 'in_progress' THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Only in_progress opname can be completed',
            'current_status', v_opname_status
        );
    END IF;
    
    -- Check if all items are counted
    SELECT COUNT(*) 
    INTO v_variance_items
    FROM stock_opname_items
    WHERE stock_opname_id = p_opname_id
    AND deleted_at IS NULL
    AND is_counted = false;
    
    IF v_variance_items > 0 THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Cannot complete: some items are not yet counted',
            'uncounted_items', v_variance_items
        );
    END IF;
    
    -- Count variance items
    SELECT COUNT(*) 
    INTO v_variance_items
    FROM stock_opname_items
    WHERE stock_opname_id = p_opname_id
    AND deleted_at IS NULL
    AND variance != 0;
    
    -- Auto-create stock adjustments if requested and there are variances
    IF p_auto_adjust AND v_variance_items > 0 THEN
        -- Check if we have both increase and decrease
        SELECT 
            EXISTS(SELECT 1 FROM stock_opname_items WHERE stock_opname_id = p_opname_id AND variance > 0 AND deleted_at IS NULL),
            EXISTS(SELECT 1 FROM stock_opname_items WHERE stock_opname_id = p_opname_id AND variance < 0 AND deleted_at IS NULL)
        INTO v_has_increase, v_has_decrease;
        
        -- Create adjustment for INCREASE (variance > 0)
        IF v_has_increase THEN
            INSERT INTO stock_adjustments (
                adjustment_date,
                adjustment_type,
                warehouse_id,
                reason,
                reason_description,
                status,
                notes,
                created_by_user_id
            ) VALUES (
                NOW(),
                'increase',
                v_warehouse_id,
                'stock_opname',
                'Stock opname adjustment - variance increase',
                'approved',
                'Auto-created from stock opname: ' || (SELECT opname_number FROM stock_opname WHERE id = p_opname_id),
                p_completed_by_user_id
            )
            RETURNING id INTO v_adjustment_increase_id;
            
            -- Add items with positive variance
            FOR v_item IN 
                SELECT 
                    inventory_item_id,
                    shelf_location_id,
                    variance,
                    unit_cost,
                    notes
                FROM stock_opname_items
                WHERE stock_opname_id = p_opname_id
                AND deleted_at IS NULL
                AND variance > 0
                ORDER BY line_number
            LOOP
                INSERT INTO stock_adjustment_items (
                    stock_adjustment_id,
                    inventory_item_id,
                    quantity_adjusted,
                    unit_cost,
                    shelf_location_id,
                    notes,
                    created_by_user_id
                ) VALUES (
                    v_adjustment_increase_id,
                    v_item.inventory_item_id,
                    v_item.variance,  -- Positive
                    v_item.unit_cost,
                    v_item.shelf_location_id,
                    'Stock opname variance: ' || COALESCE(v_item.notes, ''),
                    p_completed_by_user_id
                );
            END LOOP;
            
            -- Complete the adjustment (create stock movements)
            PERFORM complete_stock_adjustment(v_adjustment_increase_id, p_completed_by_user_id);
        END IF;
        
        -- Create adjustment for DECREASE (variance < 0)
        IF v_has_decrease THEN
            INSERT INTO stock_adjustments (
                adjustment_date,
                adjustment_type,
                warehouse_id,
                reason,
                reason_description,
                status,
                notes,
                created_by_user_id
            ) VALUES (
                NOW(),
                'decrease',
                v_warehouse_id,
                'stock_opname',
                'Stock opname adjustment - variance decrease',
                'approved',
                'Auto-created from stock opname: ' || (SELECT opname_number FROM stock_opname WHERE id = p_opname_id),
                p_completed_by_user_id
            )
            RETURNING id INTO v_adjustment_decrease_id;
            
            -- Add items with negative variance
            FOR v_item IN 
                SELECT 
                    inventory_item_id,
                    shelf_location_id,
                    variance,
                    unit_cost,
                    notes
                FROM stock_opname_items
                WHERE stock_opname_id = p_opname_id
                AND deleted_at IS NULL
                AND variance < 0
                ORDER BY line_number
            LOOP
                INSERT INTO stock_adjustment_items (
                    stock_adjustment_id,
                    inventory_item_id,
                    quantity_adjusted,
                    unit_cost,
                    shelf_location_id,
                    notes,
                    created_by_user_id
                ) VALUES (
                    v_adjustment_decrease_id,
                    v_item.inventory_item_id,
                    v_item.variance,  -- Negative
                    v_item.unit_cost,
                    v_item.shelf_location_id,
                    'Stock opname variance: ' || COALESCE(v_item.notes, ''),
                    p_completed_by_user_id
                );
            END LOOP;
            
            -- Complete the adjustment (create stock movements)
            PERFORM complete_stock_adjustment(v_adjustment_decrease_id, p_completed_by_user_id);
        END IF;
    END IF;
    
    -- Update opname status to completed
    UPDATE stock_opname
    SET 
        status = 'completed',
        completion_date = NOW(),
        updated_by_user_id = p_completed_by_user_id,
        updated_at = NOW()
    WHERE id = p_opname_id;
    
    -- Return success
    RETURN json_build_object(
        'success', true,
        'message', 'Stock opname completed successfully',
        'opname_id', p_opname_id,
        'variance_items', v_variance_items,
        'adjustments_created', (v_has_increase::integer + v_has_decrease::integer),
        'adjustment_increase_id', v_adjustment_increase_id,
        'adjustment_decrease_id', v_adjustment_decrease_id,
        'status', 'completed'
    );
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Database error: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION complete_stock_opname IS 'Complete stock opname: validate all items counted, auto-create stock adjustments for variances';

-- ============================================
-- FUNCTION: UPDATE PHYSICAL STOCK (Helper)
-- ============================================
CREATE OR REPLACE FUNCTION update_physical_stock(
    p_opname_item_id UUID,
    p_physical_stock NUMERIC(15,3),
    p_counted_by_user_id UUID DEFAULT NULL,
    p_notes TEXT DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_opname_status VARCHAR(20);
BEGIN
    -- Check opname status
    SELECT so.status INTO v_opname_status
    FROM stock_opname_items soi
    JOIN stock_opname so ON soi.stock_opname_id = so.id
    WHERE soi.id = p_opname_item_id
    AND soi.deleted_at IS NULL
    AND so.deleted_at IS NULL;
    
    -- Validation: Item exists
    IF v_opname_status IS NULL THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Stock opname item not found'
        );
    END IF;
    
    -- Validation: Opname must be in_progress
    IF v_opname_status != 'in_progress' THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Can only update physical stock for in_progress opname',
            'current_status', v_opname_status
        );
    END IF;
    
    -- Validation: Physical stock cannot be negative
    IF p_physical_stock < 0 THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Physical stock cannot be negative'
        );
    END IF;
    
    -- Update physical stock
    UPDATE stock_opname_items
    SET 
        physical_stock = p_physical_stock,
        counted_by_user_id = p_counted_by_user_id,
        notes = COALESCE(p_notes, notes),
        updated_by_user_id = p_counted_by_user_id,
        updated_at = NOW()
    WHERE id = p_opname_item_id;
    
    -- Return success
    RETURN json_build_object(
        'success', true,
        'message', 'Physical stock updated successfully',
        'opname_item_id', p_opname_item_id
    );
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Database error: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION update_physical_stock IS 'Update physical stock count for an opname item (helper function for mobile/scanning apps)';

-- ============================================
-- FUNCTION: CHECK AND CREATE STOCK ALERTS
-- ============================================
CREATE OR REPLACE FUNCTION check_and_create_stock_alerts()
RETURNS TRIGGER AS $$
DECLARE
    v_current_stock NUMERIC(15,3);
    v_min_stock_level NUMERIC(15,3);
    v_item_name VARCHAR(200);
    v_sku VARCHAR(100);
    v_alert_exists BOOLEAN;
BEGIN
    -- Calculate current stock for the item
    SELECT 
        COALESCE(SUM(sm.quantity), 0) + ip.initial_stock_quantity,
        p.min_stock_level,
        p.name,
        ip.sku
    INTO 
        v_current_stock,
        v_min_stock_level,
        v_item_name,
        v_sku
    FROM inventory_items ip
    JOIN items p ON ip.item_id = p.id
    LEFT JOIN stock_movements sm ON ip.id = sm.inventory_item_id 
        AND sm.deleted_at IS NULL
    WHERE ip.id = NEW.inventory_item_id
    AND ip.deleted_at IS NULL
    GROUP BY ip.id, ip.initial_stock_quantity, p.min_stock_level, p.name, ip.sku;
    
    -- Skip if min_stock_level not set
    IF v_min_stock_level IS NULL THEN
        RETURN NEW;
    END IF;
    
    -- Check OUT OF STOCK (Critical)
    IF v_current_stock = 0 THEN
        -- Check if alert already exists and active
        SELECT EXISTS(
            SELECT 1 FROM stock_alerts
            WHERE inventory_item_id = NEW.inventory_item_id
            AND alert_type = 'out_of_stock'
            AND status = 'active'
            AND deleted_at IS NULL
        ) INTO v_alert_exists;
        
        IF NOT v_alert_exists THEN
            INSERT INTO stock_alerts (
                inventory_item_id,
                alert_type,
                alert_level,
                threshold_value,
                current_stock,
                status,
                message
            ) VALUES (
                NEW.inventory_item_id,
                'out_of_stock',
                'critical',
                0,
                v_current_stock,
                'active',
                'CRITICAL: ' || v_item_name || ' (SKU: ' || v_sku || ') is OUT OF STOCK!'
            );
        END IF;
        
    -- Check LOW STOCK (Warning)
    ELSIF v_current_stock < v_min_stock_level THEN
        -- Check if alert already exists and active
        SELECT EXISTS(
            SELECT 1 FROM stock_alerts
            WHERE inventory_item_id = NEW.inventory_item_id
            AND alert_type = 'low_stock'
            AND status = 'active'
            AND deleted_at IS NULL
        ) INTO v_alert_exists;
        
        IF NOT v_alert_exists THEN
            INSERT INTO stock_alerts (
                inventory_item_id,
                alert_type,
                alert_level,
                threshold_value,
                current_stock,
                status,
                message
            ) VALUES (
                NEW.inventory_item_id,
                'low_stock',
                'warning',
                v_min_stock_level,
                v_current_stock,
                'active',
                'WARNING: ' || v_item_name || ' (SKU: ' || v_sku || ') stock is LOW. Current: ' || 
                v_current_stock || ', Min: ' || v_min_stock_level
            );
        END IF;
        
    -- Auto-resolve alerts if stock is back to normal
    ELSE
        UPDATE stock_alerts
        SET 
            status = 'resolved',
            resolved_at = NOW(),
            updated_at = NOW()
        WHERE inventory_item_id = NEW.inventory_item_id
        AND alert_type IN ('low_stock', 'out_of_stock')
        AND status = 'active'
        AND deleted_at IS NULL;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_check_stock_alerts_after_movement
AFTER INSERT OR UPDATE ON stock_movements
FOR EACH ROW 
EXECUTE FUNCTION check_and_create_stock_alerts();

COMMENT ON FUNCTION check_and_create_stock_alerts() IS 'Automatically check stock levels and create alerts after stock movements';

-- ============================================
-- FUNCTION: ACKNOWLEDGE STOCK ALERT
-- ============================================
CREATE OR REPLACE FUNCTION acknowledge_stock_alert(
    p_alert_id UUID,
    p_acknowledged_by_user_id UUID,
    p_notes TEXT DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_alert_status VARCHAR(20);
BEGIN
    -- Get current status
    SELECT status INTO v_alert_status
    FROM stock_alerts
    WHERE id = p_alert_id
    AND deleted_at IS NULL;
    
    -- Validation: Alert exists
    IF v_alert_status IS NULL THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Alert not found'
        );
    END IF;
    
    -- Validation: Must be active
    IF v_alert_status != 'active' THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Only active alerts can be acknowledged',
            'current_status', v_alert_status
        );
    END IF;
    
    -- Update alert
    UPDATE stock_alerts
    SET 
        status = 'acknowledged',
        acknowledged_at = NOW(),
        acknowledged_by_user_id = p_acknowledged_by_user_id,
        notes = COALESCE(p_notes, notes),
        updated_by_user_id = p_acknowledged_by_user_id,
        updated_at = NOW()
    WHERE id = p_alert_id;
    
    RETURN json_build_object(
        'success', true,
        'message', 'Alert acknowledged successfully',
        'alert_id', p_alert_id
    );
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Database error: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION acknowledge_stock_alert IS 'Acknowledge a stock alert (mark as seen/reviewed)';

-- ============================================
-- FUNCTION: DISMISS STOCK ALERT
-- ============================================
CREATE OR REPLACE FUNCTION dismiss_stock_alert(
    p_alert_id UUID,
    p_dismissed_by_user_id UUID,
    p_notes TEXT DEFAULT NULL
)
RETURNS JSON AS $$
BEGIN
    UPDATE stock_alerts
    SET 
        status = 'dismissed',
        notes = COALESCE(p_notes, notes),
        updated_by_user_id = p_dismissed_by_user_id,
        updated_at = NOW()
    WHERE id = p_alert_id
    AND deleted_at IS NULL;
    
    IF NOT FOUND THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Alert not found'
        );
    END IF;
    
    RETURN json_build_object(
        'success', true,
        'message', 'Alert dismissed successfully',
        'alert_id', p_alert_id
    );
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Database error: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION dismiss_stock_alert IS 'Dismiss a stock alert (ignore/not important)';

-- ============================================
-- MODULE INVENTORY : VIEWS
-- ============================================

-- ============================================
-- VIEW: CURRENT STOCK (Calculated from movements)
-- ============================================
CREATE OR REPLACE VIEW v_current_stock AS
SELECT 
    ip.id AS inventory_item_id,
    ip.item_id,
    ip.sku,
    ip.barcode,
    p.name AS item_name,
    COALESCE(SUM(sm.quantity), 0) + ip.initial_stock_quantity AS current_stock,
    ip.initial_stock_quantity,
    u.name AS unit_name,
    u.symbol AS unit_symbol,
    w.name AS warehouse_name,
    w.code AS warehouse_code,
    sl.name AS shelf_location_name,
    sl.code AS shelf_location_code,
    ip.cost_price,
    ip.default_selling_price,
    ip.is_active
FROM inventory_items ip
LEFT JOIN items p ON ip.item_id = p.id
LEFT JOIN units u ON ip.unit_id = u.id
LEFT JOIN warehouses w ON ip.warehouse_id = w.id
LEFT JOIN shelf_locations sl ON ip.default_shelf_location_id = sl.id
LEFT JOIN stock_movements sm ON ip.id = sm.inventory_item_id 
    AND sm.deleted_at IS NULL
WHERE ip.deleted_at IS NULL
GROUP BY 
    ip.id, ip.item_id, ip.sku, ip.barcode, p.name, 
    ip.initial_stock_quantity, u.name, u.symbol, 
    w.name, w.code, sl.name, sl.code,
    ip.cost_price, ip.default_selling_price, ip.is_active;

COMMENT ON VIEW v_current_stock IS 'Current stock levels calculated from stock_movements with warehouse and shelf location details';

-- ============================================
-- VIEW: STOCK MOVEMENT HISTORY (with details)
-- ============================================
CREATE OR REPLACE VIEW v_stock_movement_history AS
SELECT 
    sm.id,
    sm.movement_number,
    sm.movement_date,
    mt.code AS movement_type_code,
    mt.name AS movement_type_name,
    mt.direction,
    mt.category,
    p.name AS item_name,
    ip.sku,
    ip.barcode,
    sm.quantity,
    sm.unit_cost,
    sm.total_value,
    u.symbol AS unit,
    w.name AS warehouse_name,
    w.code AS warehouse_code,
    sl.name AS shelf_location_name,
    sl.code AS shelf_location_code,
    from_w.name AS from_warehouse_name,
    from_w.code AS from_warehouse_code,
    to_w.name AS to_warehouse_name,
    to_w.code AS to_warehouse_code,
    from_sl.name AS from_shelf_location_name,
    from_sl.code AS from_shelf_location_code,
    to_sl.name AS to_shelf_location_name,
    to_sl.code AS to_shelf_location_code,
    sm.reference_type,
    sm.reference_id,
    sm.notes,
    up.full_name AS created_by,
    sm.created_at
FROM stock_movements sm
JOIN movement_types mt ON sm.movement_type_id = mt.id
JOIN inventory_items ip ON sm.inventory_item_id = ip.id
JOIN items p ON ip.item_id = p.id
JOIN units u ON ip.unit_id = u.id
LEFT JOIN warehouses w ON sm.warehouse_id = w.id
LEFT JOIN shelf_locations sl ON sm.shelf_location_id = sl.id
LEFT JOIN warehouses from_w ON sm.from_warehouse_id = from_w.id
LEFT JOIN warehouses to_w ON sm.to_warehouse_id = to_w.id
LEFT JOIN shelf_locations from_sl ON sm.from_shelf_location_id = from_sl.id
LEFT JOIN shelf_locations to_sl ON sm.to_shelf_location_id = to_sl.id
LEFT JOIN user_profiles up ON sm.created_by_user_id = up.id
WHERE sm.deleted_at IS NULL
ORDER BY sm.movement_date DESC, sm.created_at DESC;

COMMENT ON VIEW v_stock_movement_history IS 'Stock movement history with full warehouse and shelf location details for complete audit trail';

-- ============================================
-- VIEW: STOCK ADJUSTMENT SUMMARY
-- ============================================
CREATE OR REPLACE VIEW v_stock_adjustment_summary AS
SELECT 
    sa.id,
    sa.adjustment_number,
    sa.adjustment_date,
    sa.adjustment_type,
    sa.status,
    sa.reason,
    sa.reason_description,
    
    -- Warehouse
    w.id AS warehouse_id,
    w.name AS warehouse_name,
    w.code AS warehouse_code,
    
    -- Item Summary
    COUNT(sai.id) AS total_items,
    SUM(ABS(sai.quantity_adjusted)) AS total_quantity_adjusted,
    SUM(sai.total_value) AS total_value,
    
    -- Approval
    sa.approved_date,
    up_approver.full_name AS approved_by_name,
    
    -- Metadata
    sa.notes,
    up_creator.full_name AS created_by_name,
    sa.created_at,
    sa.updated_at
    
FROM stock_adjustments sa
LEFT JOIN warehouses w ON sa.warehouse_id = w.id
LEFT JOIN employees e ON sa.approved_by_user_id = e.id
LEFT JOIN user_profiles up_approver ON e.id = up_approver.id
LEFT JOIN user_profiles up_creator ON sa.created_by_user_id = up_creator.id
LEFT JOIN stock_adjustment_items sai ON sa.id = sai.stock_adjustment_id 
    AND sai.deleted_at IS NULL
WHERE sa.deleted_at IS NULL
GROUP BY 
    sa.id, sa.adjustment_number, sa.adjustment_date, sa.adjustment_type,
    sa.status, sa.reason, sa.reason_description,
    w.id, w.name, w.code,
    sa.approved_date, up_approver.full_name,
    sa.notes, up_creator.full_name, sa.created_at, sa.updated_at
ORDER BY sa.adjustment_date DESC, sa.created_at DESC;

COMMENT ON VIEW v_stock_adjustment_summary IS 'Stock adjustment list with summary information';

-- ============================================
-- VIEW: STOCK ADJUSTMENT DETAILS
-- ============================================
CREATE OR REPLACE VIEW v_stock_adjustment_details AS
SELECT 
    sa.id AS adjustment_id,
    sa.adjustment_number,
    sa.adjustment_date,
    sa.adjustment_type,
    sa.status,
    sa.reason,
    sa.reason_description,
    
    -- Warehouse
    w.id AS warehouse_id,
    w.name AS warehouse_name,
    w.code AS warehouse_code,
    
    -- Item Details
    sai.id AS item_id,
    sai.line_number,
    p.name AS item_name,
    ip.id AS inventory_item_id,
    ip.sku,
    ip.barcode,
    u.name AS unit_name,
    u.symbol AS unit_symbol,
    
    -- Quantity & Value
    sai.quantity_adjusted,
    sai.unit_cost,
    sai.total_value,
    
    -- Shelf Location
    sl.name AS shelf_location_name,
    sl.code AS shelf_location_code,
    
    -- Item Notes
    sai.notes AS item_notes,
    
    -- Approval
    sa.approved_date,
    up_approver.full_name AS approved_by_name,
    
    -- Metadata
    sa.notes AS adjustment_notes,
    up_creator.full_name AS created_by_name,
    sa.created_at,
    sa.updated_at
    
FROM stock_adjustments sa
LEFT JOIN warehouses w ON sa.warehouse_id = w.id
LEFT JOIN employees e ON sa.approved_by_user_id = e.id
LEFT JOIN user_profiles up_approver ON e.id = up_approver.id
LEFT JOIN user_profiles up_creator ON sa.created_by_user_id = up_creator.id
LEFT JOIN stock_adjustment_items sai ON sa.id = sai.stock_adjustment_id 
    AND sai.deleted_at IS NULL
LEFT JOIN inventory_items ip ON sai.inventory_item_id = ip.id
LEFT JOIN items p ON ip.item_id = p.id
LEFT JOIN units u ON ip.unit_id = u.id
LEFT JOIN shelf_locations sl ON sai.shelf_location_id = sl.id
WHERE sa.deleted_at IS NULL
ORDER BY sa.adjustment_date DESC, sa.created_at DESC, sai.line_number ASC;

COMMENT ON VIEW v_stock_adjustment_details IS 'Complete stock adjustment details with all items';

-- ============================================
-- USAGE EXAMPLES
-- ============================================

/*
=== COMMON ADJUSTMENT REASONS ===
- 'damaged' - Barang rusak
- 'lost' - Barang hilang
- 'expired' - Barang kadaluarsa
- 'found' - Barang ketemu (selisih lebih)
- 'stock_opname' - Hasil stock opname
- 'theft' - Kehilangan karena pencurian
- 'quality_issue' - Masalah kualitas
- 'return_to_supplier' - Dikembalikan ke supplier
- 'sample' - Digunakan untuk sample
- 'other' - Alasan lainnya

=== EXAMPLE: Create Adjustment (Decrease - Damaged) ===

-- 1. Create adjustment header
INSERT INTO stock_adjustments (
    adjustment_date,
    adjustment_type,
    warehouse_id,
    reason,
    reason_description,
    status,
    notes,
    created_by_user_id
) VALUES (
    NOW(),
    'decrease',
    'warehouse-uuid',
    'damaged',
    'Barang rusak karena jatuh saat handling',
    'draft',
    'Adjustment untuk barang rusak',
    'user-uuid'
) RETURNING id;

-- 2. Add adjustment items
INSERT INTO stock_adjustment_items (
    stock_adjustment_id,
    inventory_item_id,
    quantity_adjusted,
    unit_cost,
    shelf_location_id,
    notes
) VALUES 
('adjustment-uuid', 'item-1-uuid', -10, 50000, 'shelf-uuid', 'Barang rusak parah'),
('adjustment-uuid', 'item-2-uuid', -5, 75000, 'shelf-uuid', 'Packaging rusak');

-- 3. Submit for approval
UPDATE stock_adjustments 
SET status = 'submitted', submitted_date = NOW() 
WHERE id = 'adjustment-uuid';

-- 4. Approve
SELECT approve_stock_adjustment(
    p_adjustment_id := 'adjustment-uuid',
    p_approved_by_user_id := 'manager-uuid',
    p_auto_complete := true  -- Auto-complete after approval
);

=== EXAMPLE: Create Adjustment (Increase - Found) ===

INSERT INTO stock_adjustments (
    adjustment_type,
    warehouse_id,
    reason,
    reason_description,
    status
) VALUES (
    'increase',
    'warehouse-uuid',
    'found',
    'Barang ketemu di gudang lama',
    'draft'
) RETURNING id;

INSERT INTO stock_adjustment_items (
    stock_adjustment_id,
    inventory_item_id,
    quantity_adjusted,
    unit_cost
) VALUES 
('adjustment-uuid', 'item-uuid', 20, 50000);  -- Positive for increase

=== EXAMPLE: Complete Without Approval (Simple Workflow) ===

-- For simple workflow without approval, set status directly to approved
UPDATE stock_adjustments 
SET 
    status = 'approved',
    approved_date = NOW(),
    approved_by_user_id = 'user-uuid'
WHERE id = 'adjustment-uuid';

-- Then complete
SELECT complete_stock_adjustment(
    p_adjustment_id := 'adjustment-uuid',
    p_completed_by_user_id := 'user-uuid'
);

=== QUERY: View Adjustments ===

-- Summary list
SELECT * FROM v_stock_adjustment_summary 
WHERE status = 'draft'
ORDER BY adjustment_date DESC;

-- Detail view
SELECT * FROM v_stock_adjustment_details
WHERE adjustment_id = 'adjustment-uuid';

-- Check stock movements created by adjustment
SELECT * FROM v_stock_movement_history
WHERE reference_type = 'stock_adjustment'
AND reference_id = 'adjustment-uuid';

*/




-- ============================================
-- VIEW: STOCK OPNAME SUMMARY
-- ============================================
CREATE OR REPLACE VIEW v_stock_opname_summary AS
SELECT 
    so.id,
    so.opname_number,
    so.opname_date,
    so.status,
    
    -- Warehouse
    w.id AS warehouse_id,
    w.name AS warehouse_name,
    w.code AS warehouse_code,
    
    -- Schedule & Execution
    so.scheduled_date,
    so.start_date,
    so.completion_date,
    
    -- PIC
    e.id AS pic_id,
    up_pic.full_name AS pic_name,
    
    -- Summary
    so.total_items,
    so.total_variance_items,
    so.total_variance_value,
    CASE 
        WHEN so.total_items > 0 
        THEN ROUND((so.total_variance_items::NUMERIC / so.total_items) * 100, 2)
        ELSE 0 
    END AS variance_percentage,
    
    -- Progress
    COUNT(soi.id) FILTER (WHERE soi.is_counted = true) AS items_counted,
    COUNT(soi.id) FILTER (WHERE soi.is_counted = false) AS items_pending,
    CASE 
        WHEN so.total_items > 0 
        THEN ROUND((COUNT(soi.id) FILTER (WHERE soi.is_counted = true)::NUMERIC / so.total_items) * 100, 2)
        ELSE 0 
    END AS completion_percentage,
    
    -- Metadata
    so.notes,
    up_creator.full_name AS created_by_name,
    so.created_at,
    so.updated_at
    
FROM stock_opname so
LEFT JOIN warehouses w ON so.warehouse_id = w.id
LEFT JOIN employees e ON so.pic_user_id = e.id
LEFT JOIN employees up_pic ON e.id = up_pic.id
LEFT JOIN user_profiles up_creator ON so.created_by_user_id = up_creator.id
LEFT JOIN stock_opname_items soi ON so.id = soi.stock_opname_id 
    AND soi.deleted_at IS NULL
WHERE so.deleted_at IS NULL
GROUP BY 
    so.id, so.opname_number, so.opname_date, so.status,
    w.id, w.name, w.code,
    so.scheduled_date, so.start_date, so.completion_date,
    e.id, up_pic.full_name,
    so.total_items, so.total_variance_items, so.total_variance_value,
    so.notes, up_creator.full_name, so.created_at, so.updated_at
ORDER BY so.opname_date DESC, so.created_at DESC;

COMMENT ON VIEW v_stock_opname_summary IS 'Stock opname list with summary and progress information';

-- ============================================
-- VIEW: STOCK OPNAME DETAILS
-- ============================================
CREATE OR REPLACE VIEW v_stock_opname_details AS
SELECT 
    so.id AS opname_id,
    so.opname_number,
    so.opname_date,
    so.status,
    
    -- Warehouse
    w.id AS warehouse_id,
    w.name AS warehouse_name,
    w.code AS warehouse_code,
    
    -- Item Details
    soi.id AS item_id,
    soi.line_number,
    p.id AS item_id,
    p.name AS item_name,
    ip.id AS inventory_item_id,
    ip.sku,
    ip.barcode,
    u.name AS unit_name,
    u.symbol AS unit_symbol,
    
    -- Shelf Location
    sl.name AS shelf_location_name,
    sl.code AS shelf_location_code,
    
    -- Stock Counts
    soi.system_stock,
    soi.physical_stock,
    soi.variance,
    soi.variance_percent,
    CASE 
        WHEN soi.variance > 0 THEN 'Over'
        WHEN soi.variance < 0 THEN 'Short'
        ELSE 'Match'
    END AS variance_status,
    
    -- Valuation
    soi.unit_cost,
    soi.variance_value,
    (soi.system_stock * soi.unit_cost) AS system_value,
    (COALESCE(soi.physical_stock, 0) * soi.unit_cost) AS physical_value,
    
    -- Count Status
    soi.is_counted,
    soi.counted_at,
    up_counter.full_name AS counted_by_name,
    
    -- Item Notes
    soi.notes AS item_notes,
    
    -- PIC
    up_pic.full_name AS pic_name,
    
    -- Metadata
    so.notes AS opname_notes,
    up_creator.full_name AS created_by_name,
    so.created_at,
    so.updated_at
    
FROM stock_opname so
LEFT JOIN warehouses w ON so.warehouse_id = w.id
LEFT JOIN employees e ON so.pic_user_id = e.id
LEFT JOIN employees up_pic ON e.id = up_pic.id
LEFT JOIN user_profiles up_creator ON so.created_by_user_id = up_creator.id
LEFT JOIN stock_opname_items soi ON so.id = soi.stock_opname_id 
    AND soi.deleted_at IS NULL
LEFT JOIN inventory_items ip ON soi.inventory_item_id = ip.id
LEFT JOIN items p ON ip.item_id = p.id
LEFT JOIN units u ON ip.unit_id = u.id
LEFT JOIN shelf_locations sl ON soi.shelf_location_id = sl.id
LEFT JOIN employees up_counter ON soi.counted_by_user_id = up_counter.id
WHERE so.deleted_at IS NULL
ORDER BY so.opname_date DESC, so.created_at DESC, soi.line_number ASC;

COMMENT ON VIEW v_stock_opname_details IS 'Complete stock opname details with all items and variance analysis';

-- ============================================
-- VIEW: STOCK OPNAME VARIANCE (Only Variance Items)
-- ============================================
CREATE OR REPLACE VIEW v_stock_opname_variance AS
SELECT 
    so.id AS opname_id,
    so.opname_number,
    so.opname_date,
    so.status,
    
    -- Warehouse
    w.name AS warehouse_name,
    w.code AS warehouse_code,
    
    -- Item Details
    soi.line_number,
    p.name AS item_name,
    ip.sku,
    ip.barcode,
    u.symbol AS unit,
    
    -- Shelf Location
    sl.name AS shelf_location,
    
    -- Variance Analysis
    soi.system_stock,
    soi.physical_stock,
    soi.variance,
    soi.variance_percent,
    CASE 
        WHEN soi.variance > 0 THEN 'Over (Excess)'
        WHEN soi.variance < 0 THEN 'Short (Missing)'
    END AS variance_type,
    ABS(soi.variance) AS variance_abs,
    
    -- Financial Impact
    soi.unit_cost,
    soi.variance_value,
    ABS(soi.variance_value) AS variance_value_abs,
    
    -- Notes
    soi.notes,
    
    -- Counted By
    up_counter.full_name AS counted_by,
    soi.counted_at
    
FROM stock_opname so
JOIN warehouses w ON so.warehouse_id = w.id
JOIN stock_opname_items soi ON so.id = soi.stock_opname_id 
    AND soi.deleted_at IS NULL
    AND soi.variance != 0  -- Only items with variance
JOIN inventory_items ip ON soi.inventory_item_id = ip.id
JOIN items p ON ip.item_id = p.id
JOIN units u ON ip.unit_id = u.id
LEFT JOIN shelf_locations sl ON soi.shelf_location_id = sl.id
LEFT JOIN employees up_counter ON soi.counted_by_user_id = up_counter.id
WHERE so.deleted_at IS NULL
ORDER BY ABS(soi.variance_value) DESC, so.opname_date DESC;

COMMENT ON VIEW v_stock_opname_variance IS 'Stock opname items with variance only - for variance analysis and investigation';

-- ============================================
-- VIEW: STOCK OPNAME PENDING ITEMS
-- ============================================
CREATE OR REPLACE VIEW v_stock_opname_pending_items AS
SELECT 
    so.id AS opname_id,
    so.opname_number,
    so.opname_date,
    
    -- Warehouse
    w.name AS warehouse_name,
    
    -- Item Details
    soi.id AS item_id,
    soi.line_number,
    p.name AS item_name,
    ip.sku,
    ip.barcode,
    u.symbol AS unit,
    
    -- Shelf Location
    sl.name AS shelf_location,
    sl.code AS shelf_code,
    
    -- System Stock
    soi.system_stock,
    
    -- PIC
    up_pic.full_name AS pic_name
    
FROM stock_opname so
JOIN warehouses w ON so.warehouse_id = w.id
JOIN stock_opname_items soi ON so.id = soi.stock_opname_id 
    AND soi.deleted_at IS NULL
    AND soi.is_counted = false  -- Only uncounted items
JOIN inventory_items ip ON soi.inventory_item_id = ip.id
JOIN items p ON ip.item_id = p.id
JOIN units u ON ip.unit_id = u.id
LEFT JOIN shelf_locations sl ON soi.shelf_location_id = sl.id
LEFT JOIN employees e ON so.pic_user_id = e.id
LEFT JOIN employees up_pic ON e.id = up_pic.id
WHERE so.deleted_at IS NULL
AND so.status = 'in_progress'
ORDER BY so.opname_date ASC, soi.line_number ASC;

COMMENT ON VIEW v_stock_opname_pending_items IS 'Stock opname items pending physical count (for mobile/scanning apps)';

-- ============================================
-- USAGE EXAMPLES
-- ============================================

/*
=== WORKFLOW EXAMPLE ===

-- 1. Create stock opname
INSERT INTO stock_opname (
    opname_date,
    warehouse_id,
    scheduled_date,
    pic_user_id,
    status,
    notes,
    created_by_user_id
) VALUES (
    NOW(),
    'warehouse-uuid',
    '2025-01-15',
    'employee-uuid',
    'draft',
    'Monthly stock opname January 2025',
    'user-uuid'
) RETURNING id;

-- 2. Start opname (capture system stock)
SELECT start_stock_opname(
    p_opname_id := 'opname-uuid',
    p_started_by_user_id := 'user-uuid'
);

-- Response:
{
    "success": true,
    "message": "Stock opname started successfully",
    "opname_id": "opname-uuid",
    "items_created": 150,
    "status": "in_progress"
}

-- 3. Update physical stock (during counting)
SELECT update_physical_stock(
    p_opname_item_id := 'item-uuid',
    p_physical_stock := 95,
    p_counted_by_user_id := 'user-uuid',
    p_notes := 'Counted by scanner'
);

-- Or bulk update via SQL:
UPDATE stock_opname_items
SET 
    physical_stock = 95,
    counted_by_user_id = 'user-uuid',
    updated_at = NOW()
WHERE id = 'item-uuid';

-- 4. Complete opname (auto-create adjustments)
SELECT complete_stock_opname(
    p_opname_id := 'opname-uuid',
    p_completed_by_user_id := 'user-uuid',
    p_auto_adjust := true
);

-- Response:
{
    "success": true,
    "message": "Stock opname completed successfully",
    "opname_id": "opname-uuid",
    "variance_items": 12,
    "adjustments_created": 2,
    "adjustment_increase_id": "adj-inc-uuid",
    "adjustment_decrease_id": "adj-dec-uuid",
    "status": "completed"
}

=== QUERY EXAMPLES ===

-- View all opnames
SELECT * FROM v_stock_opname_summary 
ORDER BY opname_date DESC;

-- View opname details
SELECT * FROM v_stock_opname_details
WHERE opname_id = 'opname-uuid';

-- View only variance items
SELECT * FROM v_stock_opname_variance
WHERE opname_id = 'opname-uuid'
ORDER BY variance_value_abs DESC;

-- View pending items for mobile app
SELECT * FROM v_stock_opname_pending_items
WHERE opname_id = 'opname-uuid'
ORDER BY shelf_location, line_number;

-- Get opname progress
SELECT 
    opname_number,
    status,
    total_items,
    items_counted,
    items_pending,
    completion_percentage,
    total_variance_items,
    total_variance_value
FROM v_stock_opname_summary
WHERE id = 'opname-uuid';

-- Top 10 variance by value
SELECT 
    item_name,
    sku,
    variance_type,
    variance,
    variance_value,
    notes
FROM v_stock_opname_variance
WHERE opname_id = 'opname-uuid'
ORDER BY variance_value_abs DESC
LIMIT 10;

-- Check stock movements created from adjustments
SELECT * FROM v_stock_movement_history
WHERE reference_type = 'stock_adjustment'
AND reference_id IN (
    SELECT id FROM stock_adjustments 
    WHERE notes LIKE '%opname-uuid%'
);

=== MOBILE APP WORKFLOW ===

-- 1. Get pending items for scanning
SELECT * FROM v_stock_opname_pending_items
WHERE opname_id = 'opname-uuid'
AND shelf_location = 'RAK-A1'
ORDER BY line_number;

-- 2. Scan barcode and update
SELECT update_physical_stock(
    p_opname_item_id := 'item-uuid',
    p_physical_stock := 50,
    p_counted_by_user_id := 'scanner-user-uuid'
);

-- 3. Check progress
SELECT 
    completion_percentage,
    items_counted,
    items_pending
FROM v_stock_opname_summary
WHERE id = 'opname-uuid';

=== VARIANCE ANALYSIS ===

-- Variance by category
SELECT 
    pc.name AS category,
    COUNT(*) AS variance_items,
    SUM(soi.variance_value) AS total_variance_value
FROM stock_opname_items soi
JOIN inventory_items ip ON soi.inventory_item_id = ip.id
JOIN items p ON ip.item_id = p.id
LEFT JOIN item_categories pc ON p.category_id = pc.id
WHERE soi.stock_opname_id = 'opname-uuid'
AND soi.variance != 0
AND soi.deleted_at IS NULL
GROUP BY pc.name
ORDER BY ABS(SUM(soi.variance_value)) DESC;

-- Items with high variance percentage
SELECT 
    p.name AS item_name,
    ip.sku,
    soi.system_stock,
    soi.physical_stock,
    soi.variance,
    soi.variance_percent,
    soi.variance_value
FROM stock_opname_items soi
JOIN inventory_items ip ON soi.inventory_item_id = ip.id
JOIN items p ON ip.item_id = p.id
WHERE soi.stock_opname_id = 'opname-uuid'
AND ABS(soi.variance_percent) > 10  -- More than 10% variance
AND soi.deleted_at IS NULL
ORDER BY ABS(soi.variance_percent) DESC;

*/

-- ============================================
-- VIEW: ACTIVE STOCK ALERTS
-- ============================================
CREATE OR REPLACE VIEW v_active_stock_alerts AS
SELECT 
    sa.id,
    sa.alert_type,
    sa.alert_level,
    sa.status,
    sa.triggered_at,
    
    -- Item Info
    p.name AS item_name,
    ip.sku,
    ip.barcode,
    u.symbol AS unit,
    
    -- Warehouse
    w.name AS warehouse_name,
    w.code AS warehouse_code,
    
    -- Stock Info
    sa.current_stock,
    sa.threshold_value,
    p.min_stock_level,
    (sa.threshold_value - sa.current_stock) AS shortage_quantity,
    
    -- Message
    sa.message,
    sa.notes,
    
    -- Acknowledgment
    sa.acknowledged_at,
    up_ack.full_name AS acknowledged_by_name
    
FROM stock_alerts sa
JOIN inventory_items ip ON sa.inventory_item_id = ip.id
JOIN items p ON ip.item_id = p.id
JOIN units u ON ip.unit_id = u.id
JOIN warehouses w ON ip.warehouse_id = w.id
LEFT JOIN employees e_ack ON sa.acknowledged_by_user_id = e_ack.id
LEFT JOIN user_profiles up_ack ON e_ack.id = up_ack.id
WHERE sa.deleted_at IS NULL
AND sa.status IN ('active', 'acknowledged')
ORDER BY 
    CASE sa.alert_level
        WHEN 'critical' THEN 1
        WHEN 'warning' THEN 2
        WHEN 'info' THEN 3
    END,
    sa.triggered_at DESC;

COMMENT ON VIEW v_active_stock_alerts IS 'Active and acknowledged stock alerts ordered by severity';

-- ============================================
-- VIEW: STOCK ALERT HISTORY
-- ============================================
CREATE OR REPLACE VIEW v_stock_alert_history AS
SELECT 
    sa.id,
    sa.alert_type,
    sa.alert_level,
    sa.status,
    sa.triggered_at,
    sa.resolved_at,
    
    -- Item Info
    p.name AS item_name,
    ip.sku,
    w.name AS warehouse_name,
    
    -- Stock Info
    sa.current_stock,
    sa.threshold_value,
    
    -- Resolution Time
    CASE 
        WHEN sa.resolved_at IS NOT NULL 
        THEN EXTRACT(EPOCH FROM (sa.resolved_at - sa.triggered_at)) / 3600
        ELSE NULL
    END AS resolution_hours,
    
    -- Message
    sa.message,
    sa.notes,
    
    -- Acknowledgment
    up_ack.full_name AS acknowledged_by_name,
    sa.acknowledged_at,
    
    -- Resolution
    up_res.full_name AS resolved_by_name,
    sa.resolved_at
    
FROM stock_alerts sa
JOIN inventory_items ip ON sa.inventory_item_id = ip.id
JOIN items p ON ip.item_id = p.id
JOIN warehouses w ON ip.warehouse_id = w.id
LEFT JOIN employees e_ack ON sa.acknowledged_by_user_id = e_ack.id
LEFT JOIN user_profiles up_ack ON e_ack.id = up_ack.id
LEFT JOIN employees e_res ON sa.resolved_by_user_id = e_res.id
LEFT JOIN user_profiles up_res ON e_res.id = up_res.id
WHERE sa.deleted_at IS NULL
ORDER BY sa.triggered_at DESC;

COMMENT ON VIEW v_stock_alert_history IS 'Complete stock alert history with resolution time tracking';

-- ============================================
-- VIEW: STOCK ALERT SUMMARY (Dashboard)
-- ============================================
CREATE OR REPLACE VIEW v_stock_alert_summary AS
SELECT 
    COUNT(*) FILTER (WHERE status = 'active') AS active_alerts,
    COUNT(*) FILTER (WHERE status = 'active' AND alert_level = 'critical') AS critical_alerts,
    COUNT(*) FILTER (WHERE status = 'active' AND alert_level = 'warning') AS warning_alerts,
    COUNT(*) FILTER (WHERE status = 'acknowledged') AS acknowledged_alerts,
    COUNT(*) FILTER (WHERE status = 'resolved' AND resolved_at >= NOW() - INTERVAL '7 days') AS resolved_last_7days,
    COUNT(*) FILTER (WHERE alert_type = 'out_of_stock' AND status = 'active') AS out_of_stock_count,
    COUNT(*) FILTER (WHERE alert_type = 'low_stock' AND status = 'active') AS low_stock_count
FROM stock_alerts
WHERE deleted_at IS NULL;

COMMENT ON VIEW v_stock_alert_summary IS 'Stock alert summary statistics for dashboard';

-- ============================================
-- USAGE EXAMPLES
-- ============================================

/*
=== AUTOMATIC ALERT CREATION ===

-- Alerts are created automatically via trigger when stock_movements occur
-- No manual creation needed!

-- Example: Purchase increases stock (may auto-resolve low stock alert)
INSERT INTO stock_movements (...) VALUES (...);
-- Trigger automatically checks and resolves/creates alerts

-- Example: Sale decreases stock (may create low stock alert)
INSERT INTO stock_movements (...) VALUES (...);
-- Trigger automatically checks and creates alert if needed

=== MANUAL ALERT MANAGEMENT ===

-- Acknowledge an alert
SELECT acknowledge_stock_alert(
    p_alert_id := 'alert-uuid',
    p_acknowledged_by_user_id := 'employee-uuid',
    p_notes := 'Purchase order created to restock'
);

-- Dismiss an alert (false alarm or not important)
SELECT dismiss_stock_alert(
    p_alert_id := 'alert-uuid',
    p_dismissed_by_user_id := 'employee-uuid',
    p_notes := 'Item being discontinued, no need to restock'
);

=== QUERY EXAMPLES ===

-- View all active alerts (for notification panel)
SELECT * FROM v_active_stock_alerts;

-- View critical alerts only
SELECT * FROM v_active_stock_alerts
WHERE alert_level = 'critical'
ORDER BY triggered_at ASC;

-- Dashboard summary
SELECT * FROM v_stock_alert_summary;

-- Alert history for specific item
SELECT * FROM v_stock_alert_history
WHERE sku = 'SKU-001'
ORDER BY triggered_at DESC
LIMIT 10;

-- Average resolution time by alert type
SELECT 
    alert_type,
    COUNT(*) AS total_alerts,
    ROUND(AVG(resolution_hours), 2) AS avg_resolution_hours
FROM v_stock_alert_history
WHERE status = 'resolved'
AND resolved_at >= NOW() - INTERVAL '30 days'
GROUP BY alert_type;

-- Items with frequent alerts (troublesome items)
SELECT 
    item_name,
    sku,
    warehouse_name,
    COUNT(*) AS alert_count,
    COUNT(*) FILTER (WHERE alert_type = 'out_of_stock') AS out_of_stock_count
FROM v_stock_alert_history
WHERE triggered_at >= NOW() - INTERVAL '30 days'
GROUP BY item_name, sku, warehouse_name
HAVING COUNT(*) > 5
ORDER BY alert_count DESC;

-- Unacknowledged critical alerts (need immediate attention)
SELECT * FROM v_active_stock_alerts
WHERE status = 'active'
AND alert_level = 'critical'
ORDER BY triggered_at ASC;

=== INTEGRATION WITH NOTIFICATION SYSTEM ===

-- Get new alerts for push notifications (last 5 minutes)
SELECT 
    id,
    alert_type,
    alert_level,
    item_name,
    sku,
    warehouse_name,
    message
FROM v_active_stock_alerts
WHERE status = 'active'
AND triggered_at >= NOW() - INTERVAL '5 minutes'
ORDER BY 
    CASE alert_level
        WHEN 'critical' THEN 1
        WHEN 'warning' THEN 2
    END;

-- Email digest: Daily summary of active alerts
SELECT 
    alert_level,
    COUNT(*) AS count,
    STRING_AGG(item_name || ' (SKU: ' || sku || ')', ', ') AS items
FROM v_active_stock_alerts
WHERE status = 'active'
GROUP BY alert_level;

*/
