-- Coach de vendas: PostgreSQL 16+.
-- Instalação única em banco vazio; mudanças posteriores devem usar migrations.
-- Executar com psql -v ON_ERROR_STOP=1 -f sql/schema.sql.
BEGIN;

CREATE EXTENSION IF NOT EXISTS btree_gist;
CREATE SCHEMA sales_coach;
SET LOCAL search_path = sales_coach, public;

CREATE TABLE organizations (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL CHECK (btrim(name) <> ''),
    timezone text NOT NULL, -- Nome IANA, validado pela aplicação.
    currency text NOT NULL CHECK (currency ~ '^[A-Z]{3}$')
);

CREATE TABLE consultants (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id bigint NOT NULL REFERENCES organizations,
    auth_issuer text NOT NULL,
    auth_subject text NOT NULL,
    name text NOT NULL,
    active boolean NOT NULL DEFAULT true,
    UNIQUE (organization_id, id),
    UNIQUE (organization_id, auth_issuer, auth_subject)
);

CREATE TABLE customers (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id bigint NOT NULL REFERENCES organizations,
    external_code text NOT NULL,
    name text NOT NULL,
    address text,
    city text,
    purchase_cycle_days integer CHECK (purchase_cycle_days > 0),
    active boolean NOT NULL DEFAULT true,
    commercial_notes text,
    UNIQUE (organization_id, id),
    UNIQUE (organization_id, external_code)
);

-- Uma carteira principal por cliente em cada instante. Fim exclusivo.
CREATE TABLE customer_assignments (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id bigint NOT NULL REFERENCES organizations,
    customer_id bigint NOT NULL,
    consultant_id bigint NOT NULL,
    valid_from timestamptz NOT NULL,
    valid_until timestamptz,
    CHECK (valid_until IS NULL OR valid_until > valid_from),
    FOREIGN KEY (organization_id, customer_id)
        REFERENCES customers (organization_id, id),
    FOREIGN KEY (organization_id, consultant_id)
        REFERENCES consultants (organization_id, id),
    EXCLUDE USING gist (
        organization_id WITH =,
        customer_id WITH =,
        tstzrange(valid_from, valid_until, '[)') WITH &&
    )
);

CREATE TABLE suppliers (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id bigint NOT NULL REFERENCES organizations,
    external_code text NOT NULL,
    name text NOT NULL,
    active boolean NOT NULL DEFAULT true,
    UNIQUE (organization_id, id),
    UNIQUE (organization_id, external_code)
);

CREATE TABLE products (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id bigint NOT NULL REFERENCES organizations,
    supplier_id bigint NOT NULL,
    sku text NOT NULL,
    name text NOT NULL,
    category text,
    active boolean NOT NULL DEFAULT true,
    UNIQUE (organization_id, id),
    UNIQUE (organization_id, supplier_id, id),
    UNIQUE (organization_id, sku),
    FOREIGN KEY (organization_id, supplier_id)
        REFERENCES suppliers (organization_id, id)
);

CREATE TABLE visits (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id bigint NOT NULL REFERENCES organizations,
    customer_id bigint NOT NULL,
    consultant_id bigint NOT NULL,
    starts_at timestamptz NOT NULL,
    ends_at timestamptz,
    status text NOT NULL DEFAULT 'scheduled'
        CHECK (status IN ('scheduled', 'confirmed', 'in_progress', 'completed', 'cancelled')),
    location text,
    objective text,
    outcome text,
    CHECK (ends_at IS NULL OR ends_at > starts_at),
    FOREIGN KEY (organization_id, customer_id)
        REFERENCES customers (organization_id, id),
    FOREIGN KEY (organization_id, consultant_id)
        REFERENCES consultants (organization_id, id)
);

