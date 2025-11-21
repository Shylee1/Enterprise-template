-- ============================================
-- ERP DATABASE SCHEMA: TRANSACTION TABLES
-- ============================================

-- ============================================
-- TABLE LIST:
-- ============================================
-- purchase_order_cost_types
-- purchase_order_costs
-- purchase_orders
-- purchase_order_items
-- sales_orders
-- sales_order_items
-- partner_commissions
-- partner_invoices
-- partner_invoice_items
-- partner_payments
-- cashier_shifts
-- pos_transactions
-- pos_transaction_items
-- pos_payments
-- service_orders
-- service_order_items
-- service_order_services
-- service_internal_costs
-- service_external_costs
-- problem_categories
-- internal_cost_catalog
-- external_service_catalog
-- employee_compensation
-- warranty_claims
-- services
-- service_costs
-- service_inventories
-- rental_schemes - enhanched
-- rental_equipment_packages - enhanched
-- rental_damage_charges - enhanched
-- rental_equipment_package_items - enhanched
-- rental_transactions
-- rental_transaction_items
-- ============================================

-- ============================================
-- TODO:
-- ============================================
-- purchase_order_discounts (missing_table)
-- customer_payments
-- journal_entries
-- ============================================

-- ============================================
-- FUTURE EXPANSION:
-- ============================================
-- 
-- ============================================

-- ============================================
-- ENUM:
-- ============================================
CREATE TYPE po_status AS ENUM (
    'draft',            -- Baru dibuat, belum submit
    'submitted',        -- Sudah submit, menunggu approval
    'approved',         -- Sudah diapprove, siap order ke supplier
    'partial_received', -- Sudah terima sebagian barang
    'received',         -- Semua barang sudah diterima
    'cancelled'         -- PO dibatalkan
);

CREATE TYPE po_payment_status AS ENUM (
    'unpaid',   -- Belum bayar
    'partial',  -- Bayar sebagian
    'paid'      -- Lunas
);

CREATE TYPE sales_order_status AS ENUM (
    'draft',
    'confirmed',
    'processing',
    'ready_to_ship',
    'shipped',
    'delivered',
    'completed',
    'cancelled'
);

CREATE TYPE payment_status AS ENUM (
    'unpaid',
    'partial',
    'paid',
    'refunded'
);

CREATE TYPE commission_status AS ENUM (
	'pending',
	'approved',
	'invoiced',
	'paid',
	'cancelled'
);

CREATE TYPE invoice_status AS ENUM (
	'draft',
	'sent',
	'partial_paid',
	'paid',
	'overdue',
	'cancelled'
);

CREATE TYPE partner_payment_status AS ENUM (
	'pending',
	'verified',
	'cleared',
	'rejected'
);

CREATE TYPE pos_status AS ENUM (
    'completed',   -- Transaction completed
    'void',        -- Transaction cancelled/void
    'refund'       -- Transaction refunded
);

-- Service Type
CREATE TYPE service_type AS ENUM (
    'customer_repair',      -- Normal paid repair/service
    'warranty_claim',       -- Service under warranty (link to warranty_claims)
    'internal_maintenance', -- Internal asset maintenance
    'goodwill',            -- Free service (customer retention)
    'rework'               -- Redo due to technician error
);

-- Service Location
CREATE TYPE service_location_type AS ENUM (
    'workshop',  -- Customer brings machine to workshop
    'onsite'     -- Technician goes to customer location
);

-- Service Order Status
CREATE TYPE service_order_status AS ENUM (
    'draft',        -- Initial creation
    'confirmed',    -- Confirmed, ready for assignment
    'assigned',     -- Technician assigned
    'diagnostic',   -- Diagnostic in progress
    'in_progress',  -- Repair in progress
    'on_hold',      -- Paused (waiting quotation/parts)
    'completed',    -- Work completed
    'invoiced',     -- Invoice generated
    'paid',         -- Payment received
    'cancelled'     -- Cancelled
);

CREATE TYPE warranty_claim_status AS ENUM (
    'pending',      -- Claim submitted, waiting review
    'approved',     -- Claim approved
    'rejected',     -- Claim rejected (out of warranty/abuse)
    'completed'     -- Service completed under warranty
);

CREATE TYPE scheme_types AS ENUM ('free_with_limit','daily','package');

-- ============================================
-- MASTER DATA: PO COST TYPES
-- ============================================
CREATE TABLE purchase_order_cost_types (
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

CREATE INDEX idx_purchase_order_cost_types_code ON purchase_order_cost_types(code) WHERE deleted_at IS NULL;
CREATE INDEX idx_purchase_order_cost_types_active ON purchase_order_cost_types(is_active) WHERE deleted_at IS NULL;
CREATE INDEX idx_purchase_order_cost_types_order ON purchase_order_cost_types(display_order);

COMMENT ON TABLE purchase_order_cost_types IS 'Master data for purchase order cost types (shipping, fees, insurance, etc)';
COMMENT ON COLUMN purchase_order_cost_types.code IS 'Unique code for system reference (SHIPPING, SERVICE_FEE, etc)';
COMMENT ON COLUMN purchase_order_cost_types.display_order IS 'Sort order for UI display';

-- ============================================
-- SEED DATA: PO COST TYPES
-- ============================================
INSERT INTO purchase_order_cost_types (code, name, description, display_order) VALUES
('SHIPPING', 'Ongkos Kirim', 'Biaya pengiriman barang dari supplier', 1),
('SERVICE_FEE', 'Biaya Layanan Platform', 'Biaya layanan marketplace (Shopee, Tokopedia, dll)', 2),
('ADMIN_FEE', 'Biaya Admin', 'Biaya administrasi pembelian', 3),
('INSURANCE', 'Asuransi Pengiriman', 'Biaya asuransi barang dalam pengiriman', 4),
('HANDLING', 'Biaya Handling', 'Biaya penanganan barang di gudang', 5),
('PLATFORM_FEE', 'Biaya Platform', 'Biaya penggunaan platform e-commerce', 6),
('PACKAGING', 'Biaya Packing', 'Biaya packing/packaging tambahan', 7),
('CUSTOMS', 'Bea Cukai', 'Biaya bea cukai untuk impor', 8),
('INSPECTION', 'Biaya Inspeksi', 'Biaya quality inspection/pemeriksaan barang', 9),
('OTHER', 'Biaya Lainnya', 'Biaya tambahan lainnya', 99);

-- ============================================
-- TRANSACTION: PO COSTS
-- ============================================
CREATE TABLE purchase_order_costs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    purchase_order_id UUID NOT NULL REFERENCES purchase_orders(id) ON DELETE CASCADE,
    cost_type_id UUID NOT NULL REFERENCES purchase_order_cost_types(id),
    amount NUMERIC(15,2) NOT NULL CHECK (amount >= 0),
    notes TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_purchase_order_costs_po ON purchase_order_costs(purchase_order_id);
CREATE INDEX idx_purchase_order_costs_type ON purchase_order_costs(cost_type_id);
CREATE INDEX idx_purchase_order_costs_deleted_at ON purchase_order_costs(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE purchase_order_costs IS 'Additional costs for purchase orders (shipping, fees, insurance, etc)';
COMMENT ON COLUMN purchase_order_costs.amount IS 'Cost amount (positive value)';
COMMENT ON COLUMN purchase_order_costs.notes IS 'Additional notes for this cost (optional)';

-- ============================================
-- TRANSACTION: PURCHASE ORDERS (Header)
-- ============================================
CREATE TABLE purchase_orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    po_number VARCHAR(100) NOT NULL UNIQUE,
    po_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
	po_type VARCHAR,  -- 'goods' | 'service'
    
    -- Relations
    supplier_id UUID NOT NULL REFERENCES suppliers(id),
    warehouse_id UUID NOT NULL REFERENCES warehouses(id),
    supplier_contact_id UUID REFERENCES supplier_contacts(id),
    
    -- Status & Workflow
    status po_status NOT NULL DEFAULT 'draft',
    submitted_date TIMESTAMPTZ,
    approved_date TIMESTAMPTZ,
    approved_by_user_id UUID REFERENCES employees(id),
    
    -- Financial (Summary - calculated from items + costs + discounts)
    subtotal NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (subtotal >= 0),
    tax_amount NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (tax_amount >= 0),
    total_costs NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (total_costs >= 0),
    total_discounts NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (total_discounts >= 0),
    total_amount NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (total_amount >= 0),
    
    -- Payment
    payment_terms VARCHAR(100),
    payment_status po_payment_status NOT NULL DEFAULT 'unpaid',
    
    -- Delivery
    expected_delivery_date DATE,
    delivery_address TEXT,
    
    -- Metadata
    notes TEXT,
    reference_number VARCHAR(100),
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_purchase_orders_deleted_at ON purchase_orders(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_purchase_orders_po_number ON purchase_orders(po_number);
CREATE INDEX idx_purchase_orders_supplier ON purchase_orders(supplier_id);
CREATE INDEX idx_purchase_orders_warehouse ON purchase_orders(warehouse_id);
CREATE INDEX idx_purchase_orders_status ON purchase_orders(status);
CREATE INDEX idx_purchase_orders_payment_status ON purchase_orders(payment_status);
CREATE INDEX idx_purchase_orders_po_date ON purchase_orders(po_date);
CREATE INDEX idx_purchase_orders_expected_delivery ON purchase_orders(expected_delivery_date);

COMMENT ON TABLE purchase_orders IS 'Purchase order headers - orders to suppliers';
COMMENT ON COLUMN purchase_orders.po_number IS 'Unique PO number (auto-generated): PO-YYYYMMDD-XXXX';
COMMENT ON COLUMN purchase_orders.subtotal IS 'Sum of all items subtotal (before tax, costs, discounts)';
COMMENT ON COLUMN purchase_orders.tax_amount IS 'Total tax from all items';
COMMENT ON COLUMN purchase_orders.total_costs IS 'Sum of all purchase_order_costs (shipping, fees, etc)';
COMMENT ON COLUMN purchase_orders.total_discounts IS 'Sum of all po_discounts';
COMMENT ON COLUMN purchase_orders.total_amount IS 'Final amount: subtotal + tax + total_costs - total_discounts';
COMMENT ON COLUMN purchase_orders.payment_terms IS 'Payment terms (NET 30, NET 60, COD, etc)';
COMMENT ON COLUMN purchase_orders.reference_number IS 'Supplier PO number or external reference';
COMMENT ON COLUMN purchase_orders.delivery_address IS 'Delivery address (default from warehouse if null)';

-- ============================================
-- TRANSACTION: PURCHASE ORDER ITEMS (Detail)
-- ============================================
CREATE TABLE purchase_order_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    purchase_order_id UUID NOT NULL REFERENCES purchase_orders(id) ON DELETE CASCADE,
    line_number INTEGER NOT NULL,

	-- Type
	item_type VARCHAR,  -- 'inventory' | 'service

	-- Jika service
	service_description TEXT,
	service_category VARCHAR,

	-- Reference
	service_order_id UUID  -- Link balik ke SO
    
    -- Item
    inventory_item_id UUID NOT NULL REFERENCES inventory_items(id),
    
    -- Quantity
    quantity_ordered NUMERIC(15,3) NOT NULL CHECK (quantity_ordered > 0),
    quantity_received NUMERIC(15,3) NOT NULL DEFAULT 0 CHECK (quantity_received >= 0),
    
    -- Pricing
    unit_cost NUMERIC(15,2) NOT NULL CHECK (unit_cost >= 0),
    discount_percent NUMERIC(5,2) DEFAULT 0 CHECK (discount_percent >= 0 AND discount_percent <= 100),
    discount_amount NUMERIC(15,2) DEFAULT 0 CHECK (discount_amount >= 0),
    tax_percent NUMERIC(5,2) DEFAULT 0 CHECK (tax_percent >= 0 AND tax_percent <= 100),
    tax_amount NUMERIC(15,2) DEFAULT 0 CHECK (tax_amount >= 0),
    subtotal NUMERIC(15,2) NOT NULL CHECK (subtotal >= 0),
    total_amount NUMERIC(15,2) NOT NULL CHECK (total_amount >= 0),
    
    -- Metadata
	reference_url TEXT,
    notes TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    UNIQUE(purchase_order_id, line_number),
    CONSTRAINT check_quantity_received CHECK (quantity_received <= quantity_ordered)
);

CREATE INDEX idx_po_items_po ON purchase_order_items(purchase_order_id);
CREATE INDEX idx_po_items_item ON purchase_order_items(inventory_item_id);
CREATE INDEX idx_po_items_deleted_at ON purchase_order_items(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE purchase_order_items IS 'Purchase order line items - items ordered from suppliers';
COMMENT ON COLUMN purchase_order_items.line_number IS 'Line number within PO (1, 2, 3, ...)';
COMMENT ON COLUMN purchase_order_items.quantity_ordered IS 'Quantity ordered from supplier';
COMMENT ON COLUMN purchase_order_items.quantity_received IS 'Quantity received (incremental for partial delivery)';
COMMENT ON COLUMN purchase_order_items.unit_cost IS 'Cost per unit from supplier';
COMMENT ON COLUMN purchase_order_items.discount_percent IS 'Item-level discount percentage (optional)';
COMMENT ON COLUMN purchase_order_items.discount_amount IS 'Item-level discount amount (optional)';
COMMENT ON COLUMN purchase_order_items.tax_percent IS 'Item-level tax percentage (optional)';
COMMENT ON COLUMN purchase_order_items.tax_amount IS 'Item-level tax amount';
COMMENT ON COLUMN purchase_order_items.subtotal IS 'Subtotal: quantity_ordered × unit_cost';
COMMENT ON COLUMN purchase_order_items.total_amount IS 'Total: subtotal - discount_amount + tax_amount';
COMMENT ON COLUMN purchase_order_items.reference_url IS 'Item URL dari marketplace/supplier website';

-- ============================================
-- TRANSACTION: SALES ORDERS (Header)
-- ============================================
CREATE TABLE sales_orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_number VARCHAR(100) NOT NULL UNIQUE,
    order_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    
    -- Customer & Relations
    customer_id UUID NOT NULL REFERENCES customers(id),
    sales_partner_id UUID REFERENCES business_partners(id),
    payment_collector_id UUID REFERENCES business_partners(id),
    sales_channel_id UUID REFERENCES sales_channels(id),
    
    -- Location
    warehouse_id UUID NOT NULL REFERENCES warehouses(id),
    
    -- Delivery
    delivery_address TEXT,
    delivery_date DATE,
    shipping_method VARCHAR(100),
    tracking_number VARCHAR(100),
    
    -- Status & Workflow
    status sales_order_status NOT NULL DEFAULT 'draft',
    confirmed_date TIMESTAMPTZ,
    shipped_date TIMESTAMPTZ,
    delivered_date TIMESTAMPTZ,
    
    -- Financial (Summary)
    subtotal NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (subtotal >= 0),
    tax_amount NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (tax_amount >= 0),
    discount_amount NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (discount_amount >= 0),
    shipping_cost NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (shipping_cost >= 0),
    total_amount NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (total_amount >= 0),
    
    -- Payment
    payment_terms VARCHAR(100),
    payment_status payment_status NOT NULL DEFAULT 'unpaid',
    paid_amount NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (paid_amount >= 0),
    
    -- Commission (calculated)
    commission_amount NUMERIC(15,2) DEFAULT 0 CHECK (commission_amount >= 0),
    
    -- Metadata
    notes TEXT,
    internal_notes TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    -- Validation: payment collector must have permission
    CONSTRAINT check_payment_collector_permission CHECK (
        payment_collector_id IS NULL OR 
        EXISTS (
            SELECT 1 FROM business_partners 
            WHERE id = payment_collector_id 
            AND can_collect_payment = true
            AND deleted_at IS NULL
        )
    )
);

CREATE INDEX idx_sales_orders_deleted_at ON sales_orders(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_sales_orders_order_number ON sales_orders(order_number);
CREATE INDEX idx_sales_orders_customer ON sales_orders(customer_id);
CREATE INDEX idx_sales_orders_sales_partner ON sales_orders(sales_partner_id);
CREATE INDEX idx_sales_orders_payment_collector ON sales_orders(payment_collector_id);
CREATE INDEX idx_sales_orders_sales_channel ON sales_orders(sales_channel_id);
CREATE INDEX idx_sales_orders_warehouse ON sales_orders(warehouse_id);
CREATE INDEX idx_sales_orders_status ON sales_orders(status);
CREATE INDEX idx_sales_orders_payment_status ON sales_orders(payment_status);
CREATE INDEX idx_sales_orders_order_date ON sales_orders(order_date);

COMMENT ON TABLE sales_orders IS 'Sales order headers with unified business partner tracking';
COMMENT ON COLUMN sales_orders.sales_partner_id IS 'Partner who referred/sold (receives commission)';
COMMENT ON COLUMN sales_orders.payment_collector_id IS 'Partner who collects payment from customer';

-- ============================================
-- TRANSACTION: SALES ORDER ITEMS (Detail)
-- ============================================
CREATE TABLE sales_order_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    sales_order_id UUID NOT NULL REFERENCES sales_orders(id) ON DELETE CASCADE,
    line_number INTEGER NOT NULL,
    
    -- Item
    inventory_item_id UUID NOT NULL REFERENCES inventory_items(id),
    
    -- Quantity
    quantity_ordered NUMERIC(15,3) NOT NULL CHECK (quantity_ordered > 0),
    quantity_shipped NUMERIC(15,3) NOT NULL DEFAULT 0 CHECK (quantity_shipped >= 0),
    
    -- Pricing
    unit_price NUMERIC(15,2) NOT NULL CHECK (unit_price >= 0),
    unit_cost NUMERIC(15,2) NOT NULL CHECK (unit_cost >= 0),
    discount_percent NUMERIC(5,2) DEFAULT 0 CHECK (discount_percent >= 0 AND discount_percent <= 100),
    discount_amount NUMERIC(15,2) DEFAULT 0 CHECK (discount_amount >= 0),
    tax_percent NUMERIC(5,2) DEFAULT 0 CHECK (tax_percent >= 0 AND tax_percent <= 100),
    tax_amount NUMERIC(15,2) DEFAULT 0 CHECK (tax_amount >= 0),
    subtotal NUMERIC(15,2) NOT NULL CHECK (subtotal >= 0),
    total_amount NUMERIC(15,2) NOT NULL CHECK (total_amount >= 0),
    
    -- Commission
    commission_rate NUMERIC(5,2) DEFAULT 0 CHECK (commission_rate >= 0 AND commission_rate <= 100),
    commission_amount NUMERIC(15,2) DEFAULT 0 CHECK (commission_amount >= 0),
    
    -- Metadata
    notes TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    UNIQUE(sales_order_id, line_number),
    CONSTRAINT check_quantity_shipped CHECK (quantity_shipped <= quantity_ordered)
);

CREATE INDEX idx_sales_order_items_order ON sales_order_items(sales_order_id);
CREATE INDEX idx_sales_order_items_item ON sales_order_items(inventory_item_id);
CREATE INDEX idx_sales_order_items_deleted_at ON sales_order_items(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE sales_order_items IS 'Sales order line items';

-- ============================================
-- TRANSACTION: PARTNER COMMISSIONS
-- ============================================
CREATE TABLE partner_commissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    commission_number VARCHAR(100) NOT NULL UNIQUE,
    partner_id UUID NOT NULL REFERENCES business_partners(id),
    
    -- Source Transaction (Polymorphic)
    transaction_type VARCHAR(50) NOT NULL CHECK (transaction_type IN ('sales_order', 'pos_transaction', 'service_order')),
    transaction_id UUID NOT NULL,
    transaction_number VARCHAR(100),
    transaction_date TIMESTAMPTZ NOT NULL,
    
    -- Customer Info
    customer_id UUID REFERENCES customers(id),
    customer_name VARCHAR(200),
    
    -- Commission Calculation
    sales_amount NUMERIC(15,2) NOT NULL CHECK (sales_amount >= 0),
    commission_rate NUMERIC(5,2) NOT NULL CHECK (commission_rate >= 0 AND commission_rate <= 100),
    commission_amount NUMERIC(15,2) NOT NULL CHECK (commission_amount >= 0),
    commission_type VARCHAR(20) CHECK (commission_type IN ('item', 'service', 'mixed')),
    
    -- Status & Workflow
    status commission_status NOT NULL DEFAULT 'pending',
    approved_date TIMESTAMPTZ,
    approved_by_user_id UUID REFERENCES employees(id),
    
    -- Link to Invoice
    partner_invoice_id UUID REFERENCES partner_invoices(id),
    invoiced_date TIMESTAMPTZ,
    paid_date TIMESTAMPTZ,
    
    -- Metadata
    notes TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_partner_commissions_deleted_at ON partner_commissions(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_partner_commissions_number ON partner_commissions(commission_number);
CREATE INDEX idx_partner_commissions_partner ON partner_commissions(partner_id);
CREATE INDEX idx_partner_commissions_status ON partner_commissions(status);
CREATE INDEX idx_partner_commissions_transaction ON partner_commissions(transaction_type, transaction_id);
CREATE INDEX idx_partner_commissions_invoice ON partner_commissions(partner_invoice_id);
CREATE INDEX idx_partner_commissions_date ON partner_commissions(transaction_date);

COMMENT ON TABLE partner_commissions IS 'Commission tracking for business partners';

-- ============================================
-- TRANSACTION: PARTNER INVOICES
-- ============================================
CREATE TABLE partner_invoices (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    invoice_number VARCHAR(100) NOT NULL UNIQUE,
    payment_collector_id UUID NOT NULL REFERENCES business_partners(id),
    
    -- Period
    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    invoice_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    due_date DATE NOT NULL,
    
    -- Amounts
    total_sales NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (total_sales >= 0),
    total_commission NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (total_commission >= 0),
    adjustment_amount NUMERIC(15,2) DEFAULT 0,
    invoice_amount NUMERIC(15,2) NOT NULL CHECK (invoice_amount >= 0),
    paid_amount NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (paid_amount >= 0),
    outstanding_amount NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (outstanding_amount >= 0),
    
    -- Status
    status invoice_ststus NOT NULL DEFAULT 'draft',
    payment_status payment_status NOT NULL DEFAULT 'unpaid',
    sent_date TIMESTAMPTZ,
    
    -- Summary
    total_transactions INTEGER DEFAULT 0,
    
    -- Metadata
    notes TEXT,
    terms_conditions TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    CONSTRAINT check_period_dates CHECK (period_end >= period_start),
    CONSTRAINT check_due_date CHECK (due_date >= invoice_date::DATE)
);

CREATE INDEX idx_partner_invoices_deleted_at ON partner_invoices(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_partner_invoices_number ON partner_invoices(invoice_number);
CREATE INDEX idx_partner_invoices_collector ON partner_invoices(payment_collector_id);
CREATE INDEX idx_partner_invoices_status ON partner_invoices(status);
CREATE INDEX idx_partner_invoices_payment_status ON partner_invoices(payment_status);
CREATE INDEX idx_partner_invoices_period ON partner_invoices(period_start, period_end);
CREATE INDEX idx_partner_invoices_due_date ON partner_invoices(due_date);

COMMENT ON TABLE partner_invoices IS 'Invoices from company to payment collectors';

-- ============================================
-- TRANSACTION: PARTNER INVOICE ITEMS
-- ============================================
CREATE TABLE partner_invoice_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    partner_invoice_id UUID NOT NULL REFERENCES partner_invoices(id) ON DELETE CASCADE,
    line_number INTEGER NOT NULL,
    
    -- Transaction Reference
    transaction_type VARCHAR(50) NOT NULL,
    transaction_id UUID NOT NULL,
    transaction_number VARCHAR(100),
    transaction_date TIMESTAMPTZ NOT NULL,
    
    -- Customer
    customer_name VARCHAR(200),
    
    -- Sales Partner (who gets commission)
    sales_partner_id UUID REFERENCES business_partners(id),
    sales_partner_name VARCHAR(200),
    
    -- Amounts
    sales_amount NUMERIC(15,2) NOT NULL CHECK (sales_amount >= 0),
    commission_amount NUMERIC(15,2) NOT NULL CHECK (commission_amount >= 0),
    net_amount NUMERIC(15,2) NOT NULL CHECK (net_amount >= 0),
    
    -- Link to Commission
    partner_commission_id UUID REFERENCES partner_commissions(id),
    
    -- Metadata
    notes TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    UNIQUE(partner_invoice_id, line_number)
);

CREATE INDEX idx_partner_invoice_items_invoice ON partner_invoice_items(partner_invoice_id);
CREATE INDEX idx_partner_invoice_items_transaction ON partner_invoice_items(transaction_type, transaction_id);
CREATE INDEX idx_partner_invoice_items_commission ON partner_invoice_items(partner_commission_id);
CREATE INDEX idx_partner_invoice_items_deleted_at ON partner_invoice_items(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE partner_invoice_items IS 'Detail breakdown of transactions in partner invoice';

-- ============================================
-- TRANSACTION: PARTNER PAYMENTS
-- ============================================
CREATE TABLE partner_payments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    payment_number VARCHAR(100) NOT NULL UNIQUE,
    payment_collector_id UUID NOT NULL REFERENCES business_partners(id),
    partner_invoice_id UUID REFERENCES partner_invoices(id),
    
    -- Payment Details
    payment_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    amount NUMERIC(15,2) NOT NULL CHECK (amount > 0),
    payment_method VARCHAR(50) NOT NULL CHECK (payment_method IN ('cash', 'bank_transfer', 'check', 'credit_card', 'debit_card', 'other')),
    
    -- Bank Details
    bank_name VARCHAR(100),
    account_number VARCHAR(100),
    account_holder_name VARCHAR(200),
    reference_number VARCHAR(100),
    
    -- Status
    status partner_payment_status NOT NULL DEFAULT 'pending',
    verified_date TIMESTAMPTZ,
    verified_by_user_id UUID REFERENCES employees(id),
    
    -- Attachments
    receipt_url TEXT,
    
    -- Metadata
    notes TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_partner_payments_deleted_at ON partner_payments(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_partner_payments_number ON partner_payments(payment_number);
CREATE INDEX idx_partner_payments_collector ON partner_payments(payment_collector_id);
CREATE INDEX idx_partner_payments_invoice ON partner_payments(partner_invoice_id);
CREATE INDEX idx_partner_payments_status ON partner_payments(status);
CREATE INDEX idx_partner_payments_date ON partner_payments(payment_date);

COMMENT ON TABLE partner_payments IS 'Payments from payment collectors to company';

-- ============================================
-- MASTER DATA: CASHIER SHIFTS
-- ============================================
CREATE TABLE cashier_shifts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    shift_number VARCHAR(100) NOT NULL UNIQUE,
    cashier_id UUID NOT NULL REFERENCES employees(id),
    warehouse_id UUID NOT NULL REFERENCES warehouses(id),
    
    -- Shift Period
    shift_start TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    shift_end TIMESTAMPTZ,
    
    -- Opening & Closing Cash
    opening_cash NUMERIC(15,2) NOT NULL CHECK (opening_cash >= 0),
    closing_cash NUMERIC(15,2) CHECK (closing_cash >= 0),
    expected_cash NUMERIC(15,2) CHECK (expected_cash >= 0),
    cash_difference NUMERIC(15,2),
    
    -- Summary
    total_transactions INTEGER DEFAULT 0,
    total_sales NUMERIC(15,2) DEFAULT 0,
    
    -- Status
    status VARCHAR(20) NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'closed')),
    
    -- Metadata
    notes TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_cashier_shifts_deleted_at ON cashier_shifts(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_cashier_shifts_number ON cashier_shifts(shift_number);
CREATE INDEX idx_cashier_shifts_cashier ON cashier_shifts(cashier_id);
CREATE INDEX idx_cashier_shifts_warehouse ON cashier_shifts(warehouse_id);
CREATE INDEX idx_cashier_shifts_status ON cashier_shifts(status);
CREATE INDEX idx_cashier_shifts_date ON cashier_shifts(shift_start);

COMMENT ON TABLE cashier_shifts IS 'Cashier shift tracking for POS operations';
COMMENT ON COLUMN cashier_shifts.shift_number IS 'Unique shift number (auto-generated): SHF-YYYYMMDD-XXXX';
COMMENT ON COLUMN cashier_shifts.cash_difference IS 'Difference between expected and actual closing cash';

-- ============================================
-- TRANSACTION: POS TRANSACTIONS (Header)
-- ============================================
CREATE TABLE pos_transactions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    transaction_number VARCHAR(100) NOT NULL UNIQUE,
    receipt_number VARCHAR(100) NOT NULL UNIQUE,
    transaction_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    
    -- Customer & Relations (Optional for walk-in)
    customer_id UUID REFERENCES customers(id),
    sales_partner_id UUID REFERENCES business_partners(id),
    payment_collector_id UUID REFERENCES business_partners(id),
    
    -- Cashier & Location
    cashier_id UUID NOT NULL REFERENCES employees(id),
    cashier_shift_id UUID REFERENCES cashier_shifts(id),
    warehouse_id UUID NOT NULL REFERENCES warehouses(id),
    
    -- Financial (Summary)
    subtotal NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (subtotal >= 0),
    tax_amount NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (tax_amount >= 0),
    discount_amount NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (discount_amount >= 0),
    total_amount NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (total_amount >= 0),
    
    -- Payment
    amount_paid NUMERIC(15,2) NOT NULL CHECK (amount_paid >= 0),
    change_amount NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (change_amount >= 0),
    payment_status payment_status NOT NULL DEFAULT 'paid',
    
    -- Commission (if partner involved)
    commission_amount NUMERIC(15,2) DEFAULT 0 CHECK (commission_amount >= 0),
    
    -- Status
    status pos_status NOT NULL DEFAULT 'completed',
    voided_date TIMESTAMPTZ,
    voided_by_user_id UUID REFERENCES employees(id),
    void_reason TEXT,
    
    -- Metadata
    notes TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_pos_transactions_deleted_at ON pos_transactions(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_pos_transactions_number ON pos_transactions(transaction_number);
CREATE INDEX idx_pos_transactions_receipt ON pos_transactions(receipt_number);
CREATE INDEX idx_pos_transactions_customer ON pos_transactions(customer_id);
CREATE INDEX idx_pos_transactions_sales_partner ON pos_transactions(sales_partner_id);
CREATE INDEX idx_pos_transactions_payment_collector ON pos_transactions(payment_collector_id);
CREATE INDEX idx_pos_transactions_cashier ON pos_transactions(cashier_id);
CREATE INDEX idx_pos_transactions_shift ON pos_transactions(cashier_shift_id);
CREATE INDEX idx_pos_transactions_warehouse ON pos_transactions(warehouse_id);
CREATE INDEX idx_pos_transactions_status ON pos_transactions(status);
CREATE INDEX idx_pos_transactions_date ON pos_transactions(transaction_date);

COMMENT ON TABLE pos_transactions IS 'Point of Sale transaction headers (retail cash sales)';
COMMENT ON COLUMN pos_transactions.transaction_number IS 'Unique transaction number (auto-generated): POS-YYYYMMDD-XXXX';
COMMENT ON COLUMN pos_transactions.receipt_number IS 'Unique receipt number for printing (auto-generated): RCP-YYYYMMDD-XXXX';
COMMENT ON COLUMN pos_transactions.customer_id IS 'Optional - can be NULL for walk-in customers';
COMMENT ON COLUMN pos_transactions.amount_paid IS 'Total amount paid by customer';
COMMENT ON COLUMN pos_transactions.change_amount IS 'Change returned to customer';

-- ============================================
-- TRANSACTION: POS TRANSACTION ITEMS (Detail)
-- ============================================
CREATE TABLE pos_transaction_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pos_transaction_id UUID NOT NULL REFERENCES pos_transactions(id) ON DELETE CASCADE,
    line_number INTEGER NOT NULL,
    
    -- Item
    inventory_item_id UUID NOT NULL REFERENCES inventory_items(id),
    
    -- Quantity
    quantity NUMERIC(15,3) NOT NULL CHECK (quantity > 0),
    
    -- Pricing
    unit_price NUMERIC(15,2) NOT NULL CHECK (unit_price >= 0),
    unit_cost NUMERIC(15,2) NOT NULL CHECK (unit_cost >= 0),
    discount_percent NUMERIC(5,2) DEFAULT 0 CHECK (discount_percent >= 0 AND discount_percent <= 100),
    discount_amount NUMERIC(15,2) DEFAULT 0 CHECK (discount_amount >= 0),
    tax_percent NUMERIC(5,2) DEFAULT 0 CHECK (tax_percent >= 0 AND tax_percent <= 100),
    tax_amount NUMERIC(15,2) DEFAULT 0 CHECK (tax_amount >= 0),
    subtotal NUMERIC(15,2) NOT NULL CHECK (subtotal >= 0),
    total_amount NUMERIC(15,2) NOT NULL CHECK (total_amount >= 0),
    
    -- Commission
    commission_rate NUMERIC(5,2) DEFAULT 0 CHECK (commission_rate >= 0 AND commission_rate <= 100),
    commission_amount NUMERIC(15,2) DEFAULT 0 CHECK (commission_amount >= 0),
    
    -- Metadata
    notes TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    UNIQUE(pos_transaction_id, line_number)
);

CREATE INDEX idx_pos_transaction_items_transaction ON pos_transaction_items(pos_transaction_id);
CREATE INDEX idx_pos_transaction_items_item ON pos_transaction_items(inventory_item_id);
CREATE INDEX idx_pos_transaction_items_deleted_at ON pos_transaction_items(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE pos_transaction_items IS 'POS transaction line items';

-- ============================================
-- TRANSACTION: POS PAYMENTS (Split Payment Support)
-- ============================================
CREATE TABLE pos_payments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pos_transaction_id UUID NOT NULL REFERENCES pos_transactions(id) ON DELETE CASCADE,
    line_number INTEGER NOT NULL,
    
    -- Payment Details
    payment_method VARCHAR(50) NOT NULL CHECK (payment_method IN ('cash', 'credit_card', 'debit_card', 'bank_transfer', 'qris', 'e_wallet', 'other')),
    amount NUMERIC(15,2) NOT NULL CHECK (amount > 0),
    
    -- Card/Transfer Details
    card_type VARCHAR(50),
    card_number_masked VARCHAR(20),
    approval_code VARCHAR(50),
    reference_number VARCHAR(100),
    
    -- E-wallet/QRIS
    e_wallet_provider VARCHAR(50),
    qr_reference VARCHAR(100),
    
    -- Metadata
    notes TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    UNIQUE(pos_transaction_id, line_number)
);

CREATE INDEX idx_pos_payments_transaction ON pos_payments(pos_transaction_id);
CREATE INDEX idx_pos_payments_method ON pos_payments(payment_method);
CREATE INDEX idx_pos_payments_deleted_at ON pos_payments(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE pos_payments IS 'POS payment details (supports split payment: multiple payment methods per transaction)';
COMMENT ON COLUMN pos_payments.card_number_masked IS 'Masked card number for security (e.g., ****1234)';


-- ============================================
-- MASTER: SERVICES
-- ============================================
CREATE TABLE services (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(200) NOT NULL,
    description TEXT,
	default_service_cost NUMERIC(15,2) NOT NULL CHECK (default_service_cost >= 0),
    default_service_price NUMERIC(15,2) NOT NULL CHECK (default_service_price >= 0),
    duration INTEGER CHECK (duration > 0),
	is_active BOOLEAN DEFAULT true,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_services_deleted_at ON services(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE services IS 'Master data for services offered';
COMMENT ON COLUMN services.default_service_cost IS 'Cost of service';
COMMENT ON COLUMN services.default_service_price IS 'Price of service';
COMMENT ON COLUMN services.duration IS 'Service duration in minutes';

-- ============================================
-- MASTER DATA: SERVICE COSTS
-- ============================================
CREATE TABLE service_costs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    service_id UUID NOT NULL REFERENCES services(id) ON DELETE CASCADE,
    cost_name VARCHAR(200) NOT NULL,
    amount NUMERIC(15,2) NOT NULL CHECK (amount >= 0),
    description TEXT,
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_service_costs_service ON service_costs(service_id);

COMMENT ON TABLE service_costs IS 'Additional manual costs for services (labor, overhead, etc)';

-- ============================================
-- JUNCTION TABLE: SERVICE INVENTORIES
-- ============================================
CREATE TABLE service_inventories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    service_id UUID NOT NULL REFERENCES services(id) ON DELETE CASCADE,
    inventory_item_id UUID NOT NULL REFERENCES inventory_items(id),
    quantity_needed NUMERIC(15,3) NOT NULL CHECK (quantity_needed > 0),
    
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    UNIQUE(service_id, inventory_item_id)
);

CREATE INDEX idx_service_inventory_service ON service_inventories(service_id);
CREATE INDEX idx_service_inventory_item ON service_inventories(inventory_item_id);

COMMENT ON TABLE service_inventories IS 'Junction table: items/materials needed for services';

-- ============================================
-- MASTER: SERVICE ORDERS (HEADER)
-- ============================================
CREATE TABLE service_orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Identification
    service_number VARCHAR(100) NOT NULL UNIQUE,
    service_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    
    -- Service Type Classification
    service_type service_type NOT NULL DEFAULT 'customer_repair',
    
    -- Service Request Source
    entry_method VARCHAR(20) CHECK (entry_method IN ('public_form','admin_entry')),
    form_submitted_by_user_id UUID REFERENCES user_profiles(id),
    
    -- Sales & Partner Attribution
    sales_channel_id UUID REFERENCES sales_channels(id),
    sales_partner_id UUID REFERENCES business_partners(id),
    payment_collector_id UUID REFERENCES business_partners(id),
    
    -- Rental Collaboration
    with_rental BOOLEAN DEFAULT false,
    rental_details_id UUID, -- REFERENCES rental_transactions(id) - future
    
    -- Drop Point & Location
    drop_point_id UUID REFERENCES business_partners(id),
    warehouse_id UUID NOT NULL REFERENCES warehouses(id),
    
    -- Service Location Type
    service_location_type service_location_type NOT NULL DEFAULT 'workshop',
    
    -- Customer & Machine
    customer_id UUID REFERENCES customers(id),
    customer_machine_id UUID REFERENCES customer_machines(id),
    machine_id UUID REFERENCES machine_catalog(id),
    
    -- Machine Condition & Accessories (JSONB)
    included_accessories JSONB,
    -- Structure: {"accessories": ["Portafilter", "Tamper"], "custom_notes": "..."}
    
    machine_defects TEXT,
    
    -- Problem Description
    problem_category_id UUID REFERENCES problem_categories(id),
    problem_description TEXT NOT NULL,
    customer_notes TEXT,
    
    -- Technician Assignment
    assigned_technician_id UUID REFERENCES employees(id),
    
    -- Onsite Service Details
    onsite_address TEXT,
    onsite_google_map_url TEXT,
    onsite_requested_date DATE,
    onsite_requested_time_slot VARCHAR(20),
    onsite_scheduled_date DATE,
    
    -- Status Workflow
    status service_order_status NOT NULL DEFAULT 'draft',
    
    -- Workflow Dates
    confirmed_date TIMESTAMPTZ,
    assignment_date TIMESTAMPTZ,
    scheduled_date DATE,
    actual_start_date TIMESTAMPTZ,
    actual_completed_date TIMESTAMPTZ,
    cancelled_date TIMESTAMPTZ,
    cancellation_reason TEXT,
    
    -- On Hold Tracking (JSONB for multiple sessions)
    is_onhold BOOLEAN DEFAULT false,
    onhold_sessions JSONB,
    -- Structure: {
    --   "sessions": [
    --     {
    --       "reason": "waiting_quotation_approval|waiting_sparepart",
    --       "start": "2025-01-15T10:00:00Z",
    --       "end": "2025-01-16T14:30:00Z",
    --       "duration_minutes": 1710,
    --       "quotation_id": "uuid",
    --       "part_name": "Heating Element",
    --       "notes": "..."
    --     }
    --   ]
    -- }
    
    -- Calculated On Hold Durations (in minutes)
    total_onhold_duration_minutes INTEGER DEFAULT 0,
    onhold_quotation_duration_minutes INTEGER DEFAULT 0,
    onhold_sparepart_duration_minutes INTEGER DEFAULT 0,
    
    -- Work Progress
    diagnosis TEXT,
    work_performed TEXT,
    recommendations TEXT,
    
    -- Quotation
    requires_quotation BOOLEAN DEFAULT false,
    quotation_id UUID, -- REFERENCES quotations(id) - future
    quotation_approved_date TIMESTAMPTZ,
    quotation_approved_by_user_id UUID REFERENCES user_profiles(id),
    quotation_override BOOLEAN DEFAULT false,
    quotation_override_by_user_id UUID REFERENCES employees(id),
    quotation_override_reason TEXT,
    
    -- Quality Check
    qc_passed BOOLEAN,
    qc_checked_at TIMESTAMPTZ,
    qc_checked_by_user_id UUID REFERENCES employees(id),
    qc_notes TEXT,
    
    -- Documentation (JSONB for photos/videos)
    condition_before JSONB,
    -- Structure: {"photos": ["url1","url2"], "videos": ["url3"]}
    
    condition_after JSONB,
    -- Structure: {"photos": ["url4","url5"], "videos": ["url6"]}
    
    -- Service Warranty (for this service)
    eligible_for_warranty BOOLEAN DEFAULT true,
    service_warranty_duration_days INTEGER DEFAULT 14,
    service_warranty_end_date DATE GENERATED ALWAYS AS (
        CASE 
            WHEN actual_completed_date IS NOT NULL AND eligible_for_warranty 
            THEN (actual_completed_date::DATE + service_warranty_duration_days)
            ELSE NULL
        END
    ) STORED,
    
    -- Warranty Claim Tracking
    is_warranty_claim BOOLEAN DEFAULT false,
    warranty_claim_id UUID REFERENCES warranty_claims(id),
    
    -- Internal Asset Reference (if service_type = 'internal_maintenance')
    internal_asset_id UUID, -- REFERENCES assets(id) - future
    
    -- Cost Summary - INTERNAL COSTS
    total_parts_cost NUMERIC(15,2) DEFAULT 0 CHECK (total_parts_cost >= 0),
    total_service_cost NUMERIC(15,2) DEFAULT 0 CHECK (total_service_cost >= 0),
    total_internal_cost NUMERIC(15,2) DEFAULT 0 CHECK (total_internal_cost >= 0),
    total_external_cost NUMERIC(15,2) DEFAULT 0 CHECK (total_external_cost >= 0),
    
    -- Cost Summary - BILLED AMOUNTS (to customer)
    total_parts_amount NUMERIC(15,2) DEFAULT 0 CHECK (total_parts_amount >= 0),
    total_service_amount NUMERIC(15,2) DEFAULT 0 CHECK (total_service_amount >= 0),
    total_internal_amount NUMERIC(15,2) DEFAULT 0 CHECK (total_internal_amount >= 0),
    total_external_amount NUMERIC(15,2) DEFAULT 0 CHECK (total_external_amount >= 0),
    
    -- Invoice Calculation
    subtotal NUMERIC(15,2) DEFAULT 0 CHECK (subtotal >= 0),
    shipping_cost NUMERIC(15,2) DEFAULT 0 CHECK (shipping_cost >= 0),
    tax_amount NUMERIC(15,2) DEFAULT 0 CHECK (tax_amount >= 0),
    discount_amount NUMERIC(15,2) DEFAULT 0 CHECK (discount_amount >= 0),
    total_amount NUMERIC(15,2) DEFAULT 0 CHECK (total_amount >= 0),
    
    -- Customer Billing
    invoice_id UUID, -- REFERENCES invoices(id) - future
    payment_status payment_status NOT NULL DEFAULT 'unpaid',
    paid_amount NUMERIC(15,2) DEFAULT 0 CHECK (paid_amount >= 0),
    payment_date TIMESTAMPTZ,
    
    -- Commission
    commission_amount NUMERIC(15,2) DEFAULT 0 CHECK (commission_amount >= 0),
    
    -- Internal Notes
    internal_notes TEXT,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    -- Constraints
    CONSTRAINT check_onsite_address CHECK (
        service_location_type = 'workshop' OR onsite_address IS NOT NULL
    ),
    CONSTRAINT check_warranty_claim_reference CHECK (
        NOT is_warranty_claim OR warranty_claim_id IS NOT NULL
    ),
    CONSTRAINT check_internal_asset_reference CHECK (
        service_type != 'internal_maintenance' OR internal_asset_id IS NOT NULL
    ),
    CONSTRAINT check_payment_not_exceed_total CHECK (
        paid_amount <= total_amount
    )
);

-- Indexes
CREATE INDEX idx_service_orders_deleted_at ON service_orders(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_service_orders_number ON service_orders(service_number);
CREATE INDEX idx_service_orders_date ON service_orders(service_date);
CREATE INDEX idx_service_orders_type ON service_orders(service_type);
CREATE INDEX idx_service_orders_status ON service_orders(status);
CREATE INDEX idx_service_orders_customer ON service_orders(customer_id);
CREATE INDEX idx_service_orders_machine ON service_orders(customer_machine_id);
CREATE INDEX idx_service_orders_technician ON service_orders(assigned_technician_id);
CREATE INDEX idx_service_orders_warehouse ON service_orders(warehouse_id);
CREATE INDEX idx_service_orders_sales_channel ON service_orders(sales_channel_id);
CREATE INDEX idx_service_orders_sales_partner ON service_orders(sales_partner_id);
CREATE INDEX idx_service_orders_payment_collector ON service_orders(payment_collector_id);
CREATE INDEX idx_service_orders_warranty_claim ON service_orders(warranty_claim_id);
CREATE INDEX idx_service_orders_location_type ON service_orders(service_location_type);
CREATE INDEX idx_service_orders_onhold ON service_orders(is_onhold) WHERE is_onhold = true;
CREATE INDEX idx_service_orders_payment_status ON service_orders(payment_status);

-- JSONB Indexes
CREATE INDEX idx_service_orders_accessories ON service_orders USING GIN (included_accessories);
CREATE INDEX idx_service_orders_onhold_sessions ON service_orders USING GIN (onhold_sessions);

-- Comments
COMMENT ON TABLE service_orders IS 'Service order headers - coffee machine repair and maintenance';
COMMENT ON COLUMN service_orders.service_type IS 'customer_repair|warranty_claim|internal_maintenance|goodwill|rework';
COMMENT ON COLUMN service_orders.included_accessories IS 'JSONB: {"accessories": ["Portafilter","Tamper"], "custom_notes": "..."}';
COMMENT ON COLUMN service_orders.onhold_sessions IS 'JSONB array tracking multiple onhold periods with reasons';
COMMENT ON COLUMN service_orders.condition_before IS 'JSONB: {"photos": ["url1","url2"], "videos": ["url3"]}';
COMMENT ON COLUMN service_orders.condition_after IS 'JSONB: {"photos": ["url4"], "videos": ["url5"]}';
COMMENT ON COLUMN service_orders.total_parts_cost IS 'Internal cost of parts used';
COMMENT ON COLUMN service_orders.total_parts_amount IS 'Amount billed to customer for parts';
COMMENT ON COLUMN service_orders.service_warranty_end_date IS 'Auto-calculated: completed_date + warranty_duration_days';

-- ============================================
-- DETAIL: SERVICE ORDER ITEMS (Parts/Spareparts)
-- ============================================
CREATE TABLE service_order_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    service_order_id UUID NOT NULL REFERENCES service_orders(id) ON DELETE CASCADE,
    line_number INTEGER NOT NULL,
    
    -- Item Reference
    inventory_item_id UUID NOT NULL REFERENCES inventory_items(id),
    
    -- Quantity
    quantity NUMERIC(15,3) NOT NULL CHECK (quantity > 0),
    
    -- Pricing
    unit_cost NUMERIC(15,2) NOT NULL CHECK (unit_cost >= 0),
    unit_price NUMERIC(15,2) NOT NULL CHECK (unit_price >= 0),
    
    -- Billing Control
    billed_to_customer BOOLEAN DEFAULT true,
    billing_percentage NUMERIC(5,2) DEFAULT 100 CHECK (
        billing_percentage >= 0 AND billing_percentage <= 100
    ),
    
    -- Cost Allocation
    cost_allocation VARCHAR(20) CHECK (cost_allocation IN (
        'customer',   -- Customer pays full
        'warranty',   -- Warranty coverage
        'internal',   -- Company absorbs (goodwill/rework)
        'vendor'      -- Vendor warranty
    )),
    
    -- Calculated Amounts
    subtotal_cost NUMERIC(15,2) GENERATED ALWAYS AS (
        quantity * unit_cost
    ) STORED,
    
    subtotal_price NUMERIC(15,2) GENERATED ALWAYS AS (
        quantity * unit_price
    ) STORED,
    
    customer_charge_amount NUMERIC(15,2) GENERATED ALWAYS AS (
        CASE 
            WHEN billed_to_customer THEN (quantity * unit_price * billing_percentage / 100)
            ELSE 0
        END
    ) STORED,
    
    internal_cost_amount NUMERIC(15,2) GENERATED ALWAYS AS (
        CASE 
            WHEN NOT billed_to_customer OR billing_percentage < 100 
            THEN quantity * unit_cost * (100 - COALESCE(billing_percentage, 0)) / 100
            ELSE 0
        END
    ) STORED,
    
    -- Notes
    notes TEXT,
    not_billed_reason TEXT,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    UNIQUE(service_order_id, line_number)
);

CREATE INDEX idx_service_order_items_so ON service_order_items(service_order_id);
CREATE INDEX idx_service_order_items_item ON service_order_items(inventory_item_id);
CREATE INDEX idx_service_order_items_deleted_at ON service_order_items(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_service_order_items_billed ON service_order_items(billed_to_customer);
CREATE INDEX idx_service_order_items_allocation ON service_order_items(cost_allocation);

COMMENT ON TABLE service_order_items IS 'Service order line items - parts and spareparts used';
COMMENT ON COLUMN service_order_items.billing_percentage IS 'Percentage billed to customer (0-100%). Warranty may cover 70%, customer pays 30%';
COMMENT ON COLUMN service_order_items.cost_allocation IS 'Accounting classification: customer|warranty|internal|vendor';
COMMENT ON COLUMN service_order_items.customer_charge_amount IS 'Auto: quantity × unit_price × billing_%';
COMMENT ON COLUMN service_order_items.internal_cost_amount IS 'Auto: cost absorbed by company (warranty/goodwill portion)';

-- ============================================
-- DETAIL: SERVICE ORDER SERVICES (Labor/Services)
-- ============================================
CREATE TABLE service_order_services (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    service_order_id UUID NOT NULL REFERENCES service_orders(id) ON DELETE CASCADE,
    line_number INTEGER NOT NULL,
    
    -- Service Reference
    service_id UUID REFERENCES services(id),
    service_name VARCHAR(200) NOT NULL,
    service_description TEXT,
    
    -- Technician Assignment
    technician_id UUID REFERENCES employees(id),
    
    -- Time Tracking
    estimated_hours NUMERIC(5,2),
    actual_hours NUMERIC(5,2),
    
    -- INTERNAL COST (for analysis)
    internal_cost_per_hour NUMERIC(15,2) NOT NULL CHECK (internal_cost_per_hour >= 0),
    total_internal_cost NUMERIC(15,2) GENERATED ALWAYS AS (
        COALESCE(actual_hours, estimated_hours, 0) * internal_cost_per_hour
    ) STORED,
    
    -- CUSTOMER PRICING (billable)
    customer_price_per_hour NUMERIC(15,2) NOT NULL CHECK (customer_price_per_hour >= 0),
    total_customer_price NUMERIC(15,2) GENERATED ALWAYS AS (
        COALESCE(actual_hours, estimated_hours, 0) * customer_price_per_hour
    ) STORED,
    
    -- TECHNICIAN PAYMENT (if applicable)
    technician_payment_type VARCHAR(30) CHECK (technician_payment_type IN (
        'included_in_salary',  -- Monthly salary, no separate payment
        'hourly_payment',      -- Pay per hour
        'incentive',           -- Additional incentive
        'commission'           -- Percentage based
    )),
    
    technician_payment_rate NUMERIC(15,2),
    technician_payment_amount NUMERIC(15,2),
    technician_payment_status VARCHAR(20) DEFAULT 'pending' CHECK (
        technician_payment_status IN ('pending','approved','paid','not_applicable')
    ),
    technician_paid_date DATE,
    
    -- Billing Control
    billed_to_customer BOOLEAN DEFAULT true,
    billing_percentage NUMERIC(5,2) DEFAULT 100 CHECK (
        billing_percentage >= 0 AND billing_percentage <= 100
    ),
    
    cost_allocation VARCHAR(20) CHECK (cost_allocation IN (
        'customer','warranty','internal','vendor'
    )),
    
    -- Calculated Customer Charge
    customer_charge_amount NUMERIC(15,2) GENERATED ALWAYS AS (
        CASE 
            WHEN billed_to_customer 
            THEN (COALESCE(actual_hours, estimated_hours, 0) * customer_price_per_hour * billing_percentage / 100)
            ELSE 0
        END
    ) STORED,
    
    internal_cost_absorbed NUMERIC(15,2) GENERATED ALWAYS AS (
        CASE 
            WHEN NOT billed_to_customer OR billing_percentage < 100
            THEN (COALESCE(actual_hours, estimated_hours, 0) * internal_cost_per_hour * (100 - COALESCE(billing_percentage, 0)) / 100)
            ELSE 0
        END
    ) STORED,
    
    -- Notes
    work_description TEXT,
    notes TEXT,
    not_billed_reason TEXT,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    UNIQUE(service_order_id, line_number)
);

CREATE INDEX idx_service_order_services_so ON service_order_services(service_order_id);
CREATE INDEX idx_service_order_services_service ON service_order_services(service_id);
CREATE INDEX idx_service_order_services_technician ON service_order_services(technician_id);
CREATE INDEX idx_service_order_services_payment ON service_order_services(technician_payment_status);
CREATE INDEX idx_service_order_services_deleted_at ON service_order_services(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE service_order_services IS 'Service order labor/service charges - dual-purpose cost tracking';
COMMENT ON COLUMN service_order_services.internal_cost_per_hour IS 'Internal cost for profit analysis (from employee_compensation)';
COMMENT ON COLUMN service_order_services.customer_price_per_hour IS 'Billable rate to customer';
COMMENT ON COLUMN service_order_services.technician_payment_amount IS 'Actual payment to technician (if not salaried)';
COMMENT ON COLUMN service_order_services.total_internal_cost IS 'Auto: hours × internal_cost_per_hour';
COMMENT ON COLUMN service_order_services.total_customer_price IS 'Auto: hours × customer_price_per_hour';

-- ============================================
-- DETAIL: SERVICE INTERNAL COST (Operational Costs)
-- ============================================
CREATE TABLE service_internal_costs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    service_order_id UUID NOT NULL REFERENCES service_orders(id) ON DELETE CASCADE,
    line_number INTEGER NOT NULL,
    
    -- Reference to catalog (nullable for ad-hoc)
    catalog_id UUID REFERENCES internal_cost_catalog(id),
    
    -- Cost Details
    cost_name VARCHAR(200) NOT NULL,
    cost_category VARCHAR(50) CHECK (cost_category IN (
        'transport','accommodation','installation','delivery',
        'consultation','training','other'
    )),
    
    -- Calculation
    calculation_method VARCHAR(20) CHECK (calculation_method IN (
        'fixed','percentage','per_distance','per_day','per_unit'
    )),
    quantity NUMERIC(10,2) DEFAULT 1,
    
    -- Pricing
    customer_charge_amount NUMERIC(15,2) NOT NULL CHECK (customer_charge_amount >= 0),
    employee_share_percentage NUMERIC(5,2) NOT NULL CHECK (
        employee_share_percentage >= 0 AND employee_share_percentage <= 100
    ),
    employee_share_amount NUMERIC(15,2) NOT NULL CHECK (employee_share_amount >= 0),
    company_retention_amount NUMERIC(15,2) GENERATED ALWAYS AS (
        customer_charge_amount - employee_share_amount
    ) STORED,
    
    -- Employee Assignment
    employee_id UUID REFERENCES employees(id),
    
    -- Payment Tracking
    employee_payment_status VARCHAR(20) DEFAULT 'pending' CHECK (
        employee_payment_status IN ('pending','approved','paid','rejected')
    ),
    employee_paid_date DATE,
    
    -- Notes
    notes TEXT,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    UNIQUE(service_order_id, line_number)
);

CREATE INDEX idx_service_internal_costs_so ON service_internal_costs(service_order_id);
CREATE INDEX idx_service_internal_costs_catalog ON service_internal_costs(catalog_id);
CREATE INDEX idx_service_internal_costs_employee ON service_internal_costs(employee_id);
CREATE INDEX idx_service_internal_costs_payment ON service_internal_costs(employee_payment_status);
CREATE INDEX idx_service_internal_costs_category ON service_internal_costs(cost_category);
CREATE INDEX idx_service_internal_costs_deleted_at ON service_internal_costs(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE service_internal_costs IS 'Internal operational costs (transport, installation, delivery)';
COMMENT ON COLUMN service_internal_costs.catalog_id IS 'Reference to catalog (NULL if ad-hoc entry)';
COMMENT ON COLUMN service_internal_costs.employee_share_amount IS 'Amount paid to employee who performed work';
COMMENT ON COLUMN service_internal_costs.company_retention_amount IS 'Auto: customer_charge - employee_share';

-- ============================================
-- DETAIL: SERVICE EXTERNAL COST (3rd Party Services)
-- ============================================
CREATE TABLE service_external_costs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    service_order_id UUID NOT NULL REFERENCES service_orders(id) ON DELETE CASCADE,
    line_number INTEGER NOT NULL,
    
    -- Reference to catalog (nullable for ad-hoc)
    catalog_id UUID REFERENCES external_service_catalog(id),
    
    -- Vendor
    supplier_id UUID NOT NULL REFERENCES suppliers(id),
    supplier_contact_id UUID REFERENCES supplier_contacts(id),
    
    -- Service Details
    service_name VARCHAR(200) NOT NULL,
    service_category VARCHAR(50) CHECK (service_category IN (
        'welding','machining','electrical','calibration',
        'coating','chemical_cleaning','certification','other'
    )),
    service_description TEXT,
    
    -- Quantity & Unit
    quantity NUMERIC(10,2) DEFAULT 1 CHECK (quantity > 0),
    unit_type VARCHAR(20) CHECK (unit_type IN (
        'per_job','per_hour','per_unit','per_kg','per_meter'
    )),
    
    -- Pricing
    vendor_unit_price NUMERIC(15,2) CHECK (vendor_unit_price >= 0),
    vendor_invoice_amount NUMERIC(15,2) NOT NULL CHECK (vendor_invoice_amount >= 0),
    
    markup_percentage NUMERIC(5,2) CHECK (markup_percentage >= 0 AND markup_percentage <= 100),
    markup_amount NUMERIC(15,2) CHECK (markup_amount >= 0),
    
    customer_charge_amount NUMERIC(15,2) NOT NULL CHECK (customer_charge_amount >= 0),
    
    -- Auto-calculated Profit
    profit_margin NUMERIC(15,2) GENERATED ALWAYS AS (
        customer_charge_amount - vendor_invoice_amount
    ) STORED,
    
    profit_percentage NUMERIC(5,2) GENERATED ALWAYS AS (
        CASE WHEN vendor_invoice_amount > 0 
        THEN ((customer_charge_amount - vendor_invoice_amount) / vendor_invoice_amount * 100)
        ELSE 0 END
    ) STORED,
    
    -- Vendor Invoice Tracking
    vendor_quotation_number VARCHAR(100),
    vendor_quotation_date DATE,
    vendor_invoice_number VARCHAR(100),
    vendor_invoice_date DATE,
    vendor_payment_terms VARCHAR(100),
    vendor_payment_due_date DATE,
    
    -- Payment Status
    vendor_payment_status VARCHAR(20) DEFAULT 'unpaid' CHECK (
        vendor_payment_status IN ('unpaid','partial','paid','cancelled')
    ),
    vendor_paid_amount NUMERIC(15,2) DEFAULT 0 CHECK (vendor_paid_amount >= 0),
    vendor_payment_date DATE,
    vendor_payment_reference VARCHAR(100),
    
    -- Quality & Certification
    requires_certificate BOOLEAN DEFAULT false,
    certificate_received BOOLEAN DEFAULT false,
    certificate_number VARCHAR(100),
    certificate_date DATE,
    certificate_expiry_date DATE,
    
    -- Lead Time Tracking
    requested_date DATE DEFAULT CURRENT_DATE,
    promised_delivery_date DATE,
    actual_delivery_date DATE,
    lead_time_days INTEGER GENERATED ALWAYS AS (
        CASE WHEN actual_delivery_date IS NOT NULL 
        THEN actual_delivery_date - requested_date
        ELSE NULL END
    ) STORED,
    
    -- Attachments (JSONB)
    attachments JSONB,
    -- Structure: {
    --   "quotation_url": "https://...",
    --   "invoice_url": "https://...",
    --   "certificate_url": "https://...",
    --   "photos": ["url1", "url2"]
    -- }
    
    -- Notes
    notes TEXT,
    internal_notes TEXT,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    UNIQUE(service_order_id, line_number),
    
    CONSTRAINT check_customer_charge_covers_vendor CHECK (
        customer_charge_amount >= vendor_invoice_amount
    ),
    CONSTRAINT check_payment_not_exceed_invoice CHECK (
        vendor_paid_amount <= vendor_invoice_amount
    )
);

CREATE INDEX idx_service_external_costs_so ON service_external_costs(service_order_id);
CREATE INDEX idx_service_external_costs_catalog ON service_external_costs(catalog_id);
CREATE INDEX idx_service_external_costs_supplier ON service_external_costs(supplier_id);
CREATE INDEX idx_service_external_costs_payment ON service_external_costs(vendor_payment_status);
CREATE INDEX idx_service_external_costs_certificate ON service_external_costs(requires_certificate, certificate_received);
CREATE INDEX idx_service_external_costs_category ON service_external_costs(service_category);
CREATE INDEX idx_service_external_costs_deleted_at ON service_external_costs(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_service_external_costs_attachments ON service_external_costs USING GIN (attachments);

COMMENT ON TABLE service_external_costs IS 'External service costs from third-party vendors';
COMMENT ON COLUMN service_external_costs.catalog_id IS 'Reference to catalog (NULL if ad-hoc service)';
COMMENT ON COLUMN service_external_costs.profit_margin IS 'Auto: customer_charge - vendor_invoice';
COMMENT ON COLUMN service_external_costs.lead_time_days IS 'Auto: actual_delivery - requested_date';
COMMENT ON COLUMN service_external_costs.attachments IS 'JSONB with URLs for documents';

-- ============================================
-- MASTER: PROBLEM CATEGORIES
-- ============================================
CREATE TABLE problem_categories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(50) NOT NULL UNIQUE,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    parent_category_id UUID REFERENCES problem_categories(id),
    
    -- Display
    display_order INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    CONSTRAINT check_no_self_reference CHECK (id != parent_category_id)
);

CREATE INDEX idx_problem_categories_deleted_at ON problem_categories(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_problem_categories_parent ON problem_categories(parent_category_id);
CREATE INDEX idx_problem_categories_active ON problem_categories(is_active) WHERE is_active = true;
CREATE INDEX idx_problem_categories_code ON problem_categories(code);

COMMENT ON TABLE problem_categories IS 'Hierarchical categories for machine problems';

-- Seed Data
INSERT INTO problem_categories (code, name, description, display_order) VALUES
('NO_POWER', 'No Power / Won''t Turn On', 'Machine tidak menyala atau tidak ada daya', 1),
('LEAK', 'Water/Steam Leak', 'Kebocoran air atau steam', 2),
('NO_PRESSURE', 'No Pressure / Low Pressure', 'Tekanan tidak ada atau lemah', 3),
('TEMP_ISSUE', 'Temperature Issue', 'Masalah suhu (terlalu panas/dingin)', 4),
('GRINDER_ISSUE', 'Grinder Problem', 'Masalah pada grinder', 5),
('NOISE', 'Unusual Noise', 'Suara tidak normal', 6),
('DISPLAY_ERROR', 'Display Error', 'Error pada layar/display', 7),
('FLOW_ISSUE', 'Flow Issue', 'Masalah aliran air/kopi', 8),
('CLEANING_NEEDED', 'Cleaning / Maintenance', 'Butuh pembersihan atau maintenance rutin', 9),
('OTHER', 'Other Issues', 'Masalah lainnya', 99);

-- ============================================
-- MASTER: INTERNAL COST CATALOG
-- ============================================
CREATE TABLE internal_cost_catalog (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(50) UNIQUE NOT NULL,
    name VARCHAR(200) NOT NULL,
    
    -- Classification
    cost_category VARCHAR(50) CHECK (cost_category IN (
        'transport',      -- Transport/travel fee
        'accommodation',  -- Lodging
        'installation',   -- Machine installation
        'delivery',       -- Machine delivery
        'consultation',   -- Consultation/survey
        'training',       -- Customer training
        'other'
    )),
    
    -- Applicable to
    applies_to_service_location VARCHAR(20) CHECK (
        applies_to_service_location IN ('onsite','workshop','both')
    ),
    
    -- Default Pricing
    default_customer_charge NUMERIC(15,2) CHECK (default_customer_charge >= 0),
    default_employee_share_percentage NUMERIC(5,2) CHECK (
        default_employee_share_percentage >= 0 AND 
        default_employee_share_percentage <= 100
    ),
    
    -- Calculation Method
    calculation_method VARCHAR(20) CHECK (calculation_method IN (
        'fixed',          -- Fixed amount
        'percentage',     -- % of total SO
        'per_distance',   -- Per KM
        'per_day',        -- Per day
        'per_unit'        -- Per unit/machine
    )),
    
    -- Variable Pricing (optional)
    price_per_unit NUMERIC(15,2),
    min_charge NUMERIC(15,2),
    max_charge NUMERIC(15,2),
    
    -- Status
    is_active BOOLEAN DEFAULT true,
    
    -- Notes
    description TEXT,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

CREATE INDEX idx_internal_cost_catalog_category ON internal_cost_catalog(cost_category);
CREATE INDEX idx_internal_cost_catalog_active ON internal_cost_catalog(is_active) WHERE is_active = true;
CREATE INDEX idx_internal_cost_catalog_code ON internal_cost_catalog(code);
CREATE INDEX idx_internal_cost_catalog_deleted_at ON internal_cost_catalog(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE internal_cost_catalog IS 'Master catalog for internal operational costs';
COMMENT ON COLUMN internal_cost_catalog.default_employee_share_percentage IS 'Default % for employee (e.g., 80% for technician transport)';

-- Seed Data
INSERT INTO internal_cost_catalog (
    code, name, cost_category, applies_to_service_location,
    default_customer_charge, default_employee_share_percentage,
    calculation_method, description
) VALUES
-- Onsite costs
(
    'ONSITE_TRANSPORT', 
    'Transport Fee - Onsite Service', 
    'transport', 
    'onsite',
    100000,
    80,
    'fixed',
    'Transport fee untuk teknisi visit customer site'
),
(
    'ONSITE_ACCOMMODATION', 
    'Accommodation Fee', 
    'accommodation', 
    'onsite',
    200000,
    50,
    'per_day',
    'Biaya menginap teknisi (luar kota)'
),
(
    'INSTALLATION_FEE', 
    'Installation/Setup Fee', 
    'installation', 
    'both',
    300000,
    67,
    'per_unit',
    'Biaya pasang dan setup mesin di lokasi customer'
),
-- Workshop/delivery costs
(
    'DELIVERY_FEE', 
    'Machine Delivery Fee', 
    'delivery', 
    'workshop',
    50000,
    30,
    'fixed',
    'Biaya antar mesin yang sudah selesai diperbaiki'
),
(
    'DELIVERY_DISTANCE', 
    'Delivery Fee - Per KM', 
    'delivery', 
    'workshop',
    5000,
    40,
    'per_distance',
    'Biaya delivery berdasarkan jarak (Rp/KM)'
),
-- Consultation
(
    'CONSULTATION_FEE', 
    'Pre-Service Consultation', 
    'consultation', 
    'both',
    150000,
    70,
    'fixed',
    'Survey/konsultasi sebelum service'
),
-- Training
(
    'TRAINING_FEE', 
    'Customer Training', 
    'training', 
    'both',
    500000,
    60,
    'per_day',
    'Training operasional mesin untuk customer'
);

-- ============================================
-- MASTER: EXTERNAL SERVICE CATALOG
-- ============================================
CREATE TABLE external_service_catalog (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(50) UNIQUE NOT NULL,
    name VARCHAR(200) NOT NULL,
    
    -- Classification
    service_category VARCHAR(50) CHECK (service_category IN (
        'welding',           -- Welding
        'machining',         -- Machining/turning
        'electrical',        -- Electrical repair
        'calibration',       -- Calibration
        'coating',           -- Coating/painting
        'chemical_cleaning', -- Chemical cleaning
        'certification',     -- Certification/testing
        'other'
    )),
    
    -- Default Supplier (nullable)
    default_supplier_id UUID REFERENCES suppliers(id),
    
    -- Pricing Guidance
    estimated_cost_min NUMERIC(15,2) CHECK (estimated_cost_min >= 0),
    estimated_cost_max NUMERIC(15,2) CHECK (estimated_cost_max >= 0),
    default_markup_percentage NUMERIC(5,2) DEFAULT 20 CHECK (
        default_markup_percentage >= 0 AND default_markup_percentage <= 100
    ),
    
    -- Unit Type
    unit_type VARCHAR(20) CHECK (unit_type IN (
        'per_job','per_hour','per_unit','per_kg','per_meter'
    )),
    
    -- Lead Time Guidance
    estimated_lead_time_days INTEGER,
    
    -- Quality Requirements
    requires_certificate BOOLEAN DEFAULT false,
    certificate_type VARCHAR(100),
    
    -- Status
    is_active BOOLEAN DEFAULT true,
    
    -- Notes
    description TEXT,
    standard_specifications TEXT,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    CONSTRAINT check_cost_range CHECK (
        estimated_cost_min IS NULL OR 
        estimated_cost_max IS NULL OR 
        estimated_cost_max >= estimated_cost_min
    )
);

CREATE INDEX idx_external_service_catalog_category ON external_service_catalog(service_category);
CREATE INDEX idx_external_service_catalog_supplier ON external_service_catalog(default_supplier_id);
CREATE INDEX idx_external_service_catalog_active ON external_service_catalog(is_active) WHERE is_active = true;
CREATE INDEX idx_external_service_catalog_code ON external_service_catalog(code);
CREATE INDEX idx_external_service_catalog_deleted_at ON external_service_catalog(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE external_service_catalog IS 'Catalog of common external services with pricing guidance';
COMMENT ON COLUMN external_service_catalog.default_supplier_id IS 'Preferred vendor (can be changed per transaction)';
COMMENT ON COLUMN external_service_catalog.default_markup_percentage IS 'Standard markup % for profit';

-- Seed Data
INSERT INTO external_service_catalog (
    code, name, service_category, 
    estimated_cost_min, estimated_cost_max,
    default_markup_percentage, unit_type,
    estimated_lead_time_days, requires_certificate,
    description
) VALUES
(
    'EXT_WELDING_PIPE',
    'Pipe Welding Service',
    'welding',
    200000,
    500000,
    25,
    'per_job',
    1,
    false,
    'Pengelasan pipa boiler, heat exchanger, atau komponen lainnya'
),
(
    'EXT_CALIBRATION_PRESSURE',
    'Pressure Gauge Calibration',
    'calibration',
    150000,
    300000,
    20,
    'per_unit',
    3,
    true,
    'Kalibrasi pressure gauge dengan sertifikat'
),
(
    'EXT_ELECTRICAL_REPAIR',
    'Electrical System Repair',
    'electrical',
    100000,
    400000,
    30,
    'per_hour',
    1,
    false,
    'Perbaikan sistem kelistrikan mesin'
),
(
    'EXT_MACHINING_CUSTOM',
    'Custom Machining/Turning',
    'machining',
    300000,
    1000000,
    20,
    'per_job',
    5,
    false,
    'Bubut/machining komponen custom'
),
(
    'EXT_CHEMICAL_CLEANING',
    'Chemical Descaling/Cleaning',
    'chemical_cleaning',
    250000,
    600000,
    25,
    'per_unit',
    1,
    false,
    'Deep cleaning dengan chemical khusus (descaling, degreasing)'
),
(
    'EXT_COATING_PAINT',
    'Industrial Coating/Painting',
    'coating',
    200000,
    800000,
    20,
    'per_unit',
    3,
    false,
    'Coating/painting komponen mesin'
),
(
    'EXT_MATERIAL_TEST',
    'Material Testing & Certification',
    'certification',
    500000,
    2000000,
    15,
    'per_job',
    7,
    true,
    'Testing material dan penerbitan sertifikat (hardness test, tensile test, etc)'
);

-- ============================================
-- CONFIG: EMPLOYEE COMPENSATION
-- ============================================
CREATE TABLE employee_compensation (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    employee_id UUID NOT NULL REFERENCES employees(id),
    
    -- Compensation Type
    compensation_type VARCHAR(20) CHECK (compensation_type IN (
        'monthly_salary',    -- Fixed monthly
        'hourly_rate',       -- Per hour
        'daily_rate',        -- Per day
        'hybrid',            -- Salary + incentive
        'commission'         -- % of revenue
    )),
    
    -- Fixed Salary
    monthly_salary NUMERIC(15,2) CHECK (monthly_salary >= 0),
    
    -- Variable Rates
    hourly_rate NUMERIC(15,2) CHECK (hourly_rate >= 0),
    daily_rate NUMERIC(15,2) CHECK (daily_rate >= 0),
    
    -- Incentive (for hybrid)
    incentive_rate_per_hour NUMERIC(15,2) CHECK (incentive_rate_per_hour >= 0),
    incentive_rate_per_job NUMERIC(15,2) CHECK (incentive_rate_per_job >= 0),
    
    -- Commission (for commission-based)
    commission_percentage NUMERIC(5,2) CHECK (
        commission_percentage >= 0 AND commission_percentage <= 100
    ),
    
    -- Internal Cost Rate (for costing analysis)
    internal_cost_per_hour NUMERIC(15,2) NOT NULL CHECK (internal_cost_per_hour >= 0),
    
    -- Effective Period
    effective_from DATE NOT NULL DEFAULT CURRENT_DATE,
    effective_until DATE,
    
    -- Status
    is_active BOOLEAN DEFAULT true,
    
    -- Notes
    notes TEXT,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    CONSTRAINT check_effective_dates CHECK (
        effective_until IS NULL OR effective_until > effective_from
    )
);

CREATE INDEX idx_employee_compensation_employee ON employee_compensation(employee_id);
CREATE INDEX idx_employee_compensation_active ON employee_compensation(is_active, effective_from, effective_until);
CREATE INDEX idx_employee_compensation_type ON employee_compensation(compensation_type);
CREATE INDEX idx_employee_compensation_deleted_at ON employee_compensation(deleted_at) WHERE deleted_at IS NULL;

COMMENT ON TABLE employee_compensation IS 'Employee compensation configuration - supports multiple payment models';
COMMENT ON COLUMN employee_compensation.internal_cost_per_hour IS 'Hourly cost for internal costing (regardless of payment model)';
COMMENT ON COLUMN employee_compensation.compensation_type IS 'monthly_salary|hourly_rate|daily_rate|hybrid|commission';

-- ============================================
-- USAGE NOTES & EXAMPLES
-- ============================================

/*
=== SERVICE ORDER WORKFLOW SUMMARY ===

1. CREATE SERVICE ORDER
   - Entry: public_form or admin_entry
   - Assign: customer, machine, problem
   - Location: workshop or onsite
   - Status: draft

2. CONFIRM & ASSIGN
   - Assign technician
   - Schedule date
   - Status: confirmed → assigned

3. DIAGNOSTIC
   - Technician inspect
   - Identify parts needed
   - Estimate labor hours
   - Status: diagnostic

4. QUOTATION (if needed)
   - Generate quotation if > threshold
   - Customer approve
   - Status: diagnostic → in_progress

5. REPAIR
   - Add parts (service_order_items)
   - Add labor (service_order_services)
   - Add internal costs (service_internal_costs)
   - Add external costs (service_external_costs)
   - Status: in_progress

6. ON HOLD (if needed)
   - Waiting quotation approval
   - Waiting sparepart delivery
   - Track sessions in JSONB
   - Status: on_hold

7. COMPLETE
   - Quality check
   - Update condition_after
   - Calculate totals
   - Status: completed

8. INVOICE
   - Generate customer invoice
   - Status: invoiced

9. PAYMENT
   - Receive payment
   - Status: paid

=== COST CALCULATION FLOW ===

Parts Cost:
  SUM(service_order_items.subtotal_cost) → total_parts_cost
  SUM(service_order_items.customer_charge_amount) → total_parts_amount

Service Cost:
  SUM(service_order_services.total_internal_cost) → total_service_cost
  SUM(service_order_services.customer_charge_amount) → total_service_amount

Internal Cost:
  SUM(service_internal_costs.customer_charge_amount) → total_internal_amount

External Cost:
  SUM(service_external_costs.vendor_invoice_amount) → total_external_cost
  SUM(service_external_costs.customer_charge_amount) → total_external_amount

Invoice:
  subtotal = total_parts_amount + total_service_amount + 
             total_internal_amount + total_external_amount
  total_amount = subtotal + shipping_cost + tax_amount - discount_amount

Profit:
  total_amount - shipping_cost - tax_amount - 
  (total_parts_cost + total_service_cost + total_external_cost) - 
  commission_amount

=== JSONB FIELD EXAMPLES ===

included_accessories:
{
  "accessories": ["Portafilter Single Spout", "Tamper", "Water Tank"],
  "custom_notes": "Tutup hopper retak"
}

condition_before:
{
  "photos": [
    "https://storage.com/service/SO-001/before-1.jpg",
    "https://storage.com/service/SO-001/before-2.jpg"
  ],
  "videos": ["https://storage.com/service/SO-001/before-demo.mp4"]
}

onhold_sessions:
{
  "sessions": [
    {
      "reason": "waiting_quotation_approval",
      "start": "2025-01-15T10:00:00Z",
      "end": "2025-01-16T14:30:00Z",
      "duration_minutes": 1710,
      "quotation_id": "uuid-xxx",
      "notes": "Waiting customer approve Rp 2.5M quotation"
    },
    {
      "reason": "waiting_sparepart",
      "start": "2025-01-17T09:00:00Z",
      "end": null,
      "duration_minutes": null,
      "part_name": "Heating Element",
      "supplier": "PT Sparepart Indonesia",
      "notes": "Out of stock, waiting PO delivery"
    }
  ]
}

*/

-- ============================================
-- TRANSACTION DATA: WARRANTY CLAIMS
-- ============================================

CREATE TABLE warranty_claims (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    claim_number VARCHAR(100) NOT NULL UNIQUE,
    
    -- Reference
    customer_machine_id UUID NOT NULL REFERENCES customer_machines(id),
    original_service_id UUID NOT NULL REFERENCES service_orders(id),
    claim_service_id UUID REFERENCES service_orders(id),
    
    -- Claim Info
    claim_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    claim_reason TEXT NOT NULL,
    warranty_type VARCHAR(20) CHECK (warranty_type IN ('machine','service')),
    
    -- Validation
    is_within_warranty_period BOOLEAN NOT NULL,
    warranty_period_end_date DATE,
    days_since_original_service INTEGER,
    
    -- Coverage
    coverage_percentage NUMERIC(5,2) DEFAULT 100 CHECK (coverage_percentage >= 0 AND coverage_percentage <= 100),
    customer_charge_percentage NUMERIC(5,2) DEFAULT 0 CHECK (customer_charge_percentage >= 0 AND customer_charge_percentage <= 100),
    
    -- Status & Approval
    status warranty_claim_status NOT NULL DEFAULT 'pending',
    approved_by_user_id UUID REFERENCES employees(id),
    approved_date TIMESTAMPTZ,
    rejection_reason TEXT,
    override_reason TEXT,
    
    -- Notes
    notes TEXT,
    attachments JSONB, -- {"photos": ["url1","url2"], "videos": ["url3"]}
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    CONSTRAINT check_different_services CHECK (
        original_service_id != claim_service_id OR claim_service_id IS NULL
    ),
    CONSTRAINT check_coverage_total CHECK (
        coverage_percentage + customer_charge_percentage = 100
    )
);

CREATE INDEX idx_warranty_claims_deleted_at ON warranty_claims(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_warranty_claims_number ON warranty_claims(claim_number);
CREATE INDEX idx_warranty_claims_machine ON warranty_claims(customer_machine_id);
CREATE INDEX idx_warranty_claims_original ON warranty_claims(original_service_id);
CREATE INDEX idx_warranty_claims_claim ON warranty_claims(claim_service_id);
CREATE INDEX idx_warranty_claims_status ON warranty_claims(status);
CREATE INDEX idx_warranty_claims_date ON warranty_claims(claim_date);

COMMENT ON TABLE warranty_claims IS 'Warranty claim tracking for machine warranty and service warranty';
COMMENT ON COLUMN warranty_claims.warranty_type IS 'machine: warranty from purchase | service: 14-day warranty after repair';
COMMENT ON COLUMN warranty_claims.coverage_percentage IS 'Percentage covered by warranty (100% = free, 50% = half price)';
COMMENT ON COLUMN warranty_claims.customer_charge_percentage IS 'Percentage customer must pay (auto: 100 - coverage)';
COMMENT ON COLUMN warranty_claims.override_reason IS 'Reason for approving out-of-warranty claim (goodwill, VIP customer)';
```

---
/*
## **📊 Business Logic: Warranty System**

### **Scenario 1: Machine Warranty (dari pembelian mesin)**
```
Customer beli mesin → warranty 1 tahun
Bulan ke-6: mesin rusak → claim warranty mesin
Coverage: 100% (free repair, customer bayar 0%)
```

### **Scenario 2: Service Warranty (14 hari setelah repair)**
```
Service completed → warranty 14 hari
Hari ke-10: problem sama muncul lagi → claim warranty service
Coverage: 100% (free re-repair untuk masalah yang sama)
Hari ke-20: claim → out of warranty → rejected atau goodwill 50%
```

### **Scenario 3: Goodwill/Override**
```
Warranty expired, tapi VIP customer → manager approve
Coverage: 50% (customer bayar setengah harga)
*/

-- ============================================
-- TABLE: RENTAL_SCHEMES
-- ============================================
-- Master data untuk skema rental equipment
-- Mendefinisikan jenis rental: free_with_limit, daily, package
-- ============================================

-- ============================================
-- ENUM: Scheme Types (jika belum ada)
-- ============================================
-- CREATE TYPE scheme_types AS ENUM ('free_with_limit','daily','package');

-- ============================================
-- TABLE DEFINITION
-- ============================================
CREATE TABLE rental_schemes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Scheme Info
    scheme_code VARCHAR(50) NOT NULL UNIQUE,
    scheme_name VARCHAR(200) NOT NULL,
    scheme_type scheme_types NOT NULL DEFAULT 'daily',
    
    -- Duration & Pricing
    duration_days INTEGER CHECK (duration_days > 0),
    rental_fee NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (rental_fee >= 0),
    penalty_per_day NUMERIC(15,2) DEFAULT 0 CHECK (penalty_per_day >= 0),
    
    -- Terms & Conditions
    deposit_required BOOLEAN DEFAULT false,
    deposit_amount NUMERIC(15,2) DEFAULT 0 CHECK (deposit_amount >= 0),
    min_rental_days INTEGER DEFAULT 1 CHECK (min_rental_days > 0),
    max_rental_days INTEGER CHECK (max_rental_days IS NULL OR max_rental_days >= min_rental_days),
    
    -- Free with Limit Specific
    free_rental_limit INTEGER, -- Jumlah hari gratis untuk scheme 'free_with_limit'
    applies_with_purchase_min NUMERIC(15,2), -- Minimal pembelian untuk dapat free rental
    
    -- Description
    description TEXT,
    terms_and_conditions TEXT,
    
    -- Status
    is_active BOOLEAN NOT NULL DEFAULT true,
    display_order INTEGER DEFAULT 0,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    -- Constraints
    CONSTRAINT check_free_scheme_fields CHECK (
        (scheme_type != 'free_with_limit') OR 
        (scheme_type = 'free_with_limit' AND free_rental_limit IS NOT NULL AND rental_fee = 0)
    ),
    CONSTRAINT check_package_duration CHECK (
        (scheme_type != 'package') OR 
        (scheme_type = 'package' AND duration_days IS NOT NULL)
    )
);

-- ============================================
-- INDEXES
-- ============================================
CREATE INDEX idx_rental_schemes_deleted_at ON rental_schemes(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_rental_schemes_active ON rental_schemes(is_active) WHERE deleted_at IS NULL;
CREATE INDEX idx_rental_schemes_type ON rental_schemes(scheme_type) WHERE deleted_at IS NULL;
CREATE INDEX idx_rental_schemes_code ON rental_schemes(scheme_code) WHERE deleted_at IS NULL;
CREATE INDEX idx_rental_schemes_display_order ON rental_schemes(display_order);

-- ============================================
-- COMMENTS
-- ============================================
COMMENT ON TABLE rental_schemes IS 'Master data for equipment rental schemes (free_with_limit, daily, package)';
COMMENT ON COLUMN rental_schemes.scheme_code IS 'Unique code for system reference (FREE_3D, DAILY, WEEKLY, MONTHLY)';
COMMENT ON COLUMN rental_schemes.scheme_type IS 'free_with_limit: gratis dengan batasan | daily: harian | package: paket (mingguan/bulanan)';
COMMENT ON COLUMN rental_schemes.duration_days IS 'Duration for package schemes (7/14/30 days), NULL for daily';
COMMENT ON COLUMN rental_schemes.rental_fee IS 'Rental fee per day (for daily) or per package (for package), 0 for free_with_limit';
COMMENT ON COLUMN rental_schemes.penalty_per_day IS 'Penalty charge per day for late return';
COMMENT ON COLUMN rental_schemes.free_rental_limit IS 'Number of free days for free_with_limit scheme';
COMMENT ON COLUMN rental_schemes.applies_with_purchase_min IS 'Minimum purchase amount to qualify for free rental';

-- ============================================
-- TRIGGER: Update updated_at timestamp
-- ============================================
CREATE OR REPLACE FUNCTION update_rental_schemes_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_rental_schemes_timestamp
BEFORE UPDATE ON rental_schemes
FOR EACH ROW
EXECUTE FUNCTION update_rental_schemes_timestamp();

-- ============================================
-- FUNCTION: Validate Scheme Type Fields
-- ============================================
CREATE OR REPLACE FUNCTION validate_rental_scheme_fields()
RETURNS TRIGGER AS $$
BEGIN
    -- Validate free_with_limit scheme
    IF NEW.scheme_type = 'free_with_limit' THEN
        IF NEW.free_rental_limit IS NULL THEN
            RAISE EXCEPTION 'free_rental_limit is required for free_with_limit scheme type';
        END IF;
        IF NEW.rental_fee != 0 THEN
            RAISE EXCEPTION 'rental_fee must be 0 for free_with_limit scheme type';
        END IF;
    END IF;
    
    -- Validate package scheme
    IF NEW.scheme_type = 'package' THEN
        IF NEW.duration_days IS NULL THEN
            RAISE EXCEPTION 'duration_days is required for package scheme type';
        END IF;
    END IF;
    
    -- Validate daily scheme
    IF NEW.scheme_type = 'daily' THEN
        IF NEW.duration_days IS NOT NULL THEN
            NEW.duration_days = NULL; -- Force NULL for daily
        END IF;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_validate_rental_scheme_fields
BEFORE INSERT OR UPDATE ON rental_schemes
FOR EACH ROW
EXECUTE FUNCTION validate_rental_scheme_fields();

-- ============================================
-- VIEW: Active Rental Schemes
-- ============================================
CREATE OR REPLACE VIEW v_rental_schemes_active AS
SELECT 
    id,
    scheme_code,
    scheme_name,
    scheme_type,
    duration_days,
    rental_fee,
    penalty_per_day,
    deposit_required,
    deposit_amount,
    min_rental_days,
    max_rental_days,
    free_rental_limit,
    applies_with_purchase_min,
    description,
    terms_and_conditions,
    display_order,
    
    -- Computed fields
    CASE scheme_type
        WHEN 'free_with_limit' THEN 'Gratis ' || free_rental_limit || ' Hari'
        WHEN 'daily' THEN 'Rp ' || TO_CHAR(rental_fee, 'FM999,999,999') || '/hari'
        WHEN 'package' THEN 'Rp ' || TO_CHAR(rental_fee, 'FM999,999,999') || ' (' || duration_days || ' hari)'
    END AS pricing_display,
    
    CASE 
        WHEN scheme_type = 'free_with_limit' AND applies_with_purchase_min > 0 
        THEN 'Min. pembelian: Rp ' || TO_CHAR(applies_with_purchase_min, 'FM999,999,999')
        ELSE NULL
    END AS purchase_requirement_display
    
FROM rental_schemes
WHERE deleted_at IS NULL
AND is_active = true
ORDER BY display_order, scheme_name;

COMMENT ON VIEW v_rental_schemes_active IS 'Active rental schemes with formatted pricing display';

-- ============================================
-- VIEW: Rental Schemes Summary
-- ============================================
CREATE OR REPLACE VIEW v_rental_schemes_summary AS
SELECT 
    rs.id,
    rs.scheme_code,
    rs.scheme_name,
    rs.scheme_type,
    rs.rental_fee,
    rs.duration_days,
    rs.is_active,
    
    -- Usage statistics (count rentals using this scheme)
    COUNT(rt.id) AS total_rentals,
    COUNT(rt.id) FILTER (WHERE rt.status = 'active') AS active_rentals,
    COUNT(rt.id) FILTER (WHERE rt.status = 'completed') AS completed_rentals,
    SUM(rt.total_amount) AS total_revenue,
    
    -- Average metrics
    AVG(rt.actual_duration_days) AS avg_rental_duration_days,
    AVG(rt.overdue_days) FILTER (WHERE rt.overdue_days > 0) AS avg_overdue_days
    
FROM rental_schemes rs
LEFT JOIN rental_transactions rt ON rs.id = rt.rental_scheme_id 
    AND rt.deleted_at IS NULL
WHERE rs.deleted_at IS NULL
GROUP BY rs.id, rs.scheme_code, rs.scheme_name, rs.scheme_type, 
         rs.rental_fee, rs.duration_days, rs.is_active
ORDER BY rs.display_order, rs.scheme_name;

COMMENT ON VIEW v_rental_schemes_summary IS 'Rental schemes with usage statistics and revenue metrics';

-- ============================================
-- SEED DATA
-- ============================================
INSERT INTO rental_schemes (
    scheme_code, 
    scheme_name, 
    scheme_type, 
    duration_days,
    rental_fee,
    penalty_per_day,
    deposit_required,
    deposit_amount,
    free_rental_limit,
    applies_with_purchase_min,
    description,
    display_order
) VALUES
-- Free with Limit Schemes
(
    'FREE_3D',
    'Gratis 3 Hari',
    'free_with_limit',
    NULL,
    0,
    50000,
    true,
    500000,
    3,
    5000000,
    'Rental gratis 3 hari untuk pembelian minimal Rp 5.000.000',
    1
),
(
    'FREE_7D',
    'Gratis 7 Hari',
    'free_with_limit',
    NULL,
    0,
    50000,
    true,
    500000,
    7,
    10000000,
    'Rental gratis 7 hari untuk pembelian minimal Rp 10.000.000',
    2
),

-- Daily Schemes
(
    'DAILY',
    'Harian',
    'daily',
    NULL,
    100000,
    50000,
    true,
    500000,
    NULL,
    NULL,
    'Rental harian Rp 100.000/hari',
    3
),

-- Package Schemes
(
    'WEEKLY',
    'Paket Mingguan',
    'package',
    7,
    600000,
    50000,
    true,
    500000,
    NULL,
    NULL,
    'Paket rental 7 hari dengan harga Rp 600.000 (hemat Rp 100.000)',
    4
),
(
    'BIWEEKLY',
    'Paket 2 Minggu',
    'package',
    14,
    1100000,
    50000,
    true,
    500000,
    NULL,
    NULL,
    'Paket rental 14 hari dengan harga Rp 1.100.000 (hemat Rp 300.000)',
    5
),
(
    'MONTHLY',
    'Paket Bulanan',
    'package',
    30,
    2000000,
    50000,
    true,
    500000,
    NULL,
    NULL,
    'Paket rental 30 hari dengan harga Rp 2.000.000 (hemat Rp 1.000.000)',
    6
);

-- ============================================
-- USAGE EXAMPLES
-- ============================================

/*
=== QUERY EXAMPLES ===

1. LIST ACTIVE SCHEMES:
   SELECT * FROM v_rental_schemes_active;

2. SCHEME WITH USAGE STATISTICS:
   SELECT * FROM v_rental_schemes_summary
   WHERE scheme_code = 'DAILY';

3. GET SCHEME FOR TRANSACTION:
   SELECT * FROM rental_schemes
   WHERE scheme_code = 'WEEKLY'
   AND is_active = true
   AND deleted_at IS NULL;

4. CALCULATE RENTAL FEE:
   -- For daily scheme
   SELECT rental_fee * 5 AS total_fee -- 5 days
   FROM rental_schemes
   WHERE scheme_code = 'DAILY';
   
   -- For package scheme
   SELECT rental_fee AS total_fee
   FROM rental_schemes
   WHERE scheme_code = 'MONTHLY';

5. CHECK ELIGIBILITY FOR FREE RENTAL:
   SELECT 
       scheme_name,
       free_rental_limit,
       applies_with_purchase_min
   FROM rental_schemes
   WHERE scheme_type = 'free_with_limit'
   AND applies_with_purchase_min <= 8000000 -- Purchase amount
   AND is_active = true
   ORDER BY free_rental_limit DESC
   LIMIT 1;

6. INSERT NEW SCHEME:
   INSERT INTO rental_schemes (
       scheme_code,
       scheme_name,
       scheme_type,
       duration_days,
       rental_fee,
       penalty_per_day,
       deposit_required,
       deposit_amount,
       description
   ) VALUES (
       'QUARTERLY',
       'Paket 3 Bulan',
       'package',
       90,
       5000000,
       50000,
       true,
       1000000,
       'Paket rental 3 bulan dengan harga spesial'
   );

7. UPDATE SCHEME PRICING:
   UPDATE rental_schemes
   SET rental_fee = 110000,
       penalty_per_day = 55000
   WHERE scheme_code = 'DAILY';

8. DEACTIVATE SCHEME:
   UPDATE rental_schemes
   SET is_active = false
   WHERE scheme_code = 'OLD_SCHEME';

9. GET POPULAR SCHEMES:
   SELECT * FROM v_rental_schemes_summary
   WHERE total_rentals > 0
   ORDER BY total_rentals DESC
   LIMIT 5;

10. REVENUE BY SCHEME TYPE:
    SELECT 
        scheme_type,
        COUNT(*) AS scheme_count,
        SUM(total_revenue) AS total_revenue,
        AVG(total_revenue) AS avg_revenue_per_scheme
    FROM v_rental_schemes_summary
    GROUP BY scheme_type
    ORDER BY total_revenue DESC;

*/

-- ============================================
-- TABLE: RENTAL_EQUIPMENT_PACKAGES
-- ============================================
-- Master data untuk paket equipment rental
-- Bundle/package dari beberapa equipment yang disewakan bersama
-- ============================================

-- ============================================
-- TABLE DEFINITION
-- ============================================
CREATE TABLE rental_equipment_packages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Package Info
    package_code VARCHAR(50) NOT NULL UNIQUE,
    package_name VARCHAR(200) NOT NULL,
    package_description TEXT,
    
    -- Scheme Association
    rental_scheme_id UUID NOT NULL REFERENCES rental_schemes(id),
    
    -- Pricing
    package_price NUMERIC(15,2) NOT NULL CHECK (package_price >= 0),
    individual_price_sum NUMERIC(15,2), -- Total harga jika rental individual (for comparison)
    discount_percentage NUMERIC(5,2), -- Discount dari individual price
    
    -- Package Limits
    max_active_rentals INTEGER DEFAULT 10 CHECK (max_active_rentals > 0),
    current_active_rentals INTEGER DEFAULT 0 CHECK (current_active_rentals >= 0),
    
    -- Availability
    is_available BOOLEAN DEFAULT true,
    available_from_date DATE,
    available_until_date DATE,
    
    -- Terms
    requires_deposit BOOLEAN DEFAULT true,
    deposit_amount NUMERIC(15,2) DEFAULT 0 CHECK (deposit_amount >= 0),
    terms_and_conditions TEXT,
    
    -- Marketing
    featured BOOLEAN DEFAULT false,
    display_order INTEGER DEFAULT 0,
    package_image_url TEXT,
    
    -- Metadata
    tags JSONB, -- {"tags": ["popular", "beginner-friendly", "complete-setup"]}
    specifications JSONB, -- {"total_items": 5, "power_requirement": "220V", "setup_time": "30 minutes"}
    
    -- Status
    is_active BOOLEAN NOT NULL DEFAULT true,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    -- Constraints
    CONSTRAINT check_availability_dates CHECK (
        available_until_date IS NULL OR 
        available_from_date IS NULL OR
        available_until_date >= available_from_date
    ),
    CONSTRAINT check_active_rentals CHECK (current_active_rentals <= max_active_rentals)
);

-- ============================================
-- INDEXES
-- ============================================
CREATE INDEX idx_rental_equipment_packages_deleted_at ON rental_equipment_packages(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_rental_equipment_packages_active ON rental_equipment_packages(is_active) WHERE deleted_at IS NULL;
CREATE INDEX idx_rental_equipment_packages_available ON rental_equipment_packages(is_available) WHERE deleted_at IS NULL;
CREATE INDEX idx_rental_equipment_packages_scheme ON rental_equipment_packages(rental_scheme_id);
CREATE INDEX idx_rental_equipment_packages_code ON rental_equipment_packages(package_code) WHERE deleted_at IS NULL;
CREATE INDEX idx_rental_equipment_packages_featured ON rental_equipment_packages(featured) WHERE featured = true;
CREATE INDEX idx_rental_equipment_packages_display_order ON rental_equipment_packages(display_order);

-- JSONB Indexes
CREATE INDEX idx_rental_equipment_packages_tags ON rental_equipment_packages USING GIN (tags);
CREATE INDEX idx_rental_equipment_packages_specs ON rental_equipment_packages USING GIN (specifications);

-- ============================================
-- COMMENTS
-- ============================================
COMMENT ON TABLE rental_equipment_packages IS 'Master data for equipment rental packages (bundled equipment sets)';
COMMENT ON COLUMN rental_equipment_packages.package_code IS 'Unique code for system reference (PKG-ESPRESSO-BASIC, PKG-GRINDER-PRO)';
COMMENT ON COLUMN rental_equipment_packages.individual_price_sum IS 'Sum of individual rental prices (for discount calculation)';
COMMENT ON COLUMN rental_equipment_packages.discount_percentage IS 'Package discount vs individual rental';
COMMENT ON COLUMN rental_equipment_packages.max_active_rentals IS 'Maximum simultaneous active rentals allowed';
COMMENT ON COLUMN rental_equipment_packages.current_active_rentals IS 'Current number of active rentals (auto-updated)';
COMMENT ON COLUMN rental_equipment_packages.featured IS 'Display as featured package in UI';

-- ============================================
-- TRIGGER: Update updated_at timestamp
-- ============================================
CREATE OR REPLACE FUNCTION update_rental_equipment_packages_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_rental_equipment_packages_timestamp
BEFORE UPDATE ON rental_equipment_packages
FOR EACH ROW
EXECUTE FUNCTION update_rental_equipment_packages_timestamp();

-- ============================================
-- TRIGGER: Calculate Discount Percentage
-- ============================================
CREATE OR REPLACE FUNCTION calculate_package_discount()
RETURNS TRIGGER AS $$
BEGIN
    -- Calculate discount percentage if individual_price_sum is provided
    IF NEW.individual_price_sum IS NOT NULL AND NEW.individual_price_sum > 0 THEN
        NEW.discount_percentage = ROUND(
            ((NEW.individual_price_sum - NEW.package_price) / NEW.individual_price_sum * 100)::NUMERIC, 
            2
        );
    ELSE
        NEW.discount_percentage = 0;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_calculate_package_discount
BEFORE INSERT OR UPDATE OF package_price, individual_price_sum ON rental_equipment_packages
FOR EACH ROW
EXECUTE FUNCTION calculate_package_discount();

-- ============================================
-- TRIGGER: Update Current Active Rentals Count
-- ============================================
CREATE OR REPLACE FUNCTION update_package_active_rentals_on_transaction()
RETURNS TRIGGER AS $$
DECLARE
    v_old_status rental_status;
    v_new_status rental_status;
BEGIN
    -- Handle INSERT
    IF TG_OP = 'INSERT' THEN
        IF NEW.rental_package_id IS NOT NULL AND NEW.status = 'active' THEN
            UPDATE rental_equipment_packages
            SET current_active_rentals = current_active_rentals + 1
            WHERE id = NEW.rental_package_id;
        END IF;
        RETURN NEW;
    END IF;
    
    -- Handle UPDATE
    IF TG_OP = 'UPDATE' THEN
        v_old_status = OLD.status;
        v_new_status = NEW.status;
        
        -- Status changed from non-active to active
        IF v_old_status != 'active' AND v_new_status = 'active' AND NEW.rental_package_id IS NOT NULL THEN
            UPDATE rental_equipment_packages
            SET current_active_rentals = current_active_rentals + 1
            WHERE id = NEW.rental_package_id;
        END IF;
        
        -- Status changed from active to non-active
        IF v_old_status = 'active' AND v_new_status != 'active' AND NEW.rental_package_id IS NOT NULL THEN
            UPDATE rental_equipment_packages
            SET current_active_rentals = GREATEST(current_active_rentals - 1, 0)
            WHERE id = NEW.rental_package_id;
        END IF;
        
        RETURN NEW;
    END IF;
    
    -- Handle DELETE
    IF TG_OP = 'DELETE' THEN
        IF OLD.rental_package_id IS NOT NULL AND OLD.status = 'active' THEN
            UPDATE rental_equipment_packages
            SET current_active_rentals = GREATEST(current_active_rentals - 1, 0)
            WHERE id = OLD.rental_package_id;
        END IF;
        RETURN OLD;
    END IF;
    
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_package_active_rentals
AFTER INSERT OR UPDATE OF status, rental_package_id OR DELETE ON rental_transactions
FOR EACH ROW
WHEN (
    (TG_OP = 'INSERT' AND NEW.rental_type = 'package') OR
    (TG_OP = 'UPDATE' AND NEW.rental_type = 'package') OR
    (TG_OP = 'DELETE' AND OLD.rental_type = 'package')
)
EXECUTE FUNCTION update_package_active_rentals_on_transaction();

-- ============================================
-- FUNCTION: Check Package Availability
-- ============================================
CREATE OR REPLACE FUNCTION check_package_availability(
    p_package_id UUID,
    p_rental_date DATE DEFAULT CURRENT_DATE
)
RETURNS TABLE (
    is_available BOOLEAN,
    reason TEXT,
    available_slots INTEGER
) AS $$
DECLARE
    v_package rental_equipment_packages%ROWTYPE;
BEGIN
    SELECT * INTO v_package
    FROM rental_equipment_packages
    WHERE id = p_package_id
    AND deleted_at IS NULL;
    
    IF NOT FOUND THEN
        RETURN QUERY SELECT false, 'Package not found', 0;
        RETURN;
    END IF;
    
    -- Check if active
    IF NOT v_package.is_active THEN
        RETURN QUERY SELECT false, 'Package is not active', 0;
        RETURN;
    END IF;
    
    -- Check if available
    IF NOT v_package.is_available THEN
        RETURN QUERY SELECT false, 'Package is not available for rental', 0;
        RETURN;
    END IF;
    
    -- Check date range
    IF v_package.available_from_date IS NOT NULL AND p_rental_date < v_package.available_from_date THEN
        RETURN QUERY SELECT false, 'Package not yet available (starts ' || v_package.available_from_date || ')', 0;
        RETURN;
    END IF;
    
    IF v_package.available_until_date IS NOT NULL AND p_rental_date > v_package.available_until_date THEN
        RETURN QUERY SELECT false, 'Package no longer available (ended ' || v_package.available_until_date || ')', 0;
        RETURN;
    END IF;
    
    -- Check capacity
    IF v_package.current_active_rentals >= v_package.max_active_rentals THEN
        RETURN QUERY SELECT false, 'Package fully booked (max capacity reached)', 0;
        RETURN;
    END IF;
    
    -- Available
    RETURN QUERY SELECT 
        true, 
        'Package available for rental', 
        (v_package.max_active_rentals - v_package.current_active_rentals);
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION check_package_availability(UUID, DATE) IS 'Check if package is available for rental on given date';

-- ============================================
-- VIEW: Available Rental Packages
-- ============================================
CREATE OR REPLACE VIEW v_rental_packages_available AS
SELECT 
    rep.id,
    rep.package_code,
    rep.package_name,
    rep.package_description,
    rep.package_price,
    rep.individual_price_sum,
    rep.discount_percentage,
    
    -- Scheme Info
    rs.scheme_code,
    rs.scheme_name,
    rs.scheme_type,
    rs.duration_days,
    rs.deposit_required AS scheme_deposit_required,
    
    -- Package Deposit
    rep.requires_deposit,
    rep.deposit_amount,
    
    -- Availability
    rep.max_active_rentals,
    rep.current_active_rentals,
    (rep.max_active_rentals - rep.current_active_rentals) AS available_slots,
    CASE 
        WHEN rep.current_active_rentals >= rep.max_active_rentals THEN false
        ELSE true
    END AS has_available_slots,
    
    rep.available_from_date,
    rep.available_until_date,
    
    -- Items Count
    (SELECT COUNT(*) 
     FROM rental_equipment_package_items repi 
     WHERE repi.rental_equipment_package_id = rep.id 
     AND repi.deleted_at IS NULL) AS total_items,
    
    -- Marketing
    rep.featured,
    rep.package_image_url,
    rep.tags,
    rep.specifications,
    rep.display_order,
    
    -- Computed
    CASE 
        WHEN rep.discount_percentage > 0 
        THEN 'Hemat ' || ROUND(rep.discount_percentage) || '%'
        ELSE NULL
    END AS discount_label,
    
    CASE 
        WHEN rep.individual_price_sum IS NOT NULL 
        THEN (rep.individual_price_sum - rep.package_price)
        ELSE 0
    END AS savings_amount
    
FROM rental_equipment_packages rep
JOIN rental_schemes rs ON rep.rental_scheme_id = rs.id
WHERE rep.deleted_at IS NULL
AND rep.is_active = true
AND rep.is_available = true
AND rs.deleted_at IS NULL
AND rs.is_active = true
AND (rep.available_from_date IS NULL OR rep.available_from_date <= CURRENT_DATE)
AND (rep.available_until_date IS NULL OR rep.available_until_date >= CURRENT_DATE)
ORDER BY rep.featured DESC, rep.display_order, rep.package_name;

COMMENT ON VIEW v_rental_packages_available IS 'Available rental packages with scheme info and availability status';

-- ============================================
-- VIEW: Rental Package Details
-- ============================================
CREATE OR REPLACE VIEW v_rental_package_details AS
SELECT 
    rep.id AS package_id,
    rep.package_code,
    rep.package_name,
    rep.package_description,
    rep.package_price,
    rep.individual_price_sum,
    rep.discount_percentage,
    
    -- Scheme
    rs.scheme_name,
    rs.scheme_type,
    rs.duration_days,
    rs.rental_fee AS scheme_base_fee,
    
    -- Items in Package
    repi.id AS item_id,
    a.asset_code,
    a.asset_name,
    mc.name AS machine_category,
    a.serial_number,
    a.condition AS asset_condition,
    repi.quantity,
    repi.individual_rental_price,
    repi.notes AS item_notes,
    
    -- Deposit
    rep.requires_deposit,
    rep.deposit_amount,
    
    -- Availability
    rep.current_active_rentals,
    rep.max_active_rentals,
    (rep.max_active_rentals - rep.current_active_rentals) AS available_slots
    
FROM rental_equipment_packages rep
JOIN rental_schemes rs ON rep.rental_scheme_id = rs.id
LEFT JOIN rental_equipment_package_items repi ON rep.id = repi.rental_equipment_package_id 
    AND repi.deleted_at IS NULL
LEFT JOIN assets a ON repi.asset_id = a.id
LEFT JOIN machine_catalog mc_ref ON a.machine_catalog_id = mc_ref.id
LEFT JOIN machine_categories mc ON mc_ref.category_id = mc.id
WHERE rep.deleted_at IS NULL
ORDER BY rep.package_name, repi.line_number;

COMMENT ON VIEW v_rental_package_details IS 'Complete package details with all included items';

-- ============================================
-- VIEW: Package Performance Summary
-- ============================================
CREATE OR REPLACE VIEW v_rental_package_performance AS
SELECT 
    rep.id,
    rep.package_code,
    rep.package_name,
    rep.package_price,
    rep.is_active,
    rep.is_available,
    
    -- Rental Statistics
    COUNT(rt.id) AS total_rentals,
    COUNT(rt.id) FILTER (WHERE rt.status = 'active') AS active_rentals,
    COUNT(rt.id) FILTER (WHERE rt.status = 'completed') AS completed_rentals,
    COUNT(rt.id) FILTER (WHERE rt.status = 'cancelled') AS cancelled_rentals,
    
    -- Revenue
    SUM(rt.base_rental_fee) AS total_base_revenue,
    SUM(rt.penalty_charges) AS total_penalty_revenue,
    SUM(rt.damage_charges) AS total_damage_revenue,
    SUM(rt.total_amount) AS total_revenue,
    
    -- Averages
    AVG(rt.actual_duration_days) AS avg_rental_duration,
    AVG(rt.overdue_days) FILTER (WHERE rt.overdue_days > 0) AS avg_overdue_days,
    AVG(rt.total_amount) AS avg_revenue_per_rental,
    
    -- Performance Metrics
    ROUND(
        COUNT(rt.id) FILTER (WHERE rt.status = 'completed')::NUMERIC / 
        NULLIF(COUNT(rt.id) FILTER (WHERE rt.status IN ('completed', 'cancelled')), 0) * 100,
        2
    ) AS completion_rate_percentage,
    
    ROUND(
        COUNT(rt.id) FILTER (WHERE rt.overdue_days > 0)::NUMERIC / 
        NULLIF(COUNT(rt.id) FILTER (WHERE rt.status != 'draft'), 0) * 100,
        2
    ) AS overdue_rate_percentage,
    
    -- Date Range
    MIN(rt.rental_date) AS first_rental_date,
    MAX(rt.rental_date) AS last_rental_date
    
FROM rental_equipment_packages rep
LEFT JOIN rental_transactions rt ON rep.id = rt.rental_package_id 
    AND rt.deleted_at IS NULL
    AND rt.rental_type = 'package'
WHERE rep.deleted_at IS NULL
GROUP BY rep.id, rep.package_code, rep.package_name, rep.package_price, 
         rep.is_active, rep.is_available
ORDER BY total_rentals DESC, total_revenue DESC;

COMMENT ON VIEW v_rental_package_performance IS 'Package performance metrics and rental statistics';

-- ============================================
-- SEED DATA
-- ============================================
INSERT INTO rental_equipment_packages (
    package_code,
    package_name,
    package_description,
    rental_scheme_id,
    package_price,
    individual_price_sum,
    requires_deposit,
    deposit_amount,
    max_active_rentals,
    featured,
    display_order,
    tags,
    specifications
) VALUES
(
    'PKG-ESPRESSO-BASIC',
    'Paket Espresso Pemula',
    'Paket lengkap untuk memulai bisnis espresso - mesin espresso 1 group + grinder basic',
    (SELECT id FROM rental_schemes WHERE scheme_code = 'MONTHLY' LIMIT 1),
    1800000,
    2400000,
    true,
    1000000,
    5,
    true,
    1,
    '{"tags": ["popular", "beginner-friendly", "complete-setup"]}'::JSONB,
    '{"total_items": 2, "power_requirement": "220V", "setup_time": "30 minutes"}'::JSONB
),
(
    'PKG-ESPRESSO-PRO',
    'Paket Espresso Professional',
    'Paket untuk cafe profesional - mesin espresso 2 group + grinder professional + water filtration',
    (SELECT id FROM rental_schemes WHERE scheme_code = 'MONTHLY' LIMIT 1),
    3500000,
    4500000,
    true,
    2000000,
    3,
    true,
    2,
    '{"tags": ["professional", "high-capacity", "complete-setup"]}'::JSONB,
    '{"total_items": 3, "power_requirement": "220V 3-phase", "setup_time": "60 minutes"}'::JSONB
),
(
    'PKG-GRINDER-DUAL',
    'Paket Double Grinder',
    'Paket 2 grinder untuk kebutuhan espresso dan brew',
    (SELECT id FROM rental_schemes WHERE scheme_code = 'WEEKLY' LIMIT 1),
    500000,
    700000,
    true,
    500000,
    8,
    false,
    3,
    '{"tags": ["flexibility", "versatile"]}'::JSONB,
    '{"total_items": 2, "power_requirement": "220V"}'::JSONB
);

-- ============================================
-- USAGE EXAMPLES
-- ============================================

/*
=== QUERY EXAMPLES ===

1. LIST AVAILABLE PACKAGES:
   SELECT * FROM v_rental_packages_available
   ORDER BY featured DESC, discount_percentage DESC;

2. CHECK PACKAGE AVAILABILITY:
   SELECT * FROM check_package_availability(
       'package-uuid',
       '2025-02-01'
   );

3. GET PACKAGE DETAILS WITH ITEMS:
   SELECT * FROM v_rental_package_details
   WHERE package_code = 'PKG-ESPRESSO-BASIC';

4. PACKAGE PERFORMANCE REPORT:
   SELECT * FROM v_rental_package_performance
   WHERE total_rentals > 0
   ORDER BY total_revenue DESC;

5. FEATURED PACKAGES:
   SELECT * FROM v_rental_packages_available
   WHERE featured = true
   ORDER BY display_order;

6. PACKAGES WITH AVAILABLE SLOTS:
   SELECT * FROM v_rental_packages_available
   WHERE has_available_slots = true
   AND available_slots > 0;

7. INSERT NEW PACKAGE:
   INSERT INTO rental_equipment_packages (
       package_code,
       package_name,
       package_description,
       rental_scheme_id,
       package_price,
       individual_price_sum,
       requires_deposit,
       deposit_amount,
       max_active_rentals
   ) VALUES (
       'PKG-CUSTOM-001',
       'Custom Package',
       'Custom rental package',
       (SELECT id FROM rental_schemes WHERE scheme_code = 'WEEKLY'),
       800000,
       1000000,
       true,
       500000,
       5
   );

8. UPDATE PACKAGE PRICING:
   UPDATE rental_equipment_packages
   SET package_price = 1900000,
       individual_price_sum = 2500000
   WHERE package_code = 'PKG-ESPRESSO-BASIC';
   -- discount_percentage will be calculated automatically

9. PACKAGES BY SAVINGS:
   SELECT 
       package_name,
       package_price,
       individual_price_sum,
       discount_percentage,
       savings_amount
   FROM v_rental_packages_available
   WHERE savings_amount > 0
   ORDER BY savings_amount DESC;

10. DEACTIVATE PACKAGE:
    UPDATE rental_equipment_packages
    SET is_available = false
    WHERE package_code = 'PKG-OLD-001';

*/

-- ============================================
-- TABLE: RENTAL_DAMAGE_CHARGES
-- ============================================
-- Master data untuk biaya kerusakan rental equipment
-- Template biaya untuk berbagai jenis kerusakan
-- ============================================

-- ============================================
-- ENUM: Damage Types (jika belum ada)
-- ============================================
CREATE TYPE damage_type_enum AS ENUM (
    'minor_damage',     -- Kerusakan ringan (goresan, lecet)
    'major_damage',     -- Kerusakan berat (komponen rusak)
    'total_loss',       -- Rusak total (tidak bisa diperbaiki)
    'lost'              -- Hilang
);

-- ============================================
-- TABLE DEFINITION
-- ============================================
CREATE TABLE rental_damage_charges (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Damage Info
    damage_code VARCHAR(50) NOT NULL UNIQUE,
    damage_type damage_type_enum NOT NULL,
    damage_name VARCHAR(200) NOT NULL,
    damage_description TEXT,
    
    -- Pricing
    charge_amount NUMERIC(15,2) NOT NULL CHECK (charge_amount >= 0),
    repair_cost_estimate NUMERIC(15,2) CHECK (repair_cost_estimate >= 0),
    
    -- Calculation Method
    calculation_method VARCHAR(20) NOT NULL DEFAULT 'fixed' CHECK (calculation_method IN (
        'fixed',            -- Fixed amount
        'percentage',       -- Percentage of asset value
        'actual_cost'       -- Based on actual repair cost
    )),
    percentage_value NUMERIC(5,2) CHECK (
        calculation_method != 'percentage' OR 
        (percentage_value IS NOT NULL AND percentage_value > 0 AND percentage_value <= 100)
    ),
    
    -- Asset Category Specific (optional)
    machine_category_id UUID REFERENCES machine_categories(id),
    applies_to_all_categories BOOLEAN DEFAULT true,
    
    -- Severity & Impact
    severity_level INTEGER DEFAULT 1 CHECK (severity_level >= 1 AND severity_level <= 5),
    affects_functionality BOOLEAN DEFAULT false,
    repair_required BOOLEAN DEFAULT true,
    replacement_required BOOLEAN DEFAULT false,
    
    -- Insurance & Liability
    covered_by_insurance BOOLEAN DEFAULT false,
    insurance_deductible NUMERIC(15,2) DEFAULT 0,
    customer_liability_percentage NUMERIC(5,2) DEFAULT 100 CHECK (
        customer_liability_percentage >= 0 AND customer_liability_percentage <= 100
    ),
    
    -- Guidelines
    assessment_guidelines TEXT,
    repair_guidelines TEXT,
    photo_requirements JSONB, -- {"required_angles": ["front", "damage_area", "serial_number"]}
    
    -- Status
    is_active BOOLEAN NOT NULL DEFAULT true,
    display_order INTEGER DEFAULT 0,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ
);

-- ============================================
-- INDEXES
-- ============================================
CREATE INDEX idx_rental_damage_charges_deleted_at ON rental_damage_charges(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_rental_damage_charges_active ON rental_damage_charges(is_active) WHERE deleted_at IS NULL;
CREATE INDEX idx_rental_damage_charges_type ON rental_damage_charges(damage_type);
CREATE INDEX idx_rental_damage_charges_code ON rental_damage_charges(damage_code) WHERE deleted_at IS NULL;
CREATE INDEX idx_rental_damage_charges_severity ON rental_damage_charges(severity_level);
CREATE INDEX idx_rental_damage_charges_category ON rental_damage_charges(machine_category_id);

-- JSONB Index
CREATE INDEX idx_rental_damage_charges_photo_req ON rental_damage_charges USING GIN (photo_requirements);

-- ============================================
-- COMMENTS
-- ============================================
COMMENT ON TABLE rental_damage_charges IS 'Master data for rental equipment damage charges';
COMMENT ON COLUMN rental_damage_charges.damage_code IS 'Unique code for system reference (DMG-SCRATCH, DMG-BROKEN-PORTAFILTER)';
COMMENT ON COLUMN rental_damage_charges.damage_type IS 'minor_damage | major_damage | total_loss | lost';
COMMENT ON COLUMN rental_damage_charges.calculation_method IS 'fixed: fixed amount | percentage: % of asset value | actual_cost: based on repair invoice';
COMMENT ON COLUMN rental_damage_charges.severity_level IS '1=Minor, 2=Moderate, 3=Significant, 4=Major, 5=Critical';
COMMENT ON COLUMN rental_damage_charges.customer_liability_percentage IS 'Percentage of charge customer must pay (100% = full liability)';
COMMENT ON COLUMN rental_damage_charges.applies_to_all_categories IS 'If false, only applies to specified machine_category_id';

-- ============================================
-- TRIGGER: Update updated_at timestamp
-- ============================================
CREATE OR REPLACE FUNCTION update_rental_damage_charges_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_rental_damage_charges_timestamp
BEFORE UPDATE ON rental_damage_charges
FOR EACH ROW
EXECUTE FUNCTION update_rental_damage_charges_timestamp();

-- ============================================
-- TRIGGER: Validate Calculation Method Fields
-- ============================================
CREATE OR REPLACE FUNCTION validate_damage_charge_calculation()
RETURNS TRIGGER AS $$
BEGIN
    -- Validate percentage method
    IF NEW.calculation_method = 'percentage' THEN
        IF NEW.percentage_value IS NULL THEN
            RAISE EXCEPTION 'percentage_value is required for percentage calculation method';
        END IF;
        IF NEW.percentage_value <= 0 OR NEW.percentage_value > 100 THEN
            RAISE EXCEPTION 'percentage_value must be between 0 and 100';
        END IF;
    END IF;
    
    -- Validate fixed method
    IF NEW.calculation_method = 'fixed' THEN
        IF NEW.charge_amount = 0 THEN
            RAISE EXCEPTION 'charge_amount must be greater than 0 for fixed calculation method';
        END IF;
    END IF;
    
    -- Validate category specificity
    IF NOT NEW.applies_to_all_categories AND NEW.machine_category_id IS NULL THEN
        RAISE EXCEPTION 'machine_category_id is required when applies_to_all_categories is false';
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_validate_damage_charge_calculation
BEFORE INSERT OR UPDATE ON rental_damage_charges
FOR EACH ROW
EXECUTE FUNCTION validate_damage_charge_calculation();

-- ============================================
-- FUNCTION: Calculate Damage Charge Amount
-- ============================================
CREATE OR REPLACE FUNCTION calculate_damage_charge_amount(
    p_damage_charge_id UUID,
    p_asset_value NUMERIC DEFAULT NULL,
    p_actual_repair_cost NUMERIC DEFAULT NULL
)
RETURNS NUMERIC AS $$
DECLARE
    v_charge rental_damage_charges%ROWTYPE;
    v_calculated_amount NUMERIC;
    v_customer_amount NUMERIC;
BEGIN
    SELECT * INTO v_charge
    FROM rental_damage_charges
    WHERE id = p_damage_charge_id
    AND deleted_at IS NULL;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Damage charge not found';
    END IF;
    
    -- Calculate based on method
    CASE v_charge.calculation_method
        WHEN 'fixed' THEN
            v_calculated_amount := v_charge.charge_amount;
            
        WHEN 'percentage' THEN
            IF p_asset_value IS NULL THEN
                RAISE EXCEPTION 'Asset value is required for percentage calculation';
            END IF;
            v_calculated_amount := p_asset_value * (v_charge.percentage_value / 100);
            
        WHEN 'actual_cost' THEN
            IF p_actual_repair_cost IS NULL THEN
                -- Use estimate if actual not provided
                v_calculated_amount := COALESCE(v_charge.repair_cost_estimate, v_charge.charge_amount);
            ELSE
                v_calculated_amount := p_actual_repair_cost;
            END IF;
            
        ELSE
            v_calculated_amount := v_charge.charge_amount;
    END CASE;
    
    -- Apply insurance deductible if covered
    IF v_charge.covered_by_insurance THEN
        v_calculated_amount := GREATEST(v_calculated_amount - v_charge.insurance_deductible, 0);
    END IF;
    
    -- Apply customer liability percentage
    v_customer_amount := v_calculated_amount * (v_charge.customer_liability_percentage / 100);
    
    RETURN ROUND(v_customer_amount, 2);
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION calculate_damage_charge_amount(UUID, NUMERIC, NUMERIC) IS 'Calculate damage charge amount based on method (fixed/percentage/actual_cost)';

-- ============================================
-- FUNCTION: Get Applicable Damage Charges
-- ============================================
CREATE OR REPLACE FUNCTION get_applicable_damage_charges(
    p_machine_category_id UUID DEFAULT NULL
)
RETURNS TABLE (
    id UUID,
    damage_code VARCHAR,
    damage_type damage_type_enum,
    damage_name VARCHAR,
    charge_amount NUMERIC,
    calculation_method VARCHAR,
    severity_level INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        rdc.id,
        rdc.damage_code,
        rdc.damage_type,
        rdc.damage_name,
        rdc.charge_amount,
        rdc.calculation_method,
        rdc.severity_level
    FROM rental_damage_charges rdc
    WHERE rdc.deleted_at IS NULL
    AND rdc.is_active = true
    AND (
        rdc.applies_to_all_categories = true OR
        (p_machine_category_id IS NOT NULL AND rdc.machine_category_id = p_machine_category_id)
    )
    ORDER BY rdc.damage_type, rdc.severity_level, rdc.display_order;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION get_applicable_damage_charges(UUID) IS 'Get damage charges applicable to specific machine category';

-- ============================================
-- VIEW: Active Damage Charges
-- ============================================
CREATE OR REPLACE VIEW v_rental_damage_charges_active AS
SELECT 
    id,
    damage_code,
    damage_type,
    damage_name,
    damage_description,
    charge_amount,
    repair_cost_estimate,
    calculation_method,
    percentage_value,
    
    -- Category
    mc.name AS machine_category_name,
    applies_to_all_categories,
    
    -- Severity
    severity_level,
    CASE severity_level
        WHEN 1 THEN 'Minor'
        WHEN 2 THEN 'Moderate'
        WHEN 3 THEN 'Significant'
        WHEN 4 THEN 'Major'
        WHEN 5 THEN 'Critical'
    END AS severity_label,
    
    -- Impact
    affects_functionality,
    repair_required,
    replacement_required,
    
    -- Insurance
    covered_by_insurance,
    insurance_deductible,
    customer_liability_percentage,
    
    -- Calculated fields
    CASE 
        WHEN covered_by_insurance THEN 
            GREATEST(charge_amount - insurance_deductible, 0) * (customer_liability_percentage / 100)
        ELSE 
            charge_amount * (customer_liability_percentage / 100)
    END AS customer_charge_amount,
    
    CASE calculation_method
        WHEN 'fixed' THEN 'Rp ' || TO_CHAR(charge_amount, 'FM999,999,999')
        WHEN 'percentage' THEN percentage_value || '% dari nilai asset'
        WHEN 'actual_cost' THEN 'Sesuai biaya perbaikan aktual'
    END AS charge_display,
    
    -- Guidelines
    assessment_guidelines,
    repair_guidelines,
    photo_requirements,
    
    display_order
    
FROM rental_damage_charges
LEFT JOIN machine_categories mc ON rental_damage_charges.machine_category_id = mc.id
WHERE deleted_at IS NULL
AND is_active = true
ORDER BY damage_type, severity_level, display_order;

COMMENT ON VIEW v_rental_damage_charges_active IS 'Active damage charges with formatted display and calculated amounts';

-- ============================================
-- VIEW: Damage Charges by Category
-- ============================================
CREATE OR REPLACE VIEW v_damage_charges_by_category AS
SELECT 
    COALESCE(mc.id, '00000000-0000-0000-0000-000000000000'::UUID) AS category_id,
    COALESCE(mc.name, 'All Categories') AS category_name,
    
    COUNT(*) AS total_charges,
    COUNT(*) FILTER (WHERE damage_type = 'minor_damage') AS minor_damage_count,
    COUNT(*) FILTER (WHERE damage_type = 'major_damage') AS major_damage_count,
    COUNT(*) FILTER (WHERE damage_type = 'total_loss') AS total_loss_count,
    COUNT(*) FILTER (WHERE damage_type = 'lost') AS lost_count,
    
    MIN(charge_amount) AS min_charge,
    MAX(charge_amount) AS max_charge,
    AVG(charge_amount) AS avg_charge,
    
    -- Usage statistics from rental_transaction_items
    (SELECT COUNT(*) 
     FROM rental_transaction_items rti
     WHERE rti.damage_charge_id IN (
         SELECT rdc.id 
         FROM rental_damage_charges rdc
         WHERE rdc.machine_category_id = mc.id OR rdc.applies_to_all_categories = true
     )
     AND rti.deleted_at IS NULL
    ) AS times_applied
    
FROM rental_damage_charges rdc
LEFT JOIN machine_categories mc ON rdc.machine_category_id = mc.id
WHERE rdc.deleted_at IS NULL
AND rdc.is_active = true
GROUP BY mc.id, mc.name
ORDER BY category_name;

COMMENT ON VIEW v_damage_charges_by_category IS 'Damage charges grouped by machine category with statistics';

-- ============================================
-- VIEW: Damage Charge Usage Statistics
-- ============================================
CREATE OR REPLACE VIEW v_damage_charge_usage_stats AS
SELECT 
    rdc.id,
    rdc.damage_code,
    rdc.damage_name,
    rdc.damage_type,
    rdc.charge_amount,
    
    -- Usage counts
    COUNT(rti.id) AS times_applied,
    COUNT(DISTINCT rt.customer_id) AS unique_customers,
    COUNT(DISTINCT rti.asset_id) AS unique_assets,
    
    -- Financial
    SUM(rti.damage_charge_amount) AS total_charges_collected,
    AVG(rti.damage_charge_amount) AS avg_charge_per_incident,
    MIN(rti.damage_charge_amount) AS min_charge_applied,
    MAX(rti.damage_charge_amount) AS max_charge_applied,
    
    -- Timeline
    MIN(rt.rental_date) AS first_occurrence,
    MAX(rt.rental_date) AS last_occurrence,
    
    -- Recent trend (last 30 days)
    COUNT(rti.id) FILTER (
        WHERE rt.rental_date >= CURRENT_DATE - INTERVAL '30 days'
    ) AS occurrences_last_30days
    
FROM rental_damage_charges rdc
LEFT JOIN rental_transaction_items rti ON rdc.id = rti.damage_charge_id
    AND rti.deleted_at IS NULL
    AND rti.has_damage = true
LEFT JOIN rental_transactions rt ON rti.rental_transaction_id = rt.id
    AND rt.deleted_at IS NULL
WHERE rdc.deleted_at IS NULL
GROUP BY rdc.id, rdc.damage_code, rdc.damage_name, rdc.damage_type, rdc.charge_amount
ORDER BY times_applied DESC, total_charges_collected DESC;

COMMENT ON VIEW v_damage_charge_usage_stats IS 'Damage charge usage statistics and trends';

-- ============================================
-- SEED DATA
-- ============================================
INSERT INTO rental_damage_charges (
    damage_code,
    damage_type,
    damage_name,
    damage_description,
    charge_amount,
    repair_cost_estimate,
    calculation_method,
    severity_level,
    affects_functionality,
    repair_required,
    replacement_required,
    customer_liability_percentage,
    assessment_guidelines,
    display_order
) VALUES
-- Minor Damages
(
    'DMG-SCRATCH-MINOR',
    'minor_damage',
    'Goresan/Lecet Ringan',
    'Goresan superficial pada body/casing, tidak mempengaruhi fungsi',
    100000,
    50000,
    'fixed',
    1,
    false,
    false,
    false,
    100,
    'Goresan < 5cm, tidak dalam, hanya pada permukaan cat/lapisan luar',
    1
),
(
    'DMG-SCRATCH-MAJOR',
    'minor_damage',
    'Goresan/Penyok Sedang',
    'Goresan dalam atau penyok pada body',
    250000,
    150000,
    'fixed',
    2,
    false,
    true,
    false,
    100,
    'Goresan > 5cm atau penyok yang memerlukan perbaikan body',
    2
),
(
    'DMG-KNOB-BROKEN',
    'minor_damage',
    'Knob/Tombol Rusak',
    'Knob control atau tombol rusak/patah',
    150000,
    80000,
    'fixed',
    2,
    true,
    true,
    false,
    100,
    'Knob tidak berfungsi atau lepas, perlu penggantian',
    3
),

-- Major Damages
(
    'DMG-PORTAFILTER-BROKEN',
    'major_damage',
    'Portafilter Rusak',
    'Portafilter patah, handle rusak, atau basket tidak bisa digunakan',
    500000,
    300000,
    'fixed',
    3,
    true,
    true,
    true,
    100,
    'Portafilter tidak bisa dikunci, handle patah, atau basket rusak',
    4
),
(
    'DMG-GROUP-HEAD-DAMAGED',
    'major_damage',
    'Group Head Rusak',
    'Komponen group head rusak (gasket, screen, atau internal)',
    800000,
    500000,
    'fixed',
    4,
    true,
    true,
    false,
    100,
    'Kebocoran pada group head, tekanan tidak stabil, atau tidak bisa ekstraksi',
    5
),
(
    'DMG-PUMP-FAILURE',
    'major_damage',
    'Pompa Rusak',
    'Pompa tidak berfungsi atau rusak akibat pemakaian tidak sesuai',
    1500000,
    1000000,
    'fixed',
    4,
    true,
    true,
    true,
    100,
    'Pompa tidak menghasilkan tekanan, bocor, atau berbunyi tidak normal',
    6
),
(
    'DMG-HEATING-ELEMENT',
    'major_damage',
    'Elemen Pemanas Rusak',
    'Heating element rusak, tidak bisa memanaskan air',
    1200000,
    800000,
    'fixed',
    4,
    true,
    true,
    true,
    100,
    'Mesin tidak panas, suhu tidak stabil, atau trip MCB',
    7
),
(
    'DMG-BURR-DAMAGED',
    'major_damage',
    'Burr Grinder Rusak',
    'Burr grinder patah, aus, atau tidak bisa grinding',
    2000000,
    1500000,
    'fixed',
    4,
    true,
    true,
    true,
    100,
    'Hasil grinding tidak konsisten, burr aus berlebihan, atau patah',
    8
),

-- Total Loss
(
    'DMG-WATER-DAMAGE',
    'total_loss',
    'Kerusakan Akibat Air',
    'Mesin terkena air/terendam, komponen elektronik rusak',
    0,
    0,
    'percentage',
    5,
    true,
    true,
    true,
    80,
    'Mesin terkena air/banjir, komponen elektronik rusak total',
    9
),
(
    'DMG-FIRE-DAMAGE',
    'total_loss',
    'Kerusakan Akibat Kebakaran',
    'Mesin terbakar atau rusak akibat kebakaran',
    0,
    0,
    'percentage',
    5,
    true,
    false,
    true,
    100,
    'Mesin terbakar, meleleh, atau rusak berat akibat api',
    10
),
(
    'DMG-TOTAL-LOSS',
    'total_loss',
    'Rusak Total',
    'Mesin rusak total tidak bisa diperbaiki',
    0,
    0,
    'percentage',
    5,
    true,
    false,
    true,
    100,
    'Mesin rusak berat, biaya perbaikan melebihi 70% nilai asset',
    11
),

-- Lost
(
    'DMG-LOST',
    'lost',
    'Hilang',
    'Equipment hilang/tidak dikembalikan',
    0,
    0,
    'percentage',
    5,
    true,
    false,
    true,
    100,
    'Equipment tidak dikembalikan setelah masa rental berakhir + 7 hari',
    12
);

-- Update percentage-based charges
UPDATE rental_damage_charges
SET percentage_value = 80
WHERE damage_code IN ('DMG-WATER-DAMAGE', 'DMG-FIRE-DAMAGE');

UPDATE rental_damage_charges
SET percentage_value = 100
WHERE damage_code IN ('DMG-TOTAL-LOSS', 'DMG-LOST');

-- ============================================
-- USAGE EXAMPLES
-- ============================================

/*
=== QUERY EXAMPLES ===

1. LIST ACTIVE DAMAGE CHARGES:
   SELECT * FROM v_rental_damage_charges_active
   ORDER BY damage_type, severity_level;

2. GET CHARGES FOR SPECIFIC CATEGORY:
   SELECT * FROM get_applicable_damage_charges(
       'espresso-machine-category-uuid'
   );

3. CALCULATE CHARGE AMOUNT:
   SELECT calculate_damage_charge_amount(
       'damage-charge-uuid',
       5000000,  -- asset value (for percentage method)
       NULL      -- actual repair cost
   );

4. DAMAGE STATISTICS BY CATEGORY:
   SELECT * FROM v_damage_charges_by_category;

5. MOST COMMON DAMAGES:
   SELECT * FROM v_damage_charge_usage_stats
   WHERE times_applied > 0
   ORDER BY times_applied DESC
   LIMIT 10;

6. CHARGES BY SEVERITY:
   SELECT 
       severity_level,
       severity_label,
       COUNT(*) AS charge_count,
       AVG(charge_amount) AS avg_charge
   FROM v_rental_damage_charges_active
   GROUP BY severity_level, severity_label
   ORDER BY severity_level;

7. RECENT DAMAGE TRENDS:
   SELECT * FROM v_damage_charge_usage_stats
   WHERE occurrences_last_30days > 0
   ORDER BY occurrences_last_30days DESC;

8. INSERT NEW DAMAGE CHARGE:
   INSERT INTO rental_damage_charges (
       damage_code,
       damage_type,
       damage_name,
       damage_description,
       charge_amount,
       calculation_method,
       severity_level,
       customer_liability_percentage
   ) VALUES (
       'DMG-CUSTOM-001',
       'major_damage',
       'Custom Damage',
       'Description',
       1000000,
       'fixed',
       3,
       100
   );

9. UPDATE CHARGE AMOUNT:
   UPDATE rental_damage_charges
   SET charge_amount = 550000,
       repair_cost_estimate = 350000
   WHERE damage_code = 'DMG-PORTAFILTER-BROKEN';

10. CALCULATE CHARGE WITH INSURANCE:
    SELECT 
        damage_name,
        charge_amount AS base_charge,
        insurance_deductible,
        customer_charge_amount AS customer_pays
    FROM v_rental_damage_charges_active
    WHERE covered_by_insurance = true;

*/

-- ============================================
-- TABLE: RENTAL_EQUIPMENT_PACKAGE_ITEMS
-- ============================================
-- Detail items dalam rental equipment package
-- Mendefinisikan asset mana saja yang termasuk dalam package
-- ============================================

-- ============================================
-- TABLE DEFINITION
-- ============================================
CREATE TABLE rental_equipment_package_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- Package Reference
    rental_equipment_package_id UUID NOT NULL REFERENCES rental_equipment_packages(id) ON DELETE CASCADE,
    line_number INTEGER NOT NULL,
    
    -- Asset Reference
    asset_id UUID NOT NULL REFERENCES assets(id),
    
    -- Quantity & Pricing
    quantity INTEGER NOT NULL DEFAULT 1 CHECK (quantity > 0),
    individual_rental_price NUMERIC(15,2) CHECK (individual_rental_price >= 0),
    
    -- Item Details
    item_description TEXT,
    is_optional BOOLEAN DEFAULT false,
    is_primary_item BOOLEAN DEFAULT false, -- Main item in package (e.g., espresso machine in espresso package)
    
    -- Condition Requirements
    minimum_condition VARCHAR(20) DEFAULT 'good' CHECK (minimum_condition IN (
        'excellent', 'good', 'fair'
    )),
    
    -- Replacement Policy
    allows_replacement BOOLEAN DEFAULT true,
    replacement_asset_ids UUID[], -- Alternative asset IDs that can replace this item
    
    -- Display
    display_order INTEGER DEFAULT 0,
    show_in_package_display BOOLEAN DEFAULT true,
    item_image_url TEXT,
    
    -- Notes
    notes TEXT,
    setup_instructions TEXT,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    -- Constraints
    UNIQUE(rental_equipment_package_id, line_number),
    UNIQUE(rental_equipment_package_id, asset_id)
);

-- ============================================
-- INDEXES
-- ============================================
CREATE INDEX idx_rental_equipment_package_items_deleted_at ON rental_equipment_package_items(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_rental_equipment_package_items_package ON rental_equipment_package_items(rental_equipment_package_id);
CREATE INDEX idx_rental_equipment_package_items_asset ON rental_equipment_package_items(asset_id);
CREATE INDEX idx_rental_equipment_package_items_line ON rental_equipment_package_items(rental_equipment_package_id, line_number);
CREATE INDEX idx_rental_equipment_package_items_primary ON rental_equipment_package_items(is_primary_item) WHERE is_primary_item = true;
CREATE INDEX idx_rental_equipment_package_items_display_order ON rental_equipment_package_items(display_order);

-- Array Index
CREATE INDEX idx_rental_equipment_package_items_replacements ON rental_equipment_package_items USING GIN (replacement_asset_ids);

-- ============================================
-- COMMENTS
-- ============================================
COMMENT ON TABLE rental_equipment_package_items IS 'Items/assets included in rental equipment packages';
COMMENT ON COLUMN rental_equipment_package_items.line_number IS 'Line sequence number within package';
COMMENT ON COLUMN rental_equipment_package_items.individual_rental_price IS 'Price if rented individually (for comparison)';
COMMENT ON COLUMN rental_equipment_package_items.is_optional IS 'Customer can choose to exclude this item';
COMMENT ON COLUMN rental_equipment_package_items.is_primary_item IS 'Main/featured item in package';
COMMENT ON COLUMN rental_equipment_package_items.minimum_condition IS 'Minimum asset condition required for this package';
COMMENT ON COLUMN rental_equipment_package_items.allows_replacement IS 'Allow substituting with equivalent asset';
COMMENT ON COLUMN rental_equipment_package_items.replacement_asset_ids IS 'Array of asset UUIDs that can replace this item';

-- ============================================
-- TRIGGER: Update updated_at timestamp
-- ============================================
CREATE OR REPLACE FUNCTION update_rental_equipment_package_items_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_rental_equipment_package_items_timestamp
BEFORE UPDATE ON rental_equipment_package_items
FOR EACH ROW
EXECUTE FUNCTION update_rental_equipment_package_items_timestamp();

-- ============================================
-- TRIGGER: Auto-set Line Number
-- ============================================
CREATE OR REPLACE FUNCTION set_package_item_line_number()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.line_number IS NULL THEN
        SELECT COALESCE(MAX(line_number), 0) + 10
        INTO NEW.line_number
        FROM rental_equipment_package_items
        WHERE rental_equipment_package_id = NEW.rental_equipment_package_id
        AND deleted_at IS NULL;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_set_package_item_line_number
BEFORE INSERT ON rental_equipment_package_items
FOR EACH ROW
WHEN (NEW.line_number IS NULL)
EXECUTE FUNCTION set_package_item_line_number();

-- ============================================
-- TRIGGER: Update Package Individual Price Sum
-- ============================================
CREATE OR REPLACE FUNCTION update_package_individual_price_sum()
RETURNS TRIGGER AS $$
DECLARE
    v_package_id UUID;
    v_total_price NUMERIC;
BEGIN
    -- Determine which package to update
    IF TG_OP = 'DELETE' THEN
        v_package_id := OLD.rental_equipment_package_id;
    ELSE
        v_package_id := NEW.rental_equipment_package_id;
    END IF;
    
    -- Calculate total individual price
    SELECT COALESCE(SUM(individual_rental_price * quantity), 0)
    INTO v_total_price
    FROM rental_equipment_package_items
    WHERE rental_equipment_package_id = v_package_id
    AND deleted_at IS NULL;
    
    -- Update package
    UPDATE rental_equipment_packages
    SET individual_price_sum = v_total_price
    WHERE id = v_package_id;
    
    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    ELSE
        RETURN NEW;
    END IF;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_package_price_sum_insert
AFTER INSERT ON rental_equipment_package_items
FOR EACH ROW
EXECUTE FUNCTION update_package_individual_price_sum();

CREATE TRIGGER trigger_update_package_price_sum_update
AFTER UPDATE OF individual_rental_price, quantity ON rental_equipment_package_items
FOR EACH ROW
EXECUTE FUNCTION update_package_individual_price_sum();

CREATE TRIGGER trigger_update_package_price_sum_delete
AFTER DELETE ON rental_equipment_package_items
FOR EACH ROW
EXECUTE FUNCTION update_package_individual_price_sum();

-- ============================================
-- TRIGGER: Validate Asset Availability
-- ============================================
CREATE OR REPLACE FUNCTION validate_package_item_asset()
RETURNS TRIGGER AS $$
DECLARE
    v_asset assets%ROWTYPE;
BEGIN
    -- Get asset info
    SELECT * INTO v_asset
    FROM assets
    WHERE id = NEW.asset_id
    AND deleted_at IS NULL;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Asset not found or deleted';
    END IF;
    
    -- Check if asset is available for rental
    IF v_asset.asset_status != 'available' THEN
        RAISE WARNING 'Asset % is not available (status: %)', v_asset.asset_code, v_asset.asset_status;
    END IF;
    
    -- Check condition requirement
    IF v_asset.condition::TEXT < NEW.minimum_condition::TEXT THEN
        RAISE EXCEPTION 'Asset % condition (%) does not meet minimum requirement (%)', 
            v_asset.asset_code, v_asset.condition, NEW.minimum_condition;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_validate_package_item_asset
BEFORE INSERT OR UPDATE OF asset_id, minimum_condition ON rental_equipment_package_items
FOR EACH ROW
EXECUTE FUNCTION validate_package_item_asset();

-- ============================================
-- FUNCTION: Get Available Assets for Package
-- ============================================
CREATE OR REPLACE FUNCTION get_available_assets_for_package(
    p_package_id UUID,
    p_rental_start_date DATE DEFAULT CURRENT_DATE,
    p_rental_end_date DATE DEFAULT NULL
)
RETURNS TABLE (
    item_line_number INTEGER,
    item_description TEXT,
    asset_id UUID,
    asset_code VARCHAR,
    asset_name VARCHAR,
    serial_number VARCHAR,
    condition VARCHAR,
    is_available BOOLEAN,
    unavailable_reason TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        repi.line_number,
        repi.item_description,
        a.id,
        a.asset_code,
        a.asset_name,
        a.serial_number,
        a.condition,
        
        -- Check availability
        CASE 
            WHEN a.asset_status = 'available' 
            AND a.condition::TEXT >= repi.minimum_condition::TEXT
            AND NOT EXISTS (
                SELECT 1 FROM rental_transaction_items rti
                JOIN rental_transactions rt ON rti.rental_transaction_id = rt.id
                WHERE rti.asset_id = a.id
                AND rt.status IN ('confirmed', 'active')
                AND rt.deleted_at IS NULL
                AND rti.deleted_at IS NULL
                AND (
                    p_rental_end_date IS NULL OR
                    (rt.rental_start_date <= p_rental_end_date AND rt.rental_end_date >= p_rental_start_date)
                )
            )
            THEN true
            ELSE false
        END AS is_available,
        
        CASE 
            WHEN a.asset_status != 'available' THEN 'Asset status: ' || a.asset_status
            WHEN a.condition::TEXT < repi.minimum_condition::TEXT THEN 'Condition below minimum'
            WHEN EXISTS (
                SELECT 1 FROM rental_transaction_items rti
                JOIN rental_transactions rt ON rti.rental_transaction_id = rt.id
                WHERE rti.asset_id = a.id
                AND rt.status IN ('confirmed', 'active')
                AND rt.deleted_at IS NULL
                AND rti.deleted_at IS NULL
            ) THEN 'Currently rented'
            ELSE NULL
        END AS unavailable_reason
        
    FROM rental_equipment_package_items repi
    JOIN assets a ON repi.asset_id = a.id
    WHERE repi.rental_equipment_package_id = p_package_id
    AND repi.deleted_at IS NULL
    AND a.deleted_at IS NULL
    ORDER BY repi.line_number;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION get_available_assets_for_package(UUID, DATE, DATE) IS 'Check asset availability for package rental period';

-- ============================================
-- FUNCTION: Find Replacement Asset
-- ============================================
CREATE OR REPLACE FUNCTION find_replacement_asset(
    p_package_item_id UUID,
    p_rental_start_date DATE DEFAULT CURRENT_DATE,
    p_rental_end_date DATE DEFAULT NULL
)
RETURNS TABLE (
    asset_id UUID,
    asset_code VARCHAR,
    asset_name VARCHAR,
    serial_number VARCHAR,
    condition VARCHAR,
    is_replacement BOOLEAN
) AS $$
DECLARE
    v_item rental_equipment_package_items%ROWTYPE;
    v_replacement_ids UUID[];
BEGIN
    -- Get package item
    SELECT * INTO v_item
    FROM rental_equipment_package_items
    WHERE id = p_package_item_id
    AND deleted_at IS NULL;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Package item not found';
    END IF;
    
    IF NOT v_item.allows_replacement THEN
        RAISE EXCEPTION 'Replacement not allowed for this item';
    END IF;
    
    -- Build list of asset IDs to check (original + replacements)
    v_replacement_ids := ARRAY[v_item.asset_id] || COALESCE(v_item.replacement_asset_ids, ARRAY[]::UUID[]);
    
    -- Return available assets
    RETURN QUERY
    SELECT 
        a.id,
        a.asset_code,
        a.asset_name,
        a.serial_number,
        a.condition,
        (a.id != v_item.asset_id) AS is_replacement
    FROM assets a
    WHERE a.id = ANY(v_replacement_ids)
    AND a.deleted_at IS NULL
    AND a.asset_status = 'available'
    AND a.condition::TEXT >= v_item.minimum_condition::TEXT
    AND NOT EXISTS (
        SELECT 1 FROM rental_transaction_items rti
        JOIN rental_transactions rt ON rti.rental_transaction_id = rt.id
        WHERE rti.asset_id = a.id
        AND rt.status IN ('confirmed', 'active')
        AND rt.deleted_at IS NULL
        AND rti.deleted_at IS NULL
        AND (
            p_rental_end_date IS NULL OR
            (rt.rental_start_date <= p_rental_end_date AND rt.rental_end_date >= p_rental_start_date)
        )
    )
    ORDER BY is_replacement, a.condition DESC, a.asset_code;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION find_replacement_asset(UUID, DATE, DATE) IS 'Find available replacement asset for package item';

-- ============================================
-- VIEW: Package Items with Details
-- ============================================
CREATE OR REPLACE VIEW v_rental_package_items_details AS
SELECT 
    repi.id AS item_id,
    repi.rental_equipment_package_id AS package_id,
    rep.package_code,
    rep.package_name,
    repi.line_number,
    
    -- Asset Info
    a.id AS asset_id,
    a.asset_code,
    a.asset_name,
    a.serial_number,
    a.asset_status,
    a.condition AS asset_condition,
    
    -- Machine Info (if asset is a machine)
    mc_cat.name AS machine_category,
    mc.machine_name,
    mc.brand,
    mc.model,
    
    -- Item Details
    repi.quantity,
    repi.individual_rental_price,
    (repi.quantity * repi.individual_rental_price) AS total_individual_price,
    repi.item_description,
    repi.is_optional,
    repi.is_primary_item,
    
    -- Condition
    repi.minimum_condition,
    CASE 
        WHEN a.condition::TEXT >= repi.minimum_condition::TEXT THEN true
        ELSE false
    END AS meets_condition_requirement,
    
    -- Replacement
    repi.allows_replacement,
    repi.replacement_asset_ids,
    CARDINALITY(repi.replacement_asset_ids) AS replacement_options_count,
    
    -- Display
    repi.display_order,
    repi.show_in_package_display,
    repi.item_image_url,
    
    -- Setup
    repi.setup_instructions,
    repi.notes,
    
    -- Computed
    CASE 
        WHEN repi.is_primary_item THEN 'Primary'
        WHEN repi.is_optional THEN 'Optional'
        ELSE 'Included'
    END AS item_role
    
FROM rental_equipment_package_items repi
JOIN rental_equipment_packages rep ON repi.rental_equipment_package_id = rep.id
JOIN assets a ON repi.asset_id = a.id
LEFT JOIN machine_catalog mc ON a.machine_catalog_id = mc.id
LEFT JOIN machine_categories mc_cat ON mc.category_id = mc_cat.id
WHERE repi.deleted_at IS NULL
AND rep.deleted_at IS NULL
AND a.deleted_at IS NULL
ORDER BY rep.package_name, repi.display_order, repi.line_number;

COMMENT ON VIEW v_rental_package_items_details IS 'Package items with complete asset and machine details';

-- ============================================
-- VIEW: Package Composition Summary
-- ============================================
CREATE OR REPLACE VIEW v_package_composition_summary AS
SELECT 
    rep.id AS package_id,
    rep.package_code,
    rep.package_name,
    rep.package_price,
    rep.individual_price_sum,
    rep.discount_percentage,
    
    -- Items Count
    COUNT(repi.id) AS total_items,
    COUNT(repi.id) FILTER (WHERE repi.is_primary_item) AS primary_items,
    COUNT(repi.id) FILTER (WHERE repi.is_optional) AS optional_items,
    COUNT(repi.id) FILTER (WHERE NOT repi.is_optional) AS required_items,
    
    -- Asset Status
    COUNT(repi.id) FILTER (WHERE a.asset_status = 'available') AS available_items,
    COUNT(repi.id) FILTER (WHERE a.asset_status = 'rented') AS rented_items,
    COUNT(repi.id) FILTER (WHERE a.asset_status != 'available') AS unavailable_items,
    
    -- Condition
    COUNT(repi.id) FILTER (WHERE a.condition = 'excellent') AS excellent_condition,
    COUNT(repi.id) FILTER (WHERE a.condition = 'good') AS good_condition,
    COUNT(repi.id) FILTER (WHERE a.condition = 'fair') AS fair_condition,
    
    -- Replacement
    COUNT(repi.id) FILTER (WHERE repi.allows_replacement) AS items_with_replacement,
    SUM(CARDINALITY(repi.replacement_asset_ids)) AS total_replacement_options,
    
    -- Pricing
    SUM(repi.individual_rental_price * repi.quantity) AS calculated_individual_sum,
    
    -- Category Distribution
    STRING_AGG(DISTINCT mc.name, ', ' ORDER BY mc.name) AS machine_categories
    
FROM rental_equipment_packages rep
LEFT JOIN rental_equipment_package_items repi ON rep.id = repi.rental_equipment_package_id 
    AND repi.deleted_at IS NULL
LEFT JOIN assets a ON repi.asset_id = a.id
LEFT JOIN machine_catalog mc_ref ON a.machine_catalog_id = mc_ref.id
LEFT JOIN machine_categories mc ON mc_ref.category_id = mc.id
WHERE rep.deleted_at IS NULL
GROUP BY rep.id, rep.package_code, rep.package_name, rep.package_price, 
         rep.individual_price_sum, rep.discount_percentage
ORDER BY rep.package_name;

COMMENT ON VIEW v_package_composition_summary IS 'Package composition summary with item counts and statistics';

-- ============================================
-- SEED DATA
-- ============================================
-- Note: Seed data requires existing packages and assets
-- Example structure (adjust UUIDs to match your data):

/*
INSERT INTO rental_equipment_package_items (
    rental_equipment_package_id,
    line_number,
    asset_id,
    quantity,
    individual_rental_price,
    item_description,
    is_optional,
    is_primary_item,
    minimum_condition,
    allows_replacement,
    display_order,
    setup_instructions
) VALUES
-- Package: Espresso Basic
(
    (SELECT id FROM rental_equipment_packages WHERE package_code = 'PKG-ESPRESSO-BASIC' LIMIT 1),
    10,
    (SELECT id FROM assets WHERE asset_code = 'ESM-001' LIMIT 1), -- Espresso Machine 1 Group
    1,
    1500000,
    'Mesin Espresso 1 Group - Semi Automatic',
    false,
    true,
    'good',
    true,
    1,
    'Pastikan tegangan listrik 220V, sambungkan water supply, panaskan 15 menit sebelum digunakan'
),
(
    (SELECT id FROM rental_equipment_packages WHERE package_code = 'PKG-ESPRESSO-BASIC' LIMIT 1),
    20,
    (SELECT id FROM assets WHERE asset_code = 'GRD-001' LIMIT 1), -- Coffee Grinder
    1,
    900000,
    'Coffee Grinder Profesional',
    false,
    false,
    'good',
    true,
    2,
    'Sesuaikan grind size untuk espresso (fine), bersihkan burr setiap minggu'
);
*/

-- ============================================
-- USAGE EXAMPLES
-- ============================================

/*
=== QUERY EXAMPLES ===

1. LIST ITEMS IN PACKAGE:
   SELECT * FROM v_rental_package_items_details
   WHERE package_code = 'PKG-ESPRESSO-BASIC'
   ORDER BY display_order;

2. PACKAGE COMPOSITION SUMMARY:
   SELECT * FROM v_package_composition_summary
   WHERE package_code = 'PKG-ESPRESSO-BASIC';

3. CHECK ASSET AVAILABILITY:
   SELECT * FROM get_available_assets_for_package(
       'package-uuid',
       '2025-02-01',
       '2025-02-07'
   );

4. FIND REPLACEMENT ASSET:
   SELECT * FROM find_replacement_asset(
       'package-item-uuid',
       '2025-02-01',
       '2025-02-07'
   );

5. ADD ITEM TO PACKAGE:
   INSERT INTO rental_equipment_package_items (
       rental_equipment_package_id,
       asset_id,
       quantity,
       individual_rental_price,
       item_description,
       is_primary_item,
       minimum_condition,
       display_order
   ) VALUES (
       'package-uuid',
       'asset-uuid',
       1,
       1000000,
       'Water Filtration System',
       false,
       'good',
       3
   );

6. UPDATE ITEM PRICING:
   UPDATE rental_equipment_package_items
   SET individual_rental_price = 950000
   WHERE id = 'item-uuid';
   -- Package individual_price_sum updated automatically

7. ADD REPLACEMENT OPTIONS:
   UPDATE rental_equipment_package_items
   SET replacement_asset_ids = ARRAY[
       'asset-uuid-1',
       'asset-uuid-2',
       'asset-uuid-3'
   ]::UUID[]
   WHERE id = 'item-uuid';

8. SET ITEM AS OPTIONAL:
   UPDATE rental_equipment_package_items
   SET is_optional = true,
       item_description = 'Optional: ' || item_description
   WHERE id = 'item-uuid';

9. PRIMARY ITEMS IN ALL PACKAGES:
   SELECT 
       package_name,
       asset_name,
       asset_code,
       individual_rental_price
   FROM v_rental_package_items_details
   WHERE is_primary_item = true
   ORDER BY package_name;

10. PACKAGES WITH UNAVAILABLE ASSETS:
    SELECT 
        package_code,
        package_name,
        unavailable_items,
        total_items
    FROM v_package_composition_summary
    WHERE unavailable_items > 0;

11. ITEMS REQUIRING REPLACEMENT OPTIONS:
    SELECT 
        package_name,
        asset_name,
        allows_replacement,
        replacement_options_count
    FROM v_rental_package_items_details
    WHERE allows_replacement = true
    AND replacement_options_count = 0;

12. REMOVE ITEM FROM PACKAGE:
    UPDATE rental_equipment_package_items
    SET deleted_at = NOW(),
        deleted_by_user_id = 'user-uuid'
    WHERE id = 'item-uuid';
    -- Package price sum updated automatically

*/

-- ============================================
-- ENUM: Rental Transaction Status
-- ============================================
CREATE TYPE rental_status AS ENUM (
    'draft',        -- Baru dibuat, belum konfirmasi
    'confirmed',    -- Sudah konfirmasi, belum ambil barang
    'active',       -- Sedang dirental (barang sudah diambil)
    'overdue',      -- Terlambat return
    'returned',     -- Sudah dikembalikan
    'completed',    -- Selesai dan sudah settlement
    'cancelled'     -- Dibatalkan
);

-- ============================================
-- TRANSACTION: RENTAL TRANSACTIONS (Header)
-- ============================================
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
    rental_package_id UUID REFERENCES rental_equipment_packages(id), -- NULL jika individual
    
    -- Rental Period
    rental_scheme_id UUID NOT NULL REFERENCES rental_schemes(id),
    rental_start_date DATE NOT NULL,
    rental_end_date DATE NOT NULL,
    actual_return_date DATE,
    
    -- Duration (computed/cached)
    planned_duration_days INTEGER GENERATED ALWAYS AS (
        rental_end_date - rental_start_date
    ) STORED,
    actual_duration_days INTEGER,
    overdue_days INTEGER DEFAULT 0,
    
    -- Pricing
    base_rental_fee NUMERIC(15,2) NOT NULL CHECK (base_rental_fee >= 0),
    penalty_charges NUMERIC(15,2) DEFAULT 0 CHECK (penalty_charges >= 0),
    damage_charges NUMERIC(15,2) DEFAULT 0 CHECK (damage_charges >= 0),
    discount_amount NUMERIC(15,2) DEFAULT 0 CHECK (discount_amount >= 0),
    total_amount NUMERIC(15,2) NOT NULL CHECK (total_amount >= 0),
    
    -- Deposit
    deposit_amount NUMERIC(15,2) DEFAULT 0 CHECK (deposit_amount >= 0),
    deposit_returned BOOLEAN DEFAULT false,
    deposit_return_date DATE,
    
    -- Status
    status rental_status NOT NULL DEFAULT 'draft',
    
    -- Payment
    payment_status payment_status NOT NULL DEFAULT 'unpaid',
    paid_amount NUMERIC(15,2) DEFAULT 0 CHECK (paid_amount >= 0),
    
    -- Delivery (if applicable)
    delivery_required BOOLEAN DEFAULT false,
    delivery_address TEXT,
    delivery_date DATE,
    pickup_required BOOLEAN DEFAULT false,
    pickup_date DATE,
    
    -- Linked to Service Order (optional)
    service_order_id UUID, -- REFERENCES service_orders(id) - if rental includes service
    
    -- Approval (if needed)
    requires_approval BOOLEAN DEFAULT false,
    approved_by_user_id UUID REFERENCES employees(id),
    approved_date TIMESTAMPTZ,
    
    -- Documentation
    contract_document_url TEXT,
    id_card_photo_url TEXT,
    attachments JSONB, -- {"contract": "url1", "photos": ["url2", "url3"]}
    
    -- Metadata
    notes TEXT,
    internal_notes TEXT,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    -- Constraints
    CONSTRAINT check_rental_dates CHECK (rental_end_date >= rental_start_date),
    CONSTRAINT check_actual_return CHECK (
        actual_return_date IS NULL OR actual_return_date >= rental_start_date
    ),
    CONSTRAINT check_paid_amount CHECK (paid_amount <= total_amount),
    CONSTRAINT check_package_type CHECK (
        (rental_type = 'package' AND rental_package_id IS NOT NULL) OR
        (rental_type = 'individual' AND rental_package_id IS NULL)
    )
);

-- Indexes
CREATE INDEX idx_rental_transactions_deleted_at ON rental_transactions(deleted_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_rental_transactions_number ON rental_transactions(rental_number);
CREATE INDEX idx_rental_transactions_customer ON rental_transactions(customer_id);
CREATE INDEX idx_rental_transactions_package ON rental_transactions(rental_package_id);
CREATE INDEX idx_rental_transactions_scheme ON rental_transactions(rental_scheme_id);
CREATE INDEX idx_rental_transactions_status ON rental_transactions(status);
CREATE INDEX idx_rental_transactions_payment_status ON rental_transactions(payment_status);
CREATE INDEX idx_rental_transactions_rental_date ON rental_transactions(rental_date);
CREATE INDEX idx_rental_transactions_start_date ON rental_transactions(rental_start_date);
CREATE INDEX idx_rental_transactions_end_date ON rental_transactions(rental_end_date);
CREATE INDEX idx_rental_transactions_overdue ON rental_transactions(status, rental_end_date) 
    WHERE status = 'active' AND rental_end_date < CURRENT_DATE;
CREATE INDEX idx_rental_transactions_service_order ON rental_transactions(service_order_id);

-- JSONB Index
CREATE INDEX idx_rental_transactions_attachments ON rental_transactions USING GIN (attachments);

-- Comments
COMMENT ON TABLE rental_transactions IS 'Rental transaction headers - equipment rental to customers';
COMMENT ON COLUMN rental_transactions.rental_number IS 'Auto-generated: RNT-YYYYMMDD-XXXX';
COMMENT ON COLUMN rental_transactions.rental_type IS 'package: bundled equipment | individual: per item';
COMMENT ON COLUMN rental_transactions.planned_duration_days IS 'Auto: rental_end_date - rental_start_date';
COMMENT ON COLUMN rental_transactions.actual_duration_days IS 'Actual days rented (when returned)';
COMMENT ON COLUMN rental_transactions.overdue_days IS 'Days overdue (if returned late)';
COMMENT ON COLUMN rental_transactions.base_rental_fee IS 'Base rental fee from scheme';
COMMENT ON COLUMN rental_transactions.penalty_charges IS 'Penalty for late return';
COMMENT ON COLUMN rental_transactions.damage_charges IS 'Sum of damage charges from items';
COMMENT ON COLUMN rental_transactions.deposit_amount IS 'Security deposit (refundable)';
COMMENT ON COLUMN rental_transactions.service_order_id IS 'Link to service order if rental includes service/maintenance';

-- ============================================
-- TRANSACTION: RENTAL TRANSACTION ITEMS (Detail)
-- ============================================
CREATE TABLE rental_transaction_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    rental_transaction_id UUID NOT NULL REFERENCES rental_transactions(id) ON DELETE CASCADE,
    line_number INTEGER NOT NULL,
    
    -- Asset Reference
    asset_id UUID NOT NULL REFERENCES assets(id),
    
    -- Condition Tracking
    condition_at_rental VARCHAR(20) NOT NULL CHECK (condition_at_rental IN (
        'excellent', 'good', 'fair', 'needs_repair'
    )),
    condition_at_return VARCHAR(20) CHECK (condition_at_return IN (
        'excellent', 'good', 'fair', 'needs_repair', 'damaged', 'lost'
    )),
    
    -- Damage Assessment
    has_damage BOOLEAN DEFAULT false,
    damage_type VARCHAR(20) CHECK (damage_type IN (
        'minor_damage', 'major_damage', 'total_loss', 'lost', NULL
    )),
    damage_description TEXT,
    damage_charge_id UUID REFERENCES rental_damage_charges(id),
    damage_charge_amount NUMERIC(15,2) DEFAULT 0 CHECK (damage_charge_amount >= 0),
    
    -- Return Tracking
    returned BOOLEAN DEFAULT false,
    return_date DATE,
    returned_by_user_id UUID REFERENCES employees(id),
    
    -- Photo Documentation
    photos_at_rental JSONB, -- {"photos": ["url1", "url2"]}
    photos_at_return JSONB, -- {"photos": ["url3", "url4"]}
    
    -- Notes
    notes TEXT,
    damage_notes TEXT,
    
    -- Audit Trail
    created_by_user_id UUID REFERENCES user_profiles(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by_user_id UUID REFERENCES user_profiles(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_by_user_id UUID REFERENCES user_profiles(id),
    deleted_at TIMESTAMPTZ,
    
    -- Constraints
    UNIQUE(rental_transaction_id, line_number),
    UNIQUE(rental_transaction_id, asset_id),
    CONSTRAINT check_damage_consistency CHECK (
        (has_damage = false AND damage_type IS NULL AND damage_charge_amount = 0) OR
        (has_damage = true AND damage_type IS NOT NULL)
    )
);

-- Indexes
CREATE INDEX idx_rental_transaction_items_rental ON rental_transaction_items(rental_transaction_id);
CREATE INDEX idx_rental_transaction_items_asset ON rental_transaction_items(asset_id);
CREATE INDEX idx_rental_transaction_items_damage ON rental_transaction_items(has_damage) WHERE has_damage = true;
CREATE INDEX idx_rental_transaction_items_returned ON rental_transaction_items(returned) WHERE returned = false;
CREATE INDEX idx_rental_transaction_items_deleted_at ON rental_transaction_items(deleted_at) WHERE deleted_at IS NULL;

-- JSONB Indexes
CREATE INDEX idx_rental_transaction_items_photos_rental ON rental_transaction_items USING GIN (photos_at_rental);
CREATE INDEX idx_rental_transaction_items_photos_return ON rental_transaction_items USING GIN (photos_at_return);

-- Comments
COMMENT ON TABLE rental_transaction_items IS 'Rental transaction line items - individual assets rented';
COMMENT ON COLUMN rental_transaction_items.line_number IS 'Line number within rental (1, 2, 3, ...)';
COMMENT ON COLUMN rental_transaction_items.condition_at_rental IS 'Asset condition when rented out';
COMMENT ON COLUMN rental_transaction_items.condition_at_return IS 'Asset condition when returned';
COMMENT ON COLUMN rental_transaction_items.has_damage IS 'Flag if asset has damage upon return';
COMMENT ON COLUMN rental_transaction_items.damage_charge_amount IS 'Charge for damage (from rental_damage_charges)';
COMMENT ON COLUMN rental_transaction_items.photos_at_rental IS 'JSONB: Photos taken at rental start';
COMMENT ON COLUMN rental_transaction_items.photos_at_return IS 'JSONB: Photos taken at return';

-- ============================================
-- FUNCTION: Generate Rental Number
-- ============================================
CREATE OR REPLACE FUNCTION generate_rental_number()
RETURNS TRIGGER AS $$
DECLARE
    next_seq INTEGER;
    date_part VARCHAR(10);
BEGIN
    IF NEW.rental_number IS NOT NULL AND NEW.rental_number != '' THEN
        RETURN NEW;
    END IF;
    
    date_part := TO_CHAR(NEW.rental_date, 'YYYYMMDD');
    
    SELECT COALESCE(MAX(SUBSTRING(rental_number, 14)::INTEGER), 0) + 1
    INTO next_seq
    FROM rental_transactions
    WHERE rental_number LIKE 'RNT-' || date_part || '%'
    AND deleted_at IS NULL;
    
    NEW.rental_number := 'RNT-' || date_part || '-' || LPAD(next_seq::TEXT, 4, '0');
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_generate_rental_number
BEFORE INSERT ON rental_transactions
FOR EACH ROW 
EXECUTE FUNCTION generate_rental_number();

COMMENT ON FUNCTION generate_rental_number() IS 'Auto-generate rental number: RNT-YYYYMMDD-XXXX';

-- ============================================
-- FUNCTION: Calculate Rental Total
-- ============================================
CREATE OR REPLACE FUNCTION calculate_rental_totals()
RETURNS TRIGGER AS $$
DECLARE
    v_rental_transaction rental_transactions%ROWTYPE;
    v_total_damage_charges NUMERIC(15,2);
BEGIN
    -- Get rental transaction
    SELECT * INTO v_rental_transaction
    FROM rental_transactions
    WHERE id = COALESCE(NEW.rental_transaction_id, OLD.rental_transaction_id);
    
    -- Calculate total damage charges from items
    SELECT COALESCE(SUM(damage_charge_amount), 0)
    INTO v_total_damage_charges
    FROM rental_transaction_items
    WHERE rental_transaction_id = v_rental_transaction.id
    AND deleted_at IS NULL;
    
    -- Update rental transaction
    UPDATE rental_transactions
    SET 
        damage_charges = v_total_damage_charges,
        total_amount = base_rental_fee + penalty_charges + v_total_damage_charges - discount_amount,
        updated_at = NOW()
    WHERE id = v_rental_transaction.id;
    
    RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_calculate_rental_totals_items
AFTER INSERT OR UPDATE OR DELETE ON rental_transaction_items
FOR EACH ROW
EXECUTE FUNCTION calculate_rental_totals();

COMMENT ON FUNCTION calculate_rental_totals() IS 'Auto-calculate rental transaction totals when items change';

-- ============================================
-- FUNCTION: Update Asset Rental Status
-- ============================================
CREATE OR REPLACE FUNCTION update_asset_rental_status()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.status = 'active' AND OLD.status != 'active' THEN
        -- Rental started - update assets
        UPDATE assets
        SET 
            current_rental_status = 'rented',
            rented_to_customer_id = NEW.customer_id,
            rental_start_date = NEW.rental_start_date,
            rental_expected_return_date = NEW.rental_end_date,
            updated_at = NOW()
        WHERE id IN (
            SELECT asset_id 
            FROM rental_transaction_items 
            WHERE rental_transaction_id = NEW.id
            AND deleted_at IS NULL
        );
        
    ELSIF NEW.status = 'returned' AND OLD.status != 'returned' THEN
        -- Rental returned - update assets
        UPDATE assets
        SET 
            current_rental_status = 'available',
            rented_to_customer_id = NULL,
            last_rental_date = NEW.rental_start_date,
            total_rental_days = total_rental_days + COALESCE(NEW.actual_duration_days, 0),
            times_rented = times_rented + 1,
            total_rental_revenue = total_rental_revenue + NEW.total_amount,
            updated_at = NOW()
        WHERE id IN (
            SELECT asset_id 
            FROM rental_transaction_items 
            WHERE rental_transaction_id = NEW.id
            AND deleted_at IS NULL
        );
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_asset_rental_status
AFTER UPDATE ON rental_transactions
FOR EACH ROW
WHEN (NEW.status IS DISTINCT FROM OLD.status)
EXECUTE FUNCTION update_asset_rental_status();

COMMENT ON FUNCTION update_asset_rental_status() IS 'Auto-update asset rental status when rental transaction status changes';

-- ============================================
-- MODULE PURCHASING : FUNCTIONS & TRIGGERS
-- ============================================

-- ============================================
-- FUNCTION: Generate PO Number
-- ============================================
CREATE OR REPLACE FUNCTION generate_po_number()
RETURNS TRIGGER AS $$
DECLARE
    next_seq INTEGER;
    date_part VARCHAR(10);
BEGIN
    -- Date part: YYYYMMDD
    date_part := TO_CHAR(NEW.po_date, 'YYYYMMDD');
    
    -- Get next sequence for today
    SELECT COALESCE(MAX(SUBSTRING(po_number, 13)::INTEGER), 0) + 1
    INTO next_seq
    FROM purchase_orders
    WHERE po_number LIKE 'PO-' || date_part || '%'
    AND deleted_at IS NULL;
    
    -- Generate: PO-YYYYMMDD-XXXX
    NEW.po_number := 'PO-' || date_part || '-' || LPAD(next_seq::TEXT, 4, '0');
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_generate_po_number
BEFORE INSERT ON purchase_orders
FOR EACH ROW 
WHEN (NEW.po_number IS NULL OR NEW.po_number = '')
EXECUTE FUNCTION generate_po_number();

COMMENT ON FUNCTION generate_po_number() IS 'Auto-generate PO number: PO-YYYYMMDD-XXXX (e.g., PO-20250112-0001)';

-- ============================================
-- FUNCTION: Set Default Delivery Address
-- ============================================
CREATE OR REPLACE FUNCTION set_default_delivery_address()
RETURNS TRIGGER AS $$
BEGIN
    -- If delivery_address is null, get from warehouse
    IF NEW.delivery_address IS NULL THEN
        SELECT address INTO NEW.delivery_address
        FROM warehouses
        WHERE id = NEW.warehouse_id;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_set_default_delivery_address
BEFORE INSERT ON purchase_orders
FOR EACH ROW 
EXECUTE FUNCTION set_default_delivery_address();

COMMENT ON FUNCTION set_default_delivery_address() IS 'Set delivery_address from warehouse if not provided';

-- ============================================
-- FUNCTION: Calculate PO Item Amounts
-- ============================================
CREATE OR REPLACE FUNCTION calculate_po_item_amounts()
RETURNS TRIGGER AS $$
BEGIN
    -- Calculate subtotal
    NEW.subtotal := NEW.quantity_ordered * NEW.unit_cost;
    
    -- Calculate discount_amount from percent if not provided
    IF NEW.discount_percent > 0 AND NEW.discount_amount = 0 THEN
        NEW.discount_amount := NEW.subtotal * (NEW.discount_percent / 100);
    END IF;
    
    -- Calculate tax_amount from percent if not provided
    IF NEW.tax_percent > 0 AND NEW.tax_amount = 0 THEN
        NEW.tax_amount := (NEW.subtotal - NEW.discount_amount) * (NEW.tax_percent / 100);
    END IF;
    
    -- Calculate total_amount
    NEW.total_amount := NEW.subtotal - NEW.discount_amount + NEW.tax_amount;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_calculate_po_item_amounts
BEFORE INSERT OR UPDATE ON purchase_order_items
FOR EACH ROW 
EXECUTE FUNCTION calculate_po_item_amounts();

COMMENT ON FUNCTION calculate_po_item_amounts() IS 'Auto-calculate subtotal, discount, tax, and total_amount for PO items';

-- ============================================
-- FUNCTION: Update PO Header Totals
-- ============================================
CREATE OR REPLACE FUNCTION update_po_header_totals()
RETURNS TRIGGER AS $$
DECLARE
    v_po_id UUID;
    v_subtotal NUMERIC(15,2);
    v_tax_amount NUMERIC(15,2);
    v_total_costs NUMERIC(15,2);
    v_total_discounts NUMERIC(15,2);
BEGIN
    -- Get PO ID (handle INSERT, UPDATE, DELETE)
    IF TG_OP = 'DELETE' THEN
        v_po_id := OLD.purchase_order_id;
    ELSE
        v_po_id := NEW.purchase_order_id;
    END IF;
    
    -- Calculate items subtotal and tax
    SELECT 
        COALESCE(SUM(subtotal), 0),
        COALESCE(SUM(tax_amount), 0)
    INTO v_subtotal, v_tax_amount
    FROM purchase_order_items
    WHERE purchase_order_id = v_po_id
    AND deleted_at IS NULL;
    
    -- Calculate total costs
    SELECT COALESCE(SUM(amount), 0)
    INTO v_total_costs
    FROM po_costs
    WHERE purchase_order_id = v_po_id
    AND deleted_at IS NULL;
    
    -- Calculate total discounts
    SELECT COALESCE(SUM(amount), 0)
    INTO v_total_discounts
    FROM po_discounts
    WHERE purchase_order_id = v_po_id
    AND deleted_at IS NULL;
    
    -- Update PO header
    UPDATE purchase_orders
    SET 
        subtotal = v_subtotal,
        tax_amount = v_tax_amount,
        total_costs = v_total_costs,
        total_discounts = v_total_discounts,
        total_amount = v_subtotal + v_tax_amount + v_total_costs - v_total_discounts,
        updated_at = NOW()
    WHERE id = v_po_id;
    
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Triggers for purchase_order_items
CREATE TRIGGER trigger_update_po_totals_after_item_insert
AFTER INSERT ON purchase_order_items
FOR EACH ROW EXECUTE FUNCTION update_po_header_totals();

CREATE TRIGGER trigger_update_po_totals_after_item_update
AFTER UPDATE ON purchase_order_items
FOR EACH ROW EXECUTE FUNCTION update_po_header_totals();

CREATE TRIGGER trigger_update_po_totals_after_item_delete
AFTER DELETE ON purchase_order_items
FOR EACH ROW EXECUTE FUNCTION update_po_header_totals();

-- Triggers for po_costs
CREATE TRIGGER trigger_update_po_totals_after_cost_insert
AFTER INSERT ON po_costs
FOR EACH ROW EXECUTE FUNCTION update_po_header_totals();

CREATE TRIGGER trigger_update_po_totals_after_cost_update
AFTER UPDATE ON po_costs
FOR EACH ROW EXECUTE FUNCTION update_po_header_totals();

CREATE TRIGGER trigger_update_po_totals_after_cost_delete
AFTER DELETE ON po_costs
FOR EACH ROW EXECUTE FUNCTION update_po_header_totals();

-- Triggers for po_discounts
CREATE TRIGGER trigger_update_po_totals_after_discount_insert
AFTER INSERT ON po_discounts
FOR EACH ROW EXECUTE FUNCTION update_po_header_totals();

CREATE TRIGGER trigger_update_po_totals_after_discount_update
AFTER UPDATE ON po_discounts
FOR EACH ROW EXECUTE FUNCTION update_po_header_totals();

CREATE TRIGGER trigger_update_po_totals_after_discount_delete
AFTER DELETE ON po_discounts
FOR EACH ROW EXECUTE FUNCTION update_po_header_totals();

COMMENT ON FUNCTION update_po_header_totals() IS 'Recalculate PO header totals when items, costs, or discounts change';

-- ============================================
-- FUNCTION: Auto-set Line Number
-- ============================================
CREATE OR REPLACE FUNCTION set_po_item_line_number()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.line_number IS NULL THEN
        SELECT COALESCE(MAX(line_number), 0) + 1
        INTO NEW.line_number
        FROM purchase_order_items
        WHERE purchase_order_id = NEW.purchase_order_id
        AND deleted_at IS NULL;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_set_po_item_line_number
BEFORE INSERT ON purchase_order_items
FOR EACH ROW 
EXECUTE FUNCTION set_po_item_line_number();

COMMENT ON FUNCTION set_po_item_line_number() IS 'Auto-generate line_number if not provided';

-- ============================================
-- FUNCTION: RECEIVE PURCHASE ORDER ITEM
-- ============================================
CREATE OR REPLACE FUNCTION receive_purchase_order_item(
    p_po_item_id UUID,
    p_qty_received NUMERIC(15,3),
    p_warehouse_id UUID,
    p_shelf_location_id UUID DEFAULT NULL,
    p_received_by_user_id UUID DEFAULT NULL,
    p_notes TEXT DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_po_id UUID;
    v_inventory_item_id UUID;
    v_unit_cost NUMERIC(15,2);
    v_qty_ordered NUMERIC(15,3);
    v_qty_already_received NUMERIC(15,3);
    v_qty_remaining NUMERIC(15,3);
    v_new_qty_received NUMERIC(15,3);
    v_movement_id UUID;
    v_movement_type_id UUID;
    v_all_items_received BOOLEAN;
    v_po_status po_status;
BEGIN
    -- Get PO item details
    SELECT 
        poi.purchase_order_id,
        poi.inventory_item_id,
        poi.unit_cost,
        poi.quantity_ordered,
        poi.quantity_received,
        po.status
    INTO 
        v_po_id,
        v_inventory_item_id,
        v_unit_cost,
        v_qty_ordered,
        v_qty_already_received,
        v_po_status
    FROM purchase_order_items poi
    JOIN purchase_orders po ON poi.purchase_order_id = po.id
    WHERE poi.id = p_po_item_id
    AND poi.deleted_at IS NULL
    AND po.deleted_at IS NULL;
    
    -- Validation: PO item exists
    IF v_po_id IS NULL THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Purchase order item not found'
        );
    END IF;
    
    -- Validation: PO status
    IF v_po_status NOT IN ('approved', 'partial_received') THEN
        RETURN json_build_object(
            'success', false,
            'error', 'PO must be in approved or partial_received status',
            'current_status', v_po_status
        );
    END IF;
    
    -- Calculate remaining quantity
    v_qty_remaining := v_qty_ordered - v_qty_already_received;
    
    -- Validation: Quantity received
    IF p_qty_received <= 0 THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Quantity received must be greater than 0'
        );
    END IF;
    
    IF p_qty_received > v_qty_remaining THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Quantity received exceeds remaining quantity',
            'qty_remaining', v_qty_remaining,
            'qty_attempted', p_qty_received
        );
    END IF;
    
    -- Get movement_type_id for PURCHASE
    SELECT id INTO v_movement_type_id
    FROM movement_types
    WHERE code = 'PURCHASE'
    AND deleted_at IS NULL;
    
    IF v_movement_type_id IS NULL THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Movement type PURCHASE not found in movement_types table'
        );
    END IF;
    
    -- 1. Create stock_movement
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
        v_inventory_item_id,
        p_qty_received,  -- Positive for IN movement
        v_unit_cost,
        p_warehouse_id,
        p_shelf_location_id,
        'purchase_order',
        v_po_id,
        NOW(),
        p_notes,
        p_received_by_user_id
    )
    RETURNING id INTO v_movement_id;
    
    -- 2. Update quantity_received in purchase_order_items
    v_new_qty_received := v_qty_already_received + p_qty_received;
    
    UPDATE purchase_order_items
    SET 
        quantity_received = v_new_qty_received,
        updated_by_user_id = p_received_by_user_id,
        updated_at = NOW()
    WHERE id = p_po_item_id;
    
    -- 3. Check if all items are fully received
    SELECT 
        CASE 
            WHEN COUNT(*) = COUNT(*) FILTER (WHERE quantity_received >= quantity_ordered) 
            THEN true 
            ELSE false 
        END
    INTO v_all_items_received
    FROM purchase_order_items
    WHERE purchase_order_id = v_po_id
    AND deleted_at IS NULL;
    
    -- 4. Update PO status
    IF v_all_items_received THEN
        UPDATE purchase_orders
        SET 
            status = 'received',
            updated_by_user_id = p_received_by_user_id,
            updated_at = NOW()
        WHERE id = v_po_id;
    ELSE
        UPDATE purchase_orders
        SET 
            status = 'partial_received',
            updated_by_user_id = p_received_by_user_id,
            updated_at = NOW()
        WHERE id = v_po_id
        AND status != 'partial_received';
    END IF;
    
    -- Return success
    RETURN json_build_object(
        'success', true,
        'message', 'Item received successfully',
        'stock_movement_id', v_movement_id,
        'quantity_received', p_qty_received,
        'new_total_received', v_new_qty_received,
        'quantity_ordered', v_qty_ordered,
        'is_fully_received', (v_new_qty_received >= v_qty_ordered),
        'all_items_received', v_all_items_received,
        'po_status', CASE 
            WHEN v_all_items_received THEN 'received'::text 
            ELSE 'partial_received'::text 
        END
    );
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Database error: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION receive_purchase_order_item IS 'Receive purchase order item: create stock_movement, update quantity_received, update PO status';

-- ============================================
-- FUNCTION: BULK RECEIVE PURCHASE ORDER (All Items)
-- ============================================
CREATE OR REPLACE FUNCTION receive_purchase_order_bulk(
    p_po_id UUID,
    p_warehouse_id UUID,
    p_shelf_location_id UUID DEFAULT NULL,
    p_received_by_user_id UUID DEFAULT NULL,
    p_notes TEXT DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_item RECORD;
    v_result JSON;
    v_success_count INTEGER := 0;
    v_error_count INTEGER := 0;
    v_errors JSON[] := ARRAY[]::JSON[];
BEGIN
    -- Loop through all items
    FOR v_item IN 
        SELECT 
            id,
            line_number,
            quantity_ordered,
            quantity_received,
            (quantity_ordered - quantity_received) AS qty_remaining
        FROM purchase_order_items
        WHERE purchase_order_id = p_po_id
        AND deleted_at IS NULL
        AND quantity_received < quantity_ordered
        ORDER BY line_number
    LOOP
        -- Receive remaining quantity
        v_result := receive_purchase_order_item(
            v_item.id,
            v_item.qty_remaining,
            p_warehouse_id,
            p_shelf_location_id,
            p_received_by_user_id,
            p_notes
        );
        
        -- Count results
        IF (v_result->>'success')::boolean THEN
            v_success_count := v_success_count + 1;
        ELSE
            v_error_count := v_error_count + 1;
            v_errors := array_append(v_errors, json_build_object(
                'line_number', v_item.line_number,
                'error', v_result->>'error'
            ));
        END IF;
    END LOOP;
    
    -- Return summary
    RETURN json_build_object(
        'success', (v_error_count = 0),
        'items_received', v_success_count,
        'items_failed', v_error_count,
        'errors', v_errors
    );
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'error', 'Database error: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION receive_purchase_order_bulk IS 'Receive all remaining items in a purchase order at once';

-- ============================================
-- USAGE EXAMPLES
-- ============================================

/*
=== EXAMPLE: Receive Single Item ===

-- Receive 50 units of item
SELECT receive_purchase_order_item(
    p_po_item_id := 'item-uuid-here',
    p_qty_received := 50,
    p_warehouse_id := 'warehouse-uuid-here',
    p_shelf_location_id := 'shelf-uuid-here',  -- Optional
    p_received_by_user_id := 'user-uuid-here',
    p_notes := 'Received in good condition'
);

-- Response:
{
    "success": true,
    "message": "Item received successfully",
    "stock_movement_id": "movement-uuid",
    "quantity_received": 50,
    "new_total_received": 50,
    "quantity_ordered": 100,
    "is_fully_received": false,
    "all_items_received": false,
    "po_status": "partial_received"
}

=== EXAMPLE: Receive Remaining Quantity ===

-- Get remaining quantity first
SELECT 
    id AS po_item_id,
    (quantity_ordered - quantity_received) AS qty_remaining
FROM purchase_order_items
WHERE purchase_order_id = 'po-uuid-here';

-- Then receive remaining
SELECT receive_purchase_order_item(
    p_po_item_id := 'item-uuid-here',
    p_qty_received := 50,  -- Remaining quantity
    p_warehouse_id := 'warehouse-uuid-here'
);

=== EXAMPLE: Bulk Receive All Items ===

-- Receive all remaining items in PO at once
SELECT receive_purchase_order_bulk(
    p_po_id := 'po-uuid-here',
    p_warehouse_id := 'warehouse-uuid-here',
    p_shelf_location_id := 'shelf-uuid-here',
    p_received_by_user_id := 'user-uuid-here',
    p_notes := 'Bulk receive all items'
);

-- Response:
{
    "success": true,
    "items_received": 5,
    "items_failed": 0,
    "errors": []
}

=== EXAMPLE: Error Cases ===

-- Error: Quantity exceeds remaining
SELECT receive_purchase_order_item(
    p_po_item_id := 'item-uuid-here',
    p_qty_received := 999999,
    p_warehouse_id := 'warehouse-uuid-here'
);

-- Response:
{
    "success": false,
    "error": "Quantity received exceeds remaining quantity",
    "qty_remaining": 50,
    "qty_attempted": 999999
}

=== QUERY: Check PO Receiving Status ===

-- View pending items
SELECT * FROM v_po_pending_items 
WHERE purchase_order_id = 'po-uuid-here';

-- View stock movements for this PO
SELECT * FROM v_stock_movement_history
WHERE reference_type = 'purchase_order'
AND reference_id = 'po-uuid-here'
ORDER BY movement_date DESC;

*/

-- ============================================
-- MODULE PURCHASING : VIEWS
-- ============================================

-- ============================================
-- VIEW: PURCHASE ORDER SUMMARY
-- ============================================
CREATE OR REPLACE VIEW v_purchase_order_summary AS
SELECT 
    po.id,
    po.po_number,
    po.po_date,
    po.status,
    po.payment_status,
    
    -- Supplier Info
    s.id AS supplier_id,
    s.name AS supplier_name,
    s.phone AS supplier_phone,
    s.email AS supplier_email,
    sc.name AS supplier_contact_name,
    sc.phone AS supplier_contact_phone,
    
    -- Warehouse Info
    w.id AS warehouse_id,
    w.name AS warehouse_name,
    w.code AS warehouse_code,
    
    -- Financial Summary
    po.subtotal,
    po.tax_amount,
    po.total_costs,
    po.total_discounts,
    po.total_amount,
    
    -- Item Summary
    COUNT(poi.id) AS total_items,
    SUM(poi.quantity_ordered) AS total_quantity_ordered,
    SUM(poi.quantity_received) AS total_quantity_received,
    
    -- Delivery
    po.expected_delivery_date,
    po.delivery_address,
    
    -- Approval
    po.approved_date,
    e.id AS approved_by_id,
    up_approver.full_name AS approved_by_name,
    
    -- Metadata
    po.payment_terms,
    po.reference_number,
    po.notes,
    po.submitted_date,
    up_creator.full_name AS created_by_name,
    po.created_at,
    po.updated_at
    
FROM purchase_orders po
LEFT JOIN suppliers s ON po.supplier_id = s.id
LEFT JOIN supplier_contacts sc ON po.supplier_contact_id = sc.id
LEFT JOIN warehouses w ON po.warehouse_id = w.id
LEFT JOIN employees e ON po.approved_by_user_id = e.id
LEFT JOIN user_profiles up_approver ON e.id = up_approver.id
LEFT JOIN user_profiles up_creator ON po.created_by_user_id = up_creator.id
LEFT JOIN purchase_order_items poi ON po.id = poi.purchase_order_id 
    AND poi.deleted_at IS NULL
WHERE po.deleted_at IS NULL
GROUP BY 
    po.id, po.po_number, po.po_date, po.status, po.payment_status,
    s.id, s.name, s.phone, s.email,
    sc.name, sc.phone,
    w.id, w.name, w.code,
    po.subtotal, po.tax_amount, po.total_costs, po.total_discounts, po.total_amount,
    po.expected_delivery_date, po.delivery_address,
    po.approved_date, e.id, up_approver.full_name,
    po.payment_terms, po.reference_number, po.notes, po.submitted_date,
    up_creator.full_name, po.created_at, po.updated_at
ORDER BY po.po_date DESC, po.created_at DESC;

COMMENT ON VIEW v_purchase_order_summary IS 'Purchase order list with summary information (for PO listing/grid)';

-- ============================================
-- VIEW: PURCHASE ORDER DETAILS
-- ============================================
CREATE OR REPLACE VIEW v_purchase_order_details AS
SELECT 
    po.id AS purchase_order_id,
    po.po_number,
    po.po_date,
    po.status,
    po.payment_status,
    
    -- Supplier Info
    s.id AS supplier_id,
    s.name AS supplier_name,
    s.phone AS supplier_phone,
    s.email AS supplier_email,
    s.address AS supplier_address,
    sc.name AS supplier_contact_name,
    sc.phone AS supplier_contact_phone,
    sc.email AS supplier_contact_email,
    
    -- Warehouse Info
    w.id AS warehouse_id,
    w.name AS warehouse_name,
    w.code AS warehouse_code,
    w.address AS warehouse_address,
    
    -- Item Details
    poi.id AS item_id,
    poi.line_number,
    p.id AS item_id,
    p.name AS item_name,
    ip.id AS inventory_item_id,
    ip.sku,
    ip.barcode,
    u.name AS unit_name,
    u.symbol AS unit_symbol,
    
    -- Quantity
    poi.quantity_ordered,
    poi.quantity_received,
    (poi.quantity_ordered - poi.quantity_received) AS quantity_pending,
    CASE 
        WHEN poi.quantity_received >= poi.quantity_ordered THEN true 
        ELSE false 
    END AS is_fully_received,
    
    -- Pricing
    poi.unit_cost,
    poi.discount_percent,
    poi.discount_amount,
    poi.tax_percent,
    poi.tax_amount,
    poi.subtotal AS item_subtotal,
    poi.total_amount AS item_total,
    poi.notes AS item_notes,
    
    -- PO Totals
    po.subtotal AS po_subtotal,
    po.tax_amount AS po_tax_amount,
    po.total_costs AS po_total_costs,
    po.total_discounts AS po_total_discounts,
    po.total_amount AS po_total_amount,
    
    -- Delivery
    po.expected_delivery_date,
    po.delivery_address,
    
    -- Approval
    po.approved_date,
    up_approver.full_name AS approved_by_name,
    
    -- Metadata
    po.payment_terms,
    po.reference_number,
    po.notes AS po_notes,
    po.submitted_date,
    up_creator.full_name AS created_by_name,
    po.created_at,
    po.updated_at
    
FROM purchase_orders po
LEFT JOIN suppliers s ON po.supplier_id = s.id
LEFT JOIN supplier_contacts sc ON po.supplier_contact_id = sc.id
LEFT JOIN warehouses w ON po.warehouse_id = w.id
LEFT JOIN employees e ON po.approved_by_user_id = e.id
LEFT JOIN user_profiles up_approver ON e.id = up_approver.id
LEFT JOIN user_profiles up_creator ON po.created_by_user_id = up_creator.id
LEFT JOIN purchase_order_items poi ON po.id = poi.purchase_order_id 
    AND poi.deleted_at IS NULL
LEFT JOIN inventory_items ip ON poi.inventory_item_id = ip.id
LEFT JOIN items p ON ip.item_id = p.id
LEFT JOIN units u ON ip.unit_id = u.id
WHERE po.deleted_at IS NULL
ORDER BY po.po_date DESC, po.created_at DESC, poi.line_number ASC;

COMMENT ON VIEW v_purchase_order_details IS 'Complete purchase order details with all items (for PO detail view/print)';

-- ============================================
-- VIEW: PO COSTS BREAKDOWN
-- ============================================
CREATE OR REPLACE VIEW v_po_costs_breakdown AS
SELECT 
    pc.id,
    pc.purchase_order_id,
    po.po_number,
    pct.code AS cost_type_code,
    pct.name AS cost_type_name,
    pc.amount,
    pc.notes,
    pc.created_at
FROM po_costs pc
JOIN purchase_orders po ON pc.purchase_order_id = po.id
JOIN po_cost_types pct ON pc.cost_type_id = pct.id
WHERE pc.deleted_at IS NULL
AND po.deleted_at IS NULL
ORDER BY po.po_number, pct.display_order;

COMMENT ON VIEW v_po_costs_breakdown IS 'Purchase order additional costs breakdown (shipping, fees, etc)';

-- ============================================
-- VIEW: PO DISCOUNTS BREAKDOWN
-- ============================================
CREATE OR REPLACE VIEW v_po_discounts_breakdown AS
SELECT 
    pd.id,
    pd.purchase_order_id,
    po.po_number,
    pdt.code AS discount_type_code,
    pdt.name AS discount_type_name,
    pd.amount,
    pd.notes,
    pd.created_at
FROM po_discounts pd
JOIN purchase_orders po ON pd.purchase_order_id = po.id
JOIN po_discount_types pdt ON pd.discount_type_id = pdt.id
WHERE pd.deleted_at IS NULL
AND po.deleted_at IS NULL
ORDER BY po.po_number, pdt.display_order;

COMMENT ON VIEW v_po_discounts_breakdown IS 'Purchase order discounts breakdown (vouchers, bulk discount, etc)';

-- ============================================
-- VIEW: PO PENDING ITEMS (Not Fully Received)
-- ============================================
CREATE OR REPLACE VIEW v_po_pending_items AS
SELECT 
    po.id AS purchase_order_id,
    po.po_number,
    po.po_date,
    po.status,
    s.name AS supplier_name,
    poi.id AS item_id,
    poi.line_number,
    p.name AS item_name,
    ip.sku,
    poi.quantity_ordered,
    poi.quantity_received,
    (poi.quantity_ordered - poi.quantity_received) AS quantity_pending,
    u.symbol AS unit,
    po.expected_delivery_date
FROM purchase_orders po
JOIN purchase_order_items poi ON po.id = poi.purchase_order_id
JOIN inventory_items ip ON poi.inventory_item_id = ip.id
JOIN items p ON ip.item_id = p.id
JOIN units u ON ip.unit_id = u.id
JOIN suppliers s ON po.supplier_id = s.id
WHERE po.deleted_at IS NULL
AND poi.deleted_at IS NULL
AND poi.quantity_received < poi.quantity_ordered
AND po.status NOT IN ('cancelled', 'received')
ORDER BY po.expected_delivery_date ASC NULLS LAST, po.po_date DESC;

COMMENT ON VIEW v_po_pending_items IS 'Purchase order items pending delivery (not fully received)';

-- ============================================
-- VIEW: PO STATISTICS (Dashboard/Reporting)
-- ============================================
CREATE OR REPLACE VIEW v_po_statistics AS
SELECT 
    po.status,
    COUNT(po.id) AS total_po,
    SUM(po.total_amount) AS total_value,
    AVG(po.total_amount) AS avg_value,
    COUNT(DISTINCT po.supplier_id) AS total_suppliers
FROM purchase_orders po
WHERE po.deleted_at IS NULL
GROUP BY po.status;

COMMENT ON VIEW v_po_statistics IS 'Purchase order statistics by status (for dashboard)';

-- ============================================
-- MODULE SALES : FUNCTIONS & TRIGGERS
-- ============================================

-- ============================================
-- FUNCTION: Generate Sales Order Number
-- ============================================
CREATE OR REPLACE FUNCTION generate_sales_order_number()
RETURNS TRIGGER AS $$
DECLARE
    next_seq INTEGER;
    date_part VARCHAR(10);
BEGIN
    date_part := TO_CHAR(NEW.order_date, 'YYYYMMDD');
    
    SELECT COALESCE(MAX(SUBSTRING(order_number, 13)::INTEGER), 0) + 1
    INTO next_seq
    FROM sales_orders
    WHERE order_number LIKE 'SO-' || date_part || '%'
    AND deleted_at IS NULL;
    
    NEW.order_number := 'SO-' || date_part || '-' || LPAD(next_seq::TEXT, 4, '0');
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_generate_sales_order_number
BEFORE INSERT ON sales_orders
FOR EACH ROW 
WHEN (NEW.order_number IS NULL OR NEW.order_number = '')
EXECUTE FUNCTION generate_sales_order_number();

-- ============================================
-- FUNCTION: Set Default Delivery Address
-- ============================================
CREATE OR REPLACE FUNCTION set_sales_order_delivery_address()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.delivery_address IS NULL THEN
        SELECT up.address INTO NEW.delivery_address
        FROM customers c
        JOIN user_profiles up ON c.id = up.id
        WHERE c.id = NEW.customer_id;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_set_sales_order_delivery_address
BEFORE INSERT ON sales_orders
FOR EACH ROW 
EXECUTE FUNCTION set_sales_order_delivery_address();

-- ============================================
-- FUNCTION: Calculate Sales Order Item Amounts
-- ============================================
CREATE OR REPLACE FUNCTION calculate_sales_order_item_amounts()
RETURNS TRIGGER AS $$
DECLARE
    v_sales_partner_id UUID;
    v_commission_rate NUMERIC(5,2);
BEGIN
    -- Calculate subtotal
    NEW.subtotal := NEW.quantity_ordered * NEW.unit_price;
    
    -- Calculate discount_amount from percent if not provided
    IF NEW.discount_percent > 0 AND NEW.discount_amount = 0 THEN
        NEW.discount_amount := NEW.subtotal * (NEW.discount_percent / 100);
    END IF;
    
    -- Calculate tax_amount from percent if not provided
    IF NEW.tax_percent > 0 AND NEW.tax_amount = 0 THEN
        NEW.tax_amount := (NEW.subtotal - NEW.discount_amount) * (NEW.tax_percent / 100);
    END IF;
    
    -- Calculate total_amount
    NEW.total_amount := NEW.subtotal - NEW.discount_amount + NEW.tax_amount;
    
    -- Calculate commission if sales partner exists
    SELECT sales_partner_id INTO v_sales_partner_id
    FROM sales_orders
    WHERE id = NEW.sales_order_id;
    
    IF v_sales_partner_id IS NOT NULL THEN
        -- Determine commission rate
        IF NEW.commission_rate IS NOT NULL AND NEW.commission_rate > 0 THEN
            v_commission_rate := NEW.commission_rate;
        ELSE
            -- Get partner commission rate
            SELECT 
                COALESCE(commission_rate_item, global_commission, 0)
            INTO v_commission_rate
            FROM business_partners
            WHERE id = v_sales_partner_id;
            
            NEW.commission_rate := v_commission_rate;
        END IF;
        
        -- Calculate commission amount
        NEW.commission_amount := (NEW.subtotal - NEW.discount_amount) * (v_commission_rate / 100);
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_calculate_sales_order_item_amounts
BEFORE INSERT OR UPDATE ON sales_order_items
FOR EACH ROW 
EXECUTE FUNCTION calculate_sales_order_item_amounts();

-- ============================================
-- FUNCTION: Update Sales Order Header Totals
-- ============================================
CREATE OR REPLACE FUNCTION update_sales_order_header_totals()
RETURNS TRIGGER AS $$
DECLARE
    v_order_id UUID;
    v_subtotal NUMERIC(15,2);
    v_tax_amount NUMERIC(15,2);
    v_discount_amount NUMERIC(15,2);
    v_commission_amount NUMERIC(15,2);
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_order_id := OLD.sales_order_id;
    ELSE
        v_order_id := NEW.sales_order_id;
    END IF;
    
    -- Calculate totals from items
    SELECT 
        COALESCE(SUM(subtotal), 0),
        COALESCE(SUM(tax_amount), 0),
        COALESCE(SUM(discount_amount), 0),
        COALESCE(SUM(commission_amount), 0)
    INTO 
        v_subtotal,
        v_tax_amount,
        v_discount_amount,
        v_commission_amount
    FROM sales_order_items
    WHERE sales_order_id = v_order_id
    AND deleted_at IS NULL;
    
    -- Update order header
    UPDATE sales_orders
    SET 
        subtotal = v_subtotal,
        tax_amount = v_tax_amount,
        discount_amount = v_discount_amount,
        commission_amount = v_commission_amount,
        total_amount = v_subtotal + v_tax_amount - v_discount_amount + shipping_cost,
        updated_at = NOW()
    WHERE id = v_order_id;
    
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_sales_order_totals_after_item_insert
AFTER INSERT ON sales_order_items
FOR EACH ROW EXECUTE FUNCTION update_sales_order_header_totals();

CREATE TRIGGER trigger_update_sales_order_totals_after_item_update
AFTER UPDATE ON sales_order_items
FOR EACH ROW EXECUTE FUNCTION update_sales_order_header_totals();

CREATE TRIGGER trigger_update_sales_order_totals_after_item_delete
AFTER DELETE ON sales_order_items
FOR EACH ROW EXECUTE FUNCTION update_sales_order_header_totals();

-- ============================================
-- FUNCTION: Auto-set Line Number
-- ============================================
CREATE OR REPLACE FUNCTION set_sales_order_item_line_number()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.line_number IS NULL THEN
        SELECT COALESCE(MAX(line_number), 0) + 1
        INTO NEW.line_number
        FROM sales_order_items
        WHERE sales_order_id = NEW.sales_order_id
        AND deleted_at IS NULL;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_set_sales_order_item_line_number
BEFORE INSERT ON sales_order_items
FOR EACH ROW 
EXECUTE FUNCTION set_sales_order_item_line_number();

-- ============================================
-- FUNCTION: CONFIRM SALES ORDER
-- ============================================
CREATE OR REPLACE FUNCTION confirm_sales_order(
    p_order_id UUID,
    p_confirmed_by_user_id UUID DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_order_status sales_order_status;
    v_item_count INTEGER;
BEGIN
    SELECT status INTO v_order_status
    FROM sales_orders
    WHERE id = p_order_id
    AND deleted_at IS NULL;
    
    IF v_order_status IS NULL THEN
        RETURN json_build_object('success', false, 'error', 'Sales order not found');
    END IF;
    
    IF v_order_status != 'draft' THEN
        RETURN json_build_object('success', false, 'error', 'Only draft orders can be confirmed', 'current_status', v_order_status);
    END IF;
    
    SELECT COUNT(*) INTO v_item_count
    FROM sales_order_items
    WHERE sales_order_id = p_order_id AND deleted_at IS NULL;
    
    IF v_item_count = 0 THEN
        RETURN json_build_object('success', false, 'error', 'Cannot confirm order without items');
    END IF;
    
    UPDATE sales_orders
    SET status = 'confirmed', confirmed_date = NOW(), updated_by_user_id = p_confirmed_by_user_id, updated_at = NOW()
    WHERE id = p_order_id;
    
    RETURN json_build_object('success', true, 'message', 'Sales order confirmed successfully', 'order_id', p_order_id, 'status', 'confirmed');
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object('success', false, 'error', 'Database error: ' || SQLERRM);
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- FUNCTION: SHIP SALES ORDER
-- ============================================
CREATE OR REPLACE FUNCTION ship_sales_order(
    p_order_id UUID,
    p_shipped_by_user_id UUID DEFAULT NULL,
    p_tracking_number VARCHAR DEFAULT NULL,
    p_shipping_method VARCHAR DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_order_status sales_order_status;
    v_warehouse_id UUID;
    v_item RECORD;
    v_movement_type_id UUID;
    v_movement_count INTEGER := 0;
    v_insufficient_stock BOOLEAN := false;
    v_insufficient_items TEXT[] := ARRAY[]::TEXT[];
BEGIN
    SELECT status, warehouse_id INTO v_order_status, v_warehouse_id
    FROM sales_orders WHERE id = p_order_id AND deleted_at IS NULL;
    
    IF v_order_status IS NULL THEN
        RETURN json_build_object('success', false, 'error', 'Sales order not found');
    END IF;
    
    IF v_order_status NOT IN ('confirmed', 'processing', 'ready_to_ship') THEN
        RETURN json_build_object('success', false, 'error', 'Only confirmed/processing/ready_to_ship orders can be shipped', 'current_status', v_order_status);
    END IF;
    
    SELECT id INTO v_movement_type_id FROM movement_types WHERE code = 'SALE' AND deleted_at IS NULL;
    
    IF v_movement_type_id IS NULL THEN
        RETURN json_build_object('success', false, 'error', 'Movement type SALE not found');
    END IF;
    
    -- Check stock availability
    FOR v_item IN 
        SELECT soi.id, soi.inventory_item_id, soi.quantity_ordered, soi.quantity_shipped, soi.unit_cost, soi.notes,
               p.name AS item_name, ip.sku, (soi.quantity_ordered - soi.quantity_shipped) AS qty_to_ship,
               COALESCE(SUM(sm.quantity), 0) + ip.initial_stock_quantity AS current_stock
        FROM sales_order_items soi
        JOIN inventory_items ip ON soi.inventory_item_id = ip.id
        JOIN items p ON ip.item_id = p.id
        LEFT JOIN stock_movements sm ON ip.id = sm.inventory_item_id AND sm.deleted_at IS NULL
        WHERE soi.sales_order_id = p_order_id AND soi.deleted_at IS NULL
        GROUP BY soi.id, soi.inventory_item_id, soi.quantity_ordered, soi.quantity_shipped, soi.unit_cost, soi.notes, p.name, ip.sku, ip.initial_stock_quantity
        HAVING (soi.quantity_ordered - soi.quantity_shipped) > 0
    LOOP
        IF v_item.current_stock < v_item.qty_to_ship THEN
            v_insufficient_stock := true;
            v_insufficient_items := array_append(v_insufficient_items, v_item.item_name || ' (SKU: ' || v_item.sku || ') - Need: ' || v_item.qty_to_ship || ', Available: ' || v_item.current_stock);
        END IF;
    END LOOP;
    
    IF v_insufficient_stock THEN
        RETURN json_build_object('success', false, 'error', 'Insufficient stock for some items', 'insufficient_items', v_insufficient_items);
    END IF;
    
    -- Create stock movements
    FOR v_item IN 
        SELECT soi.id, soi.inventory_item_id, soi.unit_cost, soi.notes, (soi.quantity_ordered - soi.quantity_shipped) AS qty_to_ship
        FROM sales_order_items soi
        WHERE soi.sales_order_id = p_order_id AND soi.deleted_at IS NULL AND (soi.quantity_ordered - soi.quantity_shipped) > 0
        ORDER BY soi.line_number
    LOOP
        INSERT INTO stock_movements (movement_type_id, inventory_item_id, quantity, unit_cost, warehouse_id, reference_type, reference_id, movement_date, notes, created_by_user_id)
        VALUES (v_movement_type_id, v_item.inventory_item_id, v_item.qty_to_ship, v_item.unit_cost, v_warehouse_id, 'sales_order', p_order_id, NOW(), v_item.notes, p_shipped_by_user_id);
        
        UPDATE sales_order_items SET quantity_shipped = quantity_ordered, updated_by_user_id = p_shipped_by_user_id, updated_at = NOW()
        WHERE id = v_item.id;
        
        v_movement_count := v_movement_count + 1;
    END LOOP;
    
    UPDATE sales_orders
    SET status = 'shipped', shipped_date = NOW(), tracking_number = COALESCE(p_tracking_number, tracking_number), 
        shipping_method = COALESCE(p_shipping_method, shipping_method), updated_by_user_id = p_shipped_by_user_id, updated_at = NOW()
    WHERE id = p_order_id;
    
    RETURN json_build_object('success', true, 'message', 'Sales order shipped successfully', 'order_id', p_order_id, 'movements_created', v_movement_count, 'status', 'shipped');
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object('success', false, 'error', 'Database error: ' || SQLERRM);
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- FUNCTION: DELIVER SALES ORDER
-- ============================================
CREATE OR REPLACE FUNCTION deliver_sales_order(
    p_order_id UUID,
    p_delivered_by_user_id UUID DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_order_status sales_order_status;
BEGIN
    SELECT status INTO v_order_status FROM sales_orders WHERE id = p_order_id AND deleted_at IS NULL;
    
    IF v_order_status IS NULL THEN
        RETURN json_build_object('success', false, 'error', 'Sales order not found');
    END IF;
    
    IF v_order_status != 'shipped' THEN
        RETURN json_build_object('success', false, 'error', 'Only shipped orders can be marked as delivered', 'current_status', v_order_status);
    END IF;
    
    UPDATE sales_orders SET status = 'delivered', delivered_date = NOW(), updated_by_user_id = p_delivered_by_user_id, updated_at = NOW()
    WHERE id = p_order_id;
    
    RETURN json_build_object('success', true, 'message', 'Sales order marked as delivered', 'order_id', p_order_id, 'status', 'delivered');
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object('success', false, 'error', 'Database error: ' || SQLERRM);
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- FUNCTION: Generate Commission Number
-- ============================================
CREATE OR REPLACE FUNCTION generate_commission_number()
RETURNS TRIGGER AS $$
DECLARE
    next_seq INTEGER;
    date_part VARCHAR(10);
BEGIN
    date_part := TO_CHAR(NEW.transaction_date, 'YYYYMMDD');
    SELECT COALESCE(MAX(SUBSTRING(commission_number, 14)::INTEGER), 0) + 1 INTO next_seq
    FROM partner_commissions WHERE commission_number LIKE 'COM-' || date_part || '%' AND deleted_at IS NULL;
    NEW.commission_number := 'COM-' || date_part || '-' || LPAD(next_seq::TEXT, 4, '0');
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_generate_commission_number
BEFORE INSERT ON partner_commissions
FOR EACH ROW WHEN (NEW.commission_number IS NULL OR NEW.commission_number = '')
EXECUTE FUNCTION generate_commission_number();

-- ============================================
-- FUNCTION: Generate Partner Invoice Number
-- ============================================
CREATE OR REPLACE FUNCTION generate_partner_invoice_number()
RETURNS TRIGGER AS $$
DECLARE
    next_seq INTEGER;
    date_part VARCHAR(10);
BEGIN
    date_part := TO_CHAR(NEW.invoice_date, 'YYYYMMDD');
    SELECT COALESCE(MAX(SUBSTRING(invoice_number, 15)::INTEGER), 0) + 1 INTO next_seq
    FROM partner_invoices WHERE invoice_number LIKE 'PINV-' || date_part || '%' AND deleted_at IS NULL;
    NEW.invoice_number := 'PINV-' || date_part || '-' || LPAD(next_seq::TEXT, 4, '0');
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_generate_partner_invoice_number
BEFORE INSERT ON partner_invoices
FOR EACH ROW WHEN (NEW.invoice_number IS NULL OR NEW.invoice_number = '')
EXECUTE FUNCTION generate_partner_invoice_number();

-- ============================================
-- FUNCTION: Generate Partner Payment Number
-- ============================================
CREATE OR REPLACE FUNCTION generate_partner_payment_number()
RETURNS TRIGGER AS $$
DECLARE
    next_seq INTEGER;
    date_part VARCHAR(10);
BEGIN
    date_part := TO_CHAR(NEW.payment_date, 'YYYYMMDD');
    SELECT COALESCE(MAX(SUBSTRING(payment_number, 15)::INTEGER), 0) + 1 INTO next_seq
    FROM partner_payments WHERE payment_number LIKE 'PPAY-' || date_part || '%' AND deleted_at IS NULL;
    NEW.payment_number := 'PPAY-' || date_part || '-' || LPAD(next_seq::TEXT, 4, '0');
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_generate_partner_payment_number
BEFORE INSERT ON partner_payments
FOR EACH ROW WHEN (NEW.payment_number IS NULL OR NEW.payment_number = '')
EXECUTE FUNCTION generate_partner_payment_number();

-- ============================================
-- FUNCTION: Auto-create Commission from Sales Order
-- ============================================
CREATE OR REPLACE FUNCTION create_commission_from_sales_order()
RETURNS TRIGGER AS $$
DECLARE
    v_customer_name VARCHAR(200);
BEGIN
    IF NEW.status IN ('shipped', 'delivered') AND NEW.sales_partner_id IS NOT NULL THEN
        IF NOT EXISTS (SELECT 1 FROM partner_commissions WHERE transaction_type = 'sales_order' AND transaction_id = NEW.id AND deleted_at IS NULL) THEN
            SELECT CASE WHEN c.customer_type ='company' THEN c.company_name ELSE up.full_name END INTO v_customer_name
            FROM customers c JOIN user_profiles up ON c.id = up.id WHERE c.id = NEW.customer_id;
            
            INSERT INTO partner_commissions (partner_id, transaction_type, transaction_id, transaction_number, transaction_date, customer_id, customer_name, sales_amount, commission_rate, commission_amount, commission_type, status)
            VALUES (NEW.sales_partner_id, 'sales_order', NEW.id, NEW.order_number, NEW.shipped_date, NEW.customer_id, v_customer_name, NEW.total_amount, 
                    (NEW.commission_amount / NULLIF(NEW.total_amount, 0)) * 100, NEW.commission_amount, 'item', 'approved');
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_create_commission_from_sales_order
AFTER INSERT OR UPDATE ON sales_orders
FOR EACH ROW EXECUTE FUNCTION create_commission_from_sales_order();

-- ============================================
-- FUNCTION: Update Partner Invoice Totals
-- ============================================
CREATE OR REPLACE FUNCTION update_partner_invoice_totals()
RETURNS TRIGGER AS $$
DECLARE
    v_invoice_id UUID;
    v_total_sales NUMERIC(15,2);
    v_total_commission NUMERIC(15,2);
    v_total_transactions INTEGER;
    v_adjustment NUMERIC(15,2);
BEGIN
    v_invoice_id := CASE WHEN TG_OP = 'DELETE' THEN OLD.partner_invoice_id ELSE NEW.partner_invoice_id END;
    
    SELECT COALESCE(SUM(sales_amount), 0), COALESCE(SUM(commission_amount), 0), COUNT(*)
    INTO v_total_sales, v_total_commission, v_total_transactions
    FROM partner_invoice_items WHERE partner_invoice_id = v_invoice_id AND deleted_at IS NULL;
    
    SELECT adjustment_amount INTO v_adjustment FROM partner_invoices WHERE id = v_invoice_id;
    
    UPDATE partner_invoices
    SET total_sales = v_total_sales, total_commission = v_total_commission, total_transactions = v_total_transactions,
        invoice_amount = v_total_sales - v_total_commission + COALESCE(v_adjustment, 0),
        outstanding_amount = (v_total_sales - v_total_commission + COALESCE(v_adjustment, 0)) - paid_amount, updated_at = NOW()
    WHERE id = v_invoice_id;
    
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_partner_invoice_totals_after_item_insert
AFTER INSERT ON partner_invoice_items FOR EACH ROW EXECUTE FUNCTION update_partner_invoice_totals();

CREATE TRIGGER trigger_update_partner_invoice_totals_after_item_update
AFTER UPDATE ON partner_invoice_items FOR EACH ROW EXECUTE FUNCTION update_partner_invoice_totals();

CREATE TRIGGER trigger_update_partner_invoice_totals_after_item_delete
AFTER DELETE ON partner_invoice_items FOR EACH ROW EXECUTE FUNCTION update_partner_invoice_totals();

-- ============================================
-- FUNCTION: Update Invoice Payment Status
-- ============================================
CREATE OR REPLACE FUNCTION update_partner_invoice_payment_status()
RETURNS TRIGGER AS $$
DECLARE
    v_invoice_id UUID;
    v_total_paid NUMERIC(15,2);
    v_invoice_amount NUMERIC(15,2);
    v_new_payment_status payment_status;
BEGIN
    v_invoice_id := CASE WHEN TG_OP = 'DELETE' THEN OLD.partner_invoice_id ELSE NEW.partner_invoice_id END;
    IF v_invoice_id IS NULL THEN RETURN NULL; END IF;
    
    SELECT COALESCE(SUM(amount), 0) INTO v_total_paid
    FROM partner_payments WHERE partner_invoice_id = v_invoice_id AND status IN ('verified', 'cleared') AND deleted_at IS NULL;
    
    SELECT invoice_amount INTO v_invoice_amount FROM partner_invoices WHERE id = v_invoice_id;
    
    v_new_payment_status := CASE WHEN v_total_paid = 0 THEN 'unpaid' WHEN v_total_paid >= v_invoice_amount THEN 'paid' ELSE 'partial' END;
    
    UPDATE partner_invoices
    SET paid_amount = v_total_paid, outstanding_amount = v_invoice_amount - v_total_paid, payment_status = v_new_payment_status,
        status = CASE WHEN v_new_payment_status = 'paid' THEN 'paid' ELSE status END, updated_at = NOW()
    WHERE id = v_invoice_id;
    
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_invoice_payment_after_payment_insert
AFTER INSERT ON partner_payments FOR EACH ROW EXECUTE FUNCTION update_partner_invoice_payment_status();

CREATE TRIGGER trigger_update_invoice_payment_after_payment_update
AFTER UPDATE ON partner_payments FOR EACH ROW EXECUTE FUNCTION update_partner_invoice_payment_status();

CREATE TRIGGER trigger_update_invoice_payment_after_payment_delete
AFTER DELETE ON partner_payments FOR EACH ROW EXECUTE FUNCTION update_partner_invoice_payment_status();

-- ============================================
-- FUNCTION: Auto-set Line Number for Invoice Items
-- ============================================
CREATE OR REPLACE FUNCTION set_partner_invoice_item_line_number()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.line_number IS NULL THEN
        SELECT COALESCE(MAX(line_number), 0) + 1 INTO NEW.line_number
        FROM partner_invoice_items WHERE partner_invoice_id = NEW.partner_invoice_id AND deleted_at IS NULL;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_set_partner_invoice_item_line_number
BEFORE INSERT ON partner_invoice_items FOR EACH ROW EXECUTE FUNCTION set_partner_invoice_item_line_number();

-- ============================================
-- PART 3: VIEWS
-- ============================================

-- ============================================
-- VIEW: BUSINESS PARTNERS WITH DETAILS
-- ============================================
CREATE OR REPLACE VIEW v_business_partners AS
SELECT 
    bp.id,
    bp.partner_type,
    bp.relationship_type,
    bp.is_main_office,
    
    -- Display Name
    CASE 
        WHEN bp.partner_type = 'company' THEN bp.company_name
        ELSE up.full_name
    END AS partner_name,
    
    -- Contact Info
    up.phone,
    up.email,
    COALESCE(bp.company_address, up.address) AS address,
    
    -- Hierarchy
    bp.parent_partner_id,
    CASE 
        WHEN parent_bp.partner_type = 'company' THEN parent_bp.company_name
        ELSE parent_up.full_name
    END AS parent_partner_name,
    
    -- Warehouse
    bp.warehouse_id,
    w.name AS warehouse_name,
    w.code AS warehouse_code,
    
    -- Capabilities
    bp.can_refer,
    bp.can_sell,
    bp.can_collect_payment,
    
    -- Commission Rates
    bp.commission_rate_service,
    bp.commission_rate_item,
    bp.global_commission,
    
    -- Status
    bp.is_active,
    
    -- Stats
    COUNT(DISTINCT so_sales.id) AS total_sales_orders,
    COALESCE(SUM(so_sales.total_amount), 0) AS total_sales_amount,
    COALESCE(SUM(so_sales.commission_amount), 0) AS total_commission_earned,
    COUNT(DISTINCT so_collect.id) AS total_collections,
    COALESCE(SUM(so_collect.total_amount), 0) AS total_collected_amount,
    
    -- Metadata
    bp.created_at,
    bp.updated_at
    
FROM business_partners bp
JOIN user_profiles up ON bp.id = up.id
LEFT JOIN business_partners parent_bp ON bp.parent_partner_id = parent_bp.id
LEFT JOIN user_profiles parent_up ON parent_bp.id = parent_up.id
LEFT JOIN warehouses w ON bp.warehouse_id = w.id
LEFT JOIN sales_orders so_sales ON bp.id = so_sales.sales_partner_id AND so_sales.deleted_at IS NULL
LEFT JOIN sales_orders so_collect ON bp.id = so_collect.payment_collector_id AND so_collect.deleted_at IS NULL
WHERE bp.deleted_at IS NULL
GROUP BY 
    bp.id, bp.partner_type, bp.relationship_type, bp.is_main_office,
    bp.company_name, up.full_name, up.phone, up.email, bp.company_address, up.address,
    bp.parent_partner_id, parent_bp.partner_type, parent_bp.company_name, parent_up.full_name,
    bp.warehouse_id, w.name, w.code,
    bp.can_refer, bp.can_sell, bp.can_collect_payment,
    bp.commission_rate_service, bp.commission_rate_item, bp.global_commission,
    bp.is_active, bp.created_at, bp.updated_at
ORDER BY bp.relationship_type, bp.partner_name;

COMMENT ON VIEW v_business_partners IS 'Business partners with details and performance statistics';

-- ============================================
-- VIEW: SALES ORDER SUMMARY
-- ============================================
CREATE OR REPLACE VIEW v_sales_order_summary AS
SELECT 
    so.id,
    so.order_number,
    so.order_date,
    so.status,
    so.payment_status,
    
    -- Customer Info
    c.id AS customer_id,
    CASE WHEN c.customer_type ='company' THEN c.company_name ELSE up_customer.full_name END AS customer_name,
    up_customer.phone AS customer_phone,
    
    -- Sales Partner
    bp_sales.id AS sales_partner_id,
    CASE WHEN bp_sales.partner_type = 'company' THEN bp_sales.company_name ELSE up_sales.full_name END AS sales_partner_name,
    
    -- Payment Collector
    bp_collect.id AS payment_collector_id,
    CASE WHEN bp_collect.partner_type = 'company' THEN bp_collect.company_name ELSE up_collect.full_name END AS payment_collector_name,
    
    -- Sales Channel
    sc.name AS sales_channel_name,
    sc.channel_type,
    
    -- Warehouse
    w.name AS warehouse_name,
    w.code AS warehouse_code,
    
    -- Financial Summary
    so.subtotal,
    so.tax_amount,
    so.discount_amount,
    so.shipping_cost,
    so.total_amount,
    so.paid_amount,
    (so.total_amount - so.paid_amount) AS outstanding_amount,
    so.commission_amount,
    
    -- Item Summary
    COUNT(soi.id) AS total_items,
    SUM(soi.quantity_ordered) AS total_quantity_ordered,
    SUM(soi.quantity_shipped) AS total_quantity_shipped,
    
    -- Dates
    so.delivery_date,
    so.confirmed_date,
    so.shipped_date,
    so.delivered_date,
    
    -- Metadata
    so.notes,
    up_creator.full_name AS created_by_name,
    so.created_at,
    so.updated_at
    
FROM sales_orders so
LEFT JOIN customers c ON so.customer_id = c.id
LEFT JOIN user_profiles up_customer ON c.id = up_customer.id
LEFT JOIN business_partners bp_sales ON so.sales_partner_id = bp_sales.id
LEFT JOIN user_profiles up_sales ON bp_sales.id = up_sales.id
LEFT JOIN business_partners bp_collect ON so.payment_collector_id = bp_collect.id
LEFT JOIN user_profiles up_collect ON bp_collect.id = up_collect.id
LEFT JOIN sales_channels sc ON so.sales_channel_id = sc.id
LEFT JOIN warehouses w ON so.warehouse_id = w.id
LEFT JOIN user_profiles up_creator ON so.created_by_user_id = up_creator.id
LEFT JOIN sales_order_items soi ON so.id = soi.sales_order_id AND soi.deleted_at IS NULL
WHERE so.deleted_at IS NULL
GROUP BY 
    so.id, so.order_number, so.order_date, so.status, so.payment_status,
    c.id, c.company_name, up_customer.full_name, up_customer.phone,
    bp_sales.id, bp_sales.partner_type, bp_sales.company_name, up_sales.full_name,
    bp_collect.id, bp_collect.partner_type, bp_collect.company_name, up_collect.full_name,
    sc.name, sc.channel_type, w.name, w.code,
    so.subtotal, so.tax_amount, so.discount_amount, so.shipping_cost, so.total_amount, so.paid_amount, so.commission_amount,
    so.delivery_date, so.confirmed_date, so.shipped_date, so.delivered_date,
    so.notes, up_creator.full_name, so.created_at, so.updated_at
ORDER BY so.order_date DESC, so.created_at DESC;

COMMENT ON VIEW v_sales_order_summary IS 'Sales order list with summary information';

-- ============================================
-- VIEW: SALES ORDER DETAILS
-- ============================================
CREATE OR REPLACE VIEW v_sales_order_details AS
SELECT 
    so.id AS order_id,
    so.order_number,
    so.order_date,
    so.status,
    so.payment_status,
    
    -- Customer Info
    c.id AS customer_id,
    CASE WHEN c.customer_type ='company' THEN c.company_name ELSE up_customer.full_name END AS customer_name,
    up_customer.phone AS customer_phone,
    up_customer.email AS customer_email,
    up_customer.address AS customer_address,
    
    -- Sales Partner
    CASE WHEN bp_sales.partner_type = 'company' THEN bp_sales.company_name ELSE up_sales.full_name END AS sales_partner_name,
    bp_sales.commission_rate_item AS partner_commission_rate,
    
    -- Payment Collector
    CASE WHEN bp_collect.partner_type = 'company' THEN bp_collect.company_name ELSE up_collect.full_name END AS payment_collector_name,
    
    -- Sales Channel
    sc.name AS sales_channel_name,
    
    -- Warehouse
    w.name AS warehouse_name,
    
    -- Item Details
    soi.id AS item_id,
    soi.line_number,
    p.name AS item_name,
    ip.sku,
    ip.barcode,
    u.symbol AS unit,
    
    -- Quantity
    soi.quantity_ordered,
    soi.quantity_shipped,
    (soi.quantity_ordered - soi.quantity_shipped) AS quantity_pending,
    
    -- Pricing
    soi.unit_price,
    soi.unit_cost,
    (soi.unit_price - soi.unit_cost) AS unit_profit,
    soi.discount_percent,
    soi.discount_amount,
    soi.tax_percent,
    soi.tax_amount,
    soi.subtotal AS item_subtotal,
    soi.total_amount AS item_total,
    
    -- Commission
    soi.commission_rate AS item_commission_rate,
    soi.commission_amount AS item_commission_amount,
    
    -- Item Notes
    soi.notes AS item_notes,
    
    -- Order Totals
    so.subtotal AS order_subtotal,
    so.tax_amount AS order_tax,
    so.discount_amount AS order_discount,
    so.shipping_cost,
    so.total_amount AS order_total,
    so.commission_amount AS order_commission,
    
    -- Delivery
    so.delivery_address,
    so.delivery_date,
    so.shipping_method,
    so.tracking_number,
    
    -- Metadata
    so.notes AS order_notes,
    so.internal_notes,
    up_creator.full_name AS created_by_name,
    so.created_at
    
FROM sales_orders so
LEFT JOIN customers c ON so.customer_id = c.id
LEFT JOIN user_profiles up_customer ON c.id = up_customer.id
LEFT JOIN business_partners bp_sales ON so.sales_partner_id = bp_sales.id
LEFT JOIN user_profiles up_sales ON bp_sales.id = up_sales.id
LEFT JOIN business_partners bp_collect ON so.payment_collector_id = bp_collect.id
LEFT JOIN user_profiles up_collect ON bp_collect.id = up_collect.id
LEFT JOIN sales_channels sc ON so.sales_channel_id = sc.id
LEFT JOIN warehouses w ON so.warehouse_id = w.id
LEFT JOIN user_profiles up_creator ON so.created_by_user_id = up_creator.id
LEFT JOIN sales_order_items soi ON so.id = soi.sales_order_id AND soi.deleted_at IS NULL
LEFT JOIN inventory_items ip ON soi.inventory_item_id = ip.id
LEFT JOIN items p ON ip.item_id = p.id
LEFT JOIN units u ON ip.unit_id = u.id
WHERE so.deleted_at IS NULL
ORDER BY so.order_date DESC, so.created_at DESC, soi.line_number ASC;

COMMENT ON VIEW v_sales_order_details IS 'Complete sales order details with all items and commission';

-- ============================================
-- VIEW: SALES ORDER PENDING SHIPMENT
-- ============================================
CREATE OR REPLACE VIEW v_sales_order_pending_shipment AS
SELECT 
    so.id,
    so.order_number,
    so.order_date,
    so.status,
    CASE WHEN c.customer_type ='company' THEN c.company_name ELSE up_customer.full_name END AS customer_name,
    w.name AS warehouse_name,
    so.delivery_date,
    so.total_amount,
    COUNT(soi.id) AS total_items,
    SUM(soi.quantity_ordered - soi.quantity_shipped) AS total_pending_quantity
FROM sales_orders so
JOIN customers c ON so.customer_id = c.id
JOIN user_profiles up_customer ON c.id = up_customer.id
JOIN warehouses w ON so.warehouse_id = w.id
JOIN sales_order_items soi ON so.id = soi.sales_order_id AND soi.deleted_at IS NULL
WHERE so.deleted_at IS NULL
AND so.status IN ('confirmed', 'processing', 'ready_to_ship')
AND (soi.quantity_ordered - soi.quantity_shipped) > 0
GROUP BY so.id, so.order_number, so.order_date, so.status, c.company_name, up_customer.full_name, w.name, so.delivery_date, so.total_amount
ORDER BY so.delivery_date ASC NULLS LAST, so.order_date ASC;

COMMENT ON VIEW v_sales_order_pending_shipment IS 'Sales orders pending shipment';

-- ============================================
-- VIEW: SALES BY CHANNEL
-- ============================================
CREATE OR REPLACE VIEW v_sales_by_channel AS
SELECT 
    sc.name AS channel_name,
    sc.channel_type,
    COUNT(so.id) AS total_orders,
    SUM(so.total_amount) AS total_sales,
    AVG(so.total_amount) AS avg_order_value,
    SUM(so.commission_amount) AS total_commission
FROM sales_orders so
JOIN sales_channels sc ON so.sales_channel_id = sc.id
WHERE so.deleted_at IS NULL AND so.status NOT IN ('draft', 'cancelled')
GROUP BY sc.name, sc.channel_type
ORDER BY total_sales DESC;

COMMENT ON VIEW v_sales_by_channel IS 'Sales performance by channel';

-- ============================================
-- VIEW: SALES BY PARTNER
-- ============================================
CREATE OR REPLACE VIEW v_sales_by_partner AS
SELECT 
    bp.id AS partner_id,
    CASE WHEN bp.partner_type = 'company' THEN bp.company_name ELSE up.full_name END AS partner_name,
    bp.partner_type,
    bp.relationship_type,
    COUNT(so.id) AS total_orders,
    SUM(so.total_amount) AS total_sales,
    SUM(so.commission_amount) AS total_commission_earned,
    AVG(so.total_amount) AS avg_order_value
FROM sales_orders so
JOIN business_partners bp ON so.sales_partner_id = bp.id
LEFT JOIN user_profiles up ON bp.id = up.id
WHERE so.deleted_at IS NULL AND so.status NOT IN ('draft', 'cancelled')
GROUP BY bp.id, bp.partner_type, bp.company_name, bp.relationship_type, up.full_name
ORDER BY total_sales DESC;

COMMENT ON VIEW v_sales_by_partner IS 'Sales performance by business partner';

-- ============================================
-- VIEW: PARTNER COMMISSION SUMMARY
-- ============================================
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
    
    -- Status Dates
    pc.approved_date,
    pc.invoiced_date,
    pc.paid_date,
    
    -- Invoice Reference
    pc.partner_invoice_id,
    pi.invoice_number,
    
    -- Metadata
    pc.notes,
    pc.created_at
    
FROM partner_commissions pc
JOIN business_partners bp ON pc.partner_id = bp.id
LEFT JOIN user_profiles up ON bp.id = up.id
LEFT JOIN partner_invoices pi ON pc.partner_invoice_id = pi.id
WHERE pc.deleted_at IS NULL
ORDER BY pc.transaction_date DESC, pc.created_at DESC;

COMMENT ON VIEW v_partner_commission_summary IS 'Partner commission tracking with details';

-- ============================================
-- VIEW: PARTNER INVOICE SUMMARY
-- ============================================
CREATE OR REPLACE VIEW v_partner_invoice_summary AS
SELECT 
    pi.id,
    pi.invoice_number,
    pi.invoice_date,
    pi.due_date,
    pi.status,
    pi.payment_status,
    
    -- Payment Collector Info
    bp.id AS payment_collector_id,
    CASE WHEN bp.partner_type = 'company' THEN bp.company_name ELSE up.full_name END AS payment_collector_name,
    bp.partner_type,
    up.phone AS collector_phone,
    up.email AS collector_email,
    
    -- Period
    pi.period_start,
    pi.period_end,
    
    -- Financial Summary
    pi.total_sales,
    pi.total_commission,
    pi.adjustment_amount,
    pi.invoice_amount,
    pi.paid_amount,
    pi.outstanding_amount,
    
    -- Transaction Summary
    pi.total_transactions,
    
    -- Dates
    pi.sent_date,
    CASE 
        WHEN pi.due_date < CURRENT_DATE AND pi.payment_status != 'paid' THEN true 
        ELSE false 
    END AS is_overdue,
    
    -- Metadata
    pi.notes,
    pi.created_at,
    pi.updated_at
    
FROM partner_invoices pi
JOIN business_partners bp ON pi.payment_collector_id = bp.id
LEFT JOIN user_profiles up ON bp.id = up.id
WHERE pi.deleted_at IS NULL
ORDER BY pi.invoice_date DESC, pi.created_at DESC;

COMMENT ON VIEW v_partner_invoice_summary IS 'Partner invoice list with summary';

-- ============================================
-- VIEW: PARTNER INVOICE DETAILS
-- ============================================
CREATE OR REPLACE VIEW v_partner_invoice_details AS
SELECT 
    pi.id AS invoice_id,
    pi.invoice_number,
    pi.invoice_date,
    pi.due_date,
    pi.status,
    pi.payment_status,
    
    -- Payment Collector Info
    CASE WHEN bp.partner_type = 'company' THEN bp.company_name ELSE up_collector.full_name END AS payment_collector_name,
    up_collector.phone AS collector_phone,
    up_collector.email AS collector_email,
    COALESCE(bp.company_address, up_collector.address) AS collector_address,
    
    -- Item Details
    pii.id AS item_id,
    pii.line_number,
    pii.transaction_type,
    pii.transaction_number,
    pii.transaction_date,
    pii.customer_name,
    
    -- Sales Partner (commission receiver)
    CASE WHEN bp_sales.partner_type = 'company' THEN bp_sales.company_name ELSE up_sales.full_name END AS sales_partner_name,
    
    -- Amounts
    pii.sales_amount,
    pii.commission_amount,
    pii.net_amount,
    
    -- Item Notes
    pii.notes AS item_notes,
    
    -- Invoice Totals
    pi.total_sales,
    pi.total_commission,
    pi.adjustment_amount,
    pi.invoice_amount,
    pi.paid_amount,
    pi.outstanding_amount,
    
    -- Metadata
    pi.notes AS invoice_notes,
    pi.terms_conditions,
    pi.created_at
    
FROM partner_invoices pi
JOIN business_partners bp ON pi.payment_collector_id = bp.id
LEFT JOIN user_profiles up_collector ON bp.id = up_collector.id
LEFT JOIN partner_invoice_items pii ON pi.id = pii.partner_invoice_id AND pii.deleted_at IS NULL
LEFT JOIN business_partners bp_sales ON pii.sales_partner_id = bp_sales.id
LEFT JOIN user_profiles up_sales ON bp_sales.id = up_sales.id
WHERE pi.deleted_at IS NULL
ORDER BY pi.invoice_date DESC, pi.created_at DESC, pii.line_number ASC;

COMMENT ON VIEW v_partner_invoice_details IS 'Complete partner invoice details with all items';

-- ============================================
-- VIEW: PARTNER PAYMENT SUMMARY
-- ============================================
CREATE OR REPLACE VIEW v_partner_payment_summary AS
SELECT 
    pp.id,
    pp.payment_number,
    pp.payment_date,
    pp.amount,
    pp.payment_method,
    pp.status,
    
    -- Payment Collector Info
    bp.id AS payment_collector_id,
    CASE WHEN bp.partner_type = 'company' THEN bp.company_name ELSE up.full_name END AS payment_collector_name,
    
    -- Invoice Reference
    pp.partner_invoice_id,
    pi.invoice_number,
    pi.invoice_amount,
    pi.outstanding_amount AS invoice_outstanding,
    
    -- Bank Details
    pp.bank_name,
    pp.reference_number,
    
    -- Verification
    pp.verified_date,
    up_verifier.full_name AS verified_by_name,
    
    -- Metadata
    pp.notes,
    pp.created_at
    
FROM partner_payments pp
JOIN business_partners bp ON pp.payment_collector_id = bp.id
LEFT JOIN user_profiles up ON bp.id = up.id
LEFT JOIN partner_invoices pi ON pp.partner_invoice_id = pi.id
LEFT JOIN employees e ON pp.verified_by_user_id = e.id
LEFT JOIN user_profiles up_verifier ON e.id = up_verifier.id
WHERE pp.deleted_at IS NULL
ORDER BY pp.payment_date DESC, pp.created_at DESC;

COMMENT ON VIEW v_partner_payment_summary IS 'Partner payment tracking with details';

-- ============================================
-- USAGE EXAMPLES
-- ============================================

/*
=== CREATE BUSINESS PARTNER EXAMPLES ===

-- 1. External Sales Agent (Individual)
INSERT INTO business_partners (id, partner_type, relationship_type, can_refer, can_sell, global_commission)
SELECT gen_random_uuid(), 'individual', 'external', true, true, 10
WHERE NOT EXISTS (SELECT 1 FROM business_partners LIMIT 1);

-- 2. Partner Company
INSERT INTO business_partners (id, partner_type, relationship_type, company_name, can_refer, can_collect_payment, commission_rate_item)
VALUES (gen_random_uuid(), 'company', 'external', 'PT Partner ABC', true, true, 15);

-- 3. Internal Branch
INSERT INTO business_partners (id, partner_type, relationship_type, company_name, warehouse_id, parent_partner_id, can_sell, can_collect_payment)
VALUES (gen_random_uuid(), 'company', 'internal', 'Branch Jakarta', 'warehouse-uuid', 'head-office-uuid', true, true);

=== SALES ORDER WORKFLOW ===

-- 1. Create order
INSERT INTO sales_orders (customer_id, sales_partner_id, payment_collector_id, sales_channel_id, warehouse_id)
VALUES ('customer-uuid', 'partner-uuid', 'collector-uuid', 'channel-uuid', 'warehouse-uuid');

-- 2. Add items
INSERT INTO sales_order_items (sales_order_id, inventory_item_id, quantity_ordered, unit_price, unit_cost)
VALUES ('order-uuid', 'item-uuid', 10, 150000, 100000);

-- 3. Confirm
SELECT confirm_sales_order('order-uuid', 'user-uuid');

-- 4. Ship
SELECT ship_sales_order('order-uuid', 'user-uuid', 'JNE123', 'JNE YES');

-- 5. Deliver
SELECT deliver_sales_order('order-uuid', 'user-uuid');

=== QUERY EXAMPLES ===

-- View all partners
SELECT * FROM v_business_partners WHERE is_active = true;

-- View sales orders
SELECT * FROM v_sales_order_summary ORDER BY order_date DESC;

-- Check partner performance
SELECT * FROM v_sales_by_partner WHERE total_orders > 0;

-- View pending commissions
SELECT * FROM v_partner_commission_summary WHERE status = 'approved';

-- View unpaid invoices
SELECT * FROM v_partner_invoice_summary WHERE payment_status != 'paid';

*/

-- ============================================
-- MODULE POS : FUNCTIONS & TRIGGERS
-- ============================================

-- ============================================
-- FUNCTION: Generate Shift Number
-- ============================================
CREATE OR REPLACE FUNCTION generate_shift_number()
RETURNS TRIGGER AS $$
DECLARE
    next_seq INTEGER;
    date_part VARCHAR(10);
BEGIN
    date_part := TO_CHAR(NEW.shift_start, 'YYYYMMDD');
    
    SELECT COALESCE(MAX(SUBSTRING(shift_number, 14)::INTEGER), 0) + 1
    INTO next_seq
    FROM cashier_shifts
    WHERE shift_number LIKE 'SHF-' || date_part || '%'
    AND deleted_at IS NULL;
    
    NEW.shift_number := 'SHF-' || date_part || '-' || LPAD(next_seq::TEXT, 4, '0');
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_generate_shift_number
BEFORE INSERT ON cashier_shifts
FOR EACH ROW 
WHEN (NEW.shift_number IS NULL OR NEW.shift_number = '')
EXECUTE FUNCTION generate_shift_number();

-- ============================================
-- FUNCTION: Generate POS Transaction Number
-- ============================================
CREATE OR REPLACE FUNCTION generate_pos_transaction_number()
RETURNS TRIGGER AS $$
DECLARE
    next_seq INTEGER;
    date_part VARCHAR(10);
BEGIN
    date_part := TO_CHAR(NEW.transaction_date, 'YYYYMMDD');
    
    -- Generate transaction number
    SELECT COALESCE(MAX(SUBSTRING(transaction_number, 14)::INTEGER), 0) + 1
    INTO next_seq
    FROM pos_transactions
    WHERE transaction_number LIKE 'POS-' || date_part || '%'
    AND deleted_at IS NULL;
    
    NEW.transaction_number := 'POS-' || date_part || '-' || LPAD(next_seq::TEXT, 4, '0');
    
    -- Generate receipt number
    NEW.receipt_number := 'RCP-' || date_part || '-' || LPAD(next_seq::TEXT, 4, '0');
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_generate_pos_transaction_number
BEFORE INSERT ON pos_transactions
FOR EACH ROW 
WHEN (NEW.transaction_number IS NULL OR NEW.transaction_number = '')
EXECUTE FUNCTION generate_pos_transaction_number();

-- ============================================
-- FUNCTION: Calculate POS Transaction Item Amounts
-- ============================================
CREATE OR REPLACE FUNCTION calculate_pos_transaction_item_amounts()
RETURNS TRIGGER AS $$
DECLARE
    v_sales_partner_id UUID;
    v_commission_rate NUMERIC(5,2);
BEGIN
    -- Calculate subtotal
    NEW.subtotal := NEW.quantity * NEW.unit_price;
    
    -- Calculate discount_amount from percent if not provided
    IF NEW.discount_percent > 0 AND NEW.discount_amount = 0 THEN
        NEW.discount_amount := NEW.subtotal * (NEW.discount_percent / 100);
    END IF;
    
    -- Calculate tax_amount from percent if not provided
    IF NEW.tax_percent > 0 AND NEW.tax_amount = 0 THEN
        NEW.tax_amount := (NEW.subtotal - NEW.discount_amount) * (NEW.tax_percent / 100);
    END IF;
    
    -- Calculate total_amount
    NEW.total_amount := NEW.subtotal - NEW.discount_amount + NEW.tax_amount;
    
    -- Calculate commission if sales partner exists
    SELECT sales_partner_id INTO v_sales_partner_id
    FROM pos_transactions
    WHERE id = NEW.pos_transaction_id;
    
    IF v_sales_partner_id IS NOT NULL THEN
        IF NEW.commission_rate IS NOT NULL AND NEW.commission_rate > 0 THEN
            v_commission_rate := NEW.commission_rate;
        ELSE
            SELECT COALESCE(commission_rate_item, global_commission, 0)
            INTO v_commission_rate
            FROM business_partners
            WHERE id = v_sales_partner_id;
            
            NEW.commission_rate := v_commission_rate;
        END IF;
        
        NEW.commission_amount := (NEW.subtotal - NEW.discount_amount) * (v_commission_rate / 100);
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_calculate_pos_transaction_item_amounts
BEFORE INSERT OR UPDATE ON pos_transaction_items
FOR EACH ROW 
EXECUTE FUNCTION calculate_pos_transaction_item_amounts();

-- ============================================
-- FUNCTION: Update POS Transaction Header Totals
-- ============================================
CREATE OR REPLACE FUNCTION update_pos_transaction_header_totals()
RETURNS TRIGGER AS $$
DECLARE
    v_transaction_id UUID;
    v_subtotal NUMERIC(15,2);
    v_tax_amount NUMERIC(15,2);
    v_discount_amount NUMERIC(15,2);
    v_commission_amount NUMERIC(15,2);
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_transaction_id := OLD.pos_transaction_id;
    ELSE
        v_transaction_id := NEW.pos_transaction_id;
    END IF;
    
    SELECT 
        COALESCE(SUM(subtotal), 0),
        COALESCE(SUM(tax_amount), 0),
        COALESCE(SUM(discount_amount), 0),
        COALESCE(SUM(commission_amount), 0)
    INTO 
        v_subtotal,
        v_tax_amount,
        v_discount_amount,
        v_commission_amount
    FROM pos_transaction_items
    WHERE pos_transaction_id = v_transaction_id
    AND deleted_at IS NULL;
    
    UPDATE pos_transactions
    SET 
        subtotal = v_subtotal,
        tax_amount = v_tax_amount,
        discount_amount = v_discount_amount,
        commission_amount = v_commission_amount,
        total_amount = v_subtotal + v_tax_amount - v_discount_amount,
        updated_at = NOW()
    WHERE id = v_transaction_id;
    
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_pos_transaction_totals_after_item_insert
AFTER INSERT ON pos_transaction_items
FOR EACH ROW EXECUTE FUNCTION update_pos_transaction_header_totals();

CREATE TRIGGER trigger_update_pos_transaction_totals_after_item_update
AFTER UPDATE ON pos_transaction_items
FOR EACH ROW EXECUTE FUNCTION update_pos_transaction_header_totals();

CREATE TRIGGER trigger_update_pos_transaction_totals_after_item_delete
AFTER DELETE ON pos_transaction_items
FOR EACH ROW EXECUTE FUNCTION update_pos_transaction_header_totals();

-- ============================================
-- FUNCTION: Auto-set Line Number
-- ============================================
CREATE OR REPLACE FUNCTION set_pos_transaction_item_line_number()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.line_number IS NULL THEN
        SELECT COALESCE(MAX(line_number), 0) + 1
        INTO NEW.line_number
        FROM pos_transaction_items
        WHERE pos_transaction_id = NEW.pos_transaction_id
        AND deleted_at IS NULL;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_set_pos_transaction_item_line_number
BEFORE INSERT ON pos_transaction_items
FOR EACH ROW 
EXECUTE FUNCTION set_pos_transaction_item_line_number();

-- ============================================
-- FUNCTION: Auto-set POS Payment Line Number
-- ============================================
CREATE OR REPLACE FUNCTION set_pos_payment_line_number()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.line_number IS NULL THEN
        SELECT COALESCE(MAX(line_number), 0) + 1
        INTO NEW.line_number
        FROM pos_payments
        WHERE pos_transaction_id = NEW.pos_transaction_id
        AND deleted_at IS NULL;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_set_pos_payment_line_number
BEFORE INSERT ON pos_payments
FOR EACH ROW 
EXECUTE FUNCTION set_pos_payment_line_number();

-- ============================================
-- FUNCTION: Calculate Change Amount
-- ============================================
CREATE OR REPLACE FUNCTION calculate_pos_change_amount()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.amount_paid > NEW.total_amount THEN
        NEW.change_amount := NEW.amount_paid - NEW.total_amount;
    ELSE
        NEW.change_amount := 0;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_calculate_pos_change_amount
BEFORE INSERT OR UPDATE ON pos_transactions
FOR EACH ROW 
EXECUTE FUNCTION calculate_pos_change_amount();

-- ============================================
-- FUNCTION: Update Shift Summary
-- ============================================
CREATE OR REPLACE FUNCTION update_cashier_shift_summary()
RETURNS TRIGGER AS $$
DECLARE
    v_shift_id UUID;
    v_total_transactions INTEGER;
    v_total_sales NUMERIC(15,2);
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_shift_id := OLD.cashier_shift_id;
    ELSE
        v_shift_id := NEW.cashier_shift_id;
    END IF;
    
    IF v_shift_id IS NULL THEN
        RETURN NULL;
    END IF;
    
    SELECT 
        COUNT(*),
        COALESCE(SUM(total_amount), 0)
    INTO 
        v_total_transactions,
        v_total_sales
    FROM pos_transactions
    WHERE cashier_shift_id = v_shift_id
    AND status = 'completed'
    AND deleted_at IS NULL;
    
    UPDATE cashier_shifts
    SET 
        total_transactions = v_total_transactions,
        total_sales = v_total_sales,
        updated_at = NOW()
    WHERE id = v_shift_id;
    
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_shift_summary_after_transaction_insert
AFTER INSERT ON pos_transactions
FOR EACH ROW EXECUTE FUNCTION update_cashier_shift_summary();

CREATE TRIGGER trigger_update_shift_summary_after_transaction_update
AFTER UPDATE ON pos_transactions
FOR EACH ROW EXECUTE FUNCTION update_cashier_shift_summary();

CREATE TRIGGER trigger_update_shift_summary_after_transaction_delete
AFTER DELETE ON pos_transactions
FOR EACH ROW EXECUTE FUNCTION update_cashier_shift_summary();

-- ============================================
-- FUNCTION: COMPLETE POS TRANSACTION
-- ============================================
CREATE OR REPLACE FUNCTION complete_pos_transaction(
    p_transaction_id UUID,
    p_completed_by_user_id UUID DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_transaction_status pos_status;
    v_warehouse_id UUID;
    v_item RECORD;
    v_movement_type_id UUID;
    v_movement_count INTEGER := 0;
    v_insufficient_stock BOOLEAN := false;
    v_insufficient_items TEXT[] := ARRAY[]::TEXT[];
    v_total_payments NUMERIC(15,2);
    v_total_amount NUMERIC(15,2);
BEGIN
    -- Get transaction details
    SELECT status, warehouse_id, total_amount
    INTO v_transaction_status, v_warehouse_id, v_total_amount
    FROM pos_transactions
    WHERE id = p_transaction_id AND deleted_at IS NULL;
    
    IF v_transaction_status IS NULL THEN
        RETURN json_build_object('success', false, 'error', 'POS transaction not found');
    END IF;
    
    IF v_transaction_status != 'completed' THEN
        RETURN json_build_object('success', false, 'error', 'Transaction already processed', 'current_status', v_transaction_status);
    END IF;
    
    -- Validate payments (if split payment used)
    SELECT COALESCE(SUM(amount), 0) INTO v_total_payments
    FROM pos_payments WHERE pos_transaction_id = p_transaction_id AND deleted_at IS NULL;
    
    IF v_total_payments > 0 AND v_total_payments < v_total_amount THEN
        RETURN json_build_object('success', false, 'error', 'Insufficient payment', 'total_amount', v_total_amount, 'total_payments', v_total_payments);
    END IF;
    
    -- Get movement type
    SELECT id INTO v_movement_type_id FROM movement_types WHERE code = 'POS_SALE' AND deleted_at IS NULL;
    
    IF v_movement_type_id IS NULL THEN
        RETURN json_build_object('success', false, 'error', 'Movement type POS_SALE not found');
    END IF;
    
    -- Check stock availability
    FOR v_item IN 
        SELECT pti.id, pti.inventory_item_id, pti.quantity, pti.unit_cost, pti.notes,
               p.name AS item_name, ip.sku,
               COALESCE(SUM(sm.quantity), 0) + ip.initial_stock_quantity AS current_stock
        FROM pos_transaction_items pti
        JOIN inventory_items ip ON pti.inventory_item_id = ip.id
        JOIN items p ON ip.item_id = p.id
        LEFT JOIN stock_movements sm ON ip.id = sm.inventory_item_id AND sm.deleted_at IS NULL
        WHERE pti.pos_transaction_id = p_transaction_id AND pti.deleted_at IS NULL
        GROUP BY pti.id, pti.inventory_item_id, pti.quantity, pti.unit_cost, pti.notes, p.name, ip.sku, ip.initial_stock_quantity
    LOOP
        IF v_item.current_stock < v_item.quantity THEN
            v_insufficient_stock := true;
            v_insufficient_items := array_append(v_insufficient_items, v_item.item_name || ' (SKU: ' || v_item.sku || ') - Need: ' || v_item.quantity || ', Available: ' || v_item.current_stock);
        END IF;
    END LOOP;
    
    IF v_insufficient_stock THEN
        RETURN json_build_object('success', false, 'error', 'Insufficient stock for some items', 'insufficient_items', v_insufficient_items);
    END IF;
    
    -- Create stock movements
    FOR v_item IN 
        SELECT pti.inventory_item_id, pti.quantity, pti.unit_cost, pti.notes
        FROM pos_transaction_items pti
        WHERE pti.pos_transaction_id = p_transaction_id AND pti.deleted_at IS NULL
        ORDER BY pti.line_number
    LOOP
        INSERT INTO stock_movements (movement_type_id, inventory_item_id, quantity, unit_cost, warehouse_id, reference_type, reference_id, movement_date, notes, created_by_user_id)
        VALUES (v_movement_type_id, v_item.inventory_item_id, v_item.quantity, v_item.unit_cost, v_warehouse_id, 'pos_transaction', p_transaction_id, NOW(), v_item.notes, p_completed_by_user_id);
        
        v_movement_count := v_movement_count + 1;
    END LOOP;
    
    RETURN json_build_object('success', true, 'message', 'POS transaction completed successfully', 'transaction_id', p_transaction_id, 'movements_created', v_movement_count);
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object('success', false, 'error', 'Database error: ' || SQLERRM);
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION complete_pos_transaction IS 'Complete POS transaction: validate stock and payments, create stock_movements';

-- ============================================
-- FUNCTION: VOID POS TRANSACTION
-- ============================================
CREATE OR REPLACE FUNCTION void_pos_transaction(
    p_transaction_id UUID,
    p_voided_by_user_id UUID,
    p_void_reason TEXT
)
RETURNS JSON AS $$
DECLARE
    v_transaction_status pos_status;
BEGIN
    SELECT status INTO v_transaction_status FROM pos_transactions WHERE id = p_transaction_id AND deleted_at IS NULL;
    
    IF v_transaction_status IS NULL THEN
        RETURN json_build_object('success', false, 'error', 'POS transaction not found');
    END IF;
    
    IF v_transaction_status != 'completed' THEN
        RETURN json_build_object('success', false, 'error', 'Only completed transactions can be voided', 'current_status', v_transaction_status);
    END IF;
    
    UPDATE pos_transactions
    SET status = 'void', voided_date = NOW(), voided_by_user_id = p_voided_by_user_id, void_reason = p_void_reason, updated_at = NOW()
    WHERE id = p_transaction_id;
    
    RETURN json_build_object('success', true, 'message', 'POS transaction voided successfully', 'transaction_id', p_transaction_id);
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object('success', false, 'error', 'Database error: ' || SQLERRM);
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION void_pos_transaction IS 'Void POS transaction (does not reverse stock, use refund for stock reversal)';

-- ============================================
-- FUNCTION: OPEN CASHIER SHIFT
-- ============================================
CREATE OR REPLACE FUNCTION open_cashier_shift(
    p_cashier_id UUID,
    p_warehouse_id UUID,
    p_opening_cash NUMERIC,
    p_opened_by_user_id UUID DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_shift_id UUID;
    v_active_shift UUID;
BEGIN
    -- Check for existing open shift
    SELECT id INTO v_active_shift
    FROM cashier_shifts
    WHERE cashier_id = p_cashier_id AND status = 'open' AND deleted_at IS NULL
    LIMIT 1;
    
    IF v_active_shift IS NOT NULL THEN
        RETURN json_build_object('success', false, 'error', 'Cashier already has an open shift', 'active_shift_id', v_active_shift);
    END IF;
    
    INSERT INTO cashier_shifts (cashier_id, warehouse_id, opening_cash, status, created_by_user_id)
    VALUES (p_cashier_id, p_warehouse_id, p_opening_cash, 'open', p_opened_by_user_id)
    RETURNING id INTO v_shift_id;
    
    RETURN json_build_object('success', true, 'message', 'Cashier shift opened successfully', 'shift_id', v_shift_id);
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object('success', false, 'error', 'Database error: ' || SQLERRM);
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION open_cashier_shift IS 'Open cashier shift with opening cash amount';

-- ============================================
-- FUNCTION: CLOSE CASHIER SHIFT
-- ============================================
CREATE OR REPLACE FUNCTION close_cashier_shift(
    p_shift_id UUID,
    p_closing_cash NUMERIC,
    p_closed_by_user_id UUID DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_shift_status VARCHAR(20);
    v_opening_cash NUMERIC(15,2);
    v_total_cash_sales NUMERIC(15,2);
    v_expected_cash NUMERIC(15,2);
    v_cash_difference NUMERIC(15,2);
BEGIN
    SELECT status, opening_cash INTO v_shift_status, v_opening_cash
    FROM cashier_shifts WHERE id = p_shift_id AND deleted_at IS NULL;
    
    IF v_shift_status IS NULL THEN
        RETURN json_build_object('success', false, 'error', 'Cashier shift not found');
    END IF;
    
    IF v_shift_status != 'open' THEN
        RETURN json_build_object('success', false, 'error', 'Only open shifts can be closed', 'current_status', v_shift_status);
    END IF;
    
    -- Calculate expected cash (opening + cash sales)
    SELECT COALESCE(SUM(pp.amount), 0) INTO v_total_cash_sales
    FROM pos_payments pp
    JOIN pos_transactions pt ON pp.pos_transaction_id = pt.id
    WHERE pt.cashier_shift_id = p_shift_id AND pp.payment_method = 'cash' AND pt.status = 'completed' AND pp.deleted_at IS NULL AND pt.deleted_at IS NULL;
    
    v_expected_cash := v_opening_cash + v_total_cash_sales;
    v_cash_difference := p_closing_cash - v_expected_cash;
    
    UPDATE cashier_shifts
    SET status = 'closed', shift_end = NOW(), closing_cash = p_closing_cash, expected_cash = v_expected_cash, 
        cash_difference = v_cash_difference, updated_by_user_id = p_closed_by_user_id, updated_at = NOW()
    WHERE id = p_shift_id;
    
    RETURN json_build_object('success', true, 'message', 'Cashier shift closed successfully', 'shift_id', p_shift_id, 
                            'expected_cash', v_expected_cash, 'closing_cash', p_closing_cash, 'difference', v_cash_difference);
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object('success', false, 'error', 'Database error: ' || SQLERRM);
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION close_cashier_shift IS 'Close cashier shift and calculate cash difference';

-- ============================================
-- FUNCTION: Auto-create Commission from POS
-- ============================================
CREATE OR REPLACE FUNCTION create_commission_from_pos()
RETURNS TRIGGER AS $$
DECLARE
    v_customer_name VARCHAR(200);
BEGIN
    IF NEW.status = 'completed' AND NEW.sales_partner_id IS NOT NULL THEN
        IF NOT EXISTS (SELECT 1 FROM partner_commissions WHERE transaction_type = 'pos_transaction' AND transaction_id = NEW.id AND deleted_at IS NULL) THEN
            IF NEW.customer_id IS NOT NULL THEN
                SELECT CASE WHEN c.customer_type ='company' THEN c.company_name ELSE up.full_name END INTO v_customer_name
                FROM customers c JOIN user_profiles up ON c.id = up.id WHERE c.id = NEW.customer_id;
            ELSE
                v_customer_name := 'Walk-in Customer';
            END IF;
            
            INSERT INTO partner_commissions (partner_id, transaction_type, transaction_id, transaction_number, transaction_date, customer_id, customer_name, sales_amount, commission_rate, commission_amount, commission_type, status)
            VALUES (NEW.sales_partner_id, 'pos_transaction', NEW.id, NEW.transaction_number, NEW.transaction_date, NEW.customer_id, v_customer_name, NEW.total_amount, 
                    (NEW.commission_amount / NULLIF(NEW.total_amount, 0)) * 100, NEW.commission_amount, 'item', 'approved');
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_create_commission_from_pos
AFTER INSERT OR UPDATE ON pos_transactions
FOR EACH ROW EXECUTE FUNCTION create_commission_from_pos();

-- ============================================
-- MODULE POS : VIEW
-- ============================================

-- ============================================
-- VIEW: POS TRANSACTION SUMMARY
-- ============================================
CREATE OR REPLACE VIEW v_pos_transaction_summary AS
SELECT 
    pt.id,
    pt.transaction_number,
    pt.receipt_number,
    pt.transaction_date,
    pt.status,
    
    -- Customer
    CASE WHEN c.customer_type ='company' THEN c.company_name WHEN pt.customer_id IS NOT NULL THEN up_customer.full_name ELSE 'Walk-in' END AS customer_name,
    
    -- Cashier
    up_cashier.full_name AS cashier_name,
    
    -- Partner
    CASE WHEN bp_sales.partner_type = 'company' THEN bp_sales.company_name ELSE up_sales.full_name END AS sales_partner_name,
    
    -- Warehouse
    w.name AS warehouse_name,
    
    -- Financial
    pt.subtotal,
    pt.tax_amount,
    pt.discount_amount,
    pt.total_amount,
    pt.amount_paid,
    pt.change_amount,
    pt.commission_amount,
    
    -- Items
    COUNT(pti.id) AS total_items,
    SUM(pti.quantity) AS total_quantity,
    
    -- Metadata
    pt.notes,
    pt.created_at
    
FROM pos_transactions pt
LEFT JOIN customers c ON pt.customer_id = c.id
LEFT JOIN user_profiles up_customer ON c.id = up_customer.id
LEFT JOIN employees e_cashier ON pt.cashier_id = e_cashier.id
LEFT JOIN user_profiles up_cashier ON e_cashier.id = up_cashier.id
LEFT JOIN business_partners bp_sales ON pt.sales_partner_id = bp_sales.id
LEFT JOIN user_profiles up_sales ON bp_sales.id = up_sales.id
LEFT JOIN warehouses w ON pt.warehouse_id = w.id
LEFT JOIN pos_transaction_items pti ON pt.id = pti.pos_transaction_id AND pti.deleted_at IS NULL
WHERE pt.deleted_at IS NULL
GROUP BY pt.id, pt.transaction_number, pt.receipt_number, pt.transaction_date, pt.status,
         c.company_name, pt.customer_id, up_customer.full_name, up_cashier.full_name,
         bp_sales.partner_type, bp_sales.company_name, up_sales.full_name, w.name,
         pt.subtotal, pt.tax_amount, pt.discount_amount, pt.total_amount, pt.amount_paid, pt.change_amount, pt.commission_amount,
         pt.notes, pt.created_at
ORDER BY pt.transaction_date DESC;

COMMENT ON VIEW v_pos_transaction_summary IS 'POS transaction list with summary';

-- ============================================
-- VIEW: POS TRANSACTION DETAILS
-- ============================================
CREATE OR REPLACE VIEW v_pos_transaction_details AS
SELECT 
    pt.id AS transaction_id,
    pt.transaction_number,
    pt.receipt_number,
    pt.transaction_date,
    pt.status,
    
    -- Customer
    CASE WHEN c.customer_type ='company' THEN c.company_name WHEN pt.customer_id IS NOT NULL THEN up_customer.full_name ELSE 'Walk-in' END AS customer_name,
    up_customer.phone AS customer_phone,
    
    -- Cashier
    up_cashier.full_name AS cashier_name,
    
    -- Items
    pti.id AS item_id,
    pti.line_number,
    p.name AS item_name,
    ip.sku,
    u.symbol AS unit,
    pti.quantity,
    pti.unit_price,
    pti.unit_cost,
    (pti.unit_price - pti.unit_cost) AS unit_profit,
    pti.discount_amount,
    pti.tax_amount,
    pti.subtotal AS item_subtotal,
    pti.total_amount AS item_total,
    pti.commission_amount AS item_commission,
    
    -- Transaction totals
    pt.subtotal,
    pt.tax_amount,
    pt.discount_amount,
    pt.total_amount,
    pt.amount_paid,
    pt.change_amount,
    pt.commission_amount,
    
    -- Metadata
    pt.notes
    
FROM pos_transactions pt
LEFT JOIN customers c ON pt.customer_id = c.id
LEFT JOIN user_profiles up_customer ON c.id = up_customer.id
LEFT JOIN employees e_cashier ON pt.cashier_id = e_cashier.id
LEFT JOIN user_profiles up_cashier ON e_cashier.id = up_cashier.id
LEFT JOIN pos_transaction_items pti ON pt.id = pti.pos_transaction_id AND pti.deleted_at IS NULL
LEFT JOIN inventory_items ip ON pti.inventory_item_id = ip.id
LEFT JOIN items p ON ip.item_id = p.id
LEFT JOIN units u ON ip.unit_id = u.id
WHERE pt.deleted_at IS NULL
ORDER BY pt.transaction_date DESC, pti.line_number;

COMMENT ON VIEW v_pos_transaction_details IS 'Complete POS transaction details with items';

-- ============================================
-- VIEW: CASHIER SHIFT SUMMARY
-- ============================================
CREATE OR REPLACE VIEW v_cashier_shift_summary AS
SELECT 
    cs.id,
    cs.shift_number,
    cs.shift_start,
    cs.shift_end,
    cs.status,
    
    -- Cashier
    up.full_name AS cashier_name,
    
    -- Warehouse
    w.name AS warehouse_name,
    
    -- Cash
    cs.opening_cash,
    cs.closing_cash,
    cs.expected_cash,
    cs.cash_difference,
    
    -- Summary
    cs.total_transactions,
    cs.total_sales,
    
    -- Payment breakdown
    COUNT(DISTINCT CASE WHEN pp.payment_method = 'cash' THEN pt.id END) AS cash_transactions,
    COALESCE(SUM(CASE WHEN pp.payment_method = 'cash' THEN pp.amount END), 0) AS cash_sales,
    COUNT(DISTINCT CASE WHEN pp.payment_method IN ('credit_card', 'debit_card') THEN pt.id END) AS card_transactions,
    COALESCE(SUM(CASE WHEN pp.payment_method IN ('credit_card', 'debit_card') THEN pp.amount END), 0) AS card_sales,
    
    -- Metadata
    cs.notes,
    cs.created_at
    
FROM cashier_shifts cs
JOIN employees e ON cs.cashier_id = e.id
JOIN user_profiles up ON e.id = up.id
JOIN warehouses w ON cs.warehouse_id = w.id
LEFT JOIN pos_transactions pt ON cs.id = pt.cashier_shift_id AND pt.status = 'completed' AND pt.deleted_at IS NULL
LEFT JOIN pos_payments pp ON pt.id = pp.pos_transaction_id AND pp.deleted_at IS NULL
WHERE cs.deleted_at IS NULL
GROUP BY cs.id, cs.shift_number, cs.shift_start, cs.shift_end, cs.status, up.full_name, w.name,
         cs.opening_cash, cs.closing_cash, cs.expected_cash, cs.cash_difference, cs.total_transactions, cs.total_sales, cs.notes, cs.created_at
ORDER BY cs.shift_start DESC;

COMMENT ON VIEW v_cashier_shift_summary IS 'Cashier shift summary with payment breakdown';

-- ============================================
-- VIEW: POS SALES BY PAYMENT METHOD
-- ============================================
CREATE OR REPLACE VIEW v_pos_sales_by_payment_method AS
SELECT 
    pp.payment_method,
    COUNT(DISTINCT pt.id) AS total_transactions,
    SUM(pp.amount) AS total_amount,
    AVG(pp.amount) AS avg_amount
FROM pos_payments pp
JOIN pos_transactions pt ON pp.pos_transaction_id = pt.id
WHERE pp.deleted_at IS NULL AND pt.deleted_at IS NULL AND pt.status = 'completed'
GROUP BY pp.payment_method
ORDER BY total_amount DESC;

COMMENT ON VIEW v_pos_sales_by_payment_method IS 'POS sales breakdown by payment method';

-- ============================================
-- USAGE EXAMPLES
-- ============================================

/*
=== CASHIER SHIFT WORKFLOW ===

-- 1. Open shift
SELECT open_cashier_shift('cashier-uuid', 'warehouse-uuid', 1000000, 'user-uuid');

-- 2. Process transactions during shift
INSERT INTO pos_transactions (customer_id, cashier_id, cashier_shift_id, warehouse_id, amount_paid)
VALUES (NULL, 'cashier-uuid', 'shift-uuid', 'warehouse-uuid', 150000);

-- 3. Close shift
SELECT close_cashier_shift('shift-uuid', 2500000, 'user-uuid');

=== POS TRANSACTION WORKFLOW ===

-- 1. Create transaction
INSERT INTO pos_transactions (cashier_id, warehouse_id, amount_paid)
VALUES ('cashier-uuid', 'warehouse-uuid', 100000) RETURNING id;

-- 2. Add items
INSERT INTO pos_transaction_items (pos_transaction_id, inventory_item_id, quantity, unit_price, unit_cost)
VALUES ('transaction-uuid', 'item-uuid', 2, 50000, 30000);

-- 3. Add split payments (optional)
INSERT INTO pos_payments (pos_transaction_id, payment_method, amount)
VALUES 
('transaction-uuid', 'cash', 50000),
('transaction-uuid', 'qris', 50000);

-- 4. Complete (creates stock movements)
SELECT complete_pos_transaction('transaction-uuid', 'user-uuid');

=== QUERY EXAMPLES ===

-- View today's transactions
SELECT * FROM v_pos_transaction_summary 
WHERE transaction_date::DATE = CURRENT_DATE;

-- Active shifts
SELECT * FROM v_cashier_shift_summary WHERE status = 'open';

-- Payment method analysis
SELECT * FROM v_pos_sales_by_payment_method;

*/

-- ============================================
-- FUNCTIONS & TRIGGERS - SERVICE MODULE
-- ============================================

-- ============================================
-- FUNCTION: Generate Service Order Number
-- ============================================
CREATE OR REPLACE FUNCTION generate_service_order_number()
RETURNS TRIGGER AS $$
DECLARE
    next_seq INTEGER;
    date_part VARCHAR(10);
BEGIN
    date_part := TO_CHAR(NEW.service_date, 'YYYYMMDD');
    
    SELECT COALESCE(MAX(SUBSTRING(service_number FROM 13)::INTEGER), 0) + 1
    INTO next_seq
    FROM service_orders
    WHERE service_number LIKE 'SVC-' || date_part || '%'
    AND deleted_at IS NULL;
    
    NEW.service_number := 'SVC-' || date_part || '-' || LPAD(next_seq::TEXT, 4, '0');
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_generate_service_order_number
BEFORE INSERT ON service_orders
FOR EACH ROW 
WHEN (NEW.service_number IS NULL OR NEW.service_number = '')
EXECUTE FUNCTION generate_service_order_number();

COMMENT ON FUNCTION generate_service_order_number() IS 'Auto-generate service order number: SVC-YYYYMMDD-0001';

-- ============================================
-- FUNCTION: Update Service Order Totals
-- ============================================
CREATE OR REPLACE FUNCTION update_service_order_totals()
RETURNS TRIGGER AS $$
DECLARE
    v_total_parts_cost NUMERIC(15,2);
    v_total_parts_amount NUMERIC(15,2);
    v_total_service_cost NUMERIC(15,2);
    v_total_service_amount NUMERIC(15,2);
    v_total_internal_amount NUMERIC(15,2);
    v_total_external_cost NUMERIC(15,2);
    v_total_external_amount NUMERIC(15,2);
    v_subtotal NUMERIC(15,2);
    v_total_amount NUMERIC(15,2);
BEGIN
    -- Get service_order_id from trigger context
    DECLARE
        v_service_order_id UUID;
    BEGIN
        IF TG_TABLE_NAME = 'service_order_items' THEN
            v_service_order_id := COALESCE(NEW.service_order_id, OLD.service_order_id);
        ELSIF TG_TABLE_NAME = 'service_order_services' THEN
            v_service_order_id := COALESCE(NEW.service_order_id, OLD.service_order_id);
        ELSIF TG_TABLE_NAME = 'service_internal_costs' THEN
            v_service_order_id := COALESCE(NEW.service_order_id, OLD.service_order_id);
        ELSIF TG_TABLE_NAME = 'service_external_costs' THEN
            v_service_order_id := COALESCE(NEW.service_order_id, OLD.service_order_id);
        ELSE
            RETURN NEW;
        END IF;

        -- Calculate Parts
        SELECT 
            COALESCE(SUM(subtotal_cost), 0),
            COALESCE(SUM(customer_charge_amount), 0)
        INTO v_total_parts_cost, v_total_parts_amount
        FROM service_order_items
        WHERE service_order_id = v_service_order_id
        AND deleted_at IS NULL;

        -- Calculate Services
        SELECT 
            COALESCE(SUM(total_internal_cost), 0),
            COALESCE(SUM(customer_charge_amount), 0)
        INTO v_total_service_cost, v_total_service_amount
        FROM service_order_services
        WHERE service_order_id = v_service_order_id
        AND deleted_at IS NULL;

        -- Calculate Internal Costs
        SELECT COALESCE(SUM(customer_charge_amount), 0)
        INTO v_total_internal_amount
        FROM service_internal_costs
        WHERE service_order_id = v_service_order_id
        AND deleted_at IS NULL;

        -- Calculate External Costs
        SELECT 
            COALESCE(SUM(vendor_invoice_amount), 0),
            COALESCE(SUM(customer_charge_amount), 0)
        INTO v_total_external_cost, v_total_external_amount
        FROM service_external_costs
        WHERE service_order_id = v_service_order_id
        AND deleted_at IS NULL;

        -- Calculate Subtotal
        v_subtotal := v_total_parts_amount + v_total_service_amount + 
                      v_total_internal_amount + v_total_external_amount;

        -- Update service_orders
        UPDATE service_orders
        SET 
            total_parts_cost = v_total_parts_cost,
            total_parts_amount = v_total_parts_amount,
            total_service_cost = v_total_service_cost,
            total_service_amount = v_total_service_amount,
            total_internal_amount = v_total_internal_amount,
            total_external_cost = v_total_external_cost,
            total_external_amount = v_total_external_amount,
            subtotal = v_subtotal,
            total_amount = v_subtotal + COALESCE(shipping_cost, 0) + 
                          COALESCE(tax_amount, 0) - COALESCE(discount_amount, 0),
            updated_at = NOW()
        WHERE id = v_service_order_id;
    END;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Triggers for all detail tables
CREATE TRIGGER trigger_update_so_totals_items
AFTER INSERT OR UPDATE OR DELETE ON service_order_items
FOR EACH ROW
EXECUTE FUNCTION update_service_order_totals();

CREATE TRIGGER trigger_update_so_totals_services
AFTER INSERT OR UPDATE OR DELETE ON service_order_services
FOR EACH ROW
EXECUTE FUNCTION update_service_order_totals();

CREATE TRIGGER trigger_update_so_totals_internal
AFTER INSERT OR UPDATE OR DELETE ON service_internal_costs
FOR EACH ROW
EXECUTE FUNCTION update_service_order_totals();

CREATE TRIGGER trigger_update_so_totals_external
AFTER INSERT OR UPDATE OR DELETE ON service_external_costs
FOR EACH ROW
EXECUTE FUNCTION update_service_order_totals();

COMMENT ON FUNCTION update_service_order_totals() IS 'Auto-calculate service order financial totals when detail records change';

-- ============================================
-- FUNCTION: Update Customer Machine Last Service
-- ============================================
CREATE OR REPLACE FUNCTION update_customer_machine_last_service()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.status = 'completed' AND OLD.status != 'completed' THEN
        UPDATE customer_machines
        SET 
            last_service_date = NEW.actual_completed_date::DATE,
            total_service_count = total_service_count + 1,
            updated_at = NOW()
        WHERE id = NEW.customer_machine_id;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_customer_machine_last_service
AFTER UPDATE ON service_orders
FOR EACH ROW
WHEN (NEW.status = 'completed' AND OLD.status IS DISTINCT FROM 'completed')
EXECUTE FUNCTION update_customer_machine_last_service();

COMMENT ON FUNCTION update_customer_machine_last_service() IS 'Update customer_machines when service completed';

-- ============================================
-- FUNCTION: Create Stock Movement for Service Parts
-- ============================================
CREATE OR REPLACE FUNCTION create_stock_movement_for_service_items()
RETURNS TRIGGER AS $$
DECLARE
    v_service_order service_orders%ROWTYPE;
    v_movement_type_code VARCHAR(20);
BEGIN
    -- Only create stock movement when service order is confirmed or in progress
    SELECT * INTO v_service_order
    FROM service_orders
    WHERE id = NEW.service_order_id;

    IF v_service_order.status IN ('confirmed', 'assigned', 'diagnostic', 'in_progress', 'completed') THEN
        
        -- Determine movement type
        v_movement_type_code := 'SERVICE_USAGE';

        -- Create stock movement (OUT)
        INSERT INTO stock_movements (
            movement_date,
            movement_type_code,
            inventory_item_id,
            warehouse_id,
            quantity,
            unit_cost,
            reference_type,
            reference_id,
            notes,
            created_by_user_id
        ) VALUES (
            NOW(),
            v_movement_type_code,
            NEW.inventory_item_id,
            v_service_order.warehouse_id,
            -ABS(NEW.quantity), -- Negative for OUT
            NEW.unit_cost,
            'service_order',
            NEW.service_order_id,
            'Service order: ' || v_service_order.service_number || ' - Line: ' || NEW.line_number,
            NEW.created_by_user_id
        );
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_create_stock_movement_service_items
AFTER INSERT ON service_order_items
FOR EACH ROW
EXECUTE FUNCTION create_stock_movement_for_service_items();

COMMENT ON FUNCTION create_stock_movement_for_service_items() IS 'Auto-create stock movement when parts added to service order';

-- ============================================
-- FUNCTION: Validate Onsite Required Fields
-- ============================================
CREATE OR REPLACE FUNCTION validate_onsite_required_fields()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.service_location_type = 'onsite' THEN
        IF NEW.onsite_address IS NULL OR TRIM(NEW.onsite_address) = '' THEN
            RAISE EXCEPTION 'Onsite address is required for onsite service';
        END IF;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_validate_onsite_fields
BEFORE INSERT OR UPDATE ON service_orders
FOR EACH ROW
EXECUTE FUNCTION validate_onsite_required_fields();

-- ============================================
-- FUNCTION: Set Default Service Warranty Duration
-- ============================================
CREATE OR REPLACE FUNCTION set_default_service_warranty()
RETURNS TRIGGER AS $$
BEGIN
    -- Set default warranty duration based on service type
    IF NEW.service_warranty_duration_days IS NULL THEN
        NEW.service_warranty_duration_days := CASE 
            WHEN NEW.service_type = 'customer_repair' THEN 14
            WHEN NEW.service_type = 'warranty_claim' THEN 14
            WHEN NEW.service_type = 'internal_maintenance' THEN 0
            WHEN NEW.service_type = 'goodwill' THEN 7
            WHEN NEW.service_type = 'rework' THEN 14
            ELSE 14
        END;
    END IF;

    -- Set eligible_for_warranty based on service type
    IF NEW.eligible_for_warranty IS NULL THEN
        NEW.eligible_for_warranty := CASE 
            WHEN NEW.service_type IN ('customer_repair', 'warranty_claim', 'rework') THEN true
            ELSE false
        END;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_set_default_service_warranty
BEFORE INSERT ON service_orders
FOR EACH ROW
EXECUTE FUNCTION set_default_service_warranty();

-- ============================================
-- FUNCTION: Update Timestamps
-- ============================================
CREATE OR REPLACE FUNCTION update_updated_at_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply to all service module tables
CREATE TRIGGER trigger_update_timestamp_service_orders
BEFORE UPDATE ON service_orders
FOR EACH ROW
EXECUTE FUNCTION update_updated_at_timestamp();

CREATE TRIGGER trigger_update_timestamp_service_order_items
BEFORE UPDATE ON service_order_items
FOR EACH ROW
EXECUTE FUNCTION update_updated_at_timestamp();

CREATE TRIGGER trigger_update_timestamp_service_order_services
BEFORE UPDATE ON service_order_services
FOR EACH ROW
EXECUTE FUNCTION update_updated_at_timestamp();

CREATE TRIGGER trigger_update_timestamp_service_internal_costs
BEFORE UPDATE ON service_internal_costs
FOR EACH ROW
EXECUTE FUNCTION update_updated_at_timestamp();

CREATE TRIGGER trigger_update_timestamp_service_external_costs
BEFORE UPDATE ON service_external_costs
FOR EACH ROW
EXECUTE FUNCTION update_updated_at_timestamp();

-- ============================================
-- HELPER FUNCTION: Calculate On Hold Duration
-- ============================================
CREATE OR REPLACE FUNCTION calculate_onhold_durations(p_service_order_id UUID)
RETURNS TABLE (
    total_minutes INTEGER,
    quotation_minutes INTEGER,
    sparepart_minutes INTEGER
) AS $$
DECLARE
    v_sessions JSONB;
    v_session JSONB;
    v_total INTEGER := 0;
    v_quotation INTEGER := 0;
    v_sparepart INTEGER := 0;
    v_duration INTEGER;
BEGIN
    SELECT onhold_sessions INTO v_sessions
    FROM service_orders
    WHERE id = p_service_order_id;

    IF v_sessions IS NOT NULL THEN
        FOR v_session IN SELECT jsonb_array_elements(v_sessions->'sessions')
        LOOP
            v_duration := (v_session->>'duration_minutes')::INTEGER;
            
            IF v_duration IS NOT NULL THEN
                v_total := v_total + v_duration;
                
                IF v_session->>'reason' LIKE '%quotation%' THEN
                    v_quotation := v_quotation + v_duration;
                ELSIF v_session->>'reason' LIKE '%sparepart%' THEN
                    v_sparepart := v_sparepart + v_duration;
                END IF;
            END IF;
        END LOOP;
    END IF;

    RETURN QUERY SELECT v_total, v_quotation, v_sparepart;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION calculate_onhold_durations(UUID) IS 'Calculate total, quotation, and sparepart onhold durations from JSONB sessions';

-- ============================================
-- FUNCTION: Update On Hold Duration Totals
-- ============================================
CREATE OR REPLACE FUNCTION update_onhold_duration_totals()
RETURNS TRIGGER AS $$
DECLARE
    v_durations RECORD;
BEGIN
    IF NEW.onhold_sessions IS NOT NULL THEN
        SELECT * INTO v_durations
        FROM calculate_onhold_durations(NEW.id);

        NEW.total_onhold_duration_minutes := v_durations.total_minutes;
        NEW.onhold_quotation_duration_minutes := v_durations.quotation_minutes;
        NEW.onhold_sparepart_duration_minutes := v_durations.sparepart_minutes;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_onhold_durations
BEFORE UPDATE OF onhold_sessions ON service_orders
FOR EACH ROW
WHEN (NEW.onhold_sessions IS DISTINCT FROM OLD.onhold_sessions)
EXECUTE FUNCTION update_onhold_duration_totals();

COMMENT ON FUNCTION update_onhold_duration_totals() IS 'Auto-calculate onhold duration totals when sessions updated';

-- ============================================
-- FUNCTION: Validate Warranty Claim
-- ============================================
CREATE OR REPLACE FUNCTION validate_warranty_claim_reference()
RETURNS TRIGGER AS $$
DECLARE
    v_warranty_claim warranty_claims%ROWTYPE;
BEGIN
    IF NEW.is_warranty_claim = true THEN
        -- Must have warranty_claim_id
        IF NEW.warranty_claim_id IS NULL THEN
            RAISE EXCEPTION 'warranty_claim_id is required when is_warranty_claim is true';
        END IF;

        -- Validate warranty claim exists and is approved
        SELECT * INTO v_warranty_claim
        FROM warranty_claims
        WHERE id = NEW.warranty_claim_id;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Warranty claim not found';
        END IF;

        IF v_warranty_claim.status NOT IN ('approved', 'completed') THEN
            RAISE EXCEPTION 'Warranty claim must be approved before creating service order';
        END IF;

        -- Set service_type to warranty_claim
        NEW.service_type := 'warranty_claim';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_validate_warranty_claim
BEFORE INSERT OR UPDATE ON service_orders
FOR EACH ROW
WHEN (NEW.is_warranty_claim = true)
EXECUTE FUNCTION validate_warranty_claim_reference();

-- ============================================
-- USAGE EXAMPLES
-- ============================================

/*
=== TRIGGER BEHAVIOR EXAMPLES ===

1. AUTO-GENERATE SERVICE NUMBER:
   INSERT INTO service_orders (customer_id, warehouse_id, ...)
   VALUES (...);
   -- Result: service_number = 'SVC-20250118-0001'

2. AUTO-CALCULATE TOTALS:
   -- Add item
   INSERT INTO service_order_items (service_order_id, inventory_item_id, quantity, unit_cost, unit_price)
   VALUES ('so-uuid', 'item-uuid', 2, 100000, 150000);
   
   -- service_orders automatically updated:
   -- total_parts_cost = 200000
   -- total_parts_amount = 300000
   -- subtotal = 300000
   -- total_amount = 300000 + tax - discount

3. AUTO-CREATE STOCK MOVEMENT:
   -- When parts added to confirmed service order
   INSERT INTO service_order_items (...)
   -- Trigger creates stock_movements record (OUT)

4. UPDATE CUSTOMER MACHINE:
   UPDATE service_orders SET status = 'completed' WHERE id = 'so-uuid';
   -- customer_machines.last_service_date updated
   -- customer_machines.total_service_count incremented

5. CALCULATE ON HOLD DURATIONS:
   UPDATE service_orders 
   SET onhold_sessions = '{"sessions": [...]}'::jsonb
   WHERE id = 'so-uuid';
   -- Auto-calculate:
   -- total_onhold_duration_minutes
   -- onhold_quotation_duration_minutes
   -- onhold_sparepart_duration_minutes

6. VALIDATE ONSITE FIELDS:
   INSERT INTO service_orders (service_location_type, onsite_address, ...)
   VALUES ('onsite', NULL, ...);
   -- ERROR: Onsite address is required for onsite service

7. SET WARRANTY DEFAULTS:
   INSERT INTO service_orders (service_type, ...)
   VALUES ('customer_repair', ...);
   -- Auto-set: eligible_for_warranty = true
   -- Auto-set: service_warranty_duration_days = 14

*/

-- ============================================
-- VIEWS - SERVICE MODULE
-- ============================================

-- ============================================
-- VIEW: Service Order Summary (List/Grid)
-- ============================================
CREATE OR REPLACE VIEW v_service_order_summary AS
SELECT 
    so.id,
    so.service_number,
    so.service_date,
    so.service_type,
    so.service_location_type,
    so.status,
    so.payment_status,
    
    -- Customer Info
    c.id AS customer_id,
    CASE 
        WHEN c.customer_type = 'company' THEN c.company_name 
        ELSE up_customer.full_name 
    END AS customer_name,
    up_customer.phone AS customer_phone,
    
    -- Machine Info
    cm.id AS customer_machine_id,
    cm.serial_number,
    m.brand AS machine_brand,
    m.model AS machine_model,
    mc.name AS machine_category,
    
    -- Problem
    pc.name AS problem_category,
    so.problem_description,
    
    -- Technician
    e.code AS technician_code,
    up_tech.full_name AS technician_name,
    
    -- Location
    w.name AS warehouse_name,
    w.code AS warehouse_code,
    CASE 
        WHEN so.service_location_type = 'onsite' THEN so.onsite_address
        ELSE w.address
    END AS service_location_address,
    
    -- Sales Attribution
    sc.name AS sales_channel_name,
    CASE 
        WHEN bp_sales.partner_type = 'company' THEN bp_sales.company_name
        ELSE up_sales.full_name
    END AS sales_partner_name,
    
    -- Dates
    so.confirmed_date,
    so.scheduled_date,
    so.actual_start_date,
    so.actual_completed_date,
    
    -- On Hold
    so.is_onhold,
    so.total_onhold_duration_minutes,
    
    -- Financial Summary
    so.subtotal,
    so.tax_amount,
    so.discount_amount,
    so.total_amount,
    so.paid_amount,
    (so.total_amount - so.paid_amount) AS outstanding_amount,
    
    -- Warranty
    so.is_warranty_claim,
    so.eligible_for_warranty,
    so.service_warranty_end_date,
    
    -- Metadata
    up_creator.full_name AS created_by_name,
    so.created_at,
    so.updated_at
    
FROM service_orders so
LEFT JOIN customers c ON so.customer_id = c.id
LEFT JOIN user_profiles up_customer ON c.id = up_customer.id
LEFT JOIN customer_machines cm ON so.customer_machine_id = cm.id
LEFT JOIN machine_catalog m ON so.machine_catalog_id = m.id
LEFT JOIN machine_categories mc ON m.category_id = mc.id
LEFT JOIN problem_categories pc ON so.problem_category_id = pc.id
LEFT JOIN employees e ON so.assigned_technician_id = e.id
LEFT JOIN user_profiles up_tech ON e.user_profile_id = up_tech.id
LEFT JOIN warehouses w ON so.warehouse_id = w.id
LEFT JOIN sales_channels sc ON so.sales_channel_id = sc.id
LEFT JOIN business_partners bp_sales ON so.sales_partner_id = bp_sales.id
LEFT JOIN user_profiles up_sales ON bp_sales.id = up_sales.id
LEFT JOIN user_profiles up_creator ON so.created_by_user_id = up_creator.id
WHERE so.deleted_at IS NULL
ORDER BY so.service_date DESC, so.created_at DESC;

COMMENT ON VIEW v_service_order_summary IS 'Service order list with summary information for grid/listing';

-- ============================================
-- VIEW: Service Order Details (Complete)
-- ============================================
CREATE OR REPLACE VIEW v_service_order_details AS
SELECT 
    so.id AS service_order_id,
    so.service_number,
    so.service_date,
    so.service_type,
    so.service_location_type,
    so.status,
    so.payment_status,
    
    -- Customer Full Info
    c.id AS customer_id,
    c.customer_type,
    CASE 
        WHEN c.customer_type = 'company' THEN c.company_name 
        ELSE up_customer.full_name 
    END AS customer_name,
    up_customer.phone AS customer_phone,
    up_customer.email AS customer_email,
    up_customer.address AS customer_address,
    c.office_phone,
    c.office_email,
    c.office_address,
    
    -- Machine Full Info
    cm.id AS customer_machine_id,
    cm.serial_number,
    cm.barcode,
    m.id AS machine_catalog_id,
    m.brand AS machine_brand,
    m.model AS machine_model,
    mc.name AS machine_category,
    so.included_accessories,
    so.machine_defects,
    
    -- Problem Details
    pc.name AS problem_category,
    so.problem_description,
    so.customer_notes,
    
    -- Technician Info
    e.id AS technician_id,
    e.code AS technician_code,
    up_tech.full_name AS technician_name,
    up_tech.phone AS technician_phone,
    
    -- Location Details
    w.id AS warehouse_id,
    w.name AS warehouse_name,
    w.code AS warehouse_code,
    w.address AS warehouse_address,
    so.onsite_address,
    so.onsite_google_map_url,
    so.onsite_requested_date,
    so.onsite_requested_time_slot,
    so.onsite_scheduled_date,
    
    -- Drop Point
    CASE 
        WHEN bp_drop.partner_type = 'company' THEN bp_drop.company_name
        ELSE up_drop.full_name
    END AS drop_point_name,
    
    -- Sales Attribution
    sc.name AS sales_channel_name,
    CASE 
        WHEN bp_sales.partner_type = 'company' THEN bp_sales.company_name
        ELSE up_sales.full_name
    END AS sales_partner_name,
    CASE 
        WHEN bp_collect.partner_type = 'company' THEN bp_collect.company_name
        ELSE up_collect.full_name
    END AS payment_collector_name,
    
    -- Workflow Dates
    so.confirmed_date,
    so.assignment_date,
    so.scheduled_date,
    so.actual_start_date,
    so.actual_completed_date,
    so.cancelled_date,
    so.cancellation_reason,
    
    -- On Hold Details
    so.is_onhold,
    so.onhold_sessions,
    so.total_onhold_duration_minutes,
    so.onhold_quotation_duration_minutes,
    so.onhold_sparepart_duration_minutes,
    
    -- Work Details
    so.diagnosis,
    so.work_performed,
    so.recommendations,
    
    -- Quotation
    so.requires_quotation,
    so.quotation_id,
    so.quotation_approved_date,
    COALESCE(up_quot_approver.full_name, up_quot_override.full_name) AS quotation_approved_by,
    so.quotation_override,
    so.quotation_override_reason,
    
    -- Quality Check
    so.qc_passed,
    so.qc_checked_at,
    up_qc.full_name AS qc_checked_by,
    so.qc_notes,
    
    -- Documentation
    so.condition_before,
    so.condition_after,
    
    -- Warranty Info
    so.is_warranty_claim,
    so.warranty_claim_id,
    so.eligible_for_warranty,
    so.service_warranty_duration_days,
    so.service_warranty_end_date,
    
    -- Rental
    so.with_rental,
    so.rental_details_id,
    
    -- Cost Breakdown
    so.total_parts_cost,
    so.total_parts_amount,
    so.total_service_cost,
    so.total_service_amount,
    so.total_internal_cost,
    so.total_internal_amount,
    so.total_external_cost,
    so.total_external_amount,
    
    -- Invoice Totals
    so.subtotal,
    so.shipping_cost,
    so.tax_amount,
    so.discount_amount,
    so.total_amount,
    so.paid_amount,
    (so.total_amount - so.paid_amount) AS outstanding_amount,
    
    -- Profit Analysis
    (so.total_amount - so.shipping_cost - so.tax_amount - 
     so.total_parts_cost - so.total_service_cost - so.total_external_cost - 
     so.commission_amount) AS gross_profit,
    
    so.commission_amount,
    
    -- Notes
    so.internal_notes,
    
    -- Metadata
    up_creator.full_name AS created_by_name,
    so.created_at,
    up_updater.full_name AS updated_by_name,
    so.updated_at
    
FROM service_orders so
LEFT JOIN customers c ON so.customer_id = c.id
LEFT JOIN user_profiles up_customer ON c.id = up_customer.id
LEFT JOIN customer_machines cm ON so.customer_machine_id = cm.id
LEFT JOIN machine_catalog m ON so.machine_catalog_id = m.id
LEFT JOIN machine_categories mc ON m.category_id = mc.id
LEFT JOIN problem_categories pc ON so.problem_category_id = pc.id
LEFT JOIN employees e ON so.assigned_technician_id = e.id
LEFT JOIN user_profiles up_tech ON e.user_profile_id = up_tech.id
LEFT JOIN warehouses w ON so.warehouse_id = w.id
LEFT JOIN business_partners bp_drop ON so.drop_point_id = bp_drop.id
LEFT JOIN user_profiles up_drop ON bp_drop.id = up_drop.id
LEFT JOIN sales_channels sc ON so.sales_channel_id = sc.id
LEFT JOIN business_partners bp_sales ON so.sales_partner_id = bp_sales.id
LEFT JOIN user_profiles up_sales ON bp_sales.id = up_sales.id
LEFT JOIN business_partners bp_collect ON so.payment_collector_id = bp_collect.id
LEFT JOIN user_profiles up_collect ON bp_collect.id = up_collect.id
LEFT JOIN user_profiles up_quot_approver ON so.quotation_approved_by_user_id = up_quot_approver.id
LEFT JOIN employees e_quot_override ON so.quotation_override_by_user_id = e_quot_override.id
LEFT JOIN user_profiles up_quot_override ON e_quot_override.user_profile_id = up_quot_override.id
LEFT JOIN employees e_qc ON so.qc_checked_by_user_id = e_qc.id
LEFT JOIN user_profiles up_qc ON e_qc.user_profile_id = up_qc.id
LEFT JOIN user_profiles up_creator ON so.created_by_user_id = up_creator.id
LEFT JOIN user_profiles up_updater ON so.updated_by_user_id = up_updater.id
WHERE so.deleted_at IS NULL;

COMMENT ON VIEW v_service_order_details IS 'Complete service order details with all related information';

-- ============================================
-- VIEW: Service Order Items with Details
-- ============================================
CREATE OR REPLACE VIEW v_service_order_items AS
SELECT 
    soi.id AS item_id,
    soi.service_order_id,
    so.service_number,
    so.status AS service_order_status,
    soi.line_number,
    
    -- Item Info
    soi.inventory_item_id,
    i.name AS item_name,
    ii.sku,
    ii.barcode,
    u.name AS unit_name,
    u.symbol AS unit_symbol,
    
    -- Quantity
    soi.quantity,
    
    -- Pricing
    soi.unit_cost,
    soi.unit_price,
    soi.subtotal_cost,
    soi.subtotal_price,
    
    -- Billing
    soi.billed_to_customer,
    soi.billing_percentage,
    soi.cost_allocation,
    soi.customer_charge_amount,
    soi.internal_cost_amount,
    
    -- Profit
    (soi.customer_charge_amount - soi.subtotal_cost) AS item_profit,
    
    -- Notes
    soi.notes,
    soi.not_billed_reason,
    
    -- Metadata
    soi.created_at
    
FROM service_order_items soi
JOIN service_orders so ON soi.service_order_id = so.id
JOIN inventory_items ii ON soi.inventory_item_id = ii.id
JOIN items i ON ii.item_id = i.id
LEFT JOIN units u ON ii.unit_id = u.id
WHERE soi.deleted_at IS NULL
AND so.deleted_at IS NULL
ORDER BY so.service_number, soi.line_number;

COMMENT ON VIEW v_service_order_items IS 'Service order items with product and billing details';

-- ============================================
-- VIEW: Service Order Services with Details
-- ============================================
CREATE OR REPLACE VIEW v_service_order_services AS
SELECT 
    sos.id AS service_id,
    sos.service_order_id,
    so.service_number,
    so.status AS service_order_status,
    sos.line_number,
    
    -- Service Info
    sos.service_name,
    sos.service_description,
    
    -- Technician
    e.code AS technician_code,
    up.full_name AS technician_name,
    
    -- Time
    sos.estimated_hours,
    sos.actual_hours,
    COALESCE(sos.actual_hours, sos.estimated_hours) AS hours_used,
    
    -- Internal Cost
    sos.internal_cost_per_hour,
    sos.total_internal_cost,
    
    -- Customer Pricing
    sos.customer_price_per_hour,
    sos.total_customer_price,
    
    -- Technician Payment
    sos.technician_payment_type,
    sos.technician_payment_rate,
    sos.technician_payment_amount,
    sos.technician_payment_status,
    sos.technician_paid_date,
    
    -- Billing
    sos.billed_to_customer,
    sos.billing_percentage,
    sos.cost_allocation,
    sos.customer_charge_amount,
    sos.internal_cost_absorbed,
    
    -- Profit
    (sos.customer_charge_amount - sos.total_internal_cost) AS service_profit,
    
    -- Notes
    sos.work_description,
    sos.notes,
    sos.not_billed_reason,
    
    -- Metadata
    sos.created_at
    
FROM service_order_services sos
JOIN service_orders so ON sos.service_order_id = so.id
LEFT JOIN employees e ON sos.technician_id = e.id
LEFT JOIN user_profiles up ON e.user_profile_id = up.id
WHERE sos.deleted_at IS NULL
AND so.deleted_at IS NULL
ORDER BY so.service_number, sos.line_number;

COMMENT ON VIEW v_service_order_services IS 'Service order labor/services with technician and payment details';

-- ============================================
-- VIEW: Service Order Internal Costs
-- ============================================
CREATE OR REPLACE VIEW v_service_order_internal_costs AS
SELECT 
    sic.id,
    sic.service_order_id,
    so.service_number,
    so.status AS service_order_status,
    sic.line_number,
    
    -- Cost Info
    sic.cost_name,
    sic.cost_category,
    icc.name AS catalog_name,
    
    -- Calculation
    sic.calculation_method,
    sic.quantity,
    
    -- Amounts
    sic.customer_charge_amount,
    sic.employee_share_percentage,
    sic.employee_share_amount,
    sic.company_retention_amount,
    
    -- Employee
    e.code AS employee_code,
    up.full_name AS employee_name,
    sic.employee_payment_status,
    sic.employee_paid_date,
    
    -- Notes
    sic.notes,
    
    -- Metadata
    sic.created_at
    
FROM service_internal_costs sic
JOIN service_orders so ON sic.service_order_id = so.id
LEFT JOIN internal_cost_catalog icc ON sic.catalog_id = icc.id
LEFT JOIN employees e ON sic.employee_id = e.id
LEFT JOIN user_profiles up ON e.user_profile_id = up.id
WHERE sic.deleted_at IS NULL
AND so.deleted_at IS NULL
ORDER BY so.service_number, sic.line_number;

COMMENT ON VIEW v_service_order_internal_costs IS 'Service order internal operational costs';

-- ============================================
-- VIEW: Service Order External Costs
-- ============================================
CREATE OR REPLACE VIEW v_service_order_external_costs AS
SELECT 
    sec.id,
    sec.service_order_id,
    so.service_number,
    so.status AS service_order_status,
    sec.line_number,
    
    -- Service Info
    sec.service_name,
    sec.service_category,
    esc.name AS catalog_name,
    sec.service_description,
    
    -- Vendor
    s.name AS supplier_name,
    sc.full_name AS supplier_contact_name,
    sc.phone AS supplier_contact_phone,
    
    -- Quantity
    sec.quantity,
    sec.unit_type,
    
    -- Pricing
    sec.vendor_unit_price,
    sec.vendor_invoice_amount,
    sec.markup_percentage,
    sec.markup_amount,
    sec.customer_charge_amount,
    sec.profit_margin,
    sec.profit_percentage,
    
    -- Invoice Tracking
    sec.vendor_quotation_number,
    sec.vendor_quotation_date,
    sec.vendor_invoice_number,
    sec.vendor_invoice_date,
    sec.vendor_payment_status,
    sec.vendor_paid_amount,
    (sec.vendor_invoice_amount - sec.vendor_paid_amount) AS vendor_outstanding,
    sec.vendor_payment_date,
    
    -- Certificate
    sec.requires_certificate,
    sec.certificate_received,
    sec.certificate_number,
    sec.certificate_date,
    
    -- Lead Time
    sec.requested_date,
    sec.promised_delivery_date,
    sec.actual_delivery_date,
    sec.lead_time_days,
    
    -- Notes
    sec.notes,
    
    -- Metadata
    sec.created_at
    
FROM service_external_costs sec
JOIN service_orders so ON sec.service_order_id = so.id
LEFT JOIN external_service_catalog esc ON sec.catalog_id = esc.id
JOIN suppliers s ON sec.supplier_id = s.id
LEFT JOIN supplier_contacts sc ON sec.supplier_contact_id = sc.id
WHERE sec.deleted_at IS NULL
AND so.deleted_at IS NULL
ORDER BY so.service_number, sec.line_number;

COMMENT ON VIEW v_service_order_external_costs IS 'Service order external vendor costs with payment tracking';

-- ============================================
-- VIEW: Service Order Full Breakdown
-- ============================================
CREATE OR REPLACE VIEW v_service_order_full_breakdown AS
SELECT 
    so.service_number,
    so.service_date,
    so.status,
    
    -- Customer
    CASE 
        WHEN c.customer_type = 'company' THEN c.company_name 
        ELSE up.full_name 
    END AS customer_name,
    
    -- Items Summary
    (SELECT COUNT(*) FROM service_order_items WHERE service_order_id = so.id AND deleted_at IS NULL) AS total_items,
    (SELECT COUNT(*) FROM service_order_services WHERE service_order_id = so.id AND deleted_at IS NULL) AS total_services,
    (SELECT COUNT(*) FROM service_internal_costs WHERE service_order_id = so.id AND deleted_at IS NULL) AS total_internal_costs,
    (SELECT COUNT(*) FROM service_external_costs WHERE service_order_id = so.id AND deleted_at IS NULL) AS total_external_costs,
    
    -- Cost Breakdown
    so.total_parts_cost,
    so.total_parts_amount,
    (so.total_parts_amount - so.total_parts_cost) AS parts_profit,
    
    so.total_service_cost,
    so.total_service_amount,
    (so.total_service_amount - so.total_service_cost) AS service_profit,
    
    so.total_internal_amount,
    so.total_external_cost,
    so.total_external_amount,
    (so.total_external_amount - so.total_external_cost) AS external_profit,
    
    -- Totals
    so.subtotal,
    so.shipping_cost,
    so.tax_amount,
    so.discount_amount,
    so.total_amount,
    
    -- Profit Analysis
    (so.total_amount - so.shipping_cost - so.tax_amount - 
     so.total_parts_cost - so.total_service_cost - so.total_external_cost - 
     so.commission_amount) AS gross_profit,
     
    CASE 
        WHEN so.total_amount > 0 
        THEN ((so.total_amount - so.shipping_cost - so.tax_amount - 
               so.total_parts_cost - so.total_service_cost - so.total_external_cost - 
               so.commission_amount) / so.total_amount * 100)
        ELSE 0
    END AS gross_profit_percentage,
    
    so.commission_amount,
    
    -- Payment
    so.payment_status,
    so.paid_amount,
    (so.total_amount - so.paid_amount) AS outstanding_amount
    
FROM service_orders so
JOIN customers c ON so.customer_id = c.id
JOIN user_profiles up ON c.id = up.id
WHERE so.deleted_at IS NULL
ORDER BY so.service_date DESC;

COMMENT ON VIEW v_service_order_full_breakdown IS 'Service order financial breakdown with profit analysis';

-- ============================================
-- VIEW: Technician Workload Summary
-- ============================================
CREATE OR REPLACE VIEW v_technician_workload AS
SELECT 
    e.id AS technician_id,
    e.code AS technician_code,
    up.full_name AS technician_name,
    
    -- Active Service Orders
    COUNT(DISTINCT so.id) FILTER (WHERE so.status IN ('assigned','diagnostic','in_progress')) AS active_orders,
    COUNT(DISTINCT so.id) FILTER (WHERE so.status = 'on_hold') AS onhold_orders,
    COUNT(DISTINCT so.id) FILTER (WHERE so.status = 'completed') AS completed_orders,
    
    -- Hours Summary (current month)
    SUM(sos.actual_hours) FILTER (
        WHERE DATE_TRUNC('month', so.service_date) = DATE_TRUNC('month', CURRENT_DATE)
    ) AS current_month_hours,
    
    -- Revenue Generated (current month)
    SUM(sos.customer_charge_amount) FILTER (
        WHERE DATE_TRUNC('month', so.service_date) = DATE_TRUNC('month', CURRENT_DATE)
    ) AS current_month_revenue,
    
    -- Pending Payments
    SUM(sos.technician_payment_amount) FILTER (
        WHERE sos.technician_payment_status IN ('pending','approved')
    ) AS pending_payment_amount,
    
    -- Performance
    AVG(CASE WHEN so.qc_passed THEN 1.0 ELSE 0.0 END) * 100 AS qc_pass_rate
    
FROM employees e
JOIN user_profiles up ON e.user_profile_id = up.id
LEFT JOIN service_orders so ON e.id = so.assigned_technician_id AND so.deleted_at IS NULL
LEFT JOIN service_order_services sos ON so.id = sos.service_order_id AND sos.deleted_at IS NULL
WHERE e.deleted_at IS NULL
AND e.is_active = true
GROUP BY e.id, e.code, up.full_name
ORDER BY active_orders DESC, current_month_hours DESC;

COMMENT ON VIEW v_technician_workload IS 'Technician workload and performance summary';

-- ============================================
-- USAGE EXAMPLES
-- ============================================

/*
=== VIEW QUERY EXAMPLES ===

1. LIST SERVICE ORDERS:
   SELECT * FROM v_service_order_summary
   WHERE status = 'in_progress'
   ORDER BY service_date DESC;

2. COMPLETE SERVICE ORDER DETAILS:
   SELECT * FROM v_service_order_details
   WHERE service_number = 'SVC-20250118-0001';

3. ITEMS FOR SERVICE ORDER:
   SELECT * FROM v_service_order_items
   WHERE service_number = 'SVC-20250118-0001';

4. FINANCIAL BREAKDOWN:
   SELECT * FROM v_service_order_full_breakdown
   WHERE service_date >= CURRENT_DATE - INTERVAL '30 days';

5. TECHNICIAN WORKLOAD:
   SELECT * FROM v_technician_workload
   WHERE active_orders > 0;

6. PENDING VENDOR PAYMENTS:
   SELECT * FROM v_service_order_external_costs
   WHERE vendor_payment_status = 'unpaid'
   ORDER BY vendor_invoice_date;

7. PROFIT ANALYSIS BY SERVICE TYPE:
   SELECT 
     service_type,
     COUNT(*) AS total_orders,
     SUM(total_amount) AS total_revenue,
     SUM(gross_profit) AS total_profit,
     AVG(gross_profit_percentage) AS avg_profit_margin
   FROM v_service_order_full_breakdown
   WHERE service_date >= CURRENT_DATE - INTERVAL '90 days'
   GROUP BY service_type;

*/