-- Valor financeiro oficial no cabeçalho; não somar após join com os itens.
-- Receita do MVP: mercadoria líquida de desconto; impostos e frete separados.
CREATE TABLE sales (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id bigint NOT NULL REFERENCES organizations,
    external_code text NOT NULL,
    customer_id bigint NOT NULL,
    consultant_id bigint NOT NULL, -- Atribuição histórica no faturamento.
    status text NOT NULL DEFAULT 'draft'
        CHECK (status IN ('draft', 'invoiced', 'cancelled')),
    invoiced_at timestamptz,
    currency text NOT NULL CHECK (currency ~ '^[A-Z]{3}$'),
    gross_amount numeric(18,2) NOT NULL CHECK (gross_amount >= 0),
    discount_amount numeric(18,2) NOT NULL DEFAULT 0,
    net_amount numeric(18,2) GENERATED ALWAYS AS (gross_amount - discount_amount) STORED,
    tax_amount numeric(18,2) NOT NULL DEFAULT 0 CHECK (tax_amount >= 0),
    freight_amount numeric(18,2) NOT NULL DEFAULT 0 CHECK (freight_amount >= 0),
    CHECK (discount_amount BETWEEN 0 AND gross_amount),
    CHECK (status <> 'invoiced' OR invoiced_at IS NOT NULL),
    UNIQUE (organization_id, id),
    UNIQUE (organization_id, external_code),
    FOREIGN KEY (organization_id, customer_id)
        REFERENCES customers (organization_id, id),
    FOREIGN KEY (organization_id, consultant_id)
        REFERENCES consultants (organization_id, id)
);

CREATE TABLE sale_items (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id bigint NOT NULL REFERENCES organizations,
    sale_id bigint NOT NULL,
    product_id bigint NOT NULL,
    line_number integer NOT NULL CHECK (line_number > 0),
    quantity numeric(18,3) NOT NULL CHECK (quantity > 0),
    unit_price numeric(18,4) NOT NULL CHECK (unit_price >= 0),
    discount_amount numeric(18,2) NOT NULL DEFAULT 0,
    net_amount numeric(18,2) GENERATED ALWAYS AS (
        round(quantity * unit_price, 2) - discount_amount
    ) STORED,
    CHECK (discount_amount BETWEEN 0 AND round(quantity * unit_price, 2)),
    UNIQUE (organization_id, sale_id, line_number),
    FOREIGN KEY (organization_id, sale_id) REFERENCES sales (organization_id, id),
    FOREIGN KEY (organization_id, product_id) REFERENCES products (organization_id, id)
);

-- Devoluções parciais: montante líquido positivo, reconhecido na data própria.
-- Moeda, cliente e consultor são herdados da venda; não podem divergir.
CREATE TABLE sales_returns (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id bigint NOT NULL REFERENCES organizations,
    sale_id bigint NOT NULL,
    external_code text NOT NULL,
    recognized_at timestamptz NOT NULL,
    status text NOT NULL DEFAULT 'draft'
        CHECK (status IN ('draft', 'posted', 'cancelled')),
    net_amount numeric(18,2) NOT NULL CHECK (net_amount > 0),
    reason text,
    UNIQUE (organization_id, external_code),
    FOREIGN KEY (organization_id, sale_id) REFERENCES sales (organization_id, id)
);

CREATE TABLE sales_goals (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id bigint NOT NULL REFERENCES organizations,
    consultant_id bigint NOT NULL,
    metric text NOT NULL DEFAULT 'net_revenue' CHECK (metric = 'net_revenue'),
    currency text NOT NULL CHECK (currency ~ '^[A-Z]{3}$'),
    starts_on date NOT NULL,
    ends_on date NOT NULL,
    target_amount numeric(18,2) NOT NULL CHECK (target_amount >= 0),
    CHECK (ends_on > starts_on),
    FOREIGN KEY (organization_id, consultant_id)
        REFERENCES consultants (organization_id, id),
    EXCLUDE USING gist (
        organization_id WITH =, consultant_id WITH =,
        metric WITH =, currency WITH =,
        daterange(starts_on, ends_on, '[)') WITH &&
    )
);

CREATE TABLE discount_policies (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id bigint NOT NULL REFERENCES organizations,
    supplier_id bigint NOT NULL,
    product_id bigint, -- NULL: todos os produtos deste fornecedor.
    customer_id bigint, -- NULL: todos os clientes autorizados.
    name text NOT NULL,
    valid_from timestamptz NOT NULL,
    valid_until timestamptz,
    currency text NOT NULL CHECK (currency ~ '^[A-Z]{3}$'),
    min_order_amount numeric(18,2) NOT NULL DEFAULT 0 CHECK (min_order_amount >= 0),
    max_order_amount numeric(18,2),
    payment_terms text, -- Código exato; NULL significa qualquer condição.
    max_discount_pct numeric(5,2) NOT NULL CHECK (max_discount_pct BETWEEN 0 AND 100),
    discount_basis text NOT NULL DEFAULT 'gross_merchandise'
        CHECK (discount_basis = 'gross_merchandise'),
    approval_required boolean NOT NULL DEFAULT false,
    stackable boolean NOT NULL DEFAULT false,
    priority integer, -- NULL: precedência ainda não homologada.
    active boolean NOT NULL DEFAULT true,
    conditions text,
    CHECK (valid_until IS NULL OR valid_until > valid_from),
    CHECK (max_order_amount IS NULL OR max_order_amount >= min_order_amount),
    FOREIGN KEY (organization_id, supplier_id)
        REFERENCES suppliers (organization_id, id),
    FOREIGN KEY (organization_id, supplier_id, product_id)
        REFERENCES products (organization_id, supplier_id, id),
    FOREIGN KEY (organization_id, customer_id)
        REFERENCES customers (organization_id, id)
);

CREATE TABLE customer_followups (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id bigint NOT NULL REFERENCES organizations,
    customer_id bigint NOT NULL,
    consultant_id bigint NOT NULL,
    description text NOT NULL,
    due_at timestamptz,
    status text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'resolved', 'cancelled')),
    resolved_at timestamptz,
    CHECK (status <> 'resolved' OR resolved_at IS NOT NULL),
    FOREIGN KEY (organization_id, customer_id) REFERENCES customers (organization_id, id),
    FOREIGN KEY (organization_id, consultant_id) REFERENCES consultants (organization_id, id)
);

-- Auditoria de persistência: não representa a atualização do ERP de origem.
DO $$
DECLARE table_name text;
BEGIN
    FOREACH table_name IN ARRAY ARRAY[
        'organizations', 'consultants', 'customers', 'customer_assignments',
        'suppliers', 'products', 'visits', 'sales', 'sale_items',
        'sales_returns', 'sales_goals', 'discount_policies', 'customer_followups'
    ] LOOP
        EXECUTE format(
            'ALTER TABLE sales_coach.%I
             ADD COLUMN created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
             ADD COLUMN updated_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
             ADD COLUMN source_updated_at timestamptz', table_name);
    END LOOP;
END;
$$;

CREATE FUNCTION touch_updated_at() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    NEW.updated_at := CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$;

DO $$
DECLARE table_name text;
BEGIN
    FOR table_name IN SELECT tablename FROM pg_tables WHERE schemaname = 'sales_coach' LOOP
        EXECUTE format(
            'CREATE TRIGGER touch_updated_at BEFORE UPDATE ON sales_coach.%I
             FOR EACH ROW EXECUTE FUNCTION sales_coach.touch_updated_at()', table_name);
    END LOOP;
END;
$$;

-- Uma linha por evento financeiro. Devoluções não duplicam os itens da venda.
CREATE VIEW revenue_events AS
SELECT organization_id, id AS sale_id, NULL::bigint AS return_id,
       customer_id, consultant_id, invoiced_at AS occurred_at, currency,
       net_amount AS amount, 'sale'::text AS event_type
FROM sales WHERE status = 'invoiced'
UNION ALL
SELECT r.organization_id, s.id, r.id, s.customer_id, s.consultant_id,
       r.recognized_at, s.currency, -r.net_amount, 'return'
FROM sales_returns r
JOIN sales s ON s.organization_id = r.organization_id AND s.id = r.sale_id
WHERE r.status = 'posted' AND s.status = 'invoiced';

CREATE INDEX visits_next_idx ON visits (organization_id, consultant_id, starts_at, id)
    WHERE status IN ('scheduled', 'confirmed');
CREATE INDEX assignments_consultant_idx
    ON customer_assignments (organization_id, consultant_id, customer_id);
CREATE INDEX customers_name_idx ON customers (organization_id, lower(name));
CREATE INDEX suppliers_name_idx ON suppliers (organization_id, lower(name));
CREATE INDEX sales_consultant_date_idx
    ON sales (organization_id, consultant_id, invoiced_at, customer_id)
    WHERE status = 'invoiced';
CREATE INDEX sales_customer_date_idx
    ON sales (organization_id, customer_id, invoiced_at) WHERE status = 'invoiced';
CREATE INDEX returns_sale_idx ON sales_returns (organization_id, sale_id, recognized_at);
CREATE INDEX products_supplier_idx ON products (organization_id, supplier_id);
CREATE INDEX items_product_idx ON sale_items (organization_id, product_id);
CREATE INDEX policies_supplier_idx ON discount_policies (organization_id, supplier_id, valid_from)
    WHERE active;
CREATE INDEX followups_customer_idx ON customer_followups (organization_id, customer_id, due_at)
    WHERE status = 'open';

COMMIT;